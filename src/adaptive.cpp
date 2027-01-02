#include "adaptive.hpp"

#include <algorithm>
#include <cmath>
#include <numeric>

namespace minusone {
namespace {
double mix(double a, double b, double weight) {
    return a + (b - a) * weight;
}

double utility(Outcome outcome) {
    if (outcome == Outcome::Draw) return 0;
    return outcome == Outcome::PlayerOneWin ? 1 : -1;
}

// Context observations act as additional evidence. A sparse table stays
// close to its lower-order prior, even if its first observation is unanimous.
template<std::size_t N>
void refine(std::array<double, N>& prior, const std::array<double, N>& counts, double strength) {
    const double total = std::accumulate(counts.begin(), counts.end(), 0.0);
    for (std::size_t i = 0; i < N; ++i)
        prior[i] = (strength * prior[i] + counts[i]) / (strength + total);
}

template<std::size_t N>
int mostLikely(const std::array<double, N>& values) {
    return static_cast<int>(std::max_element(values.begin(), values.end()) - values.begin());
}

// Ties on an untrained model must not systematically favor rock or left.
// Prediction draws use their own stream so logging never shifts play.
template<std::size_t N>
int forecast(const std::array<double,N>& probabilities, std::mt19937& rng) {
    const double best = probabilities[mostLikely(probabilities)];
    std::array<int,N> ties{};
    int count = 0;
    for (std::size_t i = 0; i < N; ++i)
        if (best - probabilities[i] < 1e-12) ties[count++] = static_cast<int>(i);
    return ties[std::uniform_int_distribution<int>(0,count-1)(rng)];
}
} // namespace

Payoff payoff(HandPair own, HandPair human) {
    auto value = [&](Hand a, Hand b) {
        return utility(determineOutcome(remainingGesture(own, a), remainingGesture(human, b)));
    };
    return {value(Hand::Left, Hand::Left), value(Hand::Left, Hand::Right),
            value(Hand::Right, Hand::Left), value(Hand::Right, Hand::Right)};
}

double Payoff::expected(double ownLeft, double humanLeft) const {
    return mix(mix(rr, rl, humanLeft), mix(lr, ll, humanLeft), ownLeft);
}

double Payoff::floor(double ownLeft) const {
    return std::min(mix(rl, ll, ownLeft), mix(rr, lr, ownLeft));
}

double Payoff::minimaxLeft() const {
    // The minimum of two lines can peak only at an endpoint or intersection.
    double best = 0.5;
    const double slope = ll - rl - lr + rr;
    if (slope != 0) {
        const auto cross = (rr - rl) / slope;
        if (cross >= 0 && cross <= 1 && floor(cross) > floor(best)) best = cross;
    }
    for (double p : {0.0, 1.0}) if (floor(p) > floor(best)) best = p;
    return best;
}

AdaptiveOpponent::AdaptiveOpponent(Difficulty level, std::uint32_t seed, const Behavior& previous)
    : level_(level), random_(seed), generator_(seed), forecasts_(seed ^ 0x9761ca71U), memory_(previous) {}

double AdaptiveOpponent::randomUnit() {
    return generator_() / 4294967296.0;
}

std::array<double, 9> AdaptiveOpponent::predictPairs() const {
    std::array<double, 9> result{}, recent{}, context{};
    const auto& all = memory_.totals.pairs;
    const double total = std::accumulate(all.begin(), all.end(), 0.0);
    for (int i = 0; i < 9; ++i) result[i] = (all[i] + 1.0) / (total + 9);
    if (level_ == Difficulty::Medium) return result;

    const auto& rows = memory_.recent;
    for (std::size_t i = 0; i < rows.size(); ++i) {
        const auto& r = rows[i];
        if (r.pair < 0) continue;
        if (rows.size() - i <= 16) ++recent[r.pair];
        if (session_.rounds == 0 || i == 0 || r.first) continue;
        const auto& prev = rows[i - 1];
        const auto& last = rows.back();
        double weight = 0;
        if (prev.pair >= 0 && prev.pair == last.pair) {
            weight += 1;
            if (session_.rounds >= 2 && i >= 2 && !prev.first && rows[i-2].pair >= 0 &&
                rows[i-2].pair == rows[rows.size()-2].pair) weight += 2;
        }
        if (prev.opponentPair == last.opponentPair) weight += 0.5;
        if (prev.outcome == last.outcome) weight += 0.2;
        context[r.pair] += weight * (rows.size() - i <= 32 ? 1.0 : 0.25);
    }
    refine(result, recent, 6);
    refine(result, context, 8);
    return result;
}

double AdaptiveOpponent::predictLeft(int own, int human) const {
    const auto& sides = memory_.totals.withdrawals;
    const double left = (sides[0] + 2.0) / (sides[0] + sides[1] + 4.0);
    if (level_ == Difficulty::Medium) return left;
    std::array<double, 2> result{{left, 1-left}}, recent{}, context{}, matchup{};
    const auto& rows = memory_.recent;
    for (std::size_t i = 0; i < rows.size(); ++i) {
        const auto& r = rows[i];
        if (r.side < 0) continue;
        const double weight = rows.size() - i <= 32 ? 1.0 : 0.25;
        if (rows.size() - i <= 16) ++recent[r.side];
        if (r.pair == human) {
            context[r.side] += weight;
            if (r.opponentPair == own) matchup[r.side] += weight;
        }
        if (i && !r.first && session_.rounds) {
            const auto& prev = rows[i - 1];
            if (prev.side >= 0 && prev.side == rows.back().side) context[r.side] += weight;
            if (prev.outcome == rows.back().outcome) context[r.side] += 0.45 * weight;
        }
    }
    refine(result, recent, 6);
    refine(result, context, 10);
    refine(result, matchup, 6);
    return result[0];
}

double AdaptiveOpponent::strategy(const Payoff& matrix, double left) const {
    const auto advantage = matrix.expected(1, left) - matrix.expected(0, left);
    const double response = advantage > 0 ? 1 : (advantage < 0 ? 0 : 0.5);
    if (level_ != Difficulty::Expert) return response;
    // Be conservative with ambiguous withdrawals. The model may exploit
    // a habit but never fully replaces the defensive strategy.
    return mix(matrix.minimaxLeft(), response, 0.85 * std::abs(2*left - 1));
}

HandPair AdaptiveOpponent::selectPair(const std::vector<RoundRecord>& history) {
    if (level_ == Difficulty::Easy) return random_.selectPair(history);
    const auto pairs = predictPairs();
    pairGuess_ = forecast(pairs,forecasts_);
    if (randomUnit() < 0.08) return pairAt(static_cast<int>(9 * randomUnit()));

    if (level_ == Difficulty::Medium) {
        // The marginal over surviving gestures uses only long-run frequencies.
        std::array<double, 3> survivors{};
        const double left = predictLeft(0, 0);
        for (int i = 0; i < 9; ++i) {
            survivors[i / 3] += pairs[i] * (1-left);
            survivors[i % 3] += pairs[i] * left;
        }
        const int counter = (forecast(survivors,generator_) + 1) % 3;
        const int other = static_cast<int>(3 * randomUnit());
        return pairAt(randomUnit() < 0.5 ? 3*counter+other : 3*other+counter);
    }

    // Marginalize over all possible opposing pairs BEFORE the reveal.
    // Side predictions here refer to hypothetical pairs, never a live draft.
    std::array<double, 9> value{};
    for (int own = 0; own < 9; ++own) {
        for (int human = 0; human < 9; ++human) {
            const auto matrix = payoff(pairAt(own), pairAt(human));
            const double left = predictLeft(own, human);
            const double action = strategy(matrix, left);
            double score = matrix.expected(action, left);
            if (level_ == Difficulty::Expert)
                score = mix(score, matrix.floor(action), 0.35);
            value[own] += pairs[human] * score;
        }
    }
    // Sample close alternatives instead of always taking the first maximum.
    const double peak = value[mostLikely(value)];
    for (double& v : value) v = std::exp((v - peak) / 0.075);
    double sample = randomUnit() * std::accumulate(value.begin(), value.end(), 0.0);
    for (int i = 0; i < 8; ++i) if ((sample -= value[i]) < 0) return pairAt(i);
    return pairAt(8);
}

Hand AdaptiveOpponent::selectWithdrawal(HandPair own, HandPair human,
                                       const std::vector<RoundRecord>& history) {
    if (level_ == Difficulty::Easy) return random_.selectWithdrawal(own, human, history);
    const double left = predictLeft(pairIndex(own), pairIndex(human));
    sideGuess_ = forecast(std::array<double,2>{{left,1-left}},forecasts_);
    const double p = strategy(payoff(own, human), left);
    return randomUnit() < mix(p, 0.5, 0.06) ? Hand::Left : Hand::Right;
}

void AdaptiveOpponent::observe(const RoundRecord& record, bool autoPair, bool autoSide) {
    const Sample sample{autoPair ? -1 : pairIndex(record.pairs[0]),
                        autoSide ? -1 : static_cast<int>(record.withdrawn[0]),
                        pairIndex(record.pairs[1]), static_cast<int>(record.outcome),
                        session_.rounds == 0};
    if (sample.first) ++memory_.sessions;
    if (!autoPair && pairGuess_ >= 0) {
        if (firstForecast_ < 0) firstForecast_ = pairGuess_;
        lastForecast_ = pairGuess_;
    }
    session_.record(sample.pair, sample.side, record.outcome, pairGuess_, sideGuess_);
    memory_.append(sample, pairGuess_, sideGuess_);
    pairGuess_ = sideGuess_ = -1;
}
} // namespace minusone
