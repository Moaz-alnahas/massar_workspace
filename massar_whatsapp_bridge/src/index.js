import makeWASocket, {
  Browsers,
  DisconnectReason,
  fetchLatestBaileysVersion,
  useMultiFileAuthState,
} from '@whiskeysockets/baileys';
import pino from 'pino';
import qrcode from 'qrcode-terminal';
import { maskPhone, normalizePhone } from './message.js';
import { createServer } from './server.js';

const apiKey = process.env.BRIDGE_API_KEY;
const port = Number(process.env.PORT ?? 3001);
const host = process.env.HOST ?? '127.0.0.1';
const authDir = process.env.AUTH_DIR ?? 'auth_state';
// Optional safety net: refuse to send from any other linked account.
const expectedSender = process.env.SENDER_NUMBER ? normalizePhone(process.env.SENDER_NUMBER) : null;

const SEND_TIMEOUT_MS = 20_000;

let sock = null;
let open = false;
let sender = null; // digits of the linked number once connected
let wrongAccount = false;
let latestQr = null; // shown on GET /qr when QR_PAGE_TOKEN is set
let retryMs = 2_000;
const jids = new Map(); // phone -> jid WhatsApp told us to use

const stamp = () => new Date().toISOString().slice(11, 19);
const log = {
  info: (...a) => console.log(stamp(), ...a),
  warn: (...a) => console.warn(stamp(), 'WARN', ...a),
  error: (...a) => console.error(stamp(), 'ERROR', ...a),
};

if (expectedSender === null && process.env.SENDER_NUMBER) {
  log.error('SENDER_NUMBER is not a valid international number (e.g. 963981174823).');
  process.exit(1);
}

function withTimeout(promise, ms) {
  let timer;
  const timeout = new Promise((_, reject) => {
    timer = setTimeout(() => reject(new Error(`timed out after ${ms} ms`)), ms);
  });
  return Promise.race([promise, timeout]).finally(() => clearTimeout(timer));
}

const bridge = {
  isConnected: () => open && !wrongAccount,
  sender: () => sender,
  qr: () => latestQr,

  async isOnWhatsApp(phone) {
    const [result] = (await withTimeout(sock.onWhatsApp(`${phone}@s.whatsapp.net`), SEND_TIMEOUT_MS)) ?? [];
    if (!result?.exists) return false;

    if (jids.size > 500) jids.clear();
    jids.set(phone, result.jid);
    return true;
  },

  async sendText(phone, text) {
    const jid = jids.get(phone) ?? `${phone}@s.whatsapp.net`;
    await withTimeout(sock.sendMessage(jid, { text }), SEND_TIMEOUT_MS);
  },
};

async function connect() {
  const { state, saveCreds } = await useMultiFileAuthState(authDir);

  // Newer WhatsApp Web versions are needed from time to time; fall back to
  // the version bundled with the library when the lookup fails.
  let version;
  try {
    ({ version } = await fetchLatestBaileysVersion());
  } catch (error) {
    log.warn('Could not look up the latest WhatsApp Web version, using the built-in one.');
  }

  sock = makeWASocket({
    ...(version ? { version } : {}),
    auth: state,
    logger: pino({ level: process.env.LOG_LEVEL ?? 'warn' }),
    browser: Browsers.appropriate('Massar'),
    markOnlineOnConnect: false,
    syncFullHistory: false,
  });

  sock.ev.on('creds.update', saveCreds);

  sock.ev.on('connection.update', ({ connection, lastDisconnect, qr }) => {
    if (qr) {
      latestQr = qr;
      log.info('Scan this QR code: WhatsApp > Settings > Linked devices > Link a device');
      qrcode.generate(qr, { small: true });
    }

    if (connection === 'open') {
      open = true;
      latestQr = null;
      retryMs = 2_000;
      sender = String(sock.user?.id ?? '').split('@')[0].split(':')[0] || null;
      wrongAccount = expectedSender !== null && sender !== expectedSender;

      if (wrongAccount) {
        log.error(
          `Linked to ${maskPhone(sender)} but SENDER_NUMBER is ${maskPhone(expectedSender)}. ` +
            'Sending is disabled. Delete the auth_state folder and link the right account.',
        );
      } else {
        log.info(`WhatsApp connected as ${maskPhone(sender)}. Ready to send codes.`);
      }
    }

    if (connection === 'close') {
      open = false;
      const status = lastDisconnect?.error?.output?.statusCode;

      if (status === DisconnectReason.loggedOut) {
        log.error(
          'WhatsApp logged this device out (removed from Linked devices). ' +
            'Stop this service, delete the auth_state folder, start it again and scan a new QR code.',
        );
        return;
      }

      // 515 is normal right after scanning the QR code: reconnect at once.
      const delay = status === DisconnectReason.restartRequired ? 0 : retryMs;
      if (delay) retryMs = Math.min(retryMs * 2, 30_000);
      log.warn(`Connection closed (${status ?? 'unknown'}). Reconnecting${delay ? ` in ${delay / 1000}s` : ''}...`);
      setTimeout(() => connect().catch((e) => log.error('Reconnect failed:', e.message)), delay);
    }
  });
}

const qrPageToken = process.env.QR_PAGE_TOKEN || null;
if (qrPageToken && qrPageToken.length < 16) {
  log.error('QR_PAGE_TOKEN must be at least 16 characters.');
  process.exit(1);
}

const server = createServer({ apiKey, bridge, log, qrPageToken });

server.listen(port, host, () => {
  log.info(`Massar WhatsApp bridge listening on http://${host}:${port}`);
  if (host !== '127.0.0.1' && host !== 'localhost') {
    log.warn('HOST is not localhost: anything that can reach this port can try the API key.');
  }
});

connect().catch((error) => {
  log.error('Could not start WhatsApp:', error.message);
  process.exit(1);
});

process.on('unhandledRejection', (reason) => log.error('Unhandled rejection:', reason?.message ?? reason));

for (const signal of ['SIGINT', 'SIGTERM']) {
  process.on(signal, () => {
    log.info('Shutting down...');
    server.close();
    sock?.end(undefined);
    process.exit(0);
  });
}
