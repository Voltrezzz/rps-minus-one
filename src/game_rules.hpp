#pragma once

#include <cstdint>

namespace minusone {

enum class Gesture : std::uint8_t { Rock, Paper, Scissors };
enum class Hand : std::uint8_t { Left, Right };
enum class Outcome : std::uint8_t { PlayerOneWin, PlayerTwoWin, Draw };

// Both hands are independent: duplicate gestures are permitted.
struct HandPair {
    Gesture left;
    Gesture right;
};

// The withdrawn hand is discarded; the other gesture survives.
constexpr Gesture remainingGesture(HandPair pair, Hand withdrawn) {
    return withdrawn == Hand::Left ? pair.right : pair.left;
}

// Resolve only the revealed surviving gestures, without changing scores.
constexpr Outcome determineOutcome(Gesture first, Gesture second) {
    if (first == second) {
        return Outcome::Draw;
    }

    const bool firstWins =
        (first == Gesture::Rock && second == Gesture::Scissors) ||
        (first == Gesture::Paper && second == Gesture::Rock) ||
        (first == Gesture::Scissors && second == Gesture::Paper);

    return firstWins ? Outcome::PlayerOneWin : Outcome::PlayerTwoWin;
}

} // namespace minusone
