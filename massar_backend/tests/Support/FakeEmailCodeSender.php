<?php

namespace Tests\Support;

use App\Services\Otp\EmailCodeSender;
use App\Services\Otp\OtpDeliveryException;

/** Captures the sign-up codes that would have been emailed. */
class FakeEmailCodeSender implements EmailCodeSender
{
    /** @var array<int, array{email: string, code: string, ttl: int}> */
    public array $sent = [];

    public bool $fail = false;

    public function send(string $email, string $code, int $ttlSeconds): void
    {
        if ($this->fail) {
            throw new OtpDeliveryException('simulated delivery failure');
        }

        $this->sent[] = ['email' => $email, 'code' => $code, 'ttl' => $ttlSeconds];
    }

    public function lastCode(): string
    {
        return end($this->sent)['code'];
    }
}
