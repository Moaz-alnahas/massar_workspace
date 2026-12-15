import { createHash, timingSafeEqual } from 'node:crypto';
import http from 'node:http';
import { buildMessage, isValidOtp, maskPhone, normalizePhone } from './message.js';

const MAX_BODY_BYTES = 2048;

/**
 * The HTTP side of the bridge. It knows nothing about WhatsApp itself: it is
 * given a `bridge` object so it can be tested with a fake.
 *
 * bridge = {
 *   isConnected(): boolean,
 *   sender(): string | null,                    // linked number, digits only
 *   isOnWhatsApp(phone): Promise<boolean>,
 *   sendText(phone, text): Promise<void>,
 * }
 *
 * Endpoints:
 *   GET  /health     -> { connected, sender }   (no key: it reveals nothing secret)
 *   POST /send-otp   -> { phone, otp, ttl_seconds? }   needs header X-Api-Key
 */
export function createServer({ apiKey, bridge, log = console }) {
  if (!apiKey || apiKey.length < 16) {
    throw new Error('BRIDGE_API_KEY must be set (at least 16 characters).');
  }

  const expected = digest(apiKey);

  return http.createServer(async (req, res) => {
    try {
      const url = new URL(req.url, 'http://localhost');

      if (req.method === 'GET' && url.pathname === '/health') {
        return reply(res, 200, { connected: bridge.isConnected(), sender: bridge.sender() });
      }

      if (url.pathname === '/send-otp') {
        if (req.method !== 'POST') return reply(res, 405, { error: 'method_not_allowed' });
        return await sendOtp(req, res);
      }

      return reply(res, 404, { error: 'not_found' });
    } catch (error) {
      log.error('Unexpected error:', error?.message ?? error);
      return reply(res, 500, { error: 'internal_error' });
    }
  });

  async function sendOtp(req, res) {
    if (!isAuthorized(req.headers['x-api-key'])) {
      return reply(res, 401, { error: 'unauthorized' });
    }

    const body = await readJson(req);
    if (body === TOO_LARGE) {
      // Answer first, then drop the connection so the rest is not downloaded.
      res.setHeader('Connection', 'close');
      res.once('finish', () => req.destroy());
      return reply(res, 413, { error: 'payload_too_large' });
    }
    if (body === null) return reply(res, 400, { error: 'invalid_json' });

    const phone = normalizePhone(body.phone);
    if (!phone) return reply(res, 400, { error: 'invalid_phone' });
    if (!isValidOtp(body.otp)) return reply(res, 400, { error: 'invalid_otp' });

    if (!bridge.isConnected()) return reply(res, 503, { error: 'not_connected' });

    try {
      if (!(await bridge.isOnWhatsApp(phone))) {
        log.warn(`Not on WhatsApp: ${maskPhone(phone)}`);
        return reply(res, 404, { error: 'not_on_whatsapp' });
      }

      await bridge.sendText(phone, buildMessage(body.otp, Number(body.ttl_seconds)));
    } catch (error) {
      // Never log the code itself.
      log.error(`Send failed for ${maskPhone(phone)}:`, error?.message ?? error);
      return reply(res, 502, { error: 'send_failed' });
    }

    log.info(`Code sent to ${maskPhone(phone)}`);
    return reply(res, 200, { ok: true });
  }

  function isAuthorized(provided) {
    if (typeof provided !== 'string') return false;
    return timingSafeEqual(digest(provided), expected);
  }
}

const TOO_LARGE = Symbol('too large');

/** Parses the JSON body; null when it is not a JSON object. */
function readJson(req) {
  return new Promise((resolve) => {
    let size = 0;
    let tooLarge = false;
    const chunks = [];

    req.on('data', (chunk) => {
      if (tooLarge) return;
      size += chunk.length;
      if (size > MAX_BODY_BYTES) {
        tooLarge = true;
        chunks.length = 0;
        resolve(TOO_LARGE);
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      if (tooLarge) return;
      try {
        const parsed = JSON.parse(Buffer.concat(chunks).toString('utf8'));
        resolve(parsed && typeof parsed === 'object' && !Array.isArray(parsed) ? parsed : null);
      } catch {
        resolve(null);
      }
    });
    req.on('error', () => resolve(null));
  });
}

function digest(value) {
  return createHash('sha256').update(value).digest();
}

function reply(res, status, payload) {
  if (res.writableEnded) return;
  const body = JSON.stringify(payload);
  res.writeHead(status, {
    'Content-Type': 'application/json',
    'Content-Length': Buffer.byteLength(body),
  });
  res.end(body);
}
