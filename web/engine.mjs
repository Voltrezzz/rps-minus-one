import { spawn } from 'node:child_process';
import { createInterface } from 'node:readline';

export class EngineClient {
  constructor(executable) {
    this.child = spawn(executable, [], { stdio: ['pipe', 'pipe', 'pipe'], windowsHide: true });
    this.pending = null;
    this.failure = null;
    const lines = createInterface({ input: this.child.stdout });
    lines.on('line', line => {
      if (!this.pending) return this.fail(new Error('Unexpected engine response'));
      let response;
      try { response = JSON.parse(line); }
      catch { return this.fail(new Error('Invalid engine response')); }
      const pending = this.pending;
      this.pending = null;
      clearTimeout(pending.timer);
      pending.resolve(response);
    });
    this.child.stderr.on('data', chunk => console.error('Engine:', chunk.toString().trim()));
    this.child.on('error', error => this.fail(error));
    this.child.stdin.on('error', error => this.fail(error));
    this.child.on('exit', (code, signal) => this.fail(new Error('Engine exited: ' + (code ?? signal))));
  }

  fail(error) {
    this.failure ??= error;
    if (this.pending) {
      const { reject, timer } = this.pending;
      this.pending = null;
      clearTimeout(timer);
      reject(this.failure);
    }
  }

  request(command) {
    if (this.failure) return Promise.reject(this.failure);
    if (this.pending) return Promise.reject(new Error('Concurrent engine command'));
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        this.fail(new Error('Engine response timeout'));
        this.child.kill();
      }, 5000);
      this.pending = { resolve, reject, timer };
      this.child.stdin.write(command + '\n');
    });
  }

  close() {
    this.fail(new Error('Engine closed'));
    this.child.stdin.end();
    this.child.kill();
  }
}
