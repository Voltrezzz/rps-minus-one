#include "single_player.hpp"

#include <cctype>
#include <iostream>
#include <sstream>
#include <limits>
#include <stdexcept>
#include <string>

using namespace minusone;

namespace {

const char* name(Gesture gesture) {
    switch (gesture) {
        case Gesture::Rock: return "Rock";
        case Gesture::Paper: return "Paper";
        case Gesture::Scissors: return "Scissors";
    }
    return "?";
}

bool parseGesture(char input, Gesture& result) {
    switch (std::tolower(static_cast<unsigned char>(input))) {
        case 'r': result = Gesture::Rock; return true;
        case 'p': result = Gesture::Paper; return true;
        case 's': result = Gesture::Scissors; return true;
        default: return false;
    }
}

void showPair(const char* label, HandPair pair) {
    std::cout << label << " [L: " << name(pair.left) << " | R: "
              << name(pair.right) << "]\n";
}

bool readPair(HandPair& pair) {
    std::string line;
    while (true) {
        std::cout << "Choose left and right gestures (r/p/s, e.g. r p; q to quit): ";
        if (!std::getline(std::cin, line) || line == "q" || line == "Q") {
            return false;
        }
        std::istringstream stream(line);
        char left = '\0', right = '\0', extra = '\0';
        if ((stream >> left >> right) && !(stream >> extra) &&
            parseGesture(left, pair.left) && parseGesture(right, pair.right)) {
            return true;
        }
        std::cout << "Enter exactly two valid gestures. Duplicates are allowed.\n";
    }
}

bool readWithdrawal(Hand& withdrawn) {
    std::string line;
    while (true) {
        std::cout << "Withdraw one hand (l/r, q to quit): ";
        if (!std::getline(std::cin, line) || line == "q" || line == "Q") {
            return false;
        }
        if (line.size() == 1) {
            const auto input = std::tolower(static_cast<unsigned char>(line[0]));
            if (input == 'l' || input == 'r') {
                withdrawn = input == 'l' ? Hand::Left : Hand::Right;
                return true;
            }
        }
        std::cout << "Choose l or r.\n";
    }
}

void showResult(const RoundRecord& round) {
    std::cout << "Final gestures: You " << name(round.remaining[0])
              << " vs AI " << name(round.remaining[1]) << "\n";
    switch (round.outcome) {
        case Outcome::PlayerOneWin: std::cout << "You win the round!\n"; break;
        case Outcome::PlayerTwoWin: std::cout << "AI wins the round!\n"; break;
        case Outcome::Draw: std::cout << "Draw - no points awarded.\n"; break;
    }
    std::cout << "Score: You " << round.scoreAfter.playerOne
              << " | AI " << round.scoreAfter.playerTwo << "\n";
}

} // namespace

int main(int argc, char* argv[]) {
    std::mt19937::result_type seed = 0;
    if (argc == 1) {
        std::random_device seedSource;
        seed = seedSource();
    } else if (argc == 3 && std::string(argv[1]) == "--seed") {
        try {
            const std::string value(argv[2]);
            if (value.empty() || value.find_first_not_of("0123456789") != std::string::npos) {
                throw std::invalid_argument("seed");
            }
            const auto parsed = std::stoull(value);
            if (parsed > std::mt19937::max()) {
                throw std::out_of_range("seed");
            }
            seed = static_cast<std::mt19937::result_type>(parsed);
        } catch (const std::exception&) {
            std::cerr << "Seed must be an integer between 0 and 4294967295.\n";
            return 2;
        }
    } else {
        std::cerr << "Usage: minusone_cli [--seed unsigned-integer]\n";
        return 2;
    }

    RandomOpponent opponent(seed);
    SinglePlayer session(opponent);

    std::cout << "MINUSONE | SINGLE PLAYER PROTOTYPE\n"
              << "First to five. Draws award no points.\n"
              << "CLI prototype: real countdowns and player memory are not connected yet.\n";

    while (session.match().phase() != Phase::MatchComplete) {
        std::cout << "\nRound " << session.match().history().size() + 1 << "\n";
        HandPair human{};
        if (!readPair(human)) {
            std::cout << "Match ended.\n";
            return 0;
        }
        session.selectHumanPair(human);

        std::array<HandPair, 2> pairs{};
        if (!session.match().tryGetRevealedPairs(pairs)) {
            std::cerr << "Engine did not reveal a completed selection.\n";
            return 1;
        }
        showPair("You", pairs[0]);
        showPair("AI ", pairs[1]);

        Hand withdrawal = Hand::Left;
        if (!readWithdrawal(withdrawal)) {
            std::cout << "Match ended.\n";
            return 0;
        }
        session.withdrawHuman(withdrawal);
        showResult(session.match().history().back());
        if (session.match().phase() == Phase::RoundResolved) {
            session.nextRound();
        }
    }

    const auto finalScore = session.match().score();
    std::cout << "\n" << (finalScore.playerOne == Match::winningScore ? "MATCH WON" : "MATCH LOST")
              << " | rounds: " << session.match().history().size() << "\n";
    return 0;
}

