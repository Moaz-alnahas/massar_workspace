<?php

namespace App\Services\Otp;

use App\Models\PhoneOtp;

/** Codes that confirm a phone number, delivered over WhatsApp. */
class OtpService extends OneTimeCodeService
{
    public function __construct(private readonly OtpSender $sender)
    {
    }

    protected function model(): string
    {
        return PhoneOtp::class;
    }

    protected function keyColumn(): string
    {
        return 'phone';
    }

    protected function deliver(string $key, string $code, int $ttl): void
    {
        // Development helper: deliver to one fixed number instead.
        $this->sender->send(config('otp.test_recipient') ?: $key, $code, $ttl);
    }
}
