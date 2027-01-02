extends Node

# Only the native encounter can advance a round, expire an input or award a point.
const GESTURES := ["rock", "paper", "scissors"]
const MODES := ["roulette","standard", "quick", "endless"]
var encounter = MinusOneEncounter.new()
var view: Dictionary
var draft := ["", ""]
var mode := "roulette"
var memory = preload("res://memory_store.gd").new()
var profile = preload("res://profile.gd").new()
var sound = preload("res://soundscape.gd").new()
const Reactions = preload("res://reactions.gd")
var reactions := Reactions.new()
var previous_screen := "menu"
var screen := "menu"
var manual_return := "menu"
var opening := 0.0
var ending_time := 0.0
var last_cinematic_tick := 0
var focused := true
var menu_index := 0
var auto_scale := 100
var sample_start := 0
var frames := 0
var online := preload("res://online.gd").new()
var mediator: Node3D
var payout_started := 0
@onready var ui = $HUD/Overlay
@onready var room = $Room


func _ready() -> void:
    get_tree().auto_accept_quit = false
    add_child(sound)
    profile.read()
    memory.restore(encounter)
    apply_settings()
    ui.action.connect(choose)
    view = encounter.snapshot()
    refresh()


# Only scale the 3D viewport. Leave the UI and native clock untouched.
func balance_resolution() -> void:
    if not focused or profile.scale_percent or profile.graphics == "low":
        sample_start = 0
        return
    var now := Time.get_ticks_msec()
    if not sample_start:
        sample_start = now
        frames = 0
    frames += 1
    if now - sample_start < 3200:
        return
    var fps := frames * 1000.0 / (now - sample_start)
    sample_start = 0
    var before := auto_scale
    if fps < 26:
        auto_scale = 65 if auto_scale <= 80 or fps < 18 else 80
    elif fps > 51:
        auto_scale = 80 if auto_scale == 65 else 100
    if before != auto_scale:
        get_viewport().scaling_3d_scale = auto_scale*.01


func _process(delta: float) -> void:
    balance_resolution()
    process_rooms()
    if screen == "online_intro":
        var t := clampf((online.duration+Time.get_ticks_msec()-online.intro_end)*.001,0,online.duration*.001)
        room.update_table(delta,"online_intro",view)
        mediator.intro(room,t)
        ui.threat.text = "ONE CYLINDER   /   X FIRES" if mode == "shared" else "WINNER TAKES $100,000"
        sound.advance(delta,t)
        return
    if screen == "online_payout":
        var t := (Time.get_ticks_msec()-payout_started)*.001
        room.update_table(delta,"online_payout",view)
        mediator.payout(room,t,view.state.winner)
        ui.threat.text = "$50,000 EACH" if view.state.winner == "split" else "$100,000"
        if t >= 2.7:
            screen = "online_result"
            online.set_meta("result",view.state)
            refresh()
        return
    if screen == "online_result":
        return
    # Godot caps process delta on very slow GPUs. Audio still plays in real
    # time, so use the monotonic clock between focused cinematic frames.
    if screen in ["story","intro","ending"] and focused:
        var now := Time.get_ticks_msec()
        if last_cinematic_tick:
            delta = (now-last_cinematic_tick)*.001
        last_cinematic_tick = now
    if screen == "ending":
        if focused:
            ending_time += delta
            if ending_time >= room.Ward.DURATION:
                finish_ending()
            else:
                room.ward.frame(room,ending_time,delta)
                sound.advance(delta,ending_time)
                ui.farewell(ending_time)
        return
    if screen == "story":
        if focused:
            room.story_time += delta
            if room.story_time >= 6.0:
                start_setup()
            else:
                room.story_frame(delta)
                ui.controls.skip.visible = room.story_time >= 0
                sound.advance(delta,room.story_time+sound.LEAD)
                if room.story_time < 0:
                    room.prepare_ward()
        return
    if screen in ["intro","story","ending"] and not focused:
        return
    if screen == "intro":
        opening -= delta
        room.setup_time += delta
        if opening <= 0:
            ready_table()
    if screen == "play":
        if online.active:
            view.remainingMs = maxi(0,int(view.remainingMs)-int(delta*1000))
        else:
            sync_view()
        if screen == "ending":
            return
    var phase_time := -1.0
    if screen == "intro":
        phase_time = room.setup_time
    elif screen == "play":
        phase_time = (view.durationMs-view.remainingMs)*.001
    sound.advance(delta,phase_time)
    room.update_table(delta, screen, view)
    if screen == "play" and online.active:
        mediator.during_match(room,view.state,1.0-float(view.remainingMs)/maxf(1.0,view.durationMs))
    if screen == "intro":
        ui.offer(room.setup_time)
    if screen == "play":
        ui.update_clock(int(view.remainingMs),int(view.durationMs))


func sync_view() -> void:
    var old := view
    view = encounter.snapshot()
    if old.generation == view.generation and old.revision == view.revision:
        return
    if view.state == null:
        screen = "menu"
    elif view.paused:
        screen = "paused"
    elif view.state.phase == "complete":
        screen = "complete"
    else:
        screen = "play"
    if view.state == null or old.state == null or old.state.round != view.state.round:
        draft = ["", ""]
    if screen == "complete" and view.state.roundsPlayed > 0:
        memory.save(encounter)
    if screen == "complete" and mode == "roulette" and view.state.score.you > profile.best:
        profile.best = view.state.score.you
        profile.save()
    if view.state == null:
        sound.enter("menu")
    elif old.state == null or old.state.phase != view.state.phase:
        if old.state == null:
            reactions = Reactions.new()
        if view.state.phase == "selecting":
            reactions.begin_round()
        elif view.state.phase == "resolved":
            reactions.resolve(view.state)
        sound.freeze(false)
        if screen == "complete" and mode == "roulette" and view.state.winner == "opponent" and not profile.skip_story:
            start_ending()
            return
        sound.enter(view.state.phase,view.state,mode == "roulette",not reactions.line.is_empty())
    refresh()


func start_ending() -> void:
    ending_time = 0.0
    screen = "ending"
    last_cinematic_tick = Time.get_ticks_msec()
    room.prepare_ward()
    sound.enter("ending")
    refresh()
    room.ward.frame(room,0,.1)


func finish_ending() -> void:
    room.end_story()
    screen = "complete"
    sound.enter("complete",view.state)
    refresh()
    room.update_table(0,screen,view)


func apply_settings() -> void:
    room.set_quality(profile.graphics)
    get_viewport().scaling_3d_scale = (.65 if profile.graphics == "low" else (profile.scale_percent if profile.scale_percent else auto_scale)*.01)
    room.reduced = profile.reduced
    sound.adjust(profile)


func refresh() -> void:
    sound.freeze(view.paused or (screen in ["intro","story","ending"] and not focused))
    room.reacting = screen == "play" and view.state.phase == "resolved" and not reactions.line.is_empty()
    room.shared = mode == "shared"
    room.roulette = room.shared or mode == "roulette" or screen == "menu"
    ui.present(screen,view,draft,menu_index,profile,encounter.report(),memory.status,reactions.line)
    room.present(screen, view, draft)
    ui.online_panel(online)
    if mediator:
        mediator.visible = online.active and screen in ["play","online_intro","online_payout"]


func send(action: String, data := {}) -> void:
    var request := {"action": action, "generation": view.generation, "revision": view.revision}
    request.merge(data)
    if online.active:
        online.send(request)
        return
    var status: String = encounter.execute(request)
    # A stale click arriving after a deadline must never count as a habit.
    if status == "ok":
        if action == "select":
            reactions.manual_pair = true
        elif action == "withdraw":
            reactions.manual_side = true
    sync_view()
    if status != "ok" and status != "stale":
        push_error("Encounter rejected %s (%s)" % [action, status])


func start_setup() -> void:
    room.end_story()
    screen = "intro"
    last_cinematic_tick = Time.get_ticks_msec()
    opening = room.opening_duration(mode == "roulette")
    room.setup_time = 0.0
    sound.enter("intro",null,mode == "roulette")
    refresh()


func ready_table() -> void:
    room.end_story()
    screen = "ready"
    sound.enter("ready")
    refresh()


func begin() -> void:
    if screen == "ready" and focused:
        send("start", {"mode": mode,"difficulty":profile.difficulty})


func pause_match() -> void:
    if online.active:
        return
    if screen != "play":
        return
    send("pause")
    # A deadline might have won the race. Pause the newly visible stage too.
    if screen == "play":
        send("pause")


func choose(action: String) -> void:
    if action == "leave_online":
        leave_online()
        return
    if screen == "online_entry":
        if action in ["create_online","join_online"] and online.status != "Connecting…":
            online.player_name = ui.controls.player_name.text
            online.room_code = ui.controls.room_code.text
            online.status = "Connecting…"
            online.connect_room("create" if action == "create_online" else "join")
            refresh()
        return
    if screen == "online_lobby":
        if not online.lobby.host:
            return
        if action == "online_start" and online.lobby.names.size() == 2:
            online.send({"action":"start"})
        elif action.begins_with("online_mode_"):
            var selected_mode := action.trim_prefix("online_mode_")
            if selected_mode in online.MODES and selected_mode != online.lobby.mode:
                online.send({"action":"settings","mode":selected_mode})
        return
    if online.active and screen == "play" and view.state.get("locked",false):
        return
    if action == "manual" and screen in ["menu","ready","paused"]:
        manual_return = screen
        screen = "manual"
        refresh()
    elif screen == "manual" and action == "back":
        screen = manual_return
        refresh()
    elif screen == "ready" and action == "start":
        begin()
    elif action == "settings" and screen in ["menu","paused","ready"]:
        previous_screen = screen
        screen = "settings"
        refresh()
    elif action == "quality" and screen in ["menu","paused","settings"]:
        profile.graphics = "low" if profile.graphics == "high" else "high"
        apply_settings()
        profile.save()
        refresh()
    elif screen == "report" and action == "back":
        screen = "complete"
        refresh()
    elif screen == "complete" and action == "report":
        screen = "report"
        refresh()
    elif screen == "forget":
        if action in ["yes","back"]:
            if action == "yes":
                memory.clear(encounter)
            screen = "settings"
            refresh()
    elif screen == "settings":
        if action in ["difficulty","forget"] and view.state != null:
            return
        match action:
            "difficulty":
                var index: int = profile.LEVELS.find(profile.difficulty)
                profile.difficulty = profile.LEVELS[(index+1)%profile.LEVELS.size()]
            "forget":
                screen = "forget"
                refresh()
                return
            "music_down": profile.music = maxi(0,profile.music-10)
            "music_up": profile.music = mini(100,profile.music+10)
            "effects_down": profile.effects = maxi(0,profile.effects-10)
            "effects_up": profile.effects = mini(100,profile.effects+10)
            "cutscene": profile.skip_story = not profile.skip_story
            "scale":
                profile.graphics = "high"
                profile.scale_percent = {0:100,100:80,80:65,65:0}[profile.scale_percent]
            "motion": profile.reduced = not profile.reduced
            "subtitles": profile.subtitles = not profile.subtitles
            "back": screen = previous_screen
            _: return
        apply_settings()
        profile.save()
        refresh()
    elif screen == "menu":
        if action == "quit":
            get_tree().quit()
        elif action == "multiplayer":
            screen = "online_entry"
            refresh()
        elif action in MODES:
            mode = action
            menu_index = MODES.find(mode)
            if profile.skip_story:
                ready_table()
            elif mode == "roulette":
                screen = "story"
                last_cinematic_tick = Time.get_ticks_msec()
                room.story_time = -sound.LEAD
                sound.enter("story")
                refresh()
                ui.controls.skip.hide()
                room.story_frame(0)
            else:
                start_setup()
    elif screen == "ending" and action in ["skip","back"]:
        finish_ending()
    elif screen in ["story","intro","ready"]:
        if action == "skip":
            ready_table()
        elif action == "back":
            room.end_story()
            sound.enter("menu")
            screen = "menu"
            refresh()
    elif screen == "play":
        if action == "pause":
            pause_match()
        elif action == "redirect" and view.state.phase == "aim" and view.state.shooter == 0 and mode != "shared":
            send("redirect")
        elif view.state.phase == "selecting":
            if action == "lock" and not draft.has(""):
                send("select", {"left": draft[0], "right": draft[1]})
            elif action.begins_with("pick"):
                var pick := int(action.right(1))
                var hand := 0 if pick < 3 else 1
                var gesture: String = GESTURES[pick % 3]
                send("draft",{"hand":["left","right"][hand],"gesture":gesture})
                if screen != "play" or view.state.phase != "selecting":
                    return
                draft[hand] = gesture
                reactions.manual_pair = not draft.has("")
                sound.finger(pick >= 3)
                ui.mark_picks(draft)
                room.present(screen, view, draft)
        elif view.state.phase == "withdrawing" and action in ["left", "right"]:
            # UI selects the survivor. The existing engine records the other side.
            send("withdraw", {"hand": "right" if action == "left" else "left"})
    elif screen == "paused":
        if action == "resume" and focused:
            send("resume")
        elif action == "finish" and mode == "endless":
            send("finish")
        elif action == "discard":
            screen = "confirm"
            refresh()
    elif screen == "confirm":
        if action == "yes":
            send("reset")
        elif action == "back":
            screen = "paused"
            refresh()
    elif screen == "complete" and action in ["menu", "again"]:
        send("reset")
        if action == "again":
            choose(mode)


func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    var key: Key = event.keycode
    if key == KEY_H and screen in ["menu","ready","paused"]:
        choose("manual")
    elif screen == "manual":
        if key in [KEY_ESCAPE,KEY_H,KEY_ENTER]:
            choose("back")
    elif key == KEY_F2:
        choose("quality")
    elif key == KEY_S and screen in ["paused","menu","ready"]:
        choose("settings")
    elif screen == "report":
        if key in [KEY_ENTER,KEY_ESCAPE,KEY_A]:
            choose("back")
    elif screen == "forget":
        if key in [KEY_ESCAPE,KEY_Y]:
            choose("yes" if key == KEY_Y else "back")
    elif screen == "settings":
        var keys := [KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP,KEY_M,KEY_ESCAPE,KEY_D,KEY_X,KEY_C,KEY_K,KEY_V]
        if key in keys:
            choose(["music_down","music_up","effects_down","effects_up","motion","back","difficulty","forget","subtitles","cutscene","scale"][keys.find(key)])
    elif screen == "menu":
        if key == KEY_UP or key == KEY_DOWN:
            menu_index = posmod(menu_index + (1 if key == KEY_DOWN else -1), MODES.size())
            refresh()
        elif key >= KEY_1 and key <= KEY_4:
            choose(["roulette","quick","endless","standard"][key - KEY_1])
        elif key == KEY_R:
            choose("roulette")
        elif key == KEY_ENTER:
            choose(MODES[menu_index])
        elif key == KEY_ESCAPE:
            choose("quit")
    elif screen == "ready":
        if key in [KEY_ENTER, KEY_SPACE]:
            choose("start")
        elif key == KEY_ESCAPE:
            choose("back")
    elif screen in ["intro","story","ending"]:
        if key in [KEY_ENTER, KEY_SPACE]:
            choose("skip")
        elif key == KEY_ESCAPE:
            choose("back")
    elif screen == "play":
        var keys := [KEY_Q, KEY_W, KEY_E, KEY_I, KEY_O, KEY_P]
        if key == KEY_F:
            choose("redirect")
        elif key in keys:
            choose("pick%d" % keys.find(key))
        elif key in [KEY_SPACE, KEY_ENTER]:
            choose("lock")
        elif key in [KEY_LEFT, KEY_A]:
            choose("left")
        elif key in [KEY_RIGHT, KEY_D]:
            choose("right")
        elif key == KEY_ESCAPE:
            choose("leave_online" if online.active else "pause")
    elif screen.begins_with("online_") and key == KEY_ESCAPE:
        choose("leave_online")
    elif screen == "paused":
        if key in [KEY_ESCAPE, KEY_ENTER]:
            choose("resume")
        elif key == KEY_F:
            choose("finish")
        elif key == KEY_X:
            choose("discard")
    elif screen == "confirm":
        if key == KEY_ESCAPE:
            choose("back")
        elif key == KEY_Y:
            choose("yes")
    elif screen == "complete":
        if key == KEY_A:
            choose("report")
        elif key == KEY_ENTER:
            choose("again")
        elif key == KEY_ESCAPE:
            choose("menu")


func _notification(what: int) -> void:
    if not is_node_ready():
        return
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        focused = false
        if screen in ["intro","story","ending"]:
            sound.freeze(true)
        pause_match()
    elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
        focused = true
        last_cinematic_tick = 0
        if screen in ["intro","story","ending"]:
            sound.freeze(false)
    elif what == NOTIFICATION_WM_CLOSE_REQUEST:
        if view.state == null or screen in ["complete","report","ending"]:
            get_tree().quit()
        else:
            pause_match()
            if screen == "paused":
                choose("discard")


func process_rooms() -> void:
    for message in online.poll():
        match message.type:
            "lobby":
                online.lobby = message
                online.status = ""
                screen = "online_lobby"
                refresh()
            "error":
                online.status = message.message
                refresh()
            "room_closed":
                leave_online(message.message)
            "intro":
                online.active = true
                online.seat = int(message.seat)
                online.duration = int(message.durationMs)
                online.intro_end = Time.get_ticks_msec()+online.duration
                mode = message.mode
                screen = "online_intro"
                if mediator == null:
                    mediator = preload("res://mediator.gd").new()
                    room.add_child(mediator)
                    mediator.build(room)
                mediator.reset(room,online.seat)
                mediator.case_prop.hide()
                room.end_story()
                room.occupant.set_rival(true)
                sound.enter("online_intro")
                refresh()
            "locked":
                online.locked_revision = int(message.revision)
                if online.active and view.revision == online.locked_revision:
                    view.state.locked = true
                    refresh()
            "view":
                accept_online_view(online.perspective(message.view))


func accept_online_view(next: Dictionary) -> void:
    var first := screen == "online_intro"
    var changed: bool = first or next.revision != view.revision
    var round_changed: bool = first or view.state == null or next.state.round != view.state.round
    view = next
    view.state.locked = view.revision == online.locked_revision
    if not changed:
        return
    if round_changed:
        draft = ["",""]
    if first:
        room.end_story()
    if view.state.phase == "complete":
        payout_started = Time.get_ticks_msec()
        screen = "online_payout"
    else:
        screen = "play"
    sound.enter(view.state.phase,view.state,mode == "roulette")
    refresh()


func leave_online(message := "") -> void:
    online.leave()
    room.occupant.set_rival(false)
    online.status = message
    view = encounter.snapshot()
    mode = "roulette"
    screen = "menu" if message.is_empty() else "online_entry"
    sound.enter("menu")
    room.end_story()
    refresh()
