#pragma once

#include "behavior.hpp"
#include "opponent.hpp"

namespace minusone {

enum class Difficulty { Easy, Medium, Hard, Expert };

// Rows are the AI's two withdrawals, columns are the player's withdrawals.
struct Payoff {
    double ll, lr, rl, rr;
    double expected(double ownLeft, double humanLeft) const;
    double floor(double ownLeft) const;
    double minimaxLeft() const;
};
Payoff payoff(HandPair own, HandPair human);

class AdaptiveOpponent final : public OpponentPolicy {
public:
    AdaptiveOpponent(Difficulty level, std::uint32_t seed, const Behavior& previous = {});
    HandPair selectPair(const std::vector<RoundRecord>& history) override;
    Hand selectWithdrawal(HandPair own, HandPair human, const std::vector<RoundRecord>& history) override;
    void observe(const RoundRecord&, bool autoPair, bool autoSide) override;

    const Statistics& session() const { return session_; }
    const Behavior& memory() const { return memory_; }
    int firstForecast() const { return firstForecast_; }
    int lastForecast() const { return lastForecast_; }

private:
    std::array<double, 9> predictPairs() const;
    double predictLeft(int own, int human) const;
    double strategy(const Payoff& matrix, double left) const;
    double randomUnit();

    Difficulty level_;
    RandomOpponent random_;
    std::mt19937 generator_;
    std::mt19937 forecasts_;
    Behavior memory_;
    Statistics session_;
    int pairGuess_ = -1;
    int sideGuess_ = -1;
    int firstForecast_ = -1, lastForecast_ = -1;
};
} // namespace minusone
