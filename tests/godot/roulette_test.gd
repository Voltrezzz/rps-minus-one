extends SceneTree
## Real-time integration pass against a random opponent. Run with isolated user data.
var app
var failed := false


func _initialize() -> void:
    run.call_deferred()


func require(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error(message)


func run() -> void:
    app = load("res://main.tscn").instantiate()
    root.add_child(app)
    var best: int = app.profile.best
    app.choose("roulette")
    app.choose("skip")
    app.choose("start")
    var last := ""
    var remaining := [6,6]
    var loser := -1
    var stop := Time.get_ticks_msec()+220000
    while not failed and app.screen != "complete" and Time.get_ticks_msec() < stop:
        await process_frame
        if app.screen != "play":
            continue
        var s: Dictionary = app.view.state
        if s.phase == last:
            continue
        last = s.phase
        print(s.round," ",last," ",s.chambers)
        match last:
            "selecting":
                require(s.pairs == null and s.result == null,"Hidden hands")
                app.choose("pick0")
                app.choose("pick5")
                app.choose("lock")
            "withdrawing":
                app.choose("left")
            "resolved":
                for side in 2:
                    if s.removed[side]:
                        require(s.drawStreak == 3 and remaining[side] > 1,"Draw penalty")
                        remaining[side] -= 1
                loser = {"win":1,"loss":0,"draw":-1}[s.result.outcome]
            "aim":
                require(loser >= 0 and s.shooter == loser,"Wrong side")
                app.choose("pause")
                app.choose("resume")
            "impact","blank":
                require(s.shooter == loser and loser >= 0,"Wrong shooter")
                remaining[loser] -= 1
                require(last == "impact" or remaining[loser] > 0,"Empty cylinder")
            "transition":
                require(s.shooter == -1,"Shooter left active")
        require(s.chambers == remaining,"Chambers changed unexpectedly")
    if failed or app.screen != "complete":
        quit(1)
        return
    var summary: Dictionary = app.view.state
    require(last == "impact" and summary.winner == ("you" if loser == 1 else "opponent"),"Winner")
    var saved = load("res://profile.gd").new()
    saved.read()
    require(saved.best == maxi(best,summary.score.you),"Record after restart")
    app.choose("again")
    require(app.screen == "story","Replay setup")
    app.choose("skip")
    app.choose("start")
    require(app.view.state.chambers == [6,6],"Reset only on new game")
    print("ROULETTE_COMPLETE ",JSON.stringify(summary)," best ",saved.best)
    quit(1 if failed else 0)
