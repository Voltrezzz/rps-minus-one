// Independent, Godot-free transcript from the same C++14 library as the CLI.
// Output one line per step: command, then the expected public state as JSON.
#include "single_player.hpp"

#include <cstdlib>
#include <iomanip>
#include <iostream>

using namespace minusone;

namespace {
const char* gestures[] = {"rock", "paper", "scissors"};
const char* phases[] = {"selecting", "withdrawing", "resolved", "complete"};
const char* outcomes[] = {"win", "loss", "draw"};

const char* label(Gesture gesture) {
    return gestures[static_cast<unsigned>(gesture)];
}

void pair(const char* first, const char* second) {
    std::cout << '[' << std::quoted(first) << ',' << std::quoted(second) << ']';
}

void record(const Match& match, const std::string& command, bool accepted) {
    if (!accepted) {
        std::cerr << "Reference rejected " << command << '\n';
        std::exit(1);
    }
    const auto count = match.history().size();
    const auto score = match.score();
    const bool finished = match.phase() == Phase::RoundResolved || match.phase() == Phase::MatchComplete;
    std::cout << command << '\t'
              << R"({"phase":)" << std::quoted(phases[static_cast<unsigned>(match.phase())])
              << R"(,"round":)" << (finished ? count : count + 1)
              << R"(,"roundsPlayed":)" << count
              << R"(,"score":{"you":)" << score.playerOne
              << R"(,"opponent":)" << score.playerTwo << '}'
              << R"(,"draws":)" << count - score.playerOne - score.playerTwo
              << R"(,"pairs":)";
    std::array<HandPair, 2> revealed{};
    if (match.tryGetRevealedPairs(revealed)) {
        std::cout << '[';
        pair(label(revealed[0].left), label(revealed[0].right));
        std::cout << ',';
        pair(label(revealed[1].left), label(revealed[1].right));
        std::cout << ']';
    } else {
        std::cout << "null";
    }
    std::cout << R"(,"result":)";
    if (finished) {
        const auto& last = match.history().back();
        std::cout << R"({"outcome":)" << std::quoted(outcomes[static_cast<unsigned>(last.outcome)])
                  << R"(,"withdrawn":)";
        pair(last.withdrawn[0] == Hand::Left ? "left" : "right",
             last.withdrawn[1] == Hand::Left ? "left" : "right");
        std::cout << R"(,"remaining":)";
        pair(label(last.remaining[0]), label(last.remaining[1]));
        std::cout << '}';
    } else {
        std::cout << "null";
    }
    std::cout << "}\n";
}

void play(std::uint32_t seed, bool mixed) {
    RandomOpponent opponent(seed);
    std::mt19937 fallback(seed ^ 0x9e3779b9U);
    SinglePlayer game(opponent);
    const auto& match = game.match();
    record(match, "start " + std::to_string(seed), true);
    for (unsigned i = 0; i < 100; ++i) {
        if (mixed && i % 3 == 0) {
            record(match, "timeout", game.handleHumanTimeout(fallback));
        } else if (mixed) {
            record(match, "select scissors paper", game.selectHumanPair({Gesture::Scissors, Gesture::Paper}));
        } else {
            record(match, "select rock rock", game.selectHumanPair({Gesture::Rock, Gesture::Rock}));
        }
        if (mixed && i % 3 == 1) {
            record(match, "timeout", game.handleHumanTimeout(fallback));
        } else if (mixed) {
            record(match, "withdraw right", game.withdrawHuman(Hand::Right));
        } else {
            record(match, "withdraw left", game.withdrawHuman(Hand::Left));
        }
        if (match.phase() == Phase::MatchComplete) return;
        record(match, "next", game.nextRound());
    }
    std::cerr << "Reference match did not finish\n";
    std::exit(1);
}
} // namespace

int main() {
    play(42, false);
    play(0, true);
    play(UINT32_MAX, true);
}
