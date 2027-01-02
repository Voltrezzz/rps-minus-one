#include "session.hpp"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>

#include <chrono>

using namespace godot;
using namespace minusone;

namespace {
const char* name(Gesture gesture) {
    switch (gesture) {
        case Gesture::Rock: return "rock";
        case Gesture::Paper: return "paper";
        case Gesture::Scissors: return "scissors";
    }
    return "invalid";
}

const char* name(Phase phase) {
    switch (phase) {
        case Phase::Selecting: return "selecting";
        case Phase::Withdrawing: return "withdrawing";
        case Phase::RoundResolved: return "resolved";
        case Phase::MatchComplete: return "complete";
    }
    return "invalid";
}

const char* name(Outcome outcome) {
    switch (outcome) {
        case Outcome::PlayerOneWin: return "win";
        case Outcome::PlayerTwoWin: return "loss";
        case Outcome::Draw: return "draw";
    }
    return "invalid";
}

bool gesture_from(const Variant& value, Gesture& gesture) {
    if (value.get_type() != Variant::STRING) return false;
    const String text = value;
    if (text == "rock") gesture = Gesture::Rock;
    else if (text == "paper") gesture = Gesture::Paper;
    else if (text == "scissors") gesture = Gesture::Scissors;
    else return false;
    return true;
}

const char* name(Stage stage) {
    switch (stage) {
        case Stage::Selecting:   return "selecting";
        case Stage::Revealing:   return "revealing";
        case Stage::Withdrawing: return "withdrawing";
        case Stage::FinalReveal: return "final_reveal";
        case Stage::Resolved:    return "resolved";
        case Stage::Aim:         return "aim";
        case Stage::Redirect:    return "redirect";
        case Stage::Retaliate:   return "retaliate";
        case Stage::Blank:       return "blank";
        case Stage::Impact:      return "impact";
        case Stage::Transition:  return "transition";
        case Stage::Complete:    return "complete";
    }
    return "invalid";
}

const char* name(MatchMode mode) {
    switch (mode) {
        case MatchMode::Standard: return "standard";
        case MatchMode::Quick:    return "quick";
        case MatchMode::Roulette: return "roulette";
        case MatchMode::Endless:  return "endless";
    }
    return "invalid";
}

TimedSession::Millis monotonic_ms() {
    using namespace std::chrono;
    return duration_cast<milliseconds>(steady_clock::now().time_since_epoch()).count();
}

String check_command(const Dictionary& request, int64_t generation, int64_t revision, String& action) {
    const Variant type = request.get("action", Variant());
    const Variant epoch = request.get("generation", Variant());
    const Variant token = request.get("revision", Variant());
    if (type.get_type() != Variant::STRING || epoch.get_type() != Variant::INT ||
        token.get_type() != Variant::INT) return "invalid_command";
    if (static_cast<int64_t>(epoch) != generation || static_cast<int64_t>(token) != revision) {
        return "stale";
    }
    action = static_cast<String>(type);
    return "ok";
}

bool parse_pair(const Dictionary& request, HandPair& pair) {
    return request.size() == 5 && gesture_from(request.get("left", Variant()), pair.left)
        && gesture_from(request.get("right", Variant()), pair.right);
}

bool parse_hand(const Dictionary& request, Hand& hand) {
    const Variant value = request.get("hand", Variant());
    if (request.size() != 4 || value.get_type() != Variant::STRING) return false;
    const String text = value;
    if (text != "left" && text != "right") return false;
    hand = text == "left" ? Hand::Left : Hand::Right;
    return true;
}

Dictionary public_state(const Match& match, const TimedSession* timed = nullptr) {
    Dictionary state;
    const auto phase = match.phase();
    const bool resolved = phase == Phase::RoundResolved || phase == Phase::MatchComplete;
    const bool summary = timed && timed->stage() == Stage::Complete && match.mode() == MatchMode::Endless;
    const auto played = timed ? timed->displayedRounds() : match.roundsPlayed();
    const auto score = timed ? timed->displayedScore() : match.score();

    Dictionary points;
    points["you"] = score.playerOne;
    points["opponent"] = score.playerTwo;
    state["phase"] = timed ? name(timed->stage()) : name(phase);
    state["score"] = points;
    state["round"] = summary ? played : match.roundsPlayed() + (resolved ? 0 : 1);
    state["roundsPlayed"] = played;
    state["draws"] = played - score.playerOne - score.playerTwo;
    state["pairs"] = Variant();
    state["result"] = Variant();

    if (timed) {
        state["target"] = match.target();
        state["mode"] = name(match.mode());
        state["winner"] = Variant();
        if (summary) return state; // Drop any unfinished pair or withdrawal.
        if (match.mode() == MatchMode::Roulette) {
            state["chambers"] = Array::make(timed->remainingChambers(Player::One),
                                            timed->remainingChambers(Player::Two));
            state["drawStreak"] = timed->drawStreak();
            state["removed"] = Array::make(timed->blankRemoved(Player::One), timed->blankRemoved(Player::Two));
            state["shooter"] = timed->shooter();
            state["redirected"] = timed->redirected();
            state["victim"] = timed->victim();
            if (timed->stage() == Stage::Complete) {
                state["winner"] = timed->victim() == 0 ? "opponent" : "you";
            }
        } else if (timed->stage() == Stage::Complete) {
            state["winner"] = score.playerOne == match.target() ? "you" : "opponent";
        }
    }

    std::array<HandPair, 2> pairs{};
    if (match.tryGetRevealedPairs(pairs)) {
        Array shown;
        for (const auto& pair : pairs) {
            shown.push_back(Array::make(name(pair.left), name(pair.right)));
        }
        state["pairs"] = shown;
    }
    // Never use the previous round's record to populate an active round.
    if (resolved) {
        const auto& record = match.history().back();
        Dictionary result;
        result["outcome"] = name(record.outcome);
        result["withdrawn"] = Array::make(
            record.withdrawn[0] == Hand::Left ? "left" : "right",
            record.withdrawn[1] == Hand::Left ? "left" : "right");
        result["remaining"] = Array::make(name(record.remaining[0]), name(record.remaining[1]));
        state["result"] = result;
    }
    return state;
}
} // namespace

void MinusOneSession::_bind_methods() {
    ClassDB::bind_method(D_METHOD("execute", "request"), &MinusOneSession::execute);
    ClassDB::bind_method(D_METHOD("snapshot"), &MinusOneSession::snapshot);
}

Dictionary MinusOneSession::snapshot() const {
    Dictionary view;
    view["generation"] = generation_;
    view["revision"] = revision_;
    view["state"] = encounter_ ? Variant(public_state(encounter_->game.match())) : Variant();
    return view;
}

String MinusOneSession::execute(const Variant& request) {
    if (request.get_type() != Variant::DICTIONARY) return "invalid_command";
    try {
        return apply(request);
    } catch (...) {
        // Never let a native failure cross the extension ABI or reuse a partial match.
        encounter_.reset();
        ++generation_;
        revision_ = 0;
        return "engine_error";
    }
}

String MinusOneSession::apply(const Dictionary& request) {
    String action;
    const String status = check_command(request, generation_, revision_, action);
    if (status != "ok") return status;
    if (action == "start") {
        const Variant seed = request.get("seed", Variant());
        if (request.size() != 4 || seed.get_type() != Variant::INT ||
            static_cast<int64_t>(seed) < 0 || static_cast<int64_t>(seed) > UINT32_MAX) {
            return "invalid_seed";
        }
        if (encounter_) return "invalid_action";
        encounter_ = std::make_unique<Encounter>(static_cast<uint32_t>(seed));
        ++generation_;
        revision_ = 0;
        return "ok";
    }
    if (!encounter_) return "not_started";

    auto& game = encounter_->game;
    bool accepted = false;
    if (action == "select") {
        HandPair pair{};
        if (!parse_pair(request, pair)) return "invalid_gesture";
        accepted = game.selectHumanPair(pair);
    } else if (action == "withdraw") {
        Hand hand{};
        if (!parse_hand(request, hand)) return "invalid_hand";
        accepted = game.withdrawHuman(hand);
    } else if (request.size() != 3) {
        return "invalid_command";
    } else if (action == "timeout") {
        accepted = game.handleHumanTimeout(encounter_->fallback);
    } else if (action == "next") {
        accepted = game.nextRound();
    } else if (action == "reset") {
        encounter_.reset();
        ++generation_;
        revision_ = 0;
        return "ok";
    } else {
        return "invalid_command";
    }

    if (!accepted) return "invalid_action";
    ++revision_;
    return "ok";
}

void MinusOneEncounter::_bind_methods() {
    ClassDB::bind_method(D_METHOD("execute", "request"), &MinusOneEncounter::execute);
    ClassDB::bind_method(D_METHOD("snapshot"), &MinusOneEncounter::snapshot);
    ClassDB::bind_method(D_METHOD("restore_memory", "text"), &MinusOneEncounter::restore_memory);
    ClassDB::bind_method(D_METHOD("memory_text"), &MinusOneEncounter::memory_text);
    ClassDB::bind_method(D_METHOD("forget"), &MinusOneEncounter::forget);
    ClassDB::bind_method(D_METHOD("report"), &MinusOneEncounter::report);
}

String MinusOneEncounter::restore_memory(const String& text) {
    if (encounter_) return "busy";
    if (text.length() > 16384) return "invalid";
    const auto utf8 = text.utf8();
    const auto result = deserialize(std::string(utf8.get_data(), utf8.length()), previous_);
    if (result == Decode::Unsupported) return "unsupported";
    return result == Decode::Ok ? "ok" : "invalid";
}

String MinusOneEncounter::memory_text() const {
    if (encounter_ && encounter_->session.stage() != Stage::Complete) return {};
    const auto& memory = encounter_ ? encounter_->opponent.memory() : previous_;
    return String(serialize(memory).c_str());
}

bool MinusOneEncounter::forget() {
    if (encounter_) return false;
    previous_ = {};
    return true;
}

namespace {
Dictionary statistics(const Statistics& s) {
    Dictionary result;
    result["rounds"] = s.rounds;
    result["aiWins"] = s.aiWins;
    result["draws"] = s.draws;
    Array pairs;
    for (auto n : s.pairs) pairs.push_back(n);
    result["pairs"] = pairs;
    result["sides"] = Array::make(s.withdrawals[0], s.withdrawals[1]);
    result["pairTrials"] = s.pairTrials;
    result["pairHits"] = s.pairHits;
    result["sideTrials"] = s.sideTrials;
    result["sideHits"] = s.sideHits;
    return result;
}
} // namespace

Dictionary MinusOneEncounter::report() const {
    Dictionary result;
    if (encounter_ && encounter_->session.stage() != Stage::Complete) return result;
    result["prior"] = statistics(previous_.totals);
    result["sessions"] = previous_.sessions;
    if (encounter_) {
        const auto& policy = encounter_->opponent;
        result["current"] = statistics(policy.session());
        result["firstForecast"] = policy.firstForecast();
        result["lastForecast"] = policy.lastForecast();
    }
    return result;
}

void MinusOneEncounter::reset() {
    // The opponent learned on a private copy. Discarding a live run leaves
    // the baseline untouched, even if it already resolved several rounds.
    if (encounter_ && encounter_->session.stage() == Stage::Complete)
        previous_ = encounter_->opponent.memory();
    encounter_.reset();
    ++generation_;
}

Dictionary MinusOneEncounter::snapshot() {
    const auto now = monotonic_ms();
    if (encounter_) {
        try {
            encounter_->session.poll(now);
        } catch (...) {
            reset();
        }
    }
    const auto* session = encounter_ ? &encounter_->session : nullptr;
    Dictionary view;
    view["generation"] = generation_;
    view["revision"] = session ? session->revision() : 0;
    view["paused"] = session && session->paused();
    view["durationMs"] = session ? session->stageDuration() : 0;
    view["remainingMs"] = session ? session->remaining(now) : 0;
    view["state"] = session ? Variant(public_state(session->match(), session)) : Variant();
    return view;
}

String MinusOneEncounter::execute(const Variant& request) {
    try {
        const auto now = monotonic_ms();
        if (encounter_) encounter_->session.poll(now);
        if (request.get_type() != Variant::DICTIONARY) return "invalid_command";
        return apply(request, now);
    } catch (...) {
        reset();
        return "engine_error";
    }
}

String MinusOneEncounter::apply(const Dictionary& request, TimedSession::Millis now) {
    const auto revision = encounter_ ? encounter_->session.revision() : 0;
    String action;
    const String status = check_command(request, generation_, revision, action);
    if (status != "ok") return status;
    if (action == "start") {
        if (encounter_) return "invalid_action";
        const Variant value = request.get("mode", Variant());
        if (request.size() != (request.has("difficulty") ? 5 : 4) ||
            value.get_type() != Variant::STRING) return "invalid_mode";
        const Variant difficulty = request.get("difficulty", "easy");
        if (difficulty.get_type() != Variant::STRING) return "invalid_difficulty";
        const String label = difficulty;
        Difficulty level;
        if (label == "easy") level = Difficulty::Easy;
        else if (label == "medium") level = Difficulty::Medium;
        else if (label == "hard") level = Difficulty::Hard;
        else if (label == "expert") level = Difficulty::Expert;
        else return "invalid_difficulty";
        const String text = value;
        MatchMode mode;
        if (text == "roulette") mode = MatchMode::Roulette;
        else if (text == "standard") mode = MatchMode::Standard;
        else if (text == "quick") mode = MatchMode::Quick;
        else if (text == "endless") mode = MatchMode::Endless;
        else return "invalid_mode";
        const auto seed = std::random_device{}();
        encounter_ = std::make_unique<Encounter>(seed, mode, monotonic_ms(), level, previous_);
        ++generation_;
        return "ok";
    }
    if (!encounter_) return "not_started";

    auto& session = encounter_->session;
    using Action = TimedCommand::Action;
    TimedCommand command{};
    if (action == "draft") {
        command.action = Action::Draft;
        Gesture gesture;
        if (request.size() != 5 || !gesture_from(request.get("gesture", Variant()), gesture))
            return "invalid_gesture";
        const Variant side = request.get("hand", Variant());
        if (side.get_type() != Variant::STRING) return "invalid_hand";
        if (String(side) == "left") command.hand = Hand::Left;
        else if (String(side) == "right") command.hand = Hand::Right;
        else return "invalid_hand";
        command.pair = {gesture, gesture};
    } else if (action == "select") {
        command.action = Action::Select;
        if (!parse_pair(request, command.pair)) return "invalid_gesture";
    } else if (action == "withdraw") {
        command.action = Action::Withdraw;
        if (!parse_hand(request, command.hand)) return "invalid_hand";
    } else if (request.size() != 3) {
        return "invalid_command";
    } else if (action == "redirect") {
        command.action = Action::Redirect;
    } else if (action == "pause") {
        command.action = Action::Pause;
    } else if (action == "resume") {
        command.action = Action::Resume;
    } else if (action == "finish") {
        command.action = Action::Finish;
    } else if (action == "reset") {
        if (!session.canReset()) return "invalid_action";
        reset();
        return "ok";
    } else {
        return "invalid_command";
    }
    return session.apply(command, revision, now) ? "ok" : "invalid_action";
}

void MinusOneOnlineMatch::_bind_methods() {
    ClassDB::bind_method(D_METHOD("start", "mode"), &MinusOneOnlineMatch::start);
    ClassDB::bind_method(D_METHOD("play", "seat", "request"), &MinusOneOnlineMatch::play);
    ClassDB::bind_method(D_METHOD("snapshot"), &MinusOneOnlineMatch::snapshot);
}

void MinusOneOnlineMatch::start(const String& mode) {
    const auto rules = (mode == "roulette" || mode == "shared") ? MatchMode::Roulette :
                       mode == "quick" ? MatchMode::Quick : MatchMode::Standard;
    session_ = std::make_unique<TimedSession>(rules, std::random_device{}(), monotonic_ms(), mode == "shared");
}

bool MinusOneOnlineMatch::play(int seat, const Dictionary& request) {
    if (!session_ || seat < 0 || seat > 1) return false;
    String action;
    if (check_command(request, 1, session_->revision(), action) != "ok") return false;
    using Action = TimedCommand::Action;
    TimedCommand command{};
    if (action == "draft") {
        Gesture gesture;
        const String side = request.get("hand", "");
        if ((side != "left" && side != "right") ||
            !gesture_from(request.get("gesture", Variant()), gesture)) return false;
        command = {Action::Draft, {gesture, gesture}, side == "left" ? Hand::Left : Hand::Right};
    } else if (action == "select" && parse_pair(request, command.pair)) {
        command.action = Action::Select;
    } else if (action == "withdraw" && parse_hand(request, command.hand)) {
        command.action = Action::Withdraw;
    } else if (action == "redirect") {
        command.action = Action::Redirect;
    } else return false;
    return session_->applyOnline(static_cast<Player>(seat), command, session_->revision(), monotonic_ms());
}

Dictionary MinusOneOnlineMatch::snapshot() {
    if (!session_) return {};
    const auto now = monotonic_ms();
    session_->poll(now);
    Dictionary state = public_state(session_->match(), session_.get());
    if (session_->sharedCylinder()) state["mode"] = "shared";
    state["mediatorHit"] = session_->mediatorHit();
    state["online"] = true;
    if (session_->stage() == Stage::Complete && session_->mediatorHit()) state["winner"] = "split";
    Dictionary view;
    view["generation"] = 1;
    view["revision"] = session_->revision();
    view["durationMs"] = session_->stageDuration();
    view["remainingMs"] = session_->remaining(now);
    view["paused"] = false;
    view["state"] = state;
    return view;
}
