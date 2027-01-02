#pragma once

#include "opponent.hpp"

namespace minusone {

// Orchestrates single-player gameplay without knowing a policy's algorithm.
// The caller owns the opponent policy and must keep it alive for this session.
class SinglePlayer {
public:
    explicit SinglePlayer(OpponentPolicy& opponent, MatchMode mode = MatchMode::Standard);
    SinglePlayer(const SinglePlayer&) = delete;
    SinglePlayer& operator=(const SinglePlayer&) = delete;

    const Match& match() const noexcept { return match_; }

    bool selectHumanPair(HandPair pair);
    bool withdrawHuman(Hand hand);
    bool handleHumanTimeout(std::mt19937& fallbackGenerator, const Gesture* left = nullptr,
                            const Gesture* right = nullptr);
    bool nextRound();

private:
    void commitOpponentPair();
    void commitOpponentWithdrawal();

    OpponentPolicy& opponent_;
    Match match_;
    bool autoPair_ = false;
};

} // namespace minusone
