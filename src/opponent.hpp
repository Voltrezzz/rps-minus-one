#pragma once

#include "match.hpp"

namespace minusone {

// A policy receives only completed rounds and, during withdrawal,
// the legitimately revealed pairs for the current round.
class OpponentPolicy {
public:
    virtual ~OpponentPolicy() = default;
    // Called only once both withdrawals are public. Automatic choices are
    // marked independently so a timeout never becomes a learned preference.
    virtual void observe(const RoundRecord&, bool /*autoPair*/, bool /*autoSide*/) {}
    virtual HandPair selectPair(const std::vector<RoundRecord>& history) = 0;
    virtual Hand selectWithdrawal(
        HandPair ownPair,
        HandPair opposingPair,
        const std::vector<RoundRecord>& history
    ) = 0;
};

class RandomOpponent final : public OpponentPolicy {
public:
    explicit RandomOpponent(std::mt19937::result_type seed);

    HandPair selectPair(const std::vector<RoundRecord>& history) override;
    Hand selectWithdrawal(
        HandPair ownPair,
        HandPair opposingPair,
        const std::vector<RoundRecord>& history
    ) override;

private:
    std::mt19937 generator_;
};

} // namespace minusone
