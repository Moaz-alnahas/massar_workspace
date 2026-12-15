<?php

namespace Tests\Support;

use App\Services\Otp\OtpDeliveryException;
use App\Services\Otp\OtpSender;

/** Captures what would have been sent over WhatsApp. */
class FakeOtpSender implements OtpSender
{
    /** @var array<int, array{recipient: string, code: string, ttl: int}> */
    public array $sent = [];

    public bool $fail = false;

    public function send(string $recipient, string $code, int $ttlSeconds): void
    {
        if ($this->fail) {
            throw new OtpDeliveryException('simulated delivery failure');
        }

        $this->sent[] = ['recipient' => $recipient, 'code' => $code, 'ttl' => $ttlSeconds];
    }

    public function lastCode(): string
    {
        return end($this->sent)['code'];
    }
}
