#include "timed_session.hpp"

#include <algorithm>
#include <cstdlib>
#include <iostream>

using namespace minusone;
using Action = TimedCommand::Action;

namespace {
unsigned checks = 0;

void check(bool ok, const char* reason) {
    if (!ok) {
        std::cerr << "FAIL: " << reason << '\n';
        std::exit(1);
    }
    ++checks;
}

class RockPolicy final : public OpponentPolicy {
    HandPair selectPair(const std::vector<RoundRecord>&) override {
        return {Gesture::Rock, Gesture::Rock};
    }
    Hand selectWithdrawal(HandPair, HandPair, const std::vector<RoundRecord>&) override {
        return Hand::Left;
    }
};

const TimedCommand choose{Action::Select, {Gesture::Scissors, Gesture::Paper}};
const TimedCommand withdraw{Action::Withdraw, {}, Hand::Left};

void test_boundaries() {
    RockPolicy policy;
    for (unsigned mask = 1; mask <= 3; ++mask) {
        TimedSession game(policy, MatchMode::Roulette, 13, 0);
        for (unsigned hand = 0; hand < 2; ++hand) {
            if (mask & (1u << hand)) {
                check(game.apply({Action::Draft,choose.pair,static_cast<Hand>(hand)},0,9999),"draft");
            }
        }
        std::array<HandPair,2> shown;
        check(!game.match().tryGetRevealedPairs(shown),"draft private");
        game.poll(10000);
        check(game.match().tryGetRevealedPairs(shown),"automatic reveal");
        check(!(mask & 1) || shown[0].left == choose.pair.left,"keep left");
        check(!(mask & 2) || shown[0].right == choose.pair.right,"keep right");
    }
    for (int offset : {-1, 0, 1}) {
        TimedSession s(policy, MatchMode::Standard, 42, 100);
        const auto selection = 10100 + offset;
        check(s.remaining(100) == 10000, "selection budget");
        check(!s.apply(withdraw, 0, 100), "premature withdrawal");
        check(s.apply(choose, 0, selection) == (offset < 0), "selection expiry owns equality");
        check(s.stage() == Stage::Revealing && s.revision() == 1, "selection committed once");
        check(!s.apply(choose, 0, selection), "stale selection");
        check(!s.apply(withdraw, 1, selection + 649), "withdrawal during reveal");
        const auto revealed = selection + 650;
        s.poll(revealed);
        check(s.stage() == Stage::Withdrawing && s.remaining(revealed) == 5000, "full withdrawal");
        check(s.match().roundsPlayed() == 0, "no premature result");
        const auto deadline = revealed + 5000 + offset;
        check(s.apply(withdraw, 2, deadline) == (offset < 0), "withdrawal expiry owns equality");
        check(!s.apply(withdraw, 2, deadline), "second click ignored");
        check(s.stage() == Stage::FinalReveal && s.match().roundsPlayed() == 1, "one resolution");
        check(s.displayedRounds() == 0 && s.displayedScore().playerOne == 0 &&
              s.displayedScore().playerTwo == 0, "hold scoreboard");
        s.poll(deadline + 650);
        check(s.stage() == Stage::Resolved && s.displayedRounds() == 1, "show resolution");
        s.poll(deadline + 2300);
        check(s.stage() == Stage::Transition, "hold completed");
        s.poll(deadline + 2750);
        check(s.stage() == Stage::Selecting && s.remaining(deadline + 2750) == 10000,
              "autoplay with new selection budget");
        check(!s.apply(choose, 0, deadline + 2750), "previous round revision invalid");
    }
}

void test_stalls_and_pause() {
    RockPolicy policy;
    TimedSession s(policy, MatchMode::Quick, 13, 0);
    check(!s.canReset(), "no discard while playing");
    check(s.apply({Action::Pause}, 0, 9999), "pause with one millisecond left");
    s.poll(100000);
    check(s.canReset() && s.paused() && s.remaining(100000) == 1, "frozen");
    check(!s.apply(choose, 1, 100000) && !s.apply({Action::Finish}, 1, 100000), "paused restrictions");
    check(s.apply({Action::Resume}, 1, 100000), "resume");
    check(!s.apply(choose, 0, 100000), "pre-pause input ignored");
    s.poll(100001);
    check(s.stage() == Stage::Revealing, "timeout on rebased deadline");
    check(s.apply({Action::Pause}, 3, 100101), "pause animation");
    check(s.remaining(120000) == 550, "frozen animation");
    check(s.apply({Action::Resume}, 4, 120000), "resume animation");
    s.poll(200000);
    check(s.stage() == Stage::Withdrawing && s.remaining(200000) == 5000, "no time lost to stall");
    s.poll(300000);
    check(s.stage() == Stage::FinalReveal, "see final reveal even after stall");
    s.poll(400000);
    s.poll(500000);
    s.poll(600000);
    check(s.stage() == Stage::Selecting && s.remaining(600000) == 10000, "full next selection");
}

void test_redirect() {
    RockPolicy opponent;
    bool hit = false, miss = false;
    for (unsigned seed = 0; seed < 64; ++seed) {
        TimedSession s(opponent, MatchMode::Roulette, seed, 0);
        const TimedCommand turn{Action::Redirect};
        TimedSession ordinary(opponent, MatchMode::Roulette, seed, 0);
        for (auto* run : {&s, &ordinary}) {
            check(!run->apply(turn, 0, 0), "cannot redirect selection");
            check(run->apply({Action::Select,{Gesture::Scissors,Gesture::Scissors}},0,0), "lose against rock");
            run->poll(650);
            check(run->apply(withdraw,run->revision(),650), "withdraw");
            run->poll(1300);
            run->poll(2950);
        }
        check(!ordinary.apply(turn,ordinary.revision(),5450), "deadline beats redirect");
        check(!ordinary.redirected(), "timeout leaves target unchanged");
        check(s.apply(turn,s.revision(),5449), "last millisecond redirect");
        check(!s.apply(turn,s.revision(),5449), "cannot redirect twice");
        check(s.victim() == -1 && s.remainingChambers(static_cast<Player>(0)) == 6, "no early result");
        s.poll(6449);
        const bool live = ordinary.stage() == Stage::Impact;
        check(s.stage() == (live ? Stage::Impact : Stage::Retaliate), "unchanged live slot");
        if (!live) {
            miss = true;
            check(s.victim() == -1, "retaliation pending");
            s.poll(8749);
        } else hit = true;
        check(s.stage() == Stage::Impact && s.victim() == (live ? 1 : 0), "correct victim");
        s.poll(12000);
        check(s.stage() == Stage::Complete && s.remainingChambers(static_cast<Player>(0)) == 5 &&
              s.remainingChambers(static_cast<Player>(1)) == 6, "one chamber only");
    }
    check(hit && miss, "both redirect endings exercised");
}

void test_draws() {
    RockPolicy opponent;
    for (auto mode : {MatchMode::Roulette, MatchMode::Quick}) {
        TimedSession session(opponent,mode,17,0);
        TimedSession::Millis now = 0;
        auto advance = [&]() { now += session.remaining(now); session.poll(now); };
        for (unsigned round = 1; round <= 19; ++round) {
            check(session.apply({Action::Select,{Gesture::Rock,Gesture::Rock}},session.revision(),now),"draw pair");
            advance();
            check(session.apply(withdraw,session.revision(),now),"draw decision");
            const bool roulette = mode == MatchMode::Roulette;
            check(session.remainingChambers(Player::One) == (roulette && round>=4 ? 6-std::min(5u,(round-1)/3) : 6),"no early penalty");
            advance();
            check(session.drawStreak() == (roulette ? (round-1)%3+1 : 0),"streak by groups");
            for (auto side : {Player::One, Player::Two}) {
                check(session.blankRemoved(side) == (roulette && round%3==0 && round<=15),"blank alert");
                check(session.remainingChambers(side) == (roulette ? 6-std::min(5u,round/3) : 6),"preserve last live slot");
            }
            advance();
            check(session.stage()==Stage::Transition && session.shooter()==-1,"no draw shot");
            advance();
        }
        if (mode != MatchMode::Roulette) continue;
        check(session.apply({Action::Select,{Gesture::Scissors,Gesture::Scissors}},session.revision(),now),"decisive round");
        advance();
        check(session.apply(withdraw,session.revision(),now),"decisive choice");
        advance();
        check(session.drawStreak()==0,"win or loss resets streak");
        advance();
        advance();
        check(session.stage()==Stage::Impact && session.victim()==0,"last slot always live");
    }
}

void test_uneven_cylinders() {
    RockPolicy opponent;
    // Find a first blank without assuming a library-specific distribution.
    for (unsigned seed = 0; seed < 64; ++seed) {
        TimedSession s(opponent, MatchMode::Roulette, seed, 0);
        TimedSession::Millis now = 0;
        auto advance = [&]() { now += s.remaining(now); s.poll(now); };
        auto play = [&](Gesture gesture) {
            check(s.apply({Action::Select,{gesture,gesture}},s.revision(),now), "pair");
            advance();
            check(s.apply(withdraw,s.revision(),now), "commit");
            advance();
        };
        play(Gesture::Scissors);
        advance();
        advance();
        if (s.stage() == Stage::Impact) continue;
        check(s.stage() == Stage::Blank, "player spent a blank");
        for (unsigned i = 1; i <= 15; ++i) {
            advance();
            advance();
            play(Gesture::Rock);
            check(s.remaining(now) == (i%3 == 0 ? 3000 : 1650), "alert duration");
        }
        check(!s.blankRemoved(Player::One) && s.blankRemoved(Player::Two), "only opponent loses a blank");
        check(s.remainingChambers(Player::One)==1 && s.remainingChambers(Player::Two)==1, "live rounds retained");
        return;
    }
    check(false, "no blank in sample");
}

void test_roulette() {
    RockPolicy opponent;
    bool positions[2][6] = {};
    for (unsigned seed = 0; seed < 128; ++seed) {
        for (int loser : {0, 1}) {
            TimedSession s(opponent, MatchMode::Roulette, seed, 0);
            const auto side = static_cast<Player>(loser);
            const auto other = static_cast<Player>(1 - loser);
            TimedSession::Millis now = 0;
            auto advance = [&]() {
                now += s.remaining(now);
                s.poll(now);
            };
            auto round = [&](Gesture hand) {
                check(s.apply({Action::Select, {hand, hand}}, s.revision(), now), "lock");
                advance();
                check(s.apply(withdraw, s.revision(), now), "withdraw");
                advance();
                advance();
            };
            for (unsigned i = 0; i < 6; ++i) {
                round(Gesture::Rock);
                check(s.stage() == Stage::Transition && s.shooter() == -1, "draw skips gun");
                advance();
                round(loser == 0 ? Gesture::Scissors : Gesture::Paper);
                check(s.shooter() == loser && s.stage() == Stage::Aim, "only round loser");
                check(s.remainingChambers(side) == 6 - i, "no refill or premature result");
                if (loser == 1) check(!s.apply({Action::Redirect},s.revision(),now), "no opponent redirect");
                const auto old = s.revision();
                check(s.apply({Action::Pause}, old, now), "pause before trigger");
                s.poll(now += 3000);
                check(s.apply({Action::Resume}, s.revision(), now), "resume");
                advance();
                check(!s.apply(withdraw, old, now), "reject stale input");
                check(s.remainingChambers(side) == 5 - i && s.remainingChambers(other) == 6,
                      "exactly one chamber consumed");
                if (s.stage() == Stage::Impact) {
                    positions[loser][i] = true;
                    advance();
                    check(s.stage() == Stage::Complete && s.shooter() == loser, "terminal shot");
                    break;
                }
                check(s.stage() == Stage::Blank && i < 5, "no seventh pull");
                advance();
                advance();
                check(s.stage() == Stage::Selecting && s.remaining(now) == 10000, "fresh round");
            }
        }
    }
    for (const auto& side : positions)
        for (bool hit : side) check(hit, "each possible slot observed");
}

void test_finish() {
    RockPolicy policy;
    for (auto mode : {MatchMode::Standard, MatchMode::Quick, MatchMode::Endless}) {
        TimedSession s(policy, mode, 13, 0);
        std::int64_t now = 0;
        const unsigned rounds = s.match().target() ? s.match().target() : 160;
        for (unsigned round = 1; round <= rounds; ++round) {
            check(s.apply(choose, s.revision(), now), "choose");
            now += 650;
            s.poll(now);
            check(s.apply(withdraw, s.revision(), now), "withdraw");
            check(s.displayedScore().playerOne == round - 1, "old score until reveal");
            now += 650;
            s.poll(now);
            check(s.displayedScore().playerOne == round, "point displayed once");
            now += 1650;
            s.poll(now);
            now += 450;
            s.poll(now);
        }
        if (mode == MatchMode::Endless) {
            check(s.apply(choose, s.revision(), now), "unfinished round");
            check(!s.apply({Action::Finish}, s.revision(), now), "must pause before finishing");
            check(s.apply({Action::Pause}, s.revision(), now), "pause endless");
            check(s.apply({Action::Finish}, s.revision(), now), "finish endless");
        }
        check(!s.paused() && s.stage() == Stage::Complete && s.canReset(), "terminal");
        s.poll(now + 100000);
        check(s.displayedRounds() == rounds && s.displayedScore().playerOne == rounds, "final totals");
        check(!s.apply(choose, s.revision(), now + 100000), "no post-match commands");
    }
}
void test_shared_cylinder() {
    bool bothVictims[2]{};
    for (unsigned seed = 0; seed < 64; ++seed) {
        TimedSession s(MatchMode::Roulette, seed, 0, true);
        TimedSession::Millis now = 0;
        auto advance = [&]() { now += s.remaining(now); s.poll(now); };
        auto play = [&](Player seat, TimedCommand command) {
            return s.applyOnline(seat, command, s.revision(), now);
        };
        auto round = [&](Gesture first, Gesture second) {
            check(play(Player::One, {Action::Select,{first,first}}), "shared first pair");
            check(play(Player::Two, {Action::Select,{second,second}}), "shared second pair");
            advance();
            check(play(Player::One, withdraw) && play(Player::Two, withdraw), "shared withdrawals");
            advance();
            check(s.stage() == Stage::Resolved, "shared result");
            advance();
        };
        for (int draw = 0; draw < 3; ++draw) {
            round(Gesture::Paper,Gesture::Paper);
            check(s.stage() == Stage::Transition,"shared draw skips shot");
            advance();
        }
        for (unsigned left = 5; left > 0; --left) {
            check(s.remainingChambers(Player::One) == left &&
                  s.remainingChambers(Player::Two) == left, "one shared counter");
            const int loser = left % 2;
            round(loser ? Gesture::Paper : Gesture::Rock,loser ? Gesture::Rock : Gesture::Paper);
            check(s.stage() == Stage::Aim && s.shooter() == loser,"mediator targets loser");
            check(!play(static_cast<Player>(loser), {Action::Redirect}), "no shared redirect");
            advance();
            if (s.stage() == Stage::Impact) {
                check(s.victim() == loser && !s.mediatorHit(), "shared live hits loser");
                bothVictims[loser] = true;
                advance();
                break;
            }
            check(s.stage() == Stage::Blank && s.victim() == -1, "shared blank survives");
            advance();
            advance();
        }
        check(s.stage() == Stage::Complete,"shared live cannot be skipped");
    }
    check(bothVictims[0] && bothVictims[1],"both seats at risk");
}

void test_online() {
    constexpr auto One = Player::One;
    constexpr auto Two = Player::Two;
    const TimedCommand redirect{Action::Redirect};
    for (auto loser : {One, Two}) {
        bool split = false;
        bool forfeitsPrize = false;
        for (unsigned seed = 0; seed < 32 && (!split || !forfeitsPrize); ++seed) {
            TimedSession s(MatchMode::Roulette, seed, 0);
            TimedSession::Millis now = 0;
            auto advance = [&]() { now += s.remaining(now); s.poll(now); };
            auto send = [&](Player player, TimedCommand command) {
                return s.applyOnline(player, command, s.revision(), now);
            };
            auto other = loser == One ? Two : One;
            check(send(loser, {Action::Select,{Gesture::Rock,Gesture::Rock}}),"online first seat can commit");
            std::array<HandPair, 2> shown{};
            check(s.stage() == Stage::Selecting && !s.match().tryGetRevealedPairs(shown),"online pair private");
            check(!send(loser, choose),"online cannot overwrite locked pair");
            check(send(other, {Action::Draft,{Gesture::Paper,Gesture::Paper},Hand::Right}),"online private draft");
            advance();
            check(s.stage() == Stage::Revealing && s.match().tryGetRevealedPairs(shown) &&
                  shown[static_cast<unsigned>(other)].right == Gesture::Paper,"online timeout preserves chosen side");
            advance();
            check(send(loser,withdraw),"online first seat withdraws");
            check(s.stage() == Stage::Withdrawing && s.match().history().empty(),"online withdrawal private");
            check(send(other,withdraw) && s.stage()==Stage::FinalReveal,"online both committed");
            advance();
            advance();
            check(s.stage()==Stage::Aim && s.shooter()==static_cast<int>(loser),"online correct player turn");
            check(!send(other,redirect),"online redirect reserved for the active seat");
            check(send(loser,redirect),"online redirect");
            advance();
            if (s.stage() == Stage::Impact) {
                check(s.mediatorHit() && s.victim() == -1, "online live redirect splits prize");
                split = true;
            } else {
                check(s.stage()==Stage::Retaliate,"online blank redirect triggers retaliation");
                advance();
                check(!s.mediatorHit() && s.victim()==static_cast<int>(loser),"online retaliation awards other seat");
                forfeitsPrize = true;
            }
            advance();
            check(s.stage()==Stage::Complete,"online redirect completes match");
        }
        check(split && forfeitsPrize,"online redirect outcomes both covered");
    }
}
} // namespace

int main() {
    test_boundaries();
    test_stalls_and_pause();
    test_finish();
    test_draws();
    test_uneven_cylinders();
    test_roulette();
    test_redirect();
    test_online();
    test_shared_cylinder();
    std::cout << "Passed " << checks << " timed session checks.\n";
}
