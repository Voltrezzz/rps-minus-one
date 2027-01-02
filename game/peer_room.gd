extends RefCounted
## WebRTC transport for a private room hosted by the first browser.
const Service = preload("res://room_service.gd")
const HOST := 0
const GUEST := 1
var authority: Service
var bridge: JavaScriptObject
var entrance: Dictionary
var inbox: Array = []
var registered := false
var finished := false


func begin(request: Dictionary) -> bool:
    bridge = JavaScriptBridge.get_interface("MinusRooms")
    if not bridge:
        return false
    entrance = request
    var code: String = request.code.strip_edges().to_upper()
    if request.action == "create":
        authority = Service.new()
        authority.outbound.connect(deliver)
        authority.register(HOST,Time.get_ticks_msec())
        send(request)
        if inbox.is_empty() or inbox[0].type != "lobby":
            return false
        code = inbox[0].code
    bridge.start(authority != null,code)
    return true


func deliver(recipient: int, message: Dictionary) -> void:
    if recipient == HOST:
        inbox.append(message)
    else:
        bridge.send(JSON.stringify(message))


func send(request: Dictionary) -> void:
    if authority:
        authority.command(HOST,request,Time.get_ticks_msec())
    else:
        bridge.send(JSON.stringify(request))


func poll() -> Array:
    var now := Time.get_ticks_msec()
    var batch: String = bridge.poll()
    if not batch.is_empty():
        for event in JSON.parse_string(batch):
            match event.event:
                "ready":
                    registered = true
                "connected":
                    if authority:
                        authority.register(GUEST,now)
                    else:
                        registered = true
                        send(entrance)
                "packet":
                    var message: Variant = JSON.parse_string(event.data)
                    if message is Dictionary:
                        if authority:
                            if authority.peers.has(GUEST) and message.get("action") != "create":
                                authority.command(GUEST,message,now)
                        else:
                            inbox.append(message)
                "failed":
                    return [{"type":"room_closed","message":event.message}]
                "disconnected":
                    if authority and authority.peers.has(GUEST):
                        authority.close_peer(GUEST)
                    elif not authority and not finished and inbox.is_empty():
                        return [{"type":"room_closed","message":"The host left the room."}]
    if not registered:
        return []
    if authority:
        authority.tick(now)
    var messages := inbox
    inbox = []
    for message in messages:
        if message.type == "view" and message.view.state.phase == "complete":
            finished = true
    return messages


func close() -> void:
    if bridge:
        bridge.stop()
    authority = null
