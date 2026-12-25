#include "single_player.hpp"

namespace minusone {

SinglePlayer::SinglePlayer(OpponentPolicy& opponent)
    : opponent_(opponent) {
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
    return match_.withdraw(Player::One, hand);
}

bool SinglePlayer::handleHumanTimeout(std::mt19937& fallbackGenerator) {
    const auto before = match_.phase();
    if (!match_.handleTimeout(Player::One, fallbackGenerator)) {
        return false;
    }
    if (before == Phase::Selecting) {
        commitOpponentWithdrawal();
    }
    return true;
}

bool SinglePlayer::nextRound() {
    if (!match_.nextRound()) {
        return false;
    }
    commitOpponentPair();
    return true;
}

} // namespace minusone
