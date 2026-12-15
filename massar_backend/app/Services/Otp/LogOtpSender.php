<?php

namespace App\Services\Otp;

use Illuminate\Support\Facades\Log;

/**
 * Local-testing sender: nothing is sent, the code is written to the Laravel
 * log. Putting live codes in logs is a security hole, so it refuses to work
 * in production.
 */
class LogOtpSender implements OtpSender
{
    public function send(string $recipient, string $code, int $ttlSeconds): void
    {
        if (app()->isProduction()) {
            throw new OtpDeliveryException(
                'The "log" OTP driver cannot be used in production. Set OTP_DRIVER=whatsapp.'
            );
        }

        Log::info("[OTP] code {$code} for {$recipient} (valid {$ttlSeconds}s)");
    }
}
