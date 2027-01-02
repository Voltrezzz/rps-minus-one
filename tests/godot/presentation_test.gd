extends SceneTree

var checks := 0
var failed := false


func check(value: bool, reason: String) -> void:
    checks += 1
    if not value:
        failed = true
        push_error(reason)


func _initialize() -> void:
    run.call_deferred()


func patterns() -> void:
    var streak = preload("res://reactions.gd").new()
    var state := {"phase":"resolved","round":1,"pairs":[["rock","rock"]],
            "result":{"withdrawn":["left"]}}
    for turn in range(1,10):
        streak.begin_round()
        streak.manual_pair = true
        streak.manual_side = true
        state.round = turn
        state.phase = "final_reveal"
        streak.resolve(state)
        check(streak.line == "" and streak.pair_run == turn-1,"Early reaction")
        state.phase = "resolved"
        streak.resolve(state)
        streak.resolve(state)
        check(streak.pair_run == turn and streak.side_run == turn,"Repeated snapshot")
        check((not streak.line.is_empty()) == (turn in [3,8]),"Evidence and cooldown")
    streak = preload("res://reactions.gd").new()
    for turn in range(1,5):
        streak.begin_round()
        state.round = turn
        streak.manual_pair = turn != 2
        streak.manual_side = true
        streak.resolve(state)
    check(streak.pair_run == 2 and streak.side_run == 4 and "right" in streak.line,"Independent evidence")


func aimed_at(gun: Node3D, point: Vector3) -> bool:
    var muzzle := gun.to_global(Vector3(0,.08,-.262))
    return (-gun.global_basis.z).dot(muzzle.direction_to(point)) > .9999


func multiplayer_poses(room) -> void:
    var mediator = preload("res://mediator.gd").new()
    room.add_child(mediator)
    mediator.build(room)
    room.roulette = true
    for seat in 2:
        mediator.reset(room,seat)
        mediator.intro(room,.55)
        var center: Vector3 = mediator.actor.to_global(mediator.HIP)
        check(absf(center.x) > 1.18 and absf(center.z) < .001,"Referee clears table at midpoint")
        check(not room.injector.visible,"No injection in online intro")
        for target in 2:
            var session = MinusOneOnlineMatch.new()
            session.start("shared")
            var sample = session.snapshot()
            var state = sample.state
            state.shooter = target
            state.phase = "aim"
            sample.remainingMs = 0
            room.shared = true
            room.present("play",sample,[])
            room.update_table(.1,"play",sample)
            mediator.during_match(room,state,1.)
            var goal := Vector3(0,.71,1.4) if target == 0 else Vector3(0,.56,-1.015)
            check(aimed_at(mediator.prop,goal),"Referee aims at losing seat")
            check(not room.guns[0].visible and not room.guns[1].visible,"Shared hides personal weapons")
            room.shared = false
            state.mode = "roulette"
            state.phase = "redirect"
            state.redirected = true
            room.present("play",sample,[])
            for progress in [.5,1.]:
                sample.remainingMs = sample.durationMs*(1-progress)
                room.update_table(.1,"play",sample)
                mediator.during_match(room,state,progress)
            check(aimed_at(room.guns[target],mediator.wound.global_position),"Redirect lines up with X")
            state.phase = "impact"
            state.mediatorHit = true
            mediator.during_match(room,state,.6)
            check(room.stream.visible and mediator.wound.visible and mediator.actor.head.global_position.y < 0,
                "Mediator falls below tabletop on a live redirect")
    mediator.free()


func run() -> void:
    patterns()
    var app = load("res://main.tscn").instantiate()
    root.add_child(app)
    var room = app.room
    var sound = app.sound
    for key in sound.LOOPS:
        check(sound.sources[key] is AudioStreamPlayer3D,"Positional source")
    app.choose("roulette")
    check(app.screen == "story","Roulette story")
    check(room.story_time < 0 and not app.ui.controls.skip.visible,"Black lead-in")
    check(room.lens.get_shader_parameter("awake") == 0.0,"Eyelids closed")
    sound.advance(.1,.1)
    check(sound.sources.table.stream == sound.CUES.approach,"Footsteps")
    sound.advance(.1,1.92)
    check(absf(sound.CUES.approach.get_length()-sound.LEAD)<.01,"Approach spans blackout")
    var prior_rotation := Quaternion.IDENTITY
    for frame in range(301):
        room.story_time = frame/60.0
        room.story_frame(1./60)
        var rotation: Quaternion = room.hands[3].quaternion
        check(frame == 0 or prior_rotation.angle_to(rotation)<.15,"Continuous injection wrist")
        check(room.sleeves[3].scale.y < .39,"No forearm stretching")
        if room.injector.visible:
            var palm: Vector3 = room.hands[3].transform * Vector3(0,-.030,-.073)
            var grip: Vector3 = room.injector.transform * Vector3(0,.114,0)
            check(palm.distance_to(grip)<.001,"Syringe stays in the palm")
        prior_rotation = rotation
    room.story_time = 4.4
    room.story_frame(.25)
    check(room.injector.visible and room.rope.visible,"Story props")
    app.start_setup()
    check(not room.injector.visible and room.rope.visible and room.rope.get_parent() == room,"Keep torso restraint after injection")
    app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    var initial: float = app.opening
    await create_timer(.1).timeout
    check(sound.frozen and app.opening == initial and room.setup_time == 0,"Freeze intro")
    app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    await create_timer(.28).timeout
    check(room.lamp.light_energy < .1 and app.view.state == null,"Dark introduction")
    await create_timer(1.44).timeout
    check(sound.sources.near.stream == sound.CUES.spin and sound.sources.far.stream == sound.CUES.spin,"Two setup sounds")
    check(room.lamp.light_energy > .85 and app.view.state == null,"Power before match")
    check(sound.sources.voice.stream == sound.CUES.win,"Offer voiced")
    sound.advance(.1,5.0)
    check(sound.sources.voice.stream == sound.CUES.lose,"Threat voiced")
    app.choose("back")
    check(app.screen == "menu" and sound.agenda.is_empty(),"Intro cancel")
    app.choose("settings")
    var original: bool = app.profile.subtitles
    app.choose("subtitles")
    var saved = load("res://profile.gd").new()
    saved.read()
    check(saved.subtitles != original,"Saved subtitle option")
    app.choose("subtitles")
    var reduced: bool = app.profile.reduced
    if not reduced:
        app.choose("motion")
    app.choose("back")
    app.choose("endless")
    await create_timer(.35).timeout
    var fixed: Transform3D = room.camera.transform
    await create_timer(2.17).timeout
    check(fixed.is_equal_approx(room.camera.transform),"Reduced motion holds seated view")
    check(room.hands[2].position.y > .2 and room.hands[3].pose == "rest","Neutral raised hands")
    check(app.encounter.snapshot().state == null,"Intro consumes no time")
    var limit := Time.get_ticks_msec()+2000
    while app.screen == "intro" and Time.get_ticks_msec() < limit:
        await process_frame
    check(app.screen == "ready" and app.view.state == null,"Untimed intermission")
    app.choose("start")
    check(app.screen == "play" and app.view.remainingMs > 9700,"Natural start")
    app.ui.update_clock(3100)
    check(app.ui.warning.text == "","No early warning")
    app.ui.update_clock(2700)
    check(app.ui.warning.text == "03 s","Out-of-view timer fallback")
    app.choose("pause")
    var held: float = sound.elapsed
    sound.advance(.4)
    check(sound.frozen and sound.elapsed == held,"Paused scheduler")
    app.choose("discard")
    app.choose("yes")
    if not reduced:
        app.choose("settings")
        app.choose("motion")
        app.choose("back")
    sound.enter("revealing")
    sound.advance(.2)
    check(sound.cursor == 0 and sound.bed == 0,"Silence before movement")
    sound.advance(.1)
    check(sound.cursor == 1 and sound.sources.far.stream == sound.CUES.cloth,"Reveal cue once")
    sound.enter("aim",{"shooter":1})
    check(sound.sources.prop.position == sound.FAR and sound.sources.prop.stream == sound.CUES.aim,"Raised far prop")
    sound.enter("blank",{"shooter":0})
    check(sound.sources.prop.position == sound.NEAR and sound.sources.prop.stream == sound.CUES.blank,"Near blank")
    app.choose("settings")
    app.choose("cutscene")
    saved.read()
    check(saved.skip_story,"Skip saved")
    app.choose("back")
    app.choose("roulette")
    check(app.screen == "ready" and app.view.state == null,"Skip leaves clock stopped")
    app.choose("start")
    var sample: Dictionary = app.view.duplicate(true)
    sample.state.phase = "aim"
    sample.durationMs = 2500
    room.present("play",sample,[])
    for actor in [0,1]:
        sample.state.shooter = actor
        for remaining in [1250,220]:
            sample.remainingMs = remaining
            room.update_table(.1,"play",sample)
            var palm: Vector3 = room.hands[actor*2+1].transform * Vector3(0,-.030,-.073)
            var handle: Vector3 = room.guns[actor].transform * Vector3(0,.012,0)
            check(palm.distance_to(handle)<.001,"Grip stays on handle")
    sound.enter("blank",{"shooter":0})
    sound.advance(.18)
    check(sound.sources.near.stream == sound.CUES.heartbeat,"Heartbeat after surviving")
    sound.enter("blank",{"shooter":1})
    check(not sound.agenda.any(func(event): return event[2] == "heartbeat"),"No opponent heartbeat")
    sample.state.phase = "blank"
    sample.state.shooter = 0
    sample.remainingMs = 2310
    room.reduced = false
    room.update_table(.1,"play",sample)
    check(room.lens.get_shader_parameter("pulse")>0,"Brief concussion")
    room.reduced = true
    room.update_table(.1,"play",sample)
    check(room.lens.get_shader_parameter("pulse")==0,"Reduced motion suppresses concussion")
    sample.state.redirected = true
    sample.state.phase = "redirect"
    room.present("play",sample,[])
    for phase in ["redirect","retaliate"]:
        sample.state.phase = phase
        for step in range(11):
            sample.remainingMs = (10-step)*250
            room.update_table(.1,"play",sample)
            check(room.hands[1].transform.is_finite() and room.hands[3].transform.is_finite(),"Arm continuity")
    check(room.spare.visible and room.spare.position.y > .3,"Concealed prop drawn")
    sample.state.phase = "impact"
    sample.state.victim = 1
    sample.remainingMs = 950
    room.update_table(.1,"play",sample)
    check(room.wound.visible and room.stream.visible and room.occupant.rotation.x < -.2,"Redirected hit reclines in seat")
    room.present("menu",{"state":null},[])
    check(not room.wound.visible and not room.stream.visible,"Clear hit on exit")
    app.start_ending()
    check(room.ward.visible and app.screen == "ending","Stretcher")
    app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    app._process(.3)
    check(app.ending_time == 0 and sound.frozen,"Ward freezes with focus")
    app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    app._process(2.25)
    check(sound.sources.voice.stream == sound.CUES.thanks,"Thanks")
    app.last_cinematic_tick -= 4000
    app._process(.05)
    check(sound.sources.voice.stream == sound.CUES.dreams,"Good night")
    app.last_cinematic_tick -= 3220
    app._process(.05)
    check(sound.sources.near.stream == sound.CUES.swish and room.lens.get_shader_parameter("trauma") > 0,"Cut and fade")
    app.choose("skip")
    check(app.screen == "complete" and not room.ward.visible,"Return to results")
    multiplayer_poses(room)
    print("PRESENTATION_CHECKS ",checks)
    quit(1 if failed else 0)
