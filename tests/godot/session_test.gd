extends SceneTree

var failures := 0
var checks := 0


func check(condition: bool, message: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        push_error(message)


func command(session, action: String, fields := {}) -> Dictionary:
    var view: Dictionary = session.snapshot()
    var request := {"action": action, "generation": view.generation, "revision": view.revision}
    request.merge(fields)
    return request


func reject(session, request, error: String) -> void:
    var before: Dictionary = session.snapshot()
    check(session.execute(request) == error, "Expected %s for %s" % [error, request])
    check(session.snapshot() == before, "Rejected command changed session")


func check_boundaries() -> void:
    var session = ClassDB.instantiate("MinusOneSession")
    check(session.snapshot() == {"generation": 0, "revision": 0, "state": null}, "Initial view")
    reject(session, null, "invalid_command")
    reject(session, {}, "invalid_command")
    reject(session, command(session, "next"), "not_started")
    for seed_value in [-1, 4294967296, "42", 42.0, true, null]:
        reject(session, command(session, "start", {"seed": seed_value}), "invalid_seed")
    var start := command(session, "start", {"seed": 42})
    check(session.execute(start) == "ok", "Start")
    reject(session, start, "stale")
    reject(session, command(session, "start", {"seed": 42}), "invalid_action")
    reject(session, command(session, "next"), "invalid_action")
    reject(session, command(session, "withdraw", {"hand": "left"}), "invalid_action")
    reject(session, {"generation": 1, "revision": 0.0, "action": "timeout"}, "invalid_command")
    reject(session, command(session, "timeout", {"extra": true}), "invalid_command")
    reject(session, command(session, "unknown"), "invalid_command")
    for gesture in ["lizard", 0, null, false]:
        reject(session, command(session, "select", {"left": gesture, "right": "rock"}), "invalid_gesture")

    var selection := command(session, "select", {"left": "paper", "right": "rock"})
    var obsolete := command(session, "timeout")
    check(session.execute(selection) == "ok", "Pair accepted")
    reject(session, selection, "stale")
    reject(session, obsolete, "stale")
    reject(session, command(session, "select", selection), "invalid_action")
    for hand in ["both", 1, null]:
        reject(session, command(session, "withdraw", {"hand": hand}), "invalid_hand")
    var view: Dictionary = session.snapshot()
    check(view.state.result == null, "Pending withdrawal leaked")
    view.state.pairs[0][0] = "tampered"
    view.state.score.you = 99
    check(session.snapshot().state.pairs[0][0] == "paper", "Shared pair")
    check(session.snapshot().state.score.you == 0, "Shared score")
    var withdrawal := command(session, "withdraw", {"hand": "right"})
    check(session.execute(withdrawal) == "ok", "Withdrawal accepted")
    reject(session, withdrawal, "stale")
    reject(session, command(session, "timeout"), "invalid_action")
    check(session.execute(command(session, "reset")) == "ok", "Reset")
    check(session.snapshot().state == null, "Reset left state")
    check(session.execute(command(session, "start", {"seed": 42})) == "ok", "Restart")
    reject(session, obsolete, "stale") # Same revision, different generation.

    for i in range(16):
        var other = ClassDB.instantiate("MinusOneSession")
        var weak: WeakRef = weakref(other)
        check(other.execute(command(other, "start", {"seed": i})) == "ok", "Independent start")
        check(other.execute(command(other, "timeout")) == "ok", "Independent timeout")
        other = null
        check(weak.get_ref() == null, "Session survived last reference")
    check(session.snapshot().state.pairs == null, "Another session revealed this pair")


func replay(path: String) -> void:
    var session = ClassDB.instantiate("MinusOneSession")
    var commands := FileAccess.open(path, FileAccess.READ)
    while commands.get_position() < commands.get_length():
        var tokens := commands.get_line().split(" ")
        var fields := {}
        match tokens[0]:
            "start":
                if session.snapshot().state != null:
                    reject(session, command(session, "next"), "invalid_action")
                    check(session.execute(command(session, "reset")) == "ok", "Reset completed match")
                fields.seed = int(tokens[1])
            "select":
                fields.left = tokens[1]
                fields.right = tokens[2]
            "withdraw":
                fields.hand = tokens[1]
        var request := command(session, tokens[0], fields)
        check(session.execute(request) == "ok", "Rejected reference action %s" % request)
        print("SNAPSHOT ", JSON.stringify(session.snapshot()))
    check(session.snapshot().state.phase == "complete", "Final phase")
    reject(session, command(session, "next"), "invalid_action")


func _initialize() -> void:
    if not ClassDB.class_exists("MinusOneSession"):
        printerr("MISSING_MINUSONE_SESSION")
        quit(2)
        return
    check_boundaries()
    replay(OS.get_cmdline_user_args()[0])
    print("SESSION_CHECKS ", checks)
    quit(1 if failures else 0)
