<?php

namespace App\Services\Otp;

use App\Models\EmailOtp;

/** Codes that confirm an email address, delivered by email. */
class EmailOtpService extends OneTimeCodeService
{
    public function __construct(private readonly EmailCodeSender $sender)
    {
    }

    protected function model(): string
    {
        return EmailOtp::class;
    }

    protected function keyColumn(): string
    {
        return 'email';
    }

    protected function deliver(string $key, string $code, int $ttl): void
    {
        $this->sender->send($key, $code, $ttl);
    }
}
