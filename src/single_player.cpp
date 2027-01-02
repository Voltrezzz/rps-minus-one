#include "single_player.hpp"

namespace minusone {

SinglePlayer::SinglePlayer(OpponentPolicy& opponent, MatchMode mode)
    : opponent_(opponent), match_(mode) {
    commitOpponentPair();
}

void SinglePlayer::commitOpponentPair() {
    match_.submitPair(Player::Two, opponent_.selectPair(match_.history()));
}

void SinglePlayer::commitOpponentWithdrawal() {
    std::array<HandPair, 2> pairs{};
    if (match_.tryGetRevealedPairs(pairs)) {
        const auto choice = opponent_.selectWithdrawal(
            pairs[1], pairs[0], match_.history()
        );
        match_.withdraw(Player::Two, choice);
    }
}

bool SinglePlayer::selectHumanPair(HandPair pair) {
    if (!match_.submitPair(Player::One, pair)) {
        return false;
    }
    // Opponent commits its withdrawal before the human can withdraw.
    commitOpponentWithdrawal();
    return true;
}

bool SinglePlayer::withdrawHuman(Hand hand) {
    if (!match_.withdraw(Player::One, hand)) return false;
    opponent_.observe(match_.history().back(), autoPair_, false);
    return true;
}

bool SinglePlayer::handleHumanTimeout(std::mt19937& fallbackGenerator, const Gesture* left,
                                       const Gesture* right) {
    if (match_.phase() == Phase::Selecting && (left || right)) {
        std::uniform_int_distribution<int> pick(0, 2);
        HandPair pair{left ? *left : static_cast<Gesture>(pick(fallbackGenerator)),
                      right ? *right : static_cast<Gesture>(pick(fallbackGenerator))};
        autoPair_ = !(left && right);
        return selectHumanPair(pair);
    }
    const auto before = match_.phase();
    if (!match_.handleTimeout(Player::One, fallbackGenerator)) {
        return false;
    }
    if (before == Phase::Selecting) {
        autoPair_ = true;
        commitOpponentWithdrawal();
    } else {
        opponent_.observe(match_.history().back(), autoPair_, true);
    }
    return true;
}

bool SinglePlayer::nextRound() {
    if (!match_.nextRound()) {
        return false;
    }
    autoPair_ = false;
    commitOpponentPair();
    return true;
}

} // namespace minusone
