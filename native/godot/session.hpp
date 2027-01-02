#pragma once

#include "timed_session.hpp"
#include "adaptive.hpp"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>

#include <cstdint>
#include <memory>

class MinusOneSession final : public godot::RefCounted {
    GDCLASS(MinusOneSession, godot::RefCounted)

public:
    godot::String execute(const godot::Variant& request);
    godot::Dictionary snapshot() const;

protected:
    static void _bind_methods();

private:
    struct Encounter {
        explicit Encounter(std::uint32_t seed)
            : opponent(seed), fallback(seed ^ 0x9e3779b9U), game(opponent) {}

        // SinglePlayer borrows its opponent and must be destroyed first.
        minusone::RandomOpponent opponent;
        std::mt19937 fallback;
        minusone::SinglePlayer game;
    };

    godot::String apply(const godot::Dictionary& request);

    std::unique_ptr<Encounter> encounter_;
    std::int64_t generation_ = 0;
    std::int64_t revision_ = 0;
};

// Real-time API for the playable scene. The Phase 1 API above remains an
// independent driver for deterministic command-by-command parity tests.
class MinusOneEncounter final : public godot::RefCounted {
    GDCLASS(MinusOneEncounter, godot::RefCounted)

public:
    godot::String execute(const godot::Variant& request);
    godot::Dictionary snapshot();
    godot::String restore_memory(const godot::String& text);
    godot::String memory_text() const;
    bool forget();
    godot::Dictionary report() const;

protected:
    static void _bind_methods();

private:
    struct Encounter {
        Encounter(std::uint32_t seed, minusone::MatchMode mode, minusone::TimedSession::Millis now,
                  minusone::Difficulty level, const minusone::Behavior& previous)
            : opponent(level, seed, previous), session(opponent, mode, seed ^ 0x9e3779b9U, now) {}

        minusone::AdaptiveOpponent opponent;
        minusone::TimedSession session;
    };

    minusone::Behavior previous_;
    void reset();
    godot::String apply(const godot::Dictionary& request, minusone::TimedSession::Millis now);

    std::unique_ptr<Encounter> encounter_;
    std::int64_t generation_ = 0;
};

class MinusOneOnlineMatch final : public godot::RefCounted {
    GDCLASS(MinusOneOnlineMatch, godot::RefCounted)
public:
    void start(const godot::String& mode);
    bool play(int seat, const godot::Dictionary& request);
    godot::Dictionary snapshot();
protected:
    static void _bind_methods();
private:
    std::unique_ptr<minusone::TimedSession> session_;
};
