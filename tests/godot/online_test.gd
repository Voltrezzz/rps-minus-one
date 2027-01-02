extends SceneTree

var host
var guest
var failed := false


func _initialize() -> void:
    run.call_deferred()


func check(condition: bool, message: String) -> void:
    if not condition:
        failed = true
        push_error(message)


func wait_for(app, target: String, limit_ms: int) -> bool:
    var until := Time.get_ticks_msec()+limit_ms
    while Time.get_ticks_msec() < until:
        if app.screen == target or (app.screen == "play" and app.view.state.phase == target):
            return true
        await process_frame
    check(false,"Expected "+target+", received "+app.screen)
    return false


func run() -> void:
    var scene := preload("res://main.tscn")
    host = scene.instantiate()
    guest = scene.instantiate()
    root.add_child(host)
    root.add_child(guest)
    host.choose("multiplayer")
    host.ui.controls.player_name.text = "Ada"
    host.choose("create_online")
    if not await wait_for(host,"online_lobby",5000):
        quit(1)
        return
    check(host.ui.controls.online_start.disabled,"Host must wait for a guest.")
    check(not host.ui.controls.has("player_name"),"Name entry stays on the multiplayer menu.")
    check(host.ui.get_node("Player1").text == "Ada","Player one shows the name entered by the host.")
    check(host.ui.get_node("Player2").text == "Waiting for a player","Empty second seat.")
    guest.choose("multiplayer")
    guest.ui.controls.player_name.text = "Sam"
    guest.ui.controls.room_code.text = host.online.lobby.code
    guest.choose("join_online")
    if not await wait_for(guest,"online_lobby",5000):
        quit(1)
        return
    check(guest.online.lobby.names == ["Ada","Sam"],"Both player names.")
    check(not guest.ui.controls.has("online_start"),"Only the host can start.")
    check(not guest.ui.controls.has("online_mode_quick"),"The guest sees read-only match settings.")
    check(guest.ui.get_node("Player1").text == "Ada" and guest.ui.get_node("Player2").text == "Sam",
        "Both clients see the host first and the guest second.")
    check(not host.ui.controls.online_start.disabled,"A second seat enables Start match.")
    guest.online.send({"action":"start"})
    await create_timer(.2).timeout
    check(host.screen == "online_lobby","Guest start rejected by server.")
    host.ui.controls.online_mode_standard.pressed.emit()
    await create_timer(.25).timeout
    check(guest.online.lobby.mode == "standard","Rules synchronized.")
    host.choose("online_start")
    if not await wait_for(guest,"online_intro",4000) or not await wait_for(host,"selecting",10000):
        quit(1)
        return
    check(host.online.seat == 0 and guest.online.seat == 1,"Opposite perspectives.")
    for round_index in 5:
        if not await wait_for(host,"selecting",5000):
            break
        check(host.view.state.pairs == null and guest.view.state.pairs == null,"Selections hidden.")
        host.choose("pick0")
        host.choose("pick3")
        host.choose("lock")
        if round_index == 0:
            await create_timer(.2).timeout
            check(host.view.state.get("locked", false) and guest.view.state.pairs == null,"One locked pair remains hidden.")
        guest.choose("pick2")
        guest.choose("pick5")
        guest.choose("lock")
        if not await wait_for(host,"withdrawing",5000):
            break
        check(host.view.state.pairs[0] == ["rock","rock"] and guest.view.state.pairs[0] == ["scissors","scissors"],"Local hands first.")
        host.choose("left")
        guest.choose("right")
        if not await wait_for(host,"resolved",4000):
            break
        check(host.view.state.result.outcome == "win" and guest.view.state.result.outcome == "loss","Mirrored winner.")
    if await wait_for(host,"online_result",8500):
        check(host.view.state.winner == "you" and guest.view.state.winner == "opponent","Shared prize result.")
    if not failed:
        print("ONLINE_MATCH_COMPLETE")
    quit(1 if failed else 0)
