extends RefCounted
## One authority per dedicated server or browser host.
signal outbound(recipient, message: Dictionary)
signal closed(recipient)

const INTRO_MS := 2100
const SYNC_MS := 500
const ROOM_TTL_MS := 900000
const MODES := ["roulette", "standard", "quick", "shared"]
const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
var peers: Dictionary = {}
var rooms: Dictionary = {}
var next_sync := 0


func register(socket, now: int) -> void:
    peers[socket] = {"code":"", "name":"", "since":now, "window":now, "count":0}


func tick(now: int) -> void:
    for code in rooms.keys():
        var room: Dictionary = rooms[code]
        if room.phase == "intro" and now >= room.start:
            room.phase = "play"
            room.match_game = MinusOneOnlineMatch.new()
            room.match_game.start(room.mode)
            publish_match(room, true)
        elif room.phase == "play":
            publish_match(room, now >= next_sync)
        elif now - int(room.touched) > ROOM_TTL_MS:
            shutdown_room(code, "Room expired.")
    if now >= next_sync:
        next_sync = now + SYNC_MS


func send(socket, message: Dictionary) -> void:
    outbound.emit(socket, message)


func fault(socket, message: String) -> void:
    send(socket, {"type":"error", "message":message})


func command(socket, request: Dictionary, now: int) -> void:
    var action: Variant = request.get("action")
    var peer: Dictionary = peers[socket]
    if action == "leave":
        close_peer(socket)
        return
    if peer.code.is_empty():
        if action == "create" or action == "join":
            enter_room(socket, request, now)
        return
    var room: Dictionary = rooms[peer.code]
    var seat: int = room.players.find(socket)
    if room.phase == "lobby":
        if seat != 0:
            fault(socket, "Only the host can configure or start the match.")
        elif action == "settings" and request.get("mode") in MODES:
            room.mode = request.mode
            room.touched = now
            publish_lobby(peer.code)
        elif action == "start" and room.players.size() == 2:
            room.phase = "intro"
            room.start = now + INTRO_MS
            for i in 2:
                send(room.players[i], {"type":"intro", "seat":i, "mode":room.mode, "durationMs":INTRO_MS})
        elif action == "start":
            fault(socket, "Waiting for a second player.")
    elif room.phase == "play" and action in ["draft","select","withdraw","redirect"]:
        if not integral(request.get("generation")) or not integral(request.get("revision")):
            return
        request.generation = int(request.generation)
        request.revision = int(request.revision)
        if action == "draft" and typeof(request.get("hand")) != TYPE_STRING:
            return
        if room.match_game.play(seat, request):
            if action in ["select","withdraw"]:
                send(socket, {"type":"locked","revision":request.revision})
            publish_match(room, false)


func integral(value: Variant) -> bool:
    return typeof(value) in [TYPE_INT,TYPE_FLOAT] and value >= 0 and value <= 2147483647 and floor(value) == value


func enter_room(socket, request: Dictionary, now: int) -> void:
    var name_value: Variant = request.get("name")
    if typeof(name_value) != TYPE_STRING:
        fault(socket, "Enter a display name.")
        return
    var name_text: String = name_value.strip_edges()
    if name_text.length() < 1 or name_text.length() > 20 or name_text.contains("\n") or name_text.contains("\r"):
        fault(socket, "Enter a name of 1–20 characters on one line.")
        return
    var code: String
    if request.action == "create":
        if rooms.size() >= 64:
            fault(socket, "The server is full.")
            return
        while code.is_empty() or rooms.has(code):
            code = ""
            for byte in Crypto.new().generate_random_bytes(6):
                code += ALPHABET[byte % ALPHABET.length()]
        rooms[code] = {"players":[], "phase":"lobby", "mode":"roulette", "touched":now, "revision":-1}
    else:
        if typeof(request.get("code")) != TYPE_STRING:
            fault(socket, "Enter a room code.")
            return
        code = request.code.strip_edges().to_upper()
        if not rooms.has(code):
            fault(socket, "Room not found.")
            return
        if rooms[code].players.size() >= 2 or rooms[code].phase != "lobby":
            fault(socket, "This room is full or has already started.")
            return
    peers[socket].code = code
    peers[socket].name = name_text
    rooms[code].players.append(socket)
    rooms[code].touched = now
    publish_lobby(code)


func publish_lobby(code: String) -> void:
    var room: Dictionary = rooms[code]
    var names: Array = []
    for socket in room.players:
        names.append(peers[socket].name)
    for i in room.players.size():
        send(room.players[i], {"type":"lobby","code":code,"names":names,"host":i == 0,"mode":room.mode})


func publish_match(room: Dictionary, periodic: bool) -> void:
    var view: Dictionary = room.match_game.snapshot()
    if periodic or room.revision != view.revision:
        room.revision = view.revision
        for socket in room.players:
            send(socket, {"type":"view","view":view})
    if view.state.phase == "complete":
        room.phase = "complete"
        room.touched = Time.get_ticks_msec()


func close_peer(socket) -> void:
    var code: String = peers[socket].code
    if rooms.has(code):
        var room: Dictionary = rooms[code]
        if room.phase == "lobby" and room.players.find(socket) == 1:
            room.players.erase(socket)
            publish_lobby(code)
        else:
            shutdown_room(code, "The other player left the room.", socket)
    closed.emit(socket)
    peers.erase(socket)


func shutdown_room(code: String, message: String, departing = null) -> void:
    for socket in rooms[code].players:
        peers[socket].code = ""
        peers[socket].since = Time.get_ticks_msec()
        if socket != departing and rooms[code].phase != "complete":
            send(socket, {"type":"room_closed","message":message})
    rooms.erase(code)
