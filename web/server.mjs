import http from 'node:http';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';
import { EngineClient } from './engine.mjs';
import { GameSession, RequestError } from './session.mjs';

const engineDefault = fileURLToPath(new URL(
  process.platform === 'win32' ? '../build/minusone_bridge.exe' : '../build/minusone_bridge',
  import.meta.url
));

const assets = {
  '/room.js': ['room.js', 'text/javascript; charset=utf-8'],
  '/': ['index.html', 'text/html; charset=utf-8'],
  '/app.js': ['app.js', 'text/javascript; charset=utf-8'],
  '/style.css': ['style.css', 'text/css; charset=utf-8']
};

async function readJson(req) {
  if (!/^application\/json(?:;|$)/i.test(req.headers['content-type'] ?? '')) {
    throw new RequestError(415, 'JSON required');
  }
  let body = '';
  for await (const chunk of req) {
    body += chunk.toString('utf8');
    if (body.length > 2048) throw new RequestError(413, 'Request too large');
  }
  try {
    const parsed = JSON.parse(body);
    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) throw new Error();
    return parsed;
  } catch { throw new RequestError(400, 'Invalid JSON'); }
}

function json(res, status, data) {
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff'
  });
  res.end(JSON.stringify(data));
}

function allowedHost(req) {
  try {
    const host = new URL('http://' + req.headers.host).hostname;
    return host === '127.0.0.1' || host === 'localhost';
  } catch { return false; }
}

export function createHandler(session) {
  return async (req, res) => {
    try {
      if (!allowedHost(req)) throw new RequestError(403, 'Only local connections are allowed');
      if (req.headers.origin && req.headers.origin !== 'http://' + req.headers.host) {
        throw new RequestError(403, 'Cross-origin access is not allowed');
      }
      const path = new URL(req.url, 'http://localhost').pathname;
      if (req.method === 'GET' && assets[path]) {
        const [file, type] = assets[path];
        const contents = await readFile(new URL('./public/' + file, import.meta.url));
        res.writeHead(200, {
          'Content-Type': type,
          'Cache-Control': 'no-store',
          'Content-Security-Policy': "default-src 'self'; style-src 'self'; script-src 'self'; img-src 'self'; connect-src 'self'; frame-ancestors 'none'",
          'X-Content-Type-Options': 'nosniff'
        });
        res.end(contents);
      } else if (req.method === 'GET' && path === '/api/state') {
        json(res, 200, await session.get());
      } else if (req.method === 'POST' && path === '/api/start') {
        await readJson(req);
        json(res, 200, await session.start());
      } else if (req.method === 'POST' && path === '/api/action') {
        json(res, 200, await session.action(await readJson(req)));
      } else {
        json(res, 404, { error: 'Not found' });
      }
    } catch (error) {
      if (!res.headersSent) {
        json(res, error instanceof RequestError ? error.status : 500,
          { error: error instanceof RequestError ? error.message : 'Engine unavailable' });
      }
      if (!(error instanceof RequestError)) console.error(error);
    }
  };
}

export function createApp({ executable = engineDefault, ...timing } = {}) {
  const session = new GameSession(new EngineClient(executable), timing);
  const server = http.createServer(createHandler(session));
  server.on('close', () => session.close());
  return server;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const port = Number(process.env.MINUSONE_PORT ?? 8788);
  const server = createApp();
  server.listen(port, '127.0.0.1', () => {
    console.log('MinusOne is running at http://127.0.0.1:' + port);
  });
  server.on('error', error => {
    console.error(error.message);
    process.exit(1);
  });
  process.on('SIGINT', () => server.close());
  process.on('SIGTERM', () => server.close());
}


