<?php

namespace App\Services\Otp;

use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Sends the sign-up code with Brevo's HTTP API (free: 300 emails a day).
 * HTTPS instead of SMTP, so it works on hosts that block SMTP ports, such as
 * Render's free plan. Needs BREVO_API_KEY and a sender address verified in
 * Brevo (MAIL_FROM_ADDRESS).
 */
class BrevoEmailCodeSender implements EmailCodeSender
{
    public function send(string $email, string $code, int $ttlSeconds): void
    {
        $key = config('otp.email.brevo_key');
        $from = config('mail.from.address');

        if (empty($key) || empty($from) || $from === 'hello@example.com') {
            throw new OtpDeliveryException('Set BREVO_API_KEY and MAIL_FROM_ADDRESS to email sign-up codes.');
        }

        try {
            $response = Http::withHeaders(['api-key' => $key])
                ->acceptJson()
                ->timeout(15)
                ->post('https://api.brevo.com/v3/smtp/email', [
                    'sender' => ['email' => $from, 'name' => (string) (config('mail.from.name') ?: config('app.name'))],
                    'to' => [['email' => $email]],
                    'subject' => EmailCodeMessage::subject($code),
                    'textContent' => EmailCodeMessage::body($code, $ttlSeconds),
                ]);
        } catch (Throwable $e) {
            throw new OtpDeliveryException('Could not reach Brevo: ' . $e->getMessage(), 0, $e);
        }

        if (!$response->successful()) {
            throw new OtpDeliveryException(
                'Brevo refused the email (HTTP ' . $response->status() . '): ' . $response->body()
            );
        }
    }
}
