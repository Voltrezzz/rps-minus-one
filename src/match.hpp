#pragma once

#include "game_rules.hpp"

#include <array>
#include <cstddef>
#include <cstdint>
#include <random>
#include <vector>

namespace minusone {

enum class Player : std::uint8_t { One, Two };
enum class Phase : std::uint8_t { Selecting, Withdrawing, RoundResolved, MatchComplete };
enum class MatchMode : std::uint8_t { Standard, Quick, Endless, Roulette };

struct Score {
    std::uint64_t playerOne = 0;
    std::uint64_t playerTwo = 0;
};

struct RoundRecord {
    std::array<HandPair, 2> pairs;
    std::array<Hand, 2> withdrawn;
    std::array<Gesture, 2> remaining;
    Outcome outcome;
    Score scoreAfter;
};

class Match {
public:
    static constexpr unsigned winningScore = 5;
    static constexpr std::size_t endlessHistoryLimit = 128;

    explicit Match(MatchMode mode = MatchMode::Standard) : mode_(mode) {}

    MatchMode mode() const noexcept { return mode_; }
    // A zero target means no score can end the match.
    unsigned target() const noexcept;
    Phase phase() const noexcept { return phase_; }
    Score score() const noexcept { return score_; }
    std::uint64_t roundsPlayed() const noexcept { return roundsPlayed_; }
    // Only endless play evicts older records. Use roundsPlayed() for totals.
    const std::vector<RoundRecord>& history() const noexcept { return history_; }

    // Actions are accepted only in their current phase, once per player.
    bool submitPair(Player player, HandPair pair);
    bool withdraw(Player player, Hand hand);
    bool nextRound();

    // The public view never returns a partial pair selection or withdrawal.
    bool tryGetRevealedPairs(std::array<HandPair, 2>& output) const;
    bool awaitingAction(Player player) const;

    // A caller triggers this when its clock expires. Injecting a generator
    // makes timeout behavior seedable and reproducible in tests.
    bool handleTimeout(Player player, std::mt19937& generator);

private:
    static std::size_t index(Player player) noexcept {
        return player == Player::One ? 0 : 1;
    }
    void resolveRound();

    MatchMode mode_;
    Phase phase_ = Phase::Selecting;
    Score score_{};
    std::uint64_t roundsPlayed_ = 0;
    std::array<HandPair, 2> pairs_{};
    std::array<bool, 2> pairCommitted_{};
    std::array<Hand, 2> withdrawals_{};
    std::array<bool, 2> withdrawalCommitted_{};
    std::vector<RoundRecord> history_;
};

} // namespace minusone

