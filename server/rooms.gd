extends SceneTree
## Run headless with the game project and this script. Terminate TLS at the proxy.

var listener := TCPServer.new()
var service := preload("res://room_service.gd").new()


func _initialize() -> void:
    service.outbound.connect(send)
    service.closed.connect(func(socket): socket.close())
    var port := OS.get_environment("MINUS_ONE_PORT").to_int()
    var address := OS.get_environment("MINUS_ONE_BIND")
    if listener.listen(port if port > 0 else 8787, address if not address.is_empty() else "127.0.0.1") != OK:
        printerr("Could not bind multiplayer listener")
        quit(1)
        return
    print("MINUS ONE rooms listening on %d" % listener.get_local_port())


func _process(_delta: float) -> bool:
    var now := Time.get_ticks_msec()
    while listener.is_connection_available():
        var stream := listener.take_connection()
        if service.peers.size() >= 128:
            stream.disconnect_from_host()
            continue
        var socket := WebSocketPeer.new()
        socket.inbound_buffer_size = 4096
        if socket.accept_stream(stream) == OK:
            service.register(socket, now)
    for socket: WebSocketPeer in service.peers.keys():
        socket.poll()
        var state := socket.get_ready_state()
        if state == WebSocketPeer.STATE_CLOSED or (service.peers[socket].code.is_empty() and now - service.peers[socket].since > 30000):
            service.close_peer(socket)
        elif state == WebSocketPeer.STATE_OPEN:
            for packet in mini(12, socket.get_available_packet_count()):
                if not service.peers.has(socket):
                    break
                var data := socket.get_packet()
                var peer: Dictionary = service.peers[socket]
                if now - peer.window >= 1000:
                    peer.window = now
                    peer.count = 0
                peer.count += 1
                if peer.count > 40 or data.size() > 2048:
                    break
                if socket.was_string_packet():
                    var request: Variant = JSON.parse_string(data.get_string_from_utf8())
                    if request is Dictionary:
                        service.command(socket, request, now)
    service.tick(now)
    return false


func send(socket: WebSocketPeer, message: Dictionary) -> void:
    if socket.get_ready_state() == WebSocketPeer.STATE_OPEN and socket.get_current_outbound_buffered_amount() < 32768:
        socket.send_text(JSON.stringify(message))
