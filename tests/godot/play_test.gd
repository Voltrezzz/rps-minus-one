extends SceneTree

# Drive real Godot controls against the production clock. The complete-match
# pass is optional because the number of draws isn't bounded.
var app
var failures := 0
var checks := 0


func check(condition: bool, why: String) -> void:
    checks += 1
    if not condition:
        failures += 1
        push_error(why)


func key(code: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = true
    root.push_input(event, true)
    event.pressed = false
    root.push_input(event, true)


func click(id: String) -> void:
    var center: Vector2 = app.ui.controls[id].get_global_rect().get_center()
    var move := InputEventMouseMotion.new()
    move.position = center
    root.push_input(move, true)
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.position = center
    event.pressed = true
    root.push_input(event, true)
    event.pressed = false
    root.push_input(event, true)


func wait_for(phase: String, budget: int) -> void:
    var limit := Time.get_ticks_msec() + budget
    while app.view.state.phase != phase and Time.get_ticks_msec() < limit:
        await process_frame
    check(app.view.state.phase == phase, "Expected " + phase)


func _initialize() -> void:
    run.call_deferred()


func run() -> void:
    app = load("res://main.tscn").instantiate()
    root.add_child(app)
    await process_frame
    check(app.screen == "menu", "Main menu")
    check(app.sound.music.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,"Looping music")
    var tracks: Array = app.sound.CUES.values()
    for track in app.sound.LOOPS.values():
        check(track.loop_mode == AudioStreamWAV.LOOP_FORWARD and not track.stereo,"Mono loop")
        tracks.append(track)
    tracks.append(app.sound.music.stream)
    for track in tracks:
        var playback: AudioStreamPlayback = track.instantiate_playback()
        playback.start()
        var peak := 0.0
        for frame in playback.mix_audio(1.0,8192):
            peak = maxf(peak,absf(frame.x))
        check(peak > 0.001,"Wave decoded " + track.resource_path)
    var volume: int = app.profile.music
    key(KEY_S)
    check(app.screen == "settings","Settings open")
    click("music_down" if volume else "music_up")
    var stored = load("res://profile.gd").new()
    stored.read()
    check(stored.music == app.profile.music and stored.music != volume,"Music persisted")
    click("music_up" if volume else "music_down")
    click("back")
    if app.room.quality != "high":
        key(KEY_F2)
    key(KEY_F2)
    check(app.room.quality == "low" and not app.room.dust.visible, "Low preset")
    key(KEY_S)
    click("quality")
    click("back")
    check(app.room.quality == "high" and app.room.dust.visible, "High preset")
    click("standard")
    check(app.screen == "intro", "Intro")
    check(app.encounter.snapshot().state == null, "No live clock during setup")
    key(KEY_SPACE)
    check(app.screen == "ready" and app.view.state == null,"Click gate")
    click("manual")
    check(app.screen == "manual" and app.view.state == null,"Read without a timer")
    click("back")
    click("start")
    check(app.view.remainingMs > 9700 and app.sound.agenda.is_empty(),"Skip clears cues and restores full clock")
    check(app.view.state.target == 5 and app.view.state.pairs == null, "First to five hidden")
    for action in ["next", "timeout", "reset"]:
        var cmd := {"action":action, "generation":app.view.generation, "revision":app.view.revision}
        check(app.encounter.execute(cmd) != "ok", "No direct " + action)
    var down := InputEventMouseButton.new()
    down.button_index = MOUSE_BUTTON_LEFT
    down.position = Vector2(640,360)
    down.pressed = true
    root.push_input(down,true)
    var pan := InputEventMouseMotion.new()
    pan.button_mask = MOUSE_BUTTON_MASK_LEFT
    pan.relative = Vector2(800, 400)
    pan.position = Vector2(640, 360)
    root.push_input(pan, true)
    check(app.room.aim == Vector2(0.56,0.8), "Constrained mouse look")
    down.pressed = false
    root.push_input(down,true)
    await process_frame
    check(app.room.aim == Vector2.ZERO, "Recentre on release")
    click("pick0")
    check(app.ui.controls.lock.disabled, "Both gestures required")
    key(KEY_I)
    check(app.draft == ["rock", "rock"], "Duplicate gestures allowed")
    check(app.encounter.snapshot().state.pairs == null, "Draft stays local")
    app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    var frozen: int = app.view.remainingMs
    await create_timer(0.15).timeout
    check(app.screen == "paused" and app.encounter.snapshot().remainingMs == frozen, "Focus pause")
    app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    key(KEY_X)
    key(KEY_ESCAPE)
    check(app.screen == "paused", "Cancel discard")
    key(KEY_ESCAPE)
    check(app.draft == ["rock", "rock"], "Resume preserves draft")
    key(KEY_P)
    click("lock")
    key(KEY_A)
    check(app.view.state.phase == "revealing" and app.view.state.result == null, "Input gate")
    await wait_for("withdrawing", 1800)
    check(app.view.remainingMs > 4600 and app.view.state.result == null, "Fresh five seconds")
    check(app.ui.controls.left.gesture == 0 and app.ui.controls.right.gesture == 2,"Keep icons match pair")
    click("left")
    key(KEY_D)
    check(app.view.state.result.withdrawn[0] == "right" and app.view.state.result.remaining[0] == "rock", "Left click plays left")
    check(app.view.state.roundsPlayed == 0, "No early score")
    await wait_for("resolved", 1500)
    check(app.view.state.roundsPlayed == 1, "One result")
    check(app.sound.sources.table.stream == (app.sound.CUES.draw if app.view.state.result.outcome == "draw" else app.sound.CUES.counter),"Public result cue")
    check(app.reactions.pair_run == 1 and app.reactions.side_run == 1,"Manual observation once")
    await wait_for("selecting", 3200)
    check(app.view.state.round == 2 and app.view.state.pairs == null and app.draft == ["",""], "Automatic next round")
    key(KEY_ESCAPE)
    click("discard")
    click("yes")
    check(app.view.state == null, "Discard")
    key(KEY_3)
    key(KEY_ENTER)
    key(KEY_ENTER)
    check(app.view.state.target == 0, "Endless")
    key(KEY_ESCAPE)
    key(KEY_F)
    check(app.screen == "complete" and app.view.state.winner == null, "Endless has no winner")
    key(KEY_ESCAPE)
    key(KEY_ENTER) # Replay last menu choice, endless
    key(KEY_ESCAPE)
    key(KEY_R)
    key(KEY_SPACE)
    key(KEY_ENTER)
    check(app.view.state.chambers == [6,6] and app.view.state.shooter == -1,"Separate full cylinders")
    check(not app.room.board.visible and app.room.guns[1].visible,"No roulette scoreboard")
    check(app.room.hands[2].pose == "rest" and app.room.hands[3].pose == "rest","Neutral AI before lock")
    check(app.room.hands[0].skeleton.get_bone_count() == 25,"Rig loaded")
    click("pick1")
    click("pick5")
    check(not app.room.hands[0].visible and not app.room.hands[1].visible,"Private draft")
    check(app.view.state.pairs == null and app.room.hands[2].pose == "rest","Draft isolated")
    key(KEY_ESCAPE)
    key(KEY_X)
    key(KEY_Y)
    key(KEY_2)
    key(KEY_SPACE)
    key(KEY_ENTER)
    check(app.view.state.target == 3, "Quick")
    if "--full" in OS.get_cmdline_user_args():
        await wait_for("revealing", 11500)
        await wait_for("withdrawing", 1800)
        await wait_for("final_reveal", 6100)
        check(app.view.state.result != null, "Automatic fallback")
        await wait_for("resolved",1500)
        check(app.reactions.pair_run == 0 and app.reactions.side_run == 0,"Timeout is no tell")
        await wait_for("selecting",3200)
        key(KEY_E)
        key(KEY_O)
        await wait_for("revealing",11500)
        check(app.view.state.pairs[0] == ["scissors","paper"],"Unconfirmed picks survive timeout")
        var deadline := Time.get_ticks_msec() + 180000
        while app.screen == "play" and Time.get_ticks_msec() < deadline:
            match app.view.state.phase:
                "selecting":
                    key(KEY_W)
                    key(KEY_P)
                    key(KEY_SPACE)
                "withdrawing":
                    key(KEY_D)
            await process_frame
        var s: Dictionary = app.view.state
        check(app.screen == "complete" and max(s.score.you,s.score.opponent) == 3, "Full game")
        print("QUICK_MATCH ", JSON.stringify(s))
        key(KEY_ENTER)
        key(KEY_SPACE)
        key(KEY_SPACE)
        check(app.view.state.target == 3 and app.view.state.round == 1, "Replay")
    print("PLAY_CHECKS ", checks)
    quit(1 if failures else 0)
