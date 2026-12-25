#include "single_player.hpp"

#include <array>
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

// A test strategy records exactly what the controller supplies to it.
class ObservingPolicy final : public OpponentPolicy {
public:
    unsigned pairCalls = 0;
    unsigned withdrawalCalls = 0;
    std::size_t lastHistorySize = 0;
    HandPair seenOpponentPair{Gesture::Rock, Gesture::Rock};

    HandPair selectPair(const std::vector<RoundRecord>& history) override {
        ++pairCalls;
        lastHistorySize = history.size();
        return {Gesture::Scissors, Gesture::Paper};
    }

    Hand selectWithdrawal(
        HandPair,
        HandPair opponentPair,
        const std::vector<RoundRecord>& history
    ) override {
        ++withdrawalCalls;
        lastHistorySize = history.size();
        seenOpponentPair = opponentPair;
        return Hand::Right;
    }
};
}

int main() {
    ObservingPolicy policy;
    SinglePlayer session(policy);
    std::array<HandPair, 2> view{};
    check(policy.pairCalls == 1, "AI commits pair in advance");
    check(policy.lastHistorySize == 0, "no current round in history");
    check(!session.match().tryGetRevealedPairs(view), "AI pair hidden before human selection");
    check(!session.withdrawHuman(Hand::Left), "early human withdrawal rejected");
    check(policy.withdrawalCalls == 0, "no early AI withdrawal");
    check(session.selectHumanPair({Gesture::Rock, Gesture::Paper}), "human selection");
    check(policy.withdrawalCalls == 1, "AI withdrawal committed before human withdrawal");
    check(policy.seenOpponentPair.left == Gesture::Rock &&
          policy.seenOpponentPair.right == Gesture::Paper, "AI sees legitimately revealed pair");
    check(policy.lastHistorySize == 0, "AI sees no current withdrawal/result");
    check(session.match().history().empty(), "round unresolved");
    check(!session.match().awaitingAction(Player::Two), "AI already committed");
    check(!session.selectHumanPair({Gesture::Rock, Gesture::Rock}), "human may not replace selection");
    check(session.withdrawHuman(Hand::Right), "human commits withdrawal");
    check(session.match().score().playerOne == 1, "rock defeats remaining scissors");
    check(session.nextRound(), "next round setup");
    check(policy.pairCalls == 2 && policy.lastHistorySize == 1, "only completed round supplied");

    std::mt19937 fallback(5);
    check(session.handleHumanTimeout(fallback), "selection timeout");
    check(policy.withdrawalCalls == 2, "AI withdrawal after auto-selection");
    check(session.handleHumanTimeout(fallback), "withdrawal timeout");
    check(session.match().history().size() == 2, "timeout round recorded");
    check(!session.handleHumanTimeout(fallback), "no timeout after resolution");

    RandomOpponent first(64), second(64);
    const std::vector<RoundRecord> empty{};
    std::array<unsigned, 3> frequencies{};
    unsigned leftWithdrawals = 0;

    constexpr unsigned trials = 3000;
    for (unsigned i = 0; i < trials; ++i) {
        auto a = first.selectPair(empty);
        auto b = second.selectPair(empty);
        check(a.left == b.left && a.right == b.right, "seeded pair reproducibility");
        const auto left = static_cast<unsigned>(a.left);
        const auto right = static_cast<unsigned>(a.right);
        check(left < 3 && right < 3, "valid random gesture");
        ++frequencies[left];
        ++frequencies[right];

        auto x = first.selectWithdrawal(a, b, empty);
        auto y = second.selectWithdrawal(a, b, empty);
        check(x == y, "seeded withdrawal reproducibility");
        if (x == Hand::Left) {
            ++leftWithdrawals;
        }
    }

    // Broad sanity bounds, not proof of competitive balance.
    for (auto count : frequencies) {
        check(count > 1800 && count < 2200, "gesture frequency sanity check");
    }
    check(leftWithdrawals > 1250 && leftWithdrawals < 1750, "withdrawal frequency sanity check");

    std::cout << "Passed " << checks << " opponent/controller checks.\n";
    std::cout << "Seed 64, 6000 gestures: R=" << frequencies[0]
              << " P=" << frequencies[1] << " S=" << frequencies[2]
              << "; left withdrawals=" << leftWithdrawals << "/" << trials << "\n";
}
