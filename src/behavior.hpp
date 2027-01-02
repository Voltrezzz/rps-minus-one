#pragma once

#include "match.hpp"

#include <deque>
#include <string>

namespace minusone {

using Count = std::uint64_t;
struct Statistics {
    Count rounds = 0, aiWins = 0, draws = 0;
    std::array<Count, 9> pairs{};
    std::array<Count, 2> withdrawals{};
    Count pairTrials = 0, pairHits = 0, sideTrials = 0, sideHits = 0;

    void record(int pair, int side, Outcome outcome, int pairGuess, int sideGuess);
    bool valid() const;
};

// -1 marks an automatic decision. Context never crosses a session boundary.
struct Sample {
    int pair, side, opponentPair, outcome;
    bool first;
};

struct Behavior {
    static constexpr unsigned window = 256;
    Count sessions = 0;
    Statistics totals;
    std::deque<Sample> recent;

    void append(Sample sample, int pairGuess, int sideGuess);
};

enum class Decode { Ok, Invalid, Unsupported };
std::string serialize(const Behavior& memory);
Decode deserialize(const std::string& text, Behavior& output);

inline int pairIndex(HandPair pair) {
    return 3 * static_cast<int>(pair.left) + static_cast<int>(pair.right);
}

inline HandPair pairAt(int index) {
    return {static_cast<Gesture>(index / 3), static_cast<Gesture>(index % 3)};
}
} // namespace minusone
