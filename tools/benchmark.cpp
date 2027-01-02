// Paired seeds. Train on a separate stream, then start a fresh policy and
// score only held-out rounds, updating after each revealed result.
#include "adaptive.hpp"
#include "single_player.hpp"

#include <iostream>
#include <stdexcept>

using namespace minusone;

namespace {
const char* labels[] = {"uniform","repeat","cycle","side","conditional","switch"};
const char* levels[] = {"Easy","Medium","Hard","Expert"};

struct Script {
    int kind;
    std::mt19937 rng;
    unsigned turn = 0;
    int first;

    Script(int k, unsigned seed) : kind(k), rng(seed), first(seed % 100 % 3) {}

    HandPair pair(const Match& match) {
        int i = std::uniform_int_distribution<int>(0, 8)(rng);
        switch (kind) {
            case 1: return pairAt(4 * first);
            case 2: return pairAt(4 * ((first + turn) % 3));
            case 3: return pairAt(i / 3 * 3 + (i / 3 + 1) % 3);
            case 4:
                if (!match.history().empty()) {
                    const auto& last = match.history().back();
                    const int next = (static_cast<int>(last.pairs[1].left) + 1) % 3;
                    return pairAt(3 * next + (next + 1) % 3);
                }
                break;
            case 5: return pairAt(4 * ((first + (turn >= 48)) % 3));
        }
        return pairAt(i);
    }

    Hand side(const Match& match) {
        ++turn;
        if (kind == 3) return Hand::Right;
        if (kind == 4 && !match.history().empty())
            return match.history().back().outcome == Outcome::PlayerOneWin ? Hand::Left : Hand::Right;
        return std::uniform_int_distribution<int>(0, 1)(rng) ? Hand::Right : Hand::Left;
    }
};

void play(SinglePlayer& game, Script& player) {
    if (!game.selectHumanPair(player.pair(game.match())) ||
        !game.withdrawHuman(player.side(game.match()))) throw std::logic_error("invalid round");
}

Behavior block(int k, unsigned seed, unsigned policySeed, Difficulty level, const Behavior& prior,
               Statistics& stats) {
    AdaptiveOpponent ai(level, policySeed, prior);
    SinglePlayer game(ai, MatchMode::Endless);
    Script script(k, seed);
    for (unsigned i = 0; i < 96; ++i) {
        if (i && !game.nextRound()) throw std::logic_error("unexpected end");
        play(game, script);
    }
    stats = ai.session();
    return ai.memory();
}
} // namespace

int main() {
    std::cout << "player,difficulty,profile,seed,rounds,ai_wins,draws,losses,pair_hits,pair_trials,"
                 "side_hits,side_trials,matches,match_wins\n";
    for (int k = 0; k < 6; ++k) {
        for (unsigned seed = 1; seed <= 16; ++seed) {
            Statistics stats;
            // One shared training transcript per script and seed. Independent
            // phase/randomness, same fixed habit for the repeat player.
            Behavior training = block(k, seed, seed+6000, Difficulty::Easy, {}, stats);
            for (int l = 0; l < 4; ++l) {
                const auto difficulty = static_cast<Difficulty>(l);
                for (int warm : {0, 1}) {
                    const Behavior prior = warm ? training : Behavior{};
                    block(k, seed+2000, seed+4000, difficulty, prior, stats);
                    unsigned won = 0;
                    for (int trial = 0; trial < 8; ++trial) {
                        AdaptiveOpponent ai(difficulty, seed*100+trial+8000, prior);
                        SinglePlayer game(ai);
                        Script player(k, seed+trial*100+12000);
                        do {
                            play(game, player);
                        } while (game.nextRound());
                        won += game.match().score().playerTwo == 5;
                    }
                    std::cout << labels[k] << ',' << levels[l] << ',' << (warm ? "warm" : "cold")
                        << ',' << seed << ',' << stats.rounds << ',' << stats.aiWins << ',' << stats.draws
                        << ',' << stats.rounds - stats.aiWins - stats.draws << ',' << stats.pairHits
                        << ',' << stats.pairTrials << ',' << stats.sideHits << ',' << stats.sideTrials
                        << ",8," << won << '\n';
                }
            }
        }
    }
}
