# Massar WhatsApp bridge

A small local service that sends Massar's sign-up codes on WhatsApp **from one
linked account** (the owner's number, +963 981 174 823). Laravel calls it; it is
not reachable from outside the computer.

```
Flutter app ──> Laravel (:8000) ──POST /send-otp──> this bridge (:3001) ──> WhatsApp
```

> **Read this first.** The bridge speaks WhatsApp Web's unofficial protocol
> (Baileys). WhatsApp's terms do not allow automated messages through it, so the
> linked number **can be banned**, and WhatsApp limits how many *new* chats a
> number may start. It is fine for development and a small launch. For real
> production use the official WhatsApp Business Cloud API instead
> (`OTP_DRIVER=whatsapp` in Laravel, already supported).

## One-time setup

Needs Node 20+ (tested on 22).

```bash
cd massar_whatsapp_bridge
npm install
```

`.env` is already created for this machine (random `BRIDGE_API_KEY`, matching
`WHATSAPP_BRIDGE_KEY` in `massar_backend/.env`). On another machine copy
`.env.example` to `.env`, make a key, and put the same value in Laravel's `.env`:

```bash
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

## Run everything (3 terminals)

**1. Laravel** (if it is not already running)

```bash
cd massar_backend
php artisan serve --host=0.0.0.0 --port=8000
```

**2. The bridge**

```bash
cd massar_whatsapp_bridge
npm start
```

The first time, a **QR code** appears in the terminal. On the phone that has
0981174823: WhatsApp → **Settings → Linked devices → Link a device** → scan it.
The terminal then prints `WhatsApp connected as +9639******23. Ready to send
codes.` The session is saved in `auth_state/`, so next time there is no QR.

**3. The app** (`cd massar && flutter run ...`). Sign up with a phone number:
the code arrives on WhatsApp from 0981174823 and is valid for 5 minutes.

Check the link at any time: <http://127.0.0.1:3001/health> →
`{"connected":true,"sender":"963981174823"}`.

## Things to know

- **Testing with your own phone.** The local `massar_backend/.env` has
  `OTP_TEST_RECIPIENT=963981174823`, which sends *every* code to that number
  (a message to yourself, in the "Message yourself" chat) whatever number is
  typed in the app. Remove that line to send to the number that signed up.
- **Wrong account scanned.** `SENDER_NUMBER` makes the bridge refuse to send
  from any other account. Stop it, delete `auth_state/`, start again, rescan.
- **"Logged out" / removed from Linked devices.** Same fix: stop, delete
  `auth_state/`, start, rescan.
- **Sign-up says it could not send the code.** The bridge is not running or not
  linked: check the `/health` URL above. Laravel's log (`storage/logs/laravel.log`)
  says why (`WhatsApp bridge unreachable` / `rejected ... not_connected`).
- **`auth_state/` is a secret** (anyone with it can send as that number). It and
  `.env` are git-ignored; never commit or share them.
- A number that is not on WhatsApp gets error `not_on_whatsapp` (HTTP 404).
- **If WhatsApp stops accepting the connection** (errors such as 405), the
  library is out of date: `npm install @whiskeysockets/baileys@latest --save-exact`
  and restart.

## API

`POST /send-otp` — header `X-Api-Key: <BRIDGE_API_KEY>`, JSON body:

| field | |
|---|---|
| `phone` | international number, digits (a leading `+` or `00` is accepted) |
| `otp` | 4–8 digits |
| `ttl_seconds` | optional; used for "valid for N minutes" in the message |

Answers `200 {"ok":true}`, or `{"error": ...}` with `401 unauthorized`,
`400 invalid_phone | invalid_otp | invalid_json`, `404 not_on_whatsapp`,
`413 payload_too_large`, `502 send_failed`, `503 not_connected`.

## Tests

```bash
npm test
```

20 tests with a fake WhatsApp connection (nothing is sent to anyone).
