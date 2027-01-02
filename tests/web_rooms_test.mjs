import {test} from "node:test";
import assert from "node:assert/strict";
import {EventEmitter} from "node:events";
import {readFileSync} from "node:fs";
import {runInNewContext} from "node:vm";
import {webcrypto as crypto} from "node:crypto";

const source = readFileSync(new URL("../tools/web/rooms.js", import.meta.url), "utf8");
const join = JSON.stringify({action:"join", code:"abc123", name:"Guest"});
const lobby = JSON.stringify({type:"lobby", names:["Host","Guest"], code:"ABC123"});

class Channel extends EventEmitter {
    sent = [];
    open = false;
    connect() { this.open = true; this.emit("open"); }
    send(data) { this.sent.push(data); }
    close() {
        if (this.closed) return;
        this.closed = true;
        this.open = false;
        this.emit("close");
    }
}

function setup(host = true) {
    let peer, now = 0;
    const tasks = new Map();
    const window = {peerjs:{util:{defaultConfig:{iceServers:[]}}}, addEventListener() {}};
    class Peer extends EventEmitter {
        constructor() { super(); peer = this; }
        connect() { return this.outgoing = new Channel(); }
        destroy() {}
    }
    runInNewContext(source, {window, Peer, crypto, structuredClone,
        setTimeout(fn, ms) { tasks.set(fn, now + ms); return fn; },
        clearTimeout(fn) { tasks.delete(fn); }
    });
    const api = window.MinusRooms;
    api.start(host, "ABC123");
    peer.emit("open");
    const poll = () => JSON.parse(api.poll() || "[]");
    if (host) assert.deepEqual(poll(), [{event:"ready"}]);
    return {api, peer, poll,
        advance(ms) {
            now += ms;
            for (const [fn, time] of tasks) if (time <= now) { tasks.delete(fn); fn(); }
        },
        incoming(request = join) {
            const channel = new Channel();
            peer.emit("connection", channel);
            if (request) { channel.connect(); channel.emit("data", request); }
            return channel;
        }
    };
}

test("abandoned offers and open but silent connections cannot claim a seat", () => {
    const h = setup();
    const stalled = h.incoming(null);
    const silent = h.incoming(null);
    silent.connect();
    h.incoming('{"action":"create"}');
    assert.deepEqual(h.poll(), []);
    const guest = h.incoming();
    assert.deepEqual(h.poll(), [{event:"connected"}, {event:"packet", data:join}]);
    h.api.send(lobby);
    h.advance(30000);
    assert.ok(stalled.closed && silent.closed);
    assert.deepEqual(guest.sent, [lobby]);
    assert.ok(guest.open);
});

test("a responsive guest keeps their seat, then a replacement can join after close", () => {
    const h = setup();
    const guest = h.incoming();
    h.poll();
    h.api.send(lobby);
    const third = h.incoming();
    assert.match(guest.sent.at(-1), /^ping:/);
    guest.emit("data", guest.sent.at(-1).replace("ping:", "pong:"));
    assert.equal(JSON.parse(third.sent[0]).message, "Room full.");
    assert.deepEqual(h.poll(), []);
    guest.close();
    h.incoming();
    assert.deepEqual(h.poll().map(e => e.event), ["disconnected","connected","packet"]);
});

test("a dead lobby channel is evicted before a new join, late packets ignored", () => {
    const h = setup();
    const stale = h.incoming();
    h.poll();
    h.api.send(lobby);
    const retry = h.incoming();
    h.advance(6100);
    stale.emit("data", join);
    assert.deepEqual(h.poll().map(e => e.event), ["disconnected","connected","packet"]);
    h.api.send(lobby);
    assert.deepEqual(retry.sent, [lobby]);
});

test("opening a transport does not disable the guest lobby deadline", () => {
    const g = setup(false);
    g.peer.outgoing.connect();
    assert.deepEqual(g.poll(), [{event:"connected"}]);
    g.advance(16000);
    assert.equal(g.poll()[0].event, "failed");
    assert.ok(g.peer.outgoing.closed);
});

test("signaling reconnect does not create a second guest connection", () => {
    const g = setup(false);
    const channel = g.peer.outgoing;
    channel.connect();
    channel.emit("data", lobby);
    g.peer.emit("open");
    g.advance(30000);
    channel.emit("data", "ping:abc");
    assert.deepEqual(channel.sent, ["pong:abc"]);
    assert.equal(channel, g.peer.outgoing);
    assert.deepEqual(g.poll(), [{event:"connected"}, {event:"packet",data:lobby}]);
});

test("an unprocessed join expires and cannot leak into the next attempt", () => {
    const h = setup();
    const expired = h.incoming();
    h.advance(16000);
    assert.ok(expired.closed);
    h.incoming();
    assert.deepEqual(h.poll().map(e => e.event), ["disconnected","connected","packet"]);
});

test("an interrupted match cannot be taken over by a new guest", () => {
    const h = setup();
    const guest = h.incoming();
    h.poll();
    h.api.send(lobby);
    h.api.send('{"type":"intro"}');
    const third = h.incoming();
    h.advance(7000);
    assert.ok(guest.open);
    assert.equal(JSON.parse(third.sent[0]).type, "room_closed");
    assert.deepEqual(h.poll(), []);
});

test("an explicit refusal survives a subsequent channel close", () => {
    const g = setup(false);
    const channel = g.peer.outgoing;
    channel.connect();
    channel.emit("data", '{"type":"room_closed","message":"Room full."}');
    channel.close();
    g.advance(30000);
    assert.deepEqual(g.poll(), [{event:"failed",message:"Room full."}]);
});

test("a canceled retry cannot evict the occupant", () => {
    const h = setup();
    const guest = h.incoming();
    h.poll();
    h.api.send(lobby);
    h.incoming().close();
    h.advance(7000);
    assert.ok(guest.open);
    assert.deepEqual(h.poll(), []);
});
