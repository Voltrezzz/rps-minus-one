extends SceneTree
## Uses isolated user data in check_session.py. Optional captures exercise the
## same native decisions through a real display driver.
var app
var checks := 0
var failed := false
var directory := ""


func check(condition: bool, reason: String) -> void:
    checks += 1
    if not condition:
        failed = true
        push_error(reason)


func capture(label: String) -> void:
    if directory.is_empty():
        return
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    check(image.save_png(directory.path_join(label+".png")) == OK,"capture "+label)


func wait_phase(phase: String) -> void:
    var deadline := Time.get_ticks_msec()+5000
    while app.view.state.phase != phase and Time.get_ticks_msec() < deadline:
        await process_frame
    check(app.view.state.phase == phase,"Expected "+phase)


func play_round() -> void:
    app.choose("pick0")
    app.choose("pick5")
    app.choose("lock")
    await wait_phase("withdrawing")
    app.choose("left")
    await wait_phase("resolved")


func write_test(path: String, data: String) -> void:
    var file := FileAccess.open(path,FileAccess.WRITE)
    file.store_string(data)
    file.close()


func _initialize() -> void:
    run.call_deferred()


func run() -> void:
    if OS.get_cmdline_user_args().size() == 1:
        directory = OS.get_cmdline_user_args()[0]
        DirAccess.make_dir_recursive_absolute(directory)
    app = load("res://main.tscn").instantiate()
    root.add_child(app)
    var store = app.memory
    store.path = "user://test-memory-"+str(Time.get_ticks_usec())
    var target = app.encounter
    check(target.forget(),"Test baseline")
    var initial: String = target.memory_text()
    var difficulty: String = app.profile.difficulty
    var record: int = app.profile.best
    var bad := {"action":"start","mode":"quick","difficulty":"oracle",
        "generation":app.view.generation,"revision":app.view.revision}
    check(target.execute(bad) == "invalid_difficulty","Reject unknown policy")
    app.choose("settings")
    for i in 4:
        app.choose("difficulty")
        var preferences = load("res://profile.gd").new()
        preferences.read()
        check(preferences.difficulty == app.profile.difficulty,"Saved difficulty")
    check(app.profile.difficulty == difficulty,"Difficulty cycle")
    for i in 4:
        if app.profile.difficulty != "expert":
            app.choose("difficulty")
    await capture("settings")
    app.choose("back")
    app.choose("endless")
    app.choose("skip")
    app.choose("start")
    check(not target.forget() and target.restore_memory(initial) == "busy","Reject replacement mid-game")
    check(target.memory_text().is_empty() and target.report().is_empty(),"Live model inaccessible")
    await play_round()
    app.choose("pause")
    app.choose("settings")
    app.choose("difficulty")
    app.choose("forget")
    check(app.screen == "settings" and app.profile.difficulty == "expert","Freeze live policy")
    app.choose("back")
    app.choose("discard")
    app.choose("yes")
    check(target.memory_text() == initial and not FileAccess.file_exists(store.path),"Discard rolls back")
    app.choose("endless")
    app.choose("skip")
    app.choose("start")
    for i in 3:
        await play_round()
        if i < 2:
            await wait_phase("selecting")
    check(app.room.reacting and app.reactions.pair_run == 3,"Three confirmed repeats")
    check((app.ui.subtitle != null) == app.profile.subtitles,"Subtitle preference")
    await capture("reaction")
    app.choose("pause")
    app.choose("finish")
    var report: Dictionary = target.report()
    check(report.prior.rounds == 0 and report.current.rounds == 3,"Prior and current separated")
    check(report.current.pairs[2] == 3 and report.current.sides == [0,3],"Manual observations")
    check(report.current.pairTrials == 3 and report.current.sideTrials == 3,"Prediction coverage")
    var saved: String = target.memory_text()
    app.choose("report")
    check(app.screen == "report" and app.ui.controls.has("back"),"Post-match analysis")
    await capture("report")
    app.choose("back")
    app.choose("menu")
    check(target.memory_text() == saved and target.report().sessions == 1,"No double count")
    var blocked = load("res://memory_store.gd").new()
    blocked.path = store.path+"/blocked"
    check(not blocked.save(target) and target.memory_text() == saved,"Unwritable path retains model")
    var restarted := MinusOneEncounter.new()
    store.restore(restarted)
    check(restarted.memory_text() == saved and restarted.report().prior.rounds == 3,"Restart")
    write_test(store.path,"MINUSONE 1 1 0\ntruncated")
    var recovered := MinusOneEncounter.new()
    store.restore(recovered)
    check(recovered.memory_text() == saved and store.status.contains("Recovered"),"Backup recovery")
    write_test(store.path+".bak","corrupt")
    var clean := MinusOneEncounter.new()
    store.restore(clean)
    check(clean.memory_text() == initial and store.status.contains("Damaged"),"Corrupt both")
    write_test(store.path+".tmp",saved)
    store.restore(clean)
    check(clean.memory_text() == saved,"Interrupted swap")
    check(store.save(clean) and FileAccess.get_file_as_string(store.path+".bak") == saved,"Repair backup")
    write_test(store.path,"MINUSONE 2 1 0\n")
    store.restore(clean)
    check(store.protected_file and not store.save(clean),"Unknown version is read only")
    check(FileAccess.get_file_as_string(store.path) == "MINUSONE 2 1 0\n","Preserve future version")
    app.choose("settings")
    app.choose("forget")
    app.choose("back")
    check(target.memory_text() == saved,"Cancel reset")
    app.choose("forget")
    app.choose("yes")
    check(target.memory_text() == initial and app.profile.best == record,"Reset keeps record")
    for suffix in ["",".bak",".tmp",".bak.tmp"]:
        check(not FileAccess.file_exists(store.path+suffix),"Remove "+suffix)
    for i in 4:
        if app.profile.difficulty != difficulty:
            app.choose("difficulty")
    app.choose("back")
    print("MEMORY_CHECKS ",checks)
    quit(1 if failed else 0)
