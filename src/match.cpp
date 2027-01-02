#include "match.hpp"

namespace minusone {

unsigned Match::target() const noexcept {
    switch (mode_) {
        case MatchMode::Standard: return winningScore;
        case MatchMode::Quick: return 3;
        case MatchMode::Roulette:
        case MatchMode::Endless: return 0;
    }
    return winningScore;
}

bool Match::submitPair(Player player, HandPair pair) {
    if (phase_ != Phase::Selecting || pairCommitted_[index(player)]) {
        return false;
    }

    pairs_[index(player)] = pair;
    pairCommitted_[index(player)] = true;
    if (pairCommitted_[0] && pairCommitted_[1]) {
        phase_ = Phase::Withdrawing;
    }
    return true;
}

bool Match::withdraw(Player player, Hand hand) {
    if (phase_ != Phase::Withdrawing || withdrawalCommitted_[index(player)]) {
        return false;
    }

    withdrawals_[index(player)] = hand;
    withdrawalCommitted_[index(player)] = true;
    if (withdrawalCommitted_[0] && withdrawalCommitted_[1]) {
        resolveRound();
    }
    return true;
}

bool Match::tryGetRevealedPairs(std::array<HandPair, 2>& output) const {
    if (phase_ == Phase::Selecting) {
        return false;
    }
    output = pairs_;
    return true;
}

bool Match::awaitingAction(Player player) const {
    const auto i = index(player);
    if (phase_ == Phase::Selecting) {
        return !pairCommitted_[i];
    }
    if (phase_ == Phase::Withdrawing) {
        return !withdrawalCommitted_[i];
    }
    return false;
}

bool Match::handleTimeout(Player player, std::mt19937& generator) {
    if (!awaitingAction(player)) {
        return false;
    }

    if (phase_ == Phase::Selecting) {
        std::uniform_int_distribution<int> pick(0, 2);
        const auto left = static_cast<Gesture>(pick(generator));
        const auto right = static_cast<Gesture>(pick(generator));
        return submitPair(player, {left, right});
    }

    std::uniform_int_distribution<int> pick(0, 1);
    return withdraw(player, pick(generator) == 0 ? Hand::Left : Hand::Right);
}

void Match::resolveRound() {
    const auto pairs = pairs_;
    const auto removed = withdrawals_;
    const std::array<Gesture, 2> remaining{
        remainingGesture(pairs[0], removed[0]),
        remainingGesture(pairs[1], removed[1])
    };
    const auto outcome = determineOutcome(remaining[0], remaining[1]);

    Score updated = score_;
    if (outcome == Outcome::PlayerOneWin) {
        ++updated.playerOne;
    } else if (outcome == Outcome::PlayerTwoWin) {
        ++updated.playerTwo;
    }

    // Preserve the chronological vector consumed by opponent policies.
    if (target() == 0 && history_.size() == endlessHistoryLimit) {
        history_.erase(history_.begin());
    }
    history_.push_back({pairs, removed, remaining, outcome, updated});
    ++roundsPlayed_;
    score_ = updated;
    const auto goal = target();
    phase_ = goal != 0 && (score_.playerOne == goal || score_.playerTwo == goal)
        ? Phase::MatchComplete
        : Phase::RoundResolved;
}

bool Match::nextRound() {
    if (phase_ != Phase::RoundResolved) {
        return false;
    }

    pairs_ = {};
    pairCommitted_ = {};
    withdrawals_ = {};
    withdrawalCommitted_ = {};
    phase_ = Phase::Selecting;
    return true;
}

} // namespace minusone

