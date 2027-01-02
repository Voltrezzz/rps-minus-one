#include "single_player.hpp"

#include <cstdlib>
#include <iostream>

using namespace minusone;

namespace {
int checks = 0;

void check(bool condition, const char* label) {
    if (!condition) {
        std::cerr << "FAIL: " << label << '\n';
        std::exit(1);
    }
    ++checks;
}

void play(Match& game, Gesture first, Gesture second) {
    std::array<HandPair, 2> view{};
    check(game.submitPair(Player::One, {first, first}), "first pair");
    check(!game.tryGetRevealedPairs(view), "partial pair must stay private");
    check(game.submitPair(Player::Two, {second, second}), "second pair");
    check(game.tryGetRevealedPairs(view), "both pairs revealed");
    check(game.withdraw(Player::One, Hand::Left), "first withdrawal");
    check(game.phase() == Phase::Withdrawing, "no early result");
    check(game.withdraw(Player::Two, Hand::Right), "second withdrawal");
}

void checkRound(HandPair a, HandPair b, Hand removeA, Hand removeB,
                Player firstSelection, Player firstWithdrawal) {
    // Rows and columns are Rock, Paper, Scissors. This reference does not
    // call remainingGesture() or determineOutcome() from the implementation.
    constexpr Outcome table[3][3] = {
        {Outcome::Draw, Outcome::PlayerTwoWin, Outcome::PlayerOneWin},
        {Outcome::PlayerOneWin, Outcome::Draw, Outcome::PlayerTwoWin},
        {Outcome::PlayerTwoWin, Outcome::PlayerOneWin, Outcome::Draw}
    };
    const auto keptA = removeA == Hand::Left ? a.right : a.left;
    const auto keptB = removeB == Hand::Left ? b.right : b.left;
    const auto expected = table[static_cast<unsigned>(keptA)][static_cast<unsigned>(keptB)];

    Match game;
    std::array<HandPair, 2> view{};
    const bool aStarts = firstSelection == Player::One;
    check(game.submitPair(firstSelection, aStarts ? a : b), "first selection accepted");
    check(!game.tryGetRevealedPairs(view), "partial selection hidden");
    check(game.submitPair(aStarts ? Player::Two : Player::One, aStarts ? b : a),
          "second selection accepted");
    check(game.tryGetRevealedPairs(view) &&
          view[0].left == a.left && view[0].right == a.right &&
          view[1].left == b.left && view[1].right == b.right, "pairs in player order");

    const bool aFirst = firstWithdrawal == Player::One;
    check(game.withdraw(firstWithdrawal, aFirst ? removeA : removeB), "first withdrawal accepted");
    check(game.roundsPlayed() == 0 && game.history().empty() &&
          game.score().playerOne == 0 && game.score().playerTwo == 0, "no partial result");
    check(game.withdraw(aFirst ? Player::Two : Player::One, aFirst ? removeB : removeA),
          "second withdrawal accepted");
    check(game.phase() == Phase::RoundResolved && game.roundsPlayed() == 1 &&
          game.history().size() == 1, "one resolution");
    const auto& result = game.history().back();
    check(result.withdrawn[0] == removeA && result.withdrawn[1] == removeB, "withdrawal order");
    check(result.remaining[0] == keptA && result.remaining[1] == keptB, "surviving gestures");
    check(result.outcome == expected, "outcome matches independent reference");
    check(game.score().playerOne == (expected == Outcome::PlayerOneWin) &&
          game.score().playerTwo == (expected == Outcome::PlayerTwoWin), "correct score");
}

void checkCombinations() {
    unsigned combinations = 0;
    std::array<HandPair, 9> pairs{};
    unsigned count = 0;
    for (auto left : {Gesture::Rock, Gesture::Paper, Gesture::Scissors}) {
        for (auto right : {Gesture::Rock, Gesture::Paper, Gesture::Scissors}) {
            pairs[count++] = {left, right};
        }
    }
    for (auto a : pairs) {
        for (auto b : pairs) {
            for (auto removeA : {Hand::Left, Hand::Right}) {
                for (auto removeB : {Hand::Left, Hand::Right}) {
                    checkRound(a, b, removeA, removeB, Player::One, Player::One);
                    checkRound(a, b, removeA, removeB, Player::One, Player::Two);
                    checkRound(a, b, removeA, removeB, Player::Two, Player::One);
                    checkRound(a, b, removeA, removeB, Player::Two, Player::Two);
                    ++combinations;
                }
            }
        }
    }
    check(combinations == 324, "all ordered pairs and withdrawals");
}

void checkModes() {
    RandomOpponent policy(42);
    for (auto mode : {MatchMode::Standard, MatchMode::Quick, MatchMode::Endless}) {
        SinglePlayer player(policy, mode);
        check(player.match().mode() == mode, "controller forwards requested mode");
    }
    for (auto mode : {MatchMode::Standard, MatchMode::Quick}) {
        const unsigned goal = mode == MatchMode::Standard ? 5 : 3;
        for (auto winner : {Player::One, Player::Two}) {
            Match game(mode);
            check(game.target() == goal, "finite mode target");
            for (unsigned i = 1; i <= goal; ++i) {
                play(game, Gesture::Paper, Gesture::Paper);
                check(game.nextRound(), "draw cannot end the match");
                play(game, winner == Player::One ? Gesture::Rock : Gesture::Scissors,
                           winner == Player::One ? Gesture::Scissors : Gesture::Rock);
                check(game.roundsPlayed() == 2 * i, "draw and win counted");
                check(game.nextRound() == (i < goal), "only advance before target");
            }
            check(game.phase() == Phase::MatchComplete, "finite match complete");
            check(game.score().playerOne == (winner == Player::One ? goal : 0) &&
                  game.score().playerTwo == (winner == Player::Two ? goal : 0), "target reached");
        }
    }

    Match endless(MatchMode::Endless);
    check(endless.target() == 0, "no score target in endless");
    std::size_t capacityAtLimit = 0;
    constexpr unsigned rounds = 12000;
    constexpr Gesture opponent[] = {Gesture::Scissors, Gesture::Paper, Gesture::Rock};
    for (unsigned i = 0; i < rounds; ++i) {
        play(endless, Gesture::Rock, opponent[i % 3]);
        if (i + 1 == Match::endlessHistoryLimit) capacityAtLimit = endless.history().capacity();
        check(endless.nextRound(), "endless never terminates by score");
    }
    const auto& recent = endless.history();
    check(endless.roundsPlayed() == rounds && endless.score().playerOne == rounds / 3 &&
          endless.score().playerTwo == rounds / 3, "eviction preserves totals and draws");
    check(recent.size() == Match::endlessHistoryLimit &&
          recent.capacity() == capacityAtLimit, "bounded endless memory");
    for (std::size_t i = 0; i < recent.size(); ++i) {
        const auto round = rounds - recent.size() + i + 1;
        check(recent[i].scoreAfter.playerOne == (round + 2) / 3 &&
              recent[i].scoreAfter.playerTwo == (round + 1) / 3, "recent history chronological");
    }
}
}

int main() {
    checkCombinations();
    checkModes();
    Match game;
    check(game.mode() == MatchMode::Standard && game.target() == 5, "default is first to five");
    std::array<HandPair, 2> view{};
    check(game.phase() == Phase::Selecting, "initial phase");
    check(!game.withdraw(Player::One, Hand::Left), "reject early withdrawal");
    check(!game.nextRound(), "reject premature round change");
    check(!game.tryGetRevealedPairs(view), "nothing revealed initially");

    play(game, Gesture::Rock, Gesture::Rock);
    check(game.history().size() == 1, "draw recorded");
    check(game.history().back().outcome == Outcome::Draw, "draw outcome");
    check(game.score().playerOne == 0 && game.score().playerTwo == 0, "draw changes no score");
    check(game.nextRound(), "draw allows next round");

    check(game.submitPair(Player::Two, {Gesture::Scissors, Gesture::Paper}), "second player may act first");
    check(!game.submitPair(Player::Two, {Gesture::Rock, Gesture::Rock}), "reject replacement pair");
    check(!game.tryGetRevealedPairs(view), "first player pair still unknown");
    check(game.submitPair(Player::One, {Gesture::Scissors, Gesture::Rock}), "both committed");
    const bool revealed = game.tryGetRevealedPairs(view);
    check(revealed && view[1].right == Gesture::Paper, "correct public pair");
    check(game.withdraw(Player::Two, Hand::Right), "second player may withdraw first");
    check(!game.withdraw(Player::Two, Hand::Left), "reject replacement withdrawal");
    check(game.history().size() == 1, "no history update before both withdrawals");
    check(game.withdraw(Player::One, Hand::Left), "resolve other withdrawal");
    check(game.score().playerOne == 1 && game.score().playerTwo == 0, "correct winner gets point");
    check(game.history().back().remaining[0] == Gesture::Rock, "remaining left/right correct");
    check(game.nextRound(), "advance after resolution");

    play(game, Gesture::Rock, Gesture::Paper);
    check(game.score().playerOne == 1 && game.score().playerTwo == 1, "opponent gains point, streak not reset");
    check(game.nextRound(), "next round available");

    for (unsigned win = 2; win <= Match::winningScore; ++win) {
        play(game, Gesture::Paper, Gesture::Rock);
        check(game.score().playerOne == win, "score increases");
        if (win < Match::winningScore) {
            check(game.nextRound(), "match continues before five");
        }
    }
    check(game.phase() == Phase::MatchComplete, "first to five ends match");
    check(!game.nextRound(), "completed match cannot restart in same object");
    check(!game.submitPair(Player::One, {Gesture::Rock, Gesture::Paper}), "no post-match submissions");

    Match timed;
    std::mt19937 generator(42);
    check(timed.handleTimeout(Player::One, generator), "selection timeout auto-submits");
    check(!timed.handleTimeout(Player::One, generator), "timeout cannot override committed action");
    check(timed.handleTimeout(Player::Two, generator), "second timeout reveals");
    check(timed.phase() == Phase::Withdrawing, "selection phase ends");
    check(timed.handleTimeout(Player::Two, generator), "withdrawal timeout");
    check(timed.handleTimeout(Player::One, generator), "other withdrawal timeout");
    check(timed.phase() == Phase::RoundResolved, "fallback resolves round");
    check(timed.history().size() == 1, "fallback round recorded");
    check(!timed.handleTimeout(Player::One, generator), "no timeout after resolution");

    std::cout << "Passed " << checks << " match-state checks.\n";
}

