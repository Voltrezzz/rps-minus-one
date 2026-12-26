import { randomBytes } from 'node:crypto';
import { performance } from 'node:perf_hooks';

const gestures = new Set(['rock', 'paper', 'scissors']);
const hands = new Set(['left', 'right']);

export class RequestError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export class GameSession {
  constructor(engine, { selectionMs = 10000, withdrawalMs = 5000,
                        seedSource = () => randomBytes(4).readUInt32LE(0) } = {}) {
    this.engine = engine;
    this.selectionMs = selectionMs;
    this.withdrawalMs = withdrawalMs;
    this.seedSource = seedSource;
    this.state = null;
    this.revision = 0;
    this.deadline = null;
    this.timer = null;
    this.tail = Promise.resolve();
    this.closed = false;
  }

  // Serialize browser requests and deadline events through one queue.
  run(action) {
    const result = this.tail.then(() => {
      if (this.closed) throw new Error('Session is closed');
      return action();
    });
    this.tail = result.catch(() => {});
    return result;
  }

  snapshot() {
    return {
      revision: this.revision,
      state: this.state,
      remainingMs: this.deadline === null ? null : Math.max(0, Math.ceil(this.deadline - performance.now())),
      phaseDurationMs: this.duration()
    };
  }

  duration() {
    if (this.state?.phase === 'selecting') return this.selectionMs;
    if (this.state?.phase === 'withdrawing') return this.withdrawalMs;
    return null;
  }

  schedule() {
    clearTimeout(this.timer);
    if (this.deadline === null || this.closed) return;
    const revision = this.revision;
    this.timer = setTimeout(() => {
      this.run(async () => {
        if (revision !== this.revision) return;
        if (this.deadline !== null && performance.now() < this.deadline) {
          this.schedule();
          return;
        }
        await this.expireIfNeeded();
      }).catch(error => { if (!this.closed) console.error(error); });
    }, Math.max(0, Math.ceil(this.deadline - performance.now())));
  }

  async change(command) {
    const response = await this.engine.request(command);
    if (!response.ok) throw new RequestError(409, response.error);
    this.state = response.state;
    ++this.revision;
    const duration = this.duration();
    this.deadline = duration === null ? null : performance.now() + duration;
    this.schedule();
  }

  async expireIfNeeded() {
    if (this.deadline !== null && performance.now() >= this.deadline) {
      await this.change('timeout');
    }
  }

  get() {
    return this.run(async () => {
      await this.expireIfNeeded();
      return this.snapshot();
    });
  }

  start() {
    return this.run(async () => {
      await this.change('start ' + this.seedSource());
      return this.snapshot();
    });
  }

  action(body) {
    return this.run(async () => {
      await this.expireIfNeeded();
      if (!Number.isSafeInteger(body.revision) || body.revision !== this.revision) {
        throw new RequestError(409, 'The game has advanced. Refresh and try again.');
      }
      let command;
      if (body.action === 'select' && gestures.has(body.left) && gestures.has(body.right)) {
        command = 'select ' + body.left + ' ' + body.right;
      } else if (body.action === 'withdraw' && hands.has(body.hand)) {
        command = 'withdraw ' + body.hand;
      } else if (body.action === 'next') {
        command = 'next';
      } else if (body.action === 'menu' && this.state?.phase === 'complete') {
        command = 'reset';
      } else {
        throw new RequestError(400, 'Invalid action or gesture');
      }
      await this.change(command);
      return this.snapshot();
    });
  }

  close() {
    this.closed = true;
    clearTimeout(this.timer);
    this.engine.close();
  }
}
