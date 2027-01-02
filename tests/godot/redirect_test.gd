extends SceneTree
# Integration pass with an unseeded production encounter. Either ending is valid.
func _initialize() -> void:
    run.call_deferred()


func run() -> void:
    var game = load("res://main.tscn").instantiate()
    root.add_child(game)
    var limit := Time.get_ticks_msec()+150000
    var redirected := false
    var counter := false
    var initial := []
    while Time.get_ticks_msec()<limit:
        await process_frame
        if game.screen == "menu":
            game.choose("roulette")
            game.choose("skip")
            game.choose("start")
        var state: Dictionary = game.view.state
        match state.phase:
            "selecting":
                game.choose("pick0")
                game.choose("pick3")
                game.choose("lock")
            "withdrawing":
                game.choose("right")
            "aim":
                assert(game.ui.controls.has("redirect") == (state.shooter == 0))
                if state.shooter == 0:
                    initial = state.chambers.duplicate()
                    game.ui.controls.redirect.pressed.emit()
                    assert(game.view.state.phase == "redirect")
                    redirected = true
            "redirect":
                assert(state.chambers == initial and state.victim == -1)
            "retaliate":
                assert(redirected and game.room.spare.visible)
                counter = true
            "complete":
                if game.screen == "ending":
                    assert(state.winner == "opponent" and game.room.ward.visible)
                    continue
                assert(game.screen == "complete")
                if not redirected:
                    game.choose("menu")
                    continue
                assert(state.redirected and state.victim == (0 if counter else 1))
                assert(state.winner == ("opponent" if counter else "you"))
                assert(state.chambers == [initial[0]-1,initial[1]])
                print("REDIRECT_COMPLETE ",JSON.stringify(state))
                quit()
                return
    quit(1)
