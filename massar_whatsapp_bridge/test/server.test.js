import assert from 'node:assert/strict';
import { afterEach, beforeEach, test } from 'node:test';
import { createServer } from '../src/server.js';

const KEY = 'test-key-0123456789abcdef';
const silent = { info() {}, warn() {}, error() {} };

let server;
let base;
let sent; // what the fake WhatsApp connection was asked to send
let fake;

function newFake(overrides = {}) {
  return {
    connected: true,
    registered: true,
    failSend: false,
    isConnected() { return this.connected; },
    sender() { return '963981174823'; },
    async isOnWhatsApp() { return this.registered; },
    async sendText(phone, text) {
      if (this.failSend) throw new Error('socket closed');
      sent.push({ phone, text });
    },
    ...overrides,
  };
}

beforeEach(async () => {
  sent = [];
  fake = newFake();
  server = createServer({ apiKey: KEY, bridge: fake, log: silent });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  base = `http://127.0.0.1:${server.address().port}`;
});

afterEach(async () => {
  await new Promise((resolve) => server.close(resolve));
});

function post(body, headers = { 'x-api-key': KEY }) {
  return fetch(`${base}/send-otp`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...headers },
    body: typeof body === 'string' ? body : JSON.stringify(body),
  });
}

test('sends the code to the number and answers ok', async () => {
  const res = await post({ phone: '+963 944 000 111', otp: '482913', ttl_seconds: 300 });

  assert.equal(res.status, 200);
  assert.deepEqual(await res.json(), { ok: true });
  assert.equal(sent.length, 1);
  assert.equal(sent[0].phone, '963944000111');
  assert.match(sent[0].text, /482913/);
  assert.match(sent[0].text, /5 minutes/);
});

test('works without ttl_seconds', async () => {
  const res = await post({ phone: '963944000111', otp: '482913' });

  assert.equal(res.status, 200);
  assert.match(sent[0].text, /482913/);
});

test('rejects a missing or wrong api key and sends nothing', async () => {
  for (const headers of [{}, { 'x-api-key': 'wrong' }, { 'x-api-key': KEY + 'x' }, { 'x-api-key': '' }]) {
    const res = await post({ phone: '963944000111', otp: '482913' }, headers);
    assert.equal(res.status, 401);
    assert.deepEqual(await res.json(), { error: 'unauthorized' });
  }
  assert.equal(sent.length, 0);
});

test('checks the key before reading the body', async () => {
  const res = await post('not json', {});
  assert.equal(res.status, 401);
});

test('validates phone, code and json', async () => {
  const cases = [
    [{ otp: '482913' }, 'invalid_phone'],
    [{ phone: '0944000111', otp: '482913' }, 'invalid_phone'],
    [{ phone: '963944000111' }, 'invalid_otp'],
    [{ phone: '963944000111', otp: 482913 }, 'invalid_otp'],
    [{ phone: '963944000111', otp: '12' }, 'invalid_otp'],
    ['not json', 'invalid_json'],
    ['[1,2]', 'invalid_json'],
  ];

  for (const [body, error] of cases) {
    const res = await post(body);
    assert.equal(res.status, 400, JSON.stringify(body));
    assert.deepEqual(await res.json(), { error }, JSON.stringify(body));
  }
  assert.equal(sent.length, 0);
});

test('refuses an oversized body', async () => {
  const res = await post({ phone: '963944000111', otp: '482913', junk: 'x'.repeat(5000) });
  assert.equal(res.status, 413);
});

test('503 while WhatsApp is not linked or connected', async () => {
  fake.connected = false;

  const res = await post({ phone: '963944000111', otp: '482913' });

  assert.equal(res.status, 503);
  assert.deepEqual(await res.json(), { error: 'not_connected' });
  assert.equal(sent.length, 0);
});

test('404 when the number is not on WhatsApp', async () => {
  fake.registered = false;

  const res = await post({ phone: '963944000111', otp: '482913' });

  assert.equal(res.status, 404);
  assert.deepEqual(await res.json(), { error: 'not_on_whatsapp' });
  assert.equal(sent.length, 0);
});

test('502 when WhatsApp fails to send', async () => {
  fake.failSend = true;

  const res = await post({ phone: '963944000111', otp: '482913' });

  assert.equal(res.status, 502);
  assert.deepEqual(await res.json(), { error: 'send_failed' });
});

test('the code is never written to the log', async () => {
  const lines = [];
  const capture = {
    info: (...a) => lines.push(a.join(' ')),
    warn: (...a) => lines.push(a.join(' ')),
    error: (...a) => lines.push(a.join(' ')),
  };
  const logged = createServer({ apiKey: KEY, bridge: newFake({ failSend: true }), log: capture });
  await new Promise((resolve) => logged.listen(0, '127.0.0.1', resolve));
  const url = `http://127.0.0.1:${logged.address().port}`;

  try {
    await fetch(`${url}/send-otp`, {
      method: 'POST',
      headers: { 'x-api-key': KEY },
      body: JSON.stringify({ phone: '963944000111', otp: '482913' }),
    });
  } finally {
    await new Promise((resolve) => logged.close(resolve));
  }

  assert.ok(lines.length > 0);
  for (const line of lines) {
    assert.doesNotMatch(line, /482913/);
    assert.doesNotMatch(line, /963944000111/);
  }
});

test('GET /health reports the link state without a key', async () => {
  const res = await fetch(`${base}/health`);

  assert.equal(res.status, 200);
  assert.deepEqual(await res.json(), { connected: true, sender: '963981174823' });
});

test('only POST on /send-otp, unknown paths are 404', async () => {
  assert.equal((await fetch(`${base}/send-otp`)).status, 405);
  assert.equal((await fetch(`${base}/nope`)).status, 404);
});

test('refuses to start without a strong api key', () => {
  assert.throws(() => createServer({ apiKey: '', bridge: fake, log: silent }), /BRIDGE_API_KEY/);
  assert.throws(() => createServer({ apiKey: 'short', bridge: fake, log: silent }), /BRIDGE_API_KEY/);
});

test('GET /qr is off unless a QR page token is given', async () => {
  const res = await fetch(`${base}/qr?token=anything`);
  assert.equal(res.status, 404);
});

test('GET /qr shows the QR to scan, only with the right token', async () => {
  const qrServer = createServer({
    apiKey: KEY,
    bridge: newFake({ connected: false, qr: () => 'test-qr-payload' }),
    log: silent,
    qrPageToken: 'qr-token-0123456789',
  });
  await new Promise((resolve) => qrServer.listen(0, '127.0.0.1', resolve));
  const qrBase = `http://127.0.0.1:${qrServer.address().port}`;

  try {
    assert.equal((await fetch(`${qrBase}/qr`)).status, 401);
    assert.equal((await fetch(`${qrBase}/qr?token=wrong`)).status, 401);

    const res = await fetch(`${qrBase}/qr?token=qr-token-0123456789`);
    assert.equal(res.status, 200);
    assert.match(res.headers.get('content-type'), /text\/html/);
    assert.match(await res.text(), /<img src="data:image\/png;base64,/);
  } finally {
    await new Promise((resolve) => qrServer.close(resolve));
  }
});

test('GET /qr says connected once WhatsApp is linked', async () => {
  const qrServer = createServer({
    apiKey: KEY,
    bridge: newFake({ qr: () => null }),
    log: silent,
    qrPageToken: 'qr-token-0123456789',
  });
  await new Promise((resolve) => qrServer.listen(0, '127.0.0.1', resolve));
  try {
    const res = await fetch(`http://127.0.0.1:${qrServer.address().port}/qr?token=qr-token-0123456789`);
    assert.equal(res.status, 200);
    assert.match(await res.text(), /Connected/);
  } finally {
    await new Promise((resolve) => qrServer.close(resolve));
  }
});
