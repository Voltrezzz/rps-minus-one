#include "timed_session.hpp"

#include <algorithm>

namespace minusone {
namespace {
TimedSession::Millis duration(Stage stage) {
    switch (stage) {
        case Stage::Selecting:    return 10000;
        case Stage::Revealing:    return 650;
        case Stage::Withdrawing:  return 5000;
        case Stage::FinalReveal:  return 650;
        case Stage::Resolved:     return 1650;
        case Stage::Aim:          return 2500;
        case Stage::Redirect:     return 1000;
        case Stage::Retaliate:    return 2300;
        case Stage::Blank:        return 1450;
        case Stage::Impact:       return 2400;
        case Stage::Transition:   return 450;
        case Stage::Complete:     return 0;
    }
    return 0;
}
} // namespace

TimedSession::TimedSession(OpponentPolicy& opponent, MatchMode mode,
                           std::uint32_t fallbackSeed, Millis now)
    : removals_(fallbackSeed ^ 0xa7e316c9U), game_(new SinglePlayer(opponent, mode)), fallback_(fallbackSeed), deadline_(now + duration(stage_)) {
    initializeCylinders(mode, fallbackSeed);
}

TimedSession::TimedSession(MatchMode mode, std::uint32_t fallbackSeed, Millis now, bool sharedCylinder)
    : shared_(sharedCylinder && mode == MatchMode::Roulette),
      removals_(fallbackSeed ^ 0xa7e316c9U), onlineMatch_(mode), fallback_(fallbackSeed),
      deadline_(now + duration(stage_)) {
    initializeCylinders(mode, fallbackSeed);
}

void TimedSession::initializeCylinders(MatchMode mode, std::uint32_t fallbackSeed) {
    if (mode == MatchMode::Roulette) {
        // Initial order is independent of timeouts and later blank removals.
        std::mt19937 cylinders(fallbackSeed ^ 0x61e8d729U);
        std::uniform_int_distribution<unsigned> slot(1, 6);
        for (auto& position : liveAt_) position = slot(cylinders);
    }
}

TimedSession::Millis TimedSession::stageDuration() const noexcept {
    if (stage_ == Stage::Resolved && streak_ == 3) return 3000;
    if (online()) {
        if (stage_ == Stage::Aim) return shared_ ? 950 : 1600;
        if (stage_ == Stage::Redirect) return 420;
        if (stage_ == Stage::Retaliate) return 530;
    }
    return duration(stage_);
}

TimedSession::Millis TimedSession::remaining(Millis now) const noexcept {
    if (stage_ == Stage::Complete) return 0;
    return paused_ ? frozen_ : std::max<Millis>(0, deadline_ - now);
}

std::uint64_t TimedSession::displayedRounds() const noexcept {
    // During final reveal the withdrawals are public, but the mechanical
    // scoreboard (including the draw count) still shows the previous round.
    return match().roundsPlayed() - (stage_ == Stage::FinalReveal ? 1 : 0);
}

void TimedSession::resolveStreak() {
    const bool draw = match().history().back().outcome == Outcome::Draw;
    streak_ = draw ? streak_ % 3 + 1 : 0;
    if (streak_ != 3) return;

    for (unsigned i = 0; i < (shared_ ? 1u : 2u); ++i) {
        const unsigned blanks = 5 - spent_[i];
        if (blanks == 0) continue;
        // Pick uniformly among blanks, excluding the live slot. Removing
        // one after it leaves its distance from the next pull unchanged.
        const unsigned beforeLive = liveAt_[i] - spent_[i] - 1;
        if (std::uniform_int_distribution<unsigned>(0, blanks - 1)(removals_) >= beforeLive)
            ++liveAt_[i];
        ++spent_[i];
        removed_[i] = true;
    }
}

void TimedSession::enter(Stage stage, Millis now) {
    if (stage == Stage::Selecting) {
        leftSet_ = rightSet_ = false;
        onlineDrafts_ = {};
    }
    stage_ = stage;
    removed_ = {};
    if (stage == Stage::Resolved && match().mode() == MatchMode::Roulette)
        resolveStreak();
    deadline_ = now + stageDuration();
    if (stage == Stage::Resolved || stage == Stage::Complete) {
        displayedScore_ = match().score();
    }
    ++revision_;
}

void TimedSession::reveal(Millis now) {
    enter(stage_ == Stage::Selecting ? Stage::Revealing : Stage::FinalReveal, now);
}

void TimedSession::poll(Millis now) {
    if (paused_ || now < deadline_) return;

    // Advance just one stage per observation. In particular, a stalled
    // renderer cannot spend the player's next decision window offscreen.
    switch (stage_) {
        case Stage::Selecting:
            if (online()) { expireOnline(now); break; }
            if (leftSet_ && rightSet_) {
                if (game_->selectHumanPair(draft_)) reveal(now);
            } else if (game_->handleHumanTimeout(fallback_, leftSet_ ? &draft_.left : nullptr,
                                                rightSet_ ? &draft_.right : nullptr)) {
                reveal(now);
            }
            break;
        case Stage::Withdrawing:
            if (online()) { expireOnline(now); break; }
            if (game_->handleHumanTimeout(fallback_)) reveal(now);
            break;
        case Stage::Revealing:
            enter(Stage::Withdrawing, now);
            break;
        case Stage::FinalReveal:
            enter(Stage::Resolved, now);
            break;
        case Stage::Resolved:
            if (match().mode() == MatchMode::Roulette) {
                const auto result = match().history().back().outcome;
                if (result != Outcome::Draw) {
                    shooter_ = result == Outcome::PlayerOneWin ? 1 : 0;
                    enter(Stage::Aim, now);
                    break;
                }
            }
            enter(match().phase() == Phase::MatchComplete ? Stage::Complete : Stage::Transition, now);
            break;
        case Stage::Aim:
        case Stage::Redirect: {
            // shooter_ identifies the seat at risk even when X owns the weapon.
            const int cylinder = shared_ ? 0 : shooter_;
            if (++spent_[cylinder] == liveAt_[cylinder]) {
                mediatorHit_ = online() && redirected_;
                victim_ = mediatorHit_ ? -1 : (redirected_ ? 1 : shooter_);
                enter(Stage::Impact, now);
            } else {
                enter(redirected_ ? Stage::Retaliate : Stage::Blank, now);
            }
            break;
        }
        case Stage::Retaliate:
            // The concealed weapon is separate from both cylinders.
            victim_ = online() ? shooter_ : 0;
            shooter_ = online() ? -1 : 1;
            enter(Stage::Impact, now);
            break;
        case Stage::Impact:
            enter(Stage::Complete, now);
            break;
        case Stage::Blank:
            shooter_ = -1;
            enter(Stage::Transition, now);
            break;
        case Stage::Transition:
            if (game_ ? game_->nextRound() : onlineMatch_.nextRound()) enter(Stage::Selecting, now);
            break;
        case Stage::Complete:
            break;
    }
}

bool TimedSession::apply(TimedCommand command, std::int64_t revision, Millis now) {
    if (online()) return false;
    // Equality belongs to the timeout. If poll advanced, this command was
    // captured for an older stage and must not act on the new one.
    poll(now);
    if (revision != revision_ || stage_ == Stage::Complete) return false;

    using Action = TimedCommand::Action;
    if (paused_) {
        if (command.action == Action::Finish && match().mode() == MatchMode::Endless) {
            paused_ = false;
            enter(Stage::Complete, now);
            return true;
        }
        if (command.action != Action::Resume) return false;
        deadline_ = now + frozen_;
        paused_ = false;
        ++revision_;
        return true;
    }
    if (command.action == Action::Pause) {
        frozen_ = remaining(now);
        paused_ = true;
        ++revision_;
        return true;
    }
    if (command.action == Action::Redirect && stage_ == Stage::Aim && shooter_ == 0) {
        redirected_ = true;
        enter(Stage::Redirect, now);
        return true;
    }
    if (command.action == Action::Draft && stage_ == Stage::Selecting) {
        if (command.hand == Hand::Left) {
            draft_.left = command.pair.left;
            leftSet_ = true;
        } else if (command.hand == Hand::Right) {
            draft_.right = command.pair.right;
            rightSet_ = true;
        } else return false;
        return true;
    }
    if (command.action == Action::Select && stage_ == Stage::Selecting &&
        game_->selectHumanPair(command.pair)) {
        reveal(now);
        return true;
    }
    if (command.action == Action::Withdraw && stage_ == Stage::Withdrawing &&
        game_->withdrawHuman(command.hand)) {
        reveal(now);
        return true;
    }
    return false;
}
void TimedSession::expireOnline(Millis now) {
    std::uniform_int_distribution<int> gesture(0, 2);
    for (auto player : {Player::One, Player::Two}) {
        const auto expected = stage_ == Stage::Selecting ? Phase::Selecting : Phase::Withdrawing;
        if (onlineMatch_.phase() != expected) break;
        if (!onlineMatch_.awaitingAction(player)) continue;
        if (stage_ == Stage::Withdrawing) {
            onlineMatch_.handleTimeout(player, fallback_);
        } else {
            auto draft = onlineDrafts_[static_cast<unsigned>(player)];
            if (!draft.set[0]) draft.pair.left = static_cast<Gesture>(gesture(fallback_));
            if (!draft.set[1]) draft.pair.right = static_cast<Gesture>(gesture(fallback_));
            onlineMatch_.submitPair(player, draft.pair);
        }
    }
    reveal(now);
}

bool TimedSession::applyOnline(Player player, TimedCommand command, std::int64_t revision, Millis now) {
    if (!online()) return false;
    poll(now);
    if (revision != revision_) return false;
    using Action = TimedCommand::Action;
    const auto seat = static_cast<unsigned>(player);
    if (!shared_ && stage_ == Stage::Aim && command.action == Action::Redirect &&
        shooter_ == static_cast<int>(seat)) {
        redirected_ = true;
        enter(Stage::Redirect, now);
        return true;
    }
    if (!onlineMatch_.awaitingAction(player)) return false;
    if (stage_ == Stage::Selecting && command.action == Action::Draft) {
        auto& draft = onlineDrafts_[seat];
        if (command.hand == Hand::Left) {
            draft.pair.left = command.pair.left;
            draft.set[0] = true;
        } else if (command.hand == Hand::Right) {
            draft.pair.right = command.pair.right;
            draft.set[1] = true;
        } else return false;
        return true;
    }
    const auto previous = onlineMatch_.phase();
    const bool accepted = (stage_ == Stage::Selecting && command.action == Action::Select &&
                           onlineMatch_.submitPair(player, command.pair)) ||
                          (stage_ == Stage::Withdrawing && command.action == Action::Withdraw &&
                           onlineMatch_.withdraw(player, command.hand));
    if (accepted && onlineMatch_.phase() != previous)
        reveal(now);
    return accepted;
}

} // namespace minusone
