// PeerJS handles rendezvous. Godot owns the lobby, match and deadlines.
(() => {
    const prefix = "minus-one-v1-";
    let peer, link, timer, hosting, admitted, playing;
    let events = [];
    const channels = new Map();

    function stop() {
        clearTimeout(timer);
        const previous = peer;
        peer = link = null;
        playing = false;
        admitted = false;
        events = [];
        for (const drop of channels.values()) drop();
        channels.clear();
        previous?.destroy();
    }

    function fail(message) {
        stop();
        events.push({event:"failed", message});
    }

    function start(host, code) {
        stop();
        hosting = host;
        const id = host ? prefix + code : prefix + crypto.randomUUID();
        // Also try the same TURN servers over TCP on networks that block UDP.
        const config = structuredClone(window.peerjs.util.defaultConfig);
        for (const server of config.iceServers) {
            const urls = [server.urls].flat();
            const relays = urls.filter(url => url.startsWith("turn:") && !url.includes("?"));
            server.urls = urls.concat(relays.map(url => url + "?transport=tcp"));
        }
        const current = peer = new Peer(id, {secure:true, config});
        timer = setTimeout(() => fail("Connection timed out. Check the code and network."), 25000);
        let ready = false;
        let probe;

        function attach(channel) {
            if (current !== peer || channels.size >= 8) return channel.close();
            channels.set(channel, drop);
            // An ICE offer or even an open channel is not a guest reservation.
            const expiry = setTimeout(drop, 25000);
            let rejected = false;

            function drop() {
                clearTimeout(expiry);
                if (!channels.delete(channel)) return;
                if (probe?.channel === channel) probe.finish(false);
                if (current === peer && link === channel) {
                    link = null;
                    admitted = false;
                    // Never replay a departed guest's queued input into another seat.
                    if (host) events = events.filter(e => e.event === "ready");
                    events.push({event:"disconnected"});
                    clearTimeout(timer);
                    probe?.finish(playing);
                }
                channel.close();
            }

            function reject(message) {
                rejected = true;
                channel.send(JSON.stringify({type:"room_closed", message}));
                setTimeout(drop, 500);
            }

            function accept(data) {
                if (!channels.has(channel) || rejected) return;
                if (link) return reject("Another player is joining. Retry shortly.");
                clearTimeout(expiry);
                timer = setTimeout(drop, 15000);
                link = channel;
                events.push({event:"connected"}, {event:"packet", data});
            }

            function join(data, request) {
                if (request?.action !== "join" || typeof request.code !== "string" ||
                    request.code.trim().toUpperCase() !== code) return reject("Check the room code.");
                if (typeof request.name !== "string" || !request.name.trim() ||
                    [...request.name.trim()].length > 20 || /[\r\n]/.test(request.name))
                    return reject("Enter a name of 1–20 characters on one line.");
                if (playing) return reject("The match has already started.");
                if (!link) return accept(data);
                if (!admitted || probe) return reject("Another player is joining. Retry shortly.");
                // A refreshed tab can leave a half-open channel. Verify the occupant
                // before reporting a full room. Never transfer an in-progress match.
                const occupant = link;
                const token = crypto.randomUUID();
                const timeout = setTimeout(() => {
                    if (current === peer && probe?.token === token) {
                        if (playing) probe.finish(true);
                        else channels.get(occupant)?.();
                    }
                }, 6000);
                probe = {token, channel, finish(alive) {
                    clearTimeout(timeout);
                    probe = null;
                    if (!channels.has(channel)) return;
                    if (alive) reject("Room full.");
                    else accept(data);
                }};
                occupant.send("ping:" + token);
            }

            channel.on("open", () => {
                if (!channels.has(channel) || host) return;
                clearTimeout(expiry);
                clearTimeout(timer);
                timer = setTimeout(() => fail("Host did not answer. Keep both game windows visible and retry."), 15000);
                link = channel;
                events.push({event:"connected"});
            });
            channel.on("data", data => {
                if (!channels.has(channel) || rejected || typeof data !== "string" || data.length > 4096) return;
                if (!host && data.startsWith("ping:")) return channel.send("pong:" + data.slice(5));
                if (host && channel === link && probe && data === "pong:" + probe.token)
                    return probe.finish(true);
                let packet;
                try { packet = JSON.parse(data); } catch { return; }
                if (host && channel !== link) {
                    if (probe?.channel !== channel) join(data, packet);
                    return;
                }
                if (channel !== link) return;
                if (!host && !admitted) {
                    if (packet?.type === "room_closed" || packet?.type === "error")
                        return fail(packet.message || "Could not join the room.");
                    if (packet?.type !== "lobby") return;
                    clearTimeout(timer);
                    admitted = true;
                }
                if (events.length < 128) events.push({event:"packet", data});
            });
            channel.on("close", drop);
            channel.on("error", drop);
        }

        current.on("connection", channel => {
            if (host) attach(channel);
            else channel.close();
        });
        current.on("open", () => {
            if (peer !== current || ready) return;
            ready = true;
            if (host) {
                clearTimeout(timer);
                events.push({event:"ready"});
            } else {
                attach(current.connect(prefix + code, {reliable:true, serialization:"raw"}));
            }
        });
        current.on("error", error => {
            if (peer !== current || link?.open) return;
            if (host && ready && ["peer-unavailable","webrtc"].includes(error.type)) return;
            const messages = {
                "peer-unavailable":"Room not found. Check the code.",
                "unavailable-id":"Room code taken. Create another room."
            };
            fail(messages[error.type] || "Connection failed. Check your network and retry.");
        });
        current.on("disconnected", () => {
            if (current !== peer) return;
            if (!link?.open) fail("Lost contact with the room directory. Try again.");
            else if (!current.destroyed) current.reconnect();
        });
    }

    window.addEventListener("pagehide", stop);
    window.MinusRooms = {
        start, stop,
        poll() {
            if (!events.length) return "";
            const batch = events;
            events = [];
            return JSON.stringify(batch);
        },
        send(text) {
            if (!link?.open) return;
            if (hosting) {
                const packet = JSON.parse(text);
                if (packet.type === "lobby") {
                    clearTimeout(timer);
                    admitted = true;
                }
                if (packet.type === "intro") playing = true;
            }
            link.send(text);
        }
    };
})();
