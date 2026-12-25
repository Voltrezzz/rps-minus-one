#include "game_rules.hpp"

#include <array>
#include <iostream>

using namespace minusone;

int main() {
    constexpr std::array<Gesture, 3> gestures{
        Gesture::Rock, Gesture::Paper, Gesture::Scissors
    };

    // Independent explicit truth table; rows and columns follow gestures.
    constexpr Outcome expected[3][3] = {
        {Outcome::Draw, Outcome::PlayerTwoWin, Outcome::PlayerOneWin},
        {Outcome::PlayerOneWin, Outcome::Draw, Outcome::PlayerTwoWin},
        {Outcome::PlayerTwoWin, Outcome::PlayerOneWin, Outcome::Draw}
    };

    int passed = 0;
    for (std::size_t i = 0; i < gestures.size(); ++i) {
        for (std::size_t j = 0; j < gestures.size(); ++j) {
            if (determineOutcome(gestures[i], gestures[j]) != expected[i][j]) {
                std::cerr << "Outcome truth-table test failed: " << i << "," << j << '\n';
                return 1;
            }
            ++passed;

            const HandPair pair{gestures[i], gestures[j]};
            if (remainingGesture(pair, Hand::Left) != gestures[j] ||
                remainingGesture(pair, Hand::Right) != gestures[i]) {
                std::cerr << "Hand withdrawal test failed: " << i << "," << j << '\n';
                return 1;
            }
            passed += 2;
        }
    }

    std::cout << "Passed " << passed << " game-rule checks.\n";
}
