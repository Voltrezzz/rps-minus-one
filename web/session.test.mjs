import test from 'node:test';
import assert from 'node:assert/strict';
import { setTimeout as wait } from 'node:timers/promises';
import { fileURLToPath } from 'node:url';
import { Readable } from 'node:stream';
import { EngineClient } from './engine.mjs';
import { GameSession } from './session.mjs';
import { createHandler } from './server.mjs';

const executable = fileURLToPath(new URL(
  process.platform === 'win32' ? '../build/minusone_bridge.exe' : '../build/minusone_bridge',
  import.meta.url
));

test('real child process, HTTP handler, server deadlines and complete match without opening a socket', async () => {
  const session = new GameSession(new EngineClient(executable), {
    selectionMs: 1200, withdrawalMs: 500, seedSource: () => 42
  });
  const handle = createHandler(session);

  async function dispatch(path, body, extraHeaders = {}) {
    const req = Readable.from(body === undefined ? [] : [JSON.stringify(body)]);
    req.method = body === undefined ? 'GET' : 'POST';
    req.url = path;
    req.headers = { host: '127.0.0.1:8788', 'content-type': 'application/json', ...extraHeaders };
    const res = {
      status: 0, contents: '',
      headersSent: false,
      writeHead(status) { this.status = status; this.headersSent = true; },
      end(data) { this.contents = String(data ?? ''); }
    };
    await handle(req, res);
    return res;
  }
  async function api(path, body, expected = 200, headers = {}) {
    const response = await dispatch(path, body, headers);
    assert.equal(response.status, expected);
    return JSON.parse(response.contents);
  }
  const action = (s, action, extra = {}, expected = 200) =>
    api('/api/action', { revision: s.revision, action, ...extra }, expected);

  try {
    const html = await dispatch('/');
    assert.equal(html.status, 200);
    assert.match(html.contents, /MINUS/);
    for (const url of ['/app.js', '/style.css', '/room.js']) assert.equal((await dispatch(url)).status, 200);
    assert.equal((await api('/api/state')).state, null);
    let s = await api('/api/start', {});
    assert.equal(s.state.phase, 'selecting');
    assert.equal(s.state.pairs, null);
    assert.equal(s.state.result, null);
    assert.ok(s.remainingMs > 0 && s.remainingMs <= 1200);
    assert.equal(s.phaseDurationMs, 1200);

    await action(s, 'select', { left: 'invalid', right: 'paper' }, 400);
    const old = s;
    s = await action(s, 'select', { left: 'rock', right: 'paper' });
    assert.deepEqual(s.state.pairs[0], ['rock', 'paper']);
    assert.equal(s.state.phase, 'withdrawing');
    assert.equal(s.state.result, null);
    assert.equal(s.phaseDurationMs, 500);
    await action(old, 'select', { left: 'rock', right: 'rock' }, 409);

    const withdrawal = { revision: s.revision, action: 'withdraw', hand: 'left' };
    const results = await Promise.all([dispatch('/api/action', withdrawal),
      dispatch('/api/action', { ...withdrawal, hand: 'right' })]);
    assert.deepEqual(results.map(r => r.status).sort(), [200, 409]);
    s = await api('/api/state');
    assert.equal(s.state.phase, 'resolved');
    assert.equal(s.state.roundsPlayed, 1);
    assert.equal(s.state.score.you + s.state.score.opponent + s.state.draws, 1);
    assert.equal(s.remainingMs, null);

    s = await action(s, 'next');
    const preTimeout = s;
    // No polling during the wait; both deadlines are server-controlled.
    await wait(1950);
    s = await api('/api/state');
    assert.equal(s.state.phase, 'resolved');
    assert.equal(s.state.roundsPlayed, 2);
    assert.ok(s.revision >= preTimeout.revision + 2);
    await action(preTimeout, 'select', { left: 'rock', right: 'rock' }, 409);
    await api('/api/start', {}, 403, { origin: 'https://example.com' });
    await api('/api/start', {}, 415, { 'content-type': 'text/plain' });

    s = await api('/api/start', {});
    let rounds = 0;
    while (s.state.phase !== 'complete' && rounds < 32) {
      s = await action(s, 'select', { left: 'rock', right: 'rock' });
      s = await action(s, 'withdraw', { hand: 'left' });
      ++rounds;
      if (s.state.phase === 'resolved') s = await action(s, 'next');
    }
    assert.equal(s.state.phase, 'complete');
    assert.equal(Math.max(s.state.score.you, s.state.score.opponent), 5);
    assert.equal(s.state.roundsPlayed, rounds);
    assert.equal((await action(s, 'menu')).state, null);
    console.log('Both timed phases resolved automatically; full seeded match completed in ' + rounds + ' rounds.');
  } finally {
    session.close();
  }
});

