<?php

namespace App\Services\Otp;

interface EmailCodeSender
{
    /**
     * Email a one-time code to confirm the address.
     *
     * @throws OtpDeliveryException when the email could not be sent
     */
    public function send(string $email, string $code, int $ttlSeconds): void;
}
