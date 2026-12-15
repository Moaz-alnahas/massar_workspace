<?php

namespace App\Services\Otp;

interface OtpSender
{
    /**
     * Deliver a one-time code.
     *
     * @param  string  $recipient  digits with country code, e.g. 963981174823
     * @throws OtpDeliveryException when the code could not be delivered
     */
    public function send(string $recipient, string $code, int $ttlSeconds): void;
}
