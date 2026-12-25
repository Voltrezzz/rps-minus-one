#include "opponent.hpp"

namespace minusone {

RandomOpponent::RandomOpponent(std::mt19937::result_type seed)
    : generator_(seed) {}

HandPair RandomOpponent::selectPair(const std::vector<RoundRecord>&) {
    std::uniform_int_distribution<int> pick(0, 2);
    const auto left = static_cast<Gesture>(pick(generator_));
    const auto right = static_cast<Gesture>(pick(generator_));
    return {left, right};
}

Hand RandomOpponent::selectWithdrawal(
    HandPair,
    HandPair,
    const std::vector<RoundRecord>&
) {
    std::uniform_int_distribution<int> pick(0, 1);
    return pick(generator_) == 0 ? Hand::Left : Hand::Right;
}

} // namespace minusone
