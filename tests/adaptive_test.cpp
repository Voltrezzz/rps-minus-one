#include "adaptive.hpp"
#include "single_player.hpp"

#include <cmath>
#include <cstdlib>
#include <iostream>

using namespace minusone;
namespace {
unsigned checks = 0;
void check(bool pass, const char* reason) {
    ++checks;
    if (!pass) {
        std::cerr << reason << '\n';
        std::exit(1);
    }
}

void checkPayoffs() {
    for (int own = 0; own < 9; ++own) {
        for (int human = 0; human < 9; ++human) {
            const auto matrix = payoff(pairAt(own), pairAt(human));
            const double p = matrix.minimaxLeft();
            check(p >= 0 && p <= 1, "valid minimax strategy");
            for (int i = 0; i <= 100; ++i)
                check(matrix.floor(p) + 1e-12 >= matrix.floor(i/100.0), "lower bound optimal");
            for (int row : {0,1}) for (int col : {0,1}) {
                const int a = row ? own % 3 : own / 3;
                const int b = col ? human % 3 : human / 3;
                const int expected = a == b ? 0 : (a == (b + 1)%3 ? 1 : -1);
                check(matrix.expected(row,col) == expected, "withdrawal order");
            }
        }
    }
}

Behavior simulate(Difficulty level, int rounds, bool cyclic) {
    AdaptiveOpponent ai(level, 472);
    SinglePlayer game(ai, MatchMode::Endless);
    for (int i = 0; i < rounds; ++i) {
        if (i) check(game.nextRound(), "endless progression");
        const auto pair = pairAt(cyclic ? (i%3)*4 : 8);
        check(game.selectHumanPair(pair), "manual pair");
        check(ai.session().rounds == static_cast<Count>(i), "learning waits for both decisions");
        check(game.withdrawHuman(Hand::Right), "manual withdrawal");
        check(!game.withdrawHuman(Hand::Right), "reject duplicate");
        check(ai.session().rounds == static_cast<Count>(i+1), "observe once");
    }
    return ai.memory();
}

void checkStrategies() {
    for (auto level : {Difficulty::Easy, Difficulty::Medium, Difficulty::Hard, Difficulty::Expert}) {
        const auto run = simulate(level, 96, true);
        check(serialize(run) == serialize(simulate(level,96,true)), "deterministic model");
        check(run.totals.pairTrials == (level == Difficulty::Easy ? 0 : 96), "coverage");
        if (level == Difficulty::Hard || level == Difficulty::Expert)
            check(run.totals.pairHits > 80 && run.totals.sideHits > 90, "learn cyclic sequence");
        if (level != Difficulty::Easy)
            check(simulate(level,96,false).totals.aiWins > 75, "counter repeated scissors");
        // Same prior and AI seed. Change one private human action per comparison.
        for (int seed = 0; seed < 16; ++seed) {
            AdaptiveOpponent a(level,seed,run), b(level,seed,run), c(level,seed,run);
            SinglePlayer x(a), y(b), z(c);
            x.selectHumanPair(pairAt(1));
            y.selectHumanPair(pairAt(7));
            z.selectHumanPair(pairAt(1));
            x.withdrawHuman(Hand::Left);
            y.withdrawHuman(Hand::Left);
            z.withdrawHuman(Hand::Right);
            const auto& row = x.match().history().front();
            check(pairIndex(row.pairs[1]) == pairIndex(y.match().history().front().pairs[1]), "hidden pair isolation");
            check(row.withdrawn[1] == z.match().history().front().withdrawn[1], "hidden side isolation");
        }
    }
    RandomOpponent baseline(321);
    AdaptiveOpponent easy(Difficulty::Easy,321,simulate(Difficulty::Hard,10,true));
    for (int i = 0; i < 500; ++i) {
        check(pairIndex(easy.selectPair({})) == pairIndex(baseline.selectPair({})), "Easy uniform pair");
        check(easy.selectWithdrawal({}, {}, {}) == baseline.selectWithdrawal({}, {}, {}), "Easy uniform side");
    }
}

void checkAutomaticChoices() {
    AdaptiveOpponent ai(Difficulty::Expert, 57);
    SinglePlayer game(ai, MatchMode::Endless);
    std::mt19937 rng(884);
    check(game.handleHumanTimeout(rng) && game.handleHumanTimeout(rng), "both expired");
    check(ai.session().pairTrials == 0 && ai.session().sideTrials == 0, "no synthetic predictions");
    check(ai.memory().recent.back().pair == -1 && ai.memory().recent.back().side == -1, "masked");
    game.nextRound();
    game.selectHumanPair(pairAt(3));
    game.handleHumanTimeout(rng);
    game.nextRound();
    game.handleHumanTimeout(rng);
    game.withdrawHuman(Hand::Right);
    const auto& stats = ai.session();
    check(stats.pairTrials == 1 && stats.pairs[3] == 1, "manual pair only");
    check(stats.sideTrials == 1 && stats.withdrawals[1] == 1, "manual side only");
    check(stats.rounds == 3, "timeouts still count in record");
}

void checkSave() {
    const auto state = simulate(Difficulty::Medium, 300, true);
    check(state.recent.size() == Behavior::window, "bounded window");
    Behavior restored;
    const auto data = serialize(state);
    check(deserialize(data,restored) == Decode::Ok && serialize(restored) == data, "round trip");
    AdaptiveOpponent loaded(Difficulty::Hard,123,restored);
    check(loaded.session().rounds == 0 && loaded.memory().totals.rounds == 300, "session separation");
    SinglePlayer game(loaded);
    game.selectHumanPair(pairAt(2));
    game.withdrawHuman(Hand::Left);
    check(loaded.memory().sessions == 2 && loaded.session().rounds == 1, "session boundary");
    check(serialize(restored) == data, "baseline is private");
    for (auto bad : {std::string{}, data.substr(0,40), data+"0", std::string(16385,'a'), data.substr(1)}) {
        check(deserialize(bad,restored) == Decode::Invalid, "malformed rejected");
        check(serialize(restored) == data, "atomic failure");
    }
    check(deserialize("MINUSONE 2 1 0",restored) == Decode::Unsupported, "future format");
    check(deserialize("MINUSONE 1 2 0",restored) == Decode::Unsupported, "future model");
    Behavior broken = state;
    broken.totals.draws = 999;
    check(deserialize(serialize(broken),restored) == Decode::Invalid, "invalid totals");
    broken = state;
    broken.recent.front().pair = 91;
    check(deserialize(serialize(broken),restored) == Decode::Invalid, "invalid pair");
    broken = state;
    broken.totals.sideHits = 500;
    check(deserialize(serialize(broken),restored) == Decode::Invalid, "invalid predictions");
    check(deserialize(serialize({}),restored) == Decode::Ok && !restored.sessions, "fresh profile");
}
} // namespace

int main() {
    checkPayoffs();
    checkStrategies();
    checkAutomaticChoices();
    checkSave();
    std::cout << checks << " adaptive checks passed\n";
}
