<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Phone OTP (one-time code) settings
    |--------------------------------------------------------------------------
    |
    | Codes are random digits, stored only as a keyed hash, valid for a short
    | time and single use. Everything is configurable through .env.
    |
    */

    // Seconds a code stays valid.
    'ttl_seconds' => (int) env('OTP_TTL_SECONDS', 300),

    'length' => (int) env('OTP_LENGTH', 6),

    // Wrong guesses allowed per code before a new one must be requested.
    'max_attempts' => (int) env('OTP_MAX_ATTEMPTS', 5),

    // Codes that may be sent to one number per hour (stops WhatsApp spam/cost).
    'max_sends_per_hour' => (int) env('OTP_MAX_SENDS_PER_HOUR', 5),

    // Country code assumed for numbers typed without one (09xxxxxxxx).
    'default_country_code' => env('OTP_DEFAULT_COUNTRY_CODE', '963'),

    /*
    | How the code is delivered:
    |   "log"      - writes the code to the Laravel log. LOCAL TESTING ONLY;
    |                refuses to run when APP_ENV=production.
    |   "whatsapp" - sends it with the WhatsApp Business Cloud API (Meta).
    |   "whatsapp_bridge" - sends it through the local Node service in
    |                massar_whatsapp_bridge/, linked to one WhatsApp number by
    |                QR code. Unofficial: the number can be banned by WhatsApp.
    */
    'driver' => env('OTP_DRIVER', 'log'),

    // Development helper: when set (digits, international format, e.g.
    // 963981174823) EVERY code is delivered to this number instead of the one
    // that signed up. Leave empty in production.
    'test_recipient' => env('OTP_TEST_RECIPIENT'),

    // The local WhatsApp bridge (driver "whatsapp_bridge").
    'bridge' => [
        'url' => env('WHATSAPP_BRIDGE_URL', 'http://127.0.0.1:3001'),
        // Must equal BRIDGE_API_KEY in massar_whatsapp_bridge/.env.
        'key' => env('WHATSAPP_BRIDGE_KEY'),
    ],

    'whatsapp' => [
        'token' => env('WHATSAPP_TOKEN'),
        'phone_number_id' => env('WHATSAPP_PHONE_NUMBER_ID'),
        // Name of an approved "authentication" message template.
        'template' => env('WHATSAPP_OTP_TEMPLATE', 'otp_code'),
        'language' => env('WHATSAPP_TEMPLATE_LANGUAGE', 'en'),
        'api_version' => env('WHATSAPP_API_VERSION', 'v21.0'),
    ],

    /*
    | Codes for email sign-ups:
    |   "mail"  - Laravel's mailer (MAIL_* settings). Needs SMTP, which
    |             Render's free plan blocks.
    |   "brevo" - Brevo's HTTP API (BREVO_API_KEY). Works on Render free.
    */
    'email' => [
        'driver' => env('EMAIL_CODE_DRIVER', 'mail'),
        'brevo_key' => env('BREVO_API_KEY'),
    ],

];
