// A single ordered WebRTC channel carries the same JSON as the dedicated server.
// PeerJS handles rendezvous. The host's native match owns seats and deadlines.
(() => {
    const prefix = "minus-one-v1-";
    let peer, link, timer;
    let events = [];

    function stop() {
        clearTimeout(timer);
        const previous = peer;
        peer = link = null;
        events = [];
        previous?.destroy();
    }

    function fail(message) {
        stop();
        events.push({event: "failed", message});
    }

    function start(host, code) {
        stop();
        const id = host ? prefix + code : prefix + crypto.randomUUID();
        // Also try the same TURN servers over TCP on networks that block UDP.
        const config = structuredClone(window.peerjs.util.defaultConfig);
        for (const server of config.iceServers) {
            const urls = [server.urls].flat();
            const relays = urls.filter(url => url.startsWith("turn:") && !url.includes("?"));
            server.urls = urls.concat(relays.map(url => url + "?transport=tcp"));
        }
        const current = peer = new Peer(id, {secure: true, config});
        timer = setTimeout(() => fail("Connection timed out. Check the code and try again."), 25000);

        function attach(channel) {
            if (current !== peer) return channel.close();
            if (link) {
                channel.on("open", () => {
                    channel.send(JSON.stringify({type:"room_closed", message:"Room full."}));
                    setTimeout(() => channel.close(), 500);
                });
                return;
            }
            link = channel;
            channel.on("open", () => {
                if (link !== channel) return;
                clearTimeout(timer);
                events.push({event:"connected"});
            });
            channel.on("data", data => {
                if (channel !== link || typeof data !== "string" || data.length > 4096) return;
                if (events.length < 128) events.push({event:"packet", data});
            });
            function dropped() {
                if (channel !== link) return;
                link = null;
                events.push({event:"disconnected"});
            }
            channel.on("close", dropped);
            channel.on("error", dropped);
        }

        current.on("connection", channel => {
            if (host) attach(channel);
            else channel.close();
        });
        current.on("open", () => {
            if (peer !== current) return;
            if (host) {
                clearTimeout(timer);
                events.push({event:"ready"});
            } else {
                attach(current.connect(prefix + code, {reliable:true, serialization:"raw"}));
            }
        });
        current.on("error", error => {
            if (peer !== current || link?.open) return;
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

    window.MinusRooms = {
        start, stop,
        poll() {
            if (!events.length) return "";
            const batch = events;
            events = [];
            return JSON.stringify(batch);
        },
        send(text) {
            if (link?.open) link.send(text);
        }
    };
})();
