#include "match.hpp"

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
}

int main() {
    Match game;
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

