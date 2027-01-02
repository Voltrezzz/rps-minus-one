#include "behavior.hpp"

#include <algorithm>
#include <numeric>
#include <sstream>

namespace minusone {

void Statistics::record(int pair, int side, Outcome outcome, int pairGuess, int sideGuess) {
    ++rounds;
    aiWins += outcome == Outcome::PlayerTwoWin;
    draws += outcome == Outcome::Draw;
    if (pair >= 0) {
        ++pairs[pair];
        if (pairGuess >= 0) {
            ++pairTrials;
            pairHits += pair == pairGuess;
        }
    }
    if (side >= 0) {
        ++withdrawals[side];
        if (sideGuess >= 0) {
            ++sideTrials;
            sideHits += side == sideGuess;
        }
    }
}

bool Statistics::valid() const {
    // Bound each value before summing untrusted counts.
    if (rounds > 1000000000000ULL || aiWins > rounds || draws > rounds - aiWins) return false;
    for (auto n : pairs) if (n > rounds) return false;
    for (auto n : withdrawals) if (n > rounds) return false;
    const auto manualPairs = std::accumulate(pairs.begin(), pairs.end(), Count{0});
    const auto manualSides = withdrawals[0] + withdrawals[1];
    return manualPairs <= rounds && manualSides <= rounds &&
        pairHits <= pairTrials && pairTrials <= manualPairs &&
        sideHits <= sideTrials && sideTrials <= manualSides;
}

void Behavior::append(Sample sample, int pairGuess, int sideGuess) {
    totals.record(sample.pair, sample.side, static_cast<Outcome>(sample.outcome), pairGuess, sideGuess);
    if (recent.size() == window) recent.pop_front();
    recent.push_back(sample);
}

namespace {
// Detect accidental file damage. The local profile is not authenticated.
std::uint32_t checksum(const std::string& bytes) {
    std::uint32_t value = 2166136261u;
    for (unsigned char b : bytes) value = (value ^ b) * 16777619u;
    return value;
}

bool contains(const Statistics& all, const Statistics& part) {
    for (unsigned i = 0; i < all.pairs.size(); ++i)
        if (all.pairs[i] < part.pairs[i]) return false;
    for (unsigned i = 0; i < all.withdrawals.size(); ++i)
        if (all.withdrawals[i] < part.withdrawals[i]) return false;
    return all.aiWins >= part.aiWins && all.draws >= part.draws &&
        all.rounds - all.aiWins - all.draws >= part.rounds - part.aiWins - part.draws;
}
} // namespace

std::string serialize(const Behavior& memory) {
    std::ostringstream data;
    const auto& s = memory.totals;
    data << memory.sessions << ' ' << s.rounds << ' ' << s.aiWins << ' ' << s.draws;
    for (auto n : s.pairs) data << ' ' << n;
    for (auto n : s.withdrawals) data << ' ' << n;
    data << ' ' << s.pairTrials << ' ' << s.pairHits << ' ' << s.sideTrials << ' ' << s.sideHits << '\n';
    for (const auto& r : memory.recent)
        data << r.pair << ' ' << r.side << ' ' << r.opponentPair << ' ' << r.outcome << ' ' << r.first << '\n';
    const auto body = data.str();
    return "MINUSONE 1 1 " + std::to_string(checksum(body)) + "\n" + body;
}

Decode deserialize(const std::string& text, Behavior& output) {
    if (text.size() > 16384) return Decode::Invalid;
    std::istringstream in(text);
    std::string magic;
    int version, model;
    if (!(in >> magic >> version >> model) || magic != "MINUSONE") return Decode::Invalid;
    if (version != 1 || model != 1) return Decode::Unsupported;
    std::uint32_t expected;
    if (!(in >> expected) || in.get() != '\n' ||
        checksum(text.substr(static_cast<std::size_t>(in.tellg()))) != expected) return Decode::Invalid;
    Behavior candidate;
    auto& s = candidate.totals;
    in >> candidate.sessions >> s.rounds >> s.aiWins >> s.draws;
    for (auto& n : s.pairs) in >> n;
    for (auto& n : s.withdrawals) in >> n;
    in >> s.pairTrials >> s.pairHits >> s.sideTrials >> s.sideHits;
    if (!in || !s.valid() || candidate.sessions > s.rounds ||
        (candidate.sessions == 0 && s.rounds != 0)) return Decode::Invalid;
    Statistics tail;
    Count starts = 0;
    const auto length = std::min<Count>(s.rounds, Behavior::window);
    for (Count i = 0; i < length; ++i) {
        Sample r{};
        if (!(in >> r.pair >> r.side >> r.opponentPair >> r.outcome >> r.first) ||
            r.pair < -1 || r.pair > 8 || r.side < -1 || r.side > 1 ||
            r.opponentPair < 0 || r.opponentPair > 8 || r.outcome < 0 || r.outcome > 2)
            return Decode::Invalid;
        starts += r.first;
        candidate.recent.push_back(r);
        tail.record(r.pair, r.side, static_cast<Outcome>(r.outcome), -1, -1);
    }
    if (starts > candidate.sessions || !contains(s, tail) ||
        (length == s.rounds && (starts != candidate.sessions || !contains(tail, s) ||
          (length && !candidate.recent.front().first))) ||
        serialize(candidate) != text) return Decode::Invalid;
    output = std::move(candidate);
    return Decode::Ok;
}
} // namespace minusone
