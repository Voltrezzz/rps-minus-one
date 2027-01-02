#pragma once

#include "single_player.hpp"

#include <memory>

namespace minusone {

// The core may already have committed a choice while the table is still
// revealing it. These stages govern input and presentation, never scoring.
enum class Stage { Selecting, Revealing, Withdrawing, FinalReveal, Resolved, Aim, Redirect, Retaliate, Blank, Impact, Transition, Complete };

struct TimedCommand {
    enum class Action { Draft, Select, Withdraw, Redirect, Pause, Resume, Finish };
    Action action;
    HandPair pair{};
    Hand hand{};
};

class TimedSession {
public:
    using Millis = std::int64_t;

    // The caller owns the policy and supplies monotonic milliseconds. No
    // timers, threads or wall-clock dependencies reach the game rules.
    TimedSession(OpponentPolicy& opponent, MatchMode mode, std::uint32_t fallbackSeed, Millis now);

    TimedSession(MatchMode mode, std::uint32_t fallbackSeed, Millis now, bool sharedCylinder = false);
    bool sharedCylinder() const noexcept { return shared_; }
    bool applyOnline(Player player, TimedCommand command, std::int64_t revision, Millis now);
    bool online() const noexcept { return !game_; }
    bool mediatorHit() const noexcept { return mediatorHit_; }

    void poll(Millis now);
    bool apply(TimedCommand command, std::int64_t revision, Millis now);

    Stage stage() const noexcept { return stage_; }
    // Public chamber state contains only already observed events.
    unsigned drawStreak() const noexcept { return streak_; }
    bool blankRemoved(Player side) const noexcept { return removed_[shared_ ? 0 : static_cast<unsigned>(side)]; }
    int shooter() const noexcept { return shooter_; }
    bool redirected() const noexcept { return redirected_; }
    // Victim is public only once a fatal shot has actually resolved.
    int victim() const noexcept { return victim_; }
    unsigned remainingChambers(Player side) const noexcept {
        return 6 - spent_[shared_ ? 0 : static_cast<unsigned>(side)];
    }
    Millis stageDuration() const noexcept;
    bool paused() const noexcept { return paused_; }
    bool canReset() const noexcept { return paused_ || stage_ == Stage::Complete; }
    std::int64_t revision() const noexcept { return revision_; }
    Millis remaining(Millis now) const noexcept;
    const Match& match() const noexcept { return game_ ? game_->match() : onlineMatch_; }
    Score displayedScore() const noexcept { return displayedScore_; }
    std::uint64_t displayedRounds() const noexcept;

private:
    void enter(Stage stage, Millis now);
    void reveal(Millis now);

    void resolveStreak();
    bool shared_ = false;
    unsigned streak_ = 0;
    std::array<bool, 2> removed_{};
    std::mt19937 removals_;
    std::array<unsigned, 2> liveAt_{};
    std::array<unsigned, 2> spent_{};
    int shooter_ = -1;
    int victim_ = -1;
    bool redirected_ = false;
    HandPair draft_{};
    bool leftSet_ = false, rightSet_ = false;
    struct Draft {
        HandPair pair{};
        std::array<bool, 2> set{};
    };
    std::array<Draft, 2> onlineDrafts_{};
    std::unique_ptr<SinglePlayer> game_;
    Match onlineMatch_;
    bool mediatorHit_ = false;
    void initializeCylinders(MatchMode mode, std::uint32_t seed);
    void expireOnline(Millis now);
    std::mt19937 fallback_;
    Stage stage_ = Stage::Selecting;
    Millis deadline_;
    Millis frozen_ = 0;
    std::int64_t revision_ = 0;
    bool paused_ = false;
    Score displayedScore_{};
};

} // namespace minusone
