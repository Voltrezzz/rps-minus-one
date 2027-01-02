extends RefCounted

const MODES := ["roulette","standard","quick","shared"]
const PeerRoom = preload("res://peer_room.gd")
var browser_room: PeerRoom
var socket: WebSocketPeer
var pending: Dictionary
var lobby: Dictionary
var player_name := ""
var room_code := ""
var status := ""
var seat := 0
var intro_end := 0
var duration := 0
var locked_revision := -1
var view_time := 0
var active := false


func endpoint() -> String:
    if OS.has_feature("web"):
        return str(ProjectSettings.get_setting("multiplayer/server_url", ""))
    var configured := OS.get_environment("MINUS_ONE_SERVER")
    return configured if not configured.is_empty() else "ws://127.0.0.1:8787"


func connect_room(action: String) -> bool:
    if player_name.strip_edges().is_empty():
        status = "Enter your display name."
        return false
    var url := endpoint()
    pending = {"action":action, "name":player_name, "code":room_code}
    if url.is_empty() and OS.has_feature("web"):
        if action == "join" and room_code.strip_edges().length() != 6:
            status = "Enter the six-character room code."
            return false
        if browser_room:
            browser_room.close()
        browser_room = PeerRoom.new()
        if not browser_room.begin(pending):
            browser_room = null
            status = "Room connection unavailable. Reload the game and retry."
            return false
        return true
    if socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
        send(pending)
        pending = {}
        return true
    socket = WebSocketPeer.new()
    socket.inbound_buffer_size = 32768
    if socket.connect_to_url(url) != OK:
        socket = null
        status = "Could not connect to the room server."
        return false
    return true


func send(message: Dictionary) -> void:
    if browser_room:
        browser_room.send(message)
        return
    if socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
        socket.send_text(JSON.stringify(message))


func poll() -> Array:
    if browser_room:
        return browser_room.poll()
    var messages: Array = []
    if socket == null:
        return messages
    socket.poll()
    match socket.get_ready_state():
        WebSocketPeer.STATE_OPEN:
            if not pending.is_empty():
                send(pending)
                pending = {}
            while socket.get_available_packet_count():
                var data: Variant = JSON.parse_string(socket.get_packet().get_string_from_utf8())
                if data is Dictionary:
                    messages.append(data)
        WebSocketPeer.STATE_CLOSED:
            socket = null
            messages.append({"type":"room_closed","message":"Connection to the room server ended."})
    return messages


func leave() -> void:
    if browser_room:
        browser_room.close()
        browser_room = null
    if socket:
        send({"action":"leave"})
        socket.close()
        socket = null
    active = false
    pending = {}
    lobby = {}
    status = ""
    locked_revision = -1


func perspective(view: Dictionary) -> Dictionary:
    var s: Dictionary = view.state
    if seat == 1:
        for key in ["pairs","chambers","removed"]:
            if s.get(key) != null:
                s[key].reverse()
        var score: Variant = s.score.you
        s.score.you = s.score.opponent
        s.score.opponent = score
        for key in ["shooter","victim"]:
            if s.get(key,-1) >= 0:
                s[key] = 1 - int(s[key])
        if s.result != null:
            s.result.withdrawn.reverse()
            s.result.remaining.reverse()
            s.result.outcome = {"win":"loss","loss":"win","draw":"draw"}[s.result.outcome]
        if s.winner in ["you","opponent"]:
            s.winner = "opponent" if s.winner == "you" else "you"
    s.rivalName = lobby.names[1-seat] if lobby.get("names", []).size() == 2 else "Opponent"
    return view
