import test from 'node:test';
import assert from 'node:assert/strict';
import { setTimeout as wait } from 'node:timers/promises';
import { createApp } from './server.mjs';

test('browser API, simultaneous commitments, countdowns, stale actions and full match', async () => {
  const server = createApp({ selectionMs: 1200, withdrawalMs: 500, seedSource: () => 42 });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const base = 'http://127.0.0.1:' + server.address().port;
  async function api(path, body, status = 200, extraHeaders = {}) {
    const response = await fetch(base + path, body === undefined ? { headers: extraHeaders } : {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...extraHeaders },
      body: JSON.stringify(body)
    });
    assert.equal(response.status, status);
    return response.json();
  }
  function action(snapshot, action, extra = {}, status = 200) {
    return api('/api/action', { revision: snapshot.revision, action, ...extra }, status);
  }

  try {
    const html = await fetch(base + '/');
    assert.equal(html.status, 200);
    assert.match(await html.text(), /MINUS/);
    for (const asset of ['/app.js', '/style.css', '/room.js']) {
      assert.equal((await fetch(base + asset)).status, 200);
    }

    let s = await api('/api/state');
    assert.equal(s.state, null);
    s = await api('/api/start', {});
    assert.equal(s.state.phase, 'selecting');
    assert.equal(s.state.pairs, null);
    assert.equal(s.state.result, null);
    assert.ok(s.remainingMs > 0 && s.remainingMs <= 1200);
    assert.equal(s.phaseDurationMs, 1200);

    await action(s, 'select', { left: 'invalid', right: 'paper' }, 400);
    const selecting = s;
    s = await action(s, 'select', { left: 'rock', right: 'paper' });
    assert.equal(s.state.phase, 'withdrawing');
    assert.deepEqual(s.state.pairs[0], ['rock', 'paper']);
    assert.equal(s.state.result, null);
    assert.equal(s.phaseDurationMs, 500);
    await action(selecting, 'select', { left: 'rock', right: 'rock' }, 409);
    const withdrawing = s;
    const attempts = await Promise.all([
      fetch(base + '/api/action', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ revision: s.revision, action: 'withdraw', hand: 'left' })
      }),
      fetch(base + '/api/action', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ revision: s.revision, action: 'withdraw', hand: 'right' })
      })
    ]);
    assert.deepEqual(attempts.map(x => x.status).sort(), [200, 409]);
    s = await api('/api/state');
    assert.equal(s.state.phase, 'resolved');
    assert.equal(s.state.roundsPlayed, 1);
    assert.equal(s.state.score.you + s.state.score.opponent + s.state.draws, 1);
    assert.equal(s.remainingMs, null);
    await action(withdrawing, 'withdraw', { hand: 'left' }, 409);

    s = await action(s, 'next');
    assert.equal(s.state.round, 2);
    const expiredRevision = s.revision;
    // Both deadlines must advance even with no browser polling.
    await wait(1950);
    s = await api('/api/state');
    assert.equal(s.state.phase, 'resolved');
    assert.equal(s.state.roundsPlayed, 2);
    assert.ok(s.revision >= expiredRevision + 2);
    assert.ok(s.state.result);
    await action({ revision: expiredRevision }, 'select', { left: 'rock', right: 'rock' }, 409);

    const blocked = await api('/api/start', {}, 403, { Origin: 'https://example.com' });
    assert.match(blocked.error, /Cross-origin/);

    // Restart with the same seed and finish a match without timers.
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
    s = await action(s, 'menu');
    assert.equal(s.state, null);
    console.log('Verified timeout without polling; completed a seeded match in ' + rounds + ' rounds.');
  } finally {
    await new Promise(resolve => server.close(resolve));
  }
});

