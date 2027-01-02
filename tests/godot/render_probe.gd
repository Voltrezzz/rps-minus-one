extends SceneTree

# Run under a real display driver. Pass -- /absolute/output/directory low|high [frames].
var app
var directory: String
var quality: String
var requested := 35


func _initialize() -> void:
    run.call_deferred()


func fail(message: String) -> bool:
    push_error("Render probe: " + message)
    quit(1)
    return false


func stage() -> String:
    return app.view.state.phase if app.screen == "play" else app.screen


func wait_for(previous: String, expected: String) -> bool:
    var limit := Time.get_ticks_msec() + 4000
    while stage() == previous and Time.get_ticks_msec() < limit:
        await RenderingServer.frame_post_draw
    if stage() != expected:
        return fail("Expected %s, got %s" % [expected, stage()])
    return true


func capture(label: String, expected: String) -> bool:
    if stage() != expected:
        return fail("Cannot capture %s during %s" % [label, stage()])
    var image := root.get_texture().get_image()
    var path := directory.path_join(label + ".png")
    if image == null or image.is_empty() or image.save_png(path) != OK:
        return fail("Failed to save " + path)
    print("CAPTURE ", path, " ", image.get_size())
    return true


func check_framing() -> bool:
    var camera: Camera3D = app.room.camera
    if root.get_camera_3d() != camera or app.room.hands.size() != 4 or app.room.board.visible:
        return fail("Expected the room camera, four hands and no points board")
    if not camera.is_position_in_frustum(app.room.clock.global_position):
        return fail("Clock out of view")
    for hand in app.room.hands:
        if stage() == "selecting" and app.room.hands.find(hand) < 2:
            if hand.visible:
                return fail("Draft exposed")
            continue
        if not hand.is_visible_in_tree() or not camera.is_position_in_frustum(hand.global_position):
            return fail("Wrist out of view at %s" % hand.global_position)
    return true


func measure() -> bool:
    var frames: Array[float] = []
    var calls := 0.0
    var primitives := 0.0
    var start := Time.get_ticks_usec()
    var previous := start
    # Keep enough time for a slow software renderer to submit the draft.
    while frames.size() < requested and previous - start < 5000000 and app.view.remainingMs > 3000:
        await RenderingServer.frame_post_draw
        var now := Time.get_ticks_usec()
        if stage() != "selecting":
            return fail("Unexpected phase while measuring: " + stage())
        frames.append((now - previous) / 1000.0)
        previous = now
        calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
        primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)

    var count := frames.size()
    if count == 0 or previous == start:
        return fail("No render samples in the selection window")
    frames.sort()
    var video := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
    var memory := Performance.get_monitor(Performance.MEMORY_STATIC)
    var viewport := root.get_viewport_rid()
    var cpu := RenderingServer.viewport_get_measured_render_time_cpu(viewport)
    var gpu := RenderingServer.viewport_get_measured_render_time_gpu(viewport)
    var report := {
        "quality": quality, "adapter": RenderingServer.get_video_adapter_name(),
        "renderer": RenderingServer.get_current_rendering_method(),
        "width": root.size.x, "height": root.size.y,
        "requested": requested, "samples": count, "elapsed_ms": (previous - start) / 1000.0,
        "fps": count * 1000000.0 / (previous - start),
        "median_ms": (frames[floori((count - 1) * 0.5)] + frames[floori(count * 0.5)]) * 0.5,
        "p95_ms": frames[ceili(count * 0.95) - 1],
        "draw_calls_mean": calls / count, "primitives_mean": primitives / count,
        "static_bytes": memory if memory > 0 else null,
        "video_bytes": video if video > 0 else null,
        "last_render_cpu_ms": cpu if cpu > 0 else null,
        "last_render_gpu_ms": gpu if gpu > 0 else null,
        "process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
        "since_launch_ms": Time.get_ticks_msec()
    }
    print("RENDER_PROBE ", JSON.stringify(report))
    return true


func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() == 3:
        requested = args[2].to_int() if args[2].is_valid_int() else 0
    if args.size() not in [2, 3] or requested < 1 or not args[0].is_absolute_path() or args[1] not in ["low", "high"]:
        fail("Usage: -- /absolute/output/directory low|high [frames]")
        return
    if DisplayServer.get_name() == "headless":
        fail("Use a display driver, for example X11 under Xvfb")
        return
    directory = args[0]
    quality = args[1]
    if DirAccess.make_dir_recursive_absolute(directory) != OK:
        fail("Cannot create " + directory)
        return
    RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
    app = load("res://main.tscn").instantiate()
    root.add_child(app)
    app.profile.graphics = quality
    app.apply_settings()
    for i in 6:
        await RenderingServer.frame_post_draw
    if not capture("menu", "menu"):
        return

    app.choose("settings")
    await RenderingServer.frame_post_draw
    if not capture("settings","settings"):
        return
    app.choose("back")
    app.choose("roulette")
    app.start_setup()
    while app.room.setup_time < 1.68:
        await RenderingServer.frame_post_draw
    if not capture("setup","intro"):
        return
    while app.room.setup_time < 3.9 and stage() == "intro":
        await RenderingServer.frame_post_draw
    if not capture("hands","intro"):
        return
    app.choose("skip")
    app.choose("start")
    app.choose("pick0")
    app.choose("pick5")
    for i in 4:
        await RenderingServer.frame_post_draw
        if stage() != "selecting":
            fail("Expected selection, got " + stage())
            return
        if app.view.remainingMs < 6000:
            break
    if not check_framing() or not capture("selection", "selecting"):
        return
    # Skip the readback and PNG encoding frame when measuring.
    await RenderingServer.frame_post_draw
    if not await measure():
        return

    app.choose("lock")
    if not await wait_for("revealing", "withdrawing"):
        return
    if not check_framing() or not capture("withdrawal", "withdrawing"):
        return
    app.choose("left")
    if not await wait_for("final_reveal", "resolved"):
        return
    if not capture("result", "resolved"):
        return
    if app.view.state.result.outcome != "draw":
        if not await wait_for("resolved","aim"):
            return
        while stage() == "aim" and app.view.remainingMs > 790:
            await RenderingServer.frame_post_draw
        if not capture("aim","aim"):
            return
        while stage() == "aim":
            await RenderingServer.frame_post_draw
        var shot := stage()
        if shot not in ["blank","impact"]:
            fail("Missing shot")
            return
        while stage() == shot and app.view.remainingMs > app.view.durationMs*0.68:
            await RenderingServer.frame_post_draw
        if not capture(shot,shot):
            return
        if shot == "impact":
            if not await wait_for("impact","ending" if app.view.state.victim == 0 else "complete"):
                return
            if app.screen == "ending":
                app.choose("skip")
            await create_timer(0.8).timeout
            await RenderingServer.frame_post_draw
            if not capture("end","complete"):
                return
    print("RENDER_COMPLETE ", quality)
    quit()
