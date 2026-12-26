#include "single_player.hpp"

#include <iostream>
#include <memory>
#include <sstream>
#include <stdexcept>
#include <string>

using namespace minusone;

namespace {

const char* gestureName(Gesture value) {
    switch (value) {
        case Gesture::Rock: return "rock";
        case Gesture::Paper: return "paper";
        case Gesture::Scissors: return "scissors";
    }
    return "invalid";
}

const char* handName(Hand value) {
    return value == Hand::Left ? "left" : "right";
}

const char* phaseName(Phase value) {
    switch (value) {
        case Phase::Selecting: return "selecting";
        case Phase::Withdrawing: return "withdrawing";
        case Phase::RoundResolved: return "resolved";
        case Phase::MatchComplete: return "complete";
    }
    return "invalid";
}

const char* outcomeName(Outcome value) {
    switch (value) {
        case Outcome::PlayerOneWin: return "win";
        case Outcome::PlayerTwoWin: return "loss";
        case Outcome::Draw: return "draw";
    }
    return "invalid";
}

bool parseGesture(const std::string& text, Gesture& result) {
    if (text == "rock") result = Gesture::Rock;
    else if (text == "paper") result = Gesture::Paper;
    else if (text == "scissors") result = Gesture::Scissors;
    else return false;
    return true;
}

void printPair(HandPair pair) {
    std::cout << "[\"" << gestureName(pair.left) << "\",\""
              << gestureName(pair.right) << "\"]";
}

class Bridge {
public:
    bool start(const std::string& value) {
        try {
            if (value.empty() || value.find_first_not_of("0123456789") != std::string::npos) {
                return false;
            }
            const auto seed = std::stoull(value);
            if (seed > std::mt19937::max()) return false;
            // The session holds a reference to the opponent; destroy it first.
            reset();
            opponent_ = std::make_unique<RandomOpponent>(
                static_cast<std::mt19937::result_type>(seed)
            );
            fallback_.seed(static_cast<std::mt19937::result_type>(seed) ^ 0x9e3779b9U);
            session_ = std::make_unique<SinglePlayer>(*opponent_);
            return true;
        } catch (const std::exception&) {
            return false;
        }
    }

    void reset() {
        session_.reset();
        opponent_.reset();
    }

    const char* execute(const std::vector<std::string>& args) {
        if (args.empty()) return "invalid_command";
        const auto& command = args[0];
        if (command == "state" && args.size() == 1) return nullptr;
        if (command == "reset" && args.size() == 1) {
            reset();
            return nullptr;
        }
        if (command == "start" && args.size() == 2) {
            return start(args[1]) ? nullptr : "invalid_seed";
        }
        if (!session_) return "not_started";

        bool accepted = false;
        if (command == "select" && args.size() == 3) {
            HandPair pair{};
            if (!parseGesture(args[1], pair.left) || !parseGesture(args[2], pair.right)) {
                return "invalid_gesture";
            }
            accepted = session_->selectHumanPair(pair);
        } else if (command == "withdraw" && args.size() == 2) {
            if (args[1] != "left" && args[1] != "right") return "invalid_hand";
            accepted = session_->withdrawHuman(args[1] == "left" ? Hand::Left : Hand::Right);
        } else if (command == "timeout" && args.size() == 1) {
            accepted = session_->handleHumanTimeout(fallback_);
        } else if (command == "next" && args.size() == 1) {
            accepted = session_->nextRound();
        } else {
            return "invalid_command";
        }

        return accepted ? nullptr : "invalid_action";
    }

    void writeState() const {
        if (!session_) {
            std::cout << "null";
            return;
        }
        const auto& match = session_->match();
        const auto phase = match.phase();
        const auto score = match.score();
        const auto played = match.history().size();
        const bool resolved = phase == Phase::RoundResolved || phase == Phase::MatchComplete;

        std::cout << "{\"phase\":\"" << phaseName(phase) << "\",\"round\":"
                  << (resolved ? played : played + 1)
                  << ",\"score\":{\"you\":" << score.playerOne
                  << ",\"opponent\":" << score.playerTwo << "}"
                  << ",\"roundsPlayed\":" << played
                  << ",\"draws\":" << played - score.playerOne - score.playerTwo
                  << ",\"pairs\":";

        std::array<HandPair, 2> pairs{};
        if (!match.tryGetRevealedPairs(pairs)) {
            std::cout << "null";
        } else {
            std::cout << "[";
            printPair(pairs[0]);
            std::cout << ",";
            printPair(pairs[1]);
            std::cout << "]";
        }

        std::cout << ",\"result\":";
        if (!resolved) {
            std::cout << "null";
        } else {
            const auto& record = match.history().back();
            std::cout << "{\"outcome\":\"" << outcomeName(record.outcome)
                      << "\",\"withdrawn\":[\"" << handName(record.withdrawn[0])
                      << "\",\"" << handName(record.withdrawn[1])
                      << "\"],\"remaining\":[\"" << gestureName(record.remaining[0])
                      << "\",\"" << gestureName(record.remaining[1]) << "\"]}";
        }
        std::cout << "}";
    }

private:
    std::unique_ptr<RandomOpponent> opponent_;
    std::unique_ptr<SinglePlayer> session_;
    std::mt19937 fallback_{};
};

} // namespace

int main() {
    Bridge bridge;
    std::string line;
    while (std::getline(std::cin, line)) {
        std::istringstream parser(line);
        std::vector<std::string> args;
        std::string token;
        while (parser >> token) args.push_back(token);
        const char* error = bridge.execute(args);
        std::cout << "{\"ok\":" << (error ? "false" : "true");
        if (error) std::cout << ",\"error\":\"" << error << "\"";
        std::cout << ",\"state\":";
        bridge.writeState();
        std::cout << "}" << std::endl;
    }
}
