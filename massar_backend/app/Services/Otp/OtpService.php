<?php

namespace App\Services\Otp;

use App\Models\PhoneOtp;
use Illuminate\Support\Facades\DB;

class OtpService
{
    public function __construct(private readonly OtpSender $sender)
    {
    }

    /**
     * Create a fresh code for a number and deliver it. Any earlier unused
     * code for the same number stops working.
     *
     * @return int seconds the new code is valid for
     * @throws OtpThrottledException  too many codes requested for this number
     * @throws OtpDeliveryException   the code could not be delivered
     */
    public function issue(string $phone): int
    {
        $ttl = (int) config('otp.ttl_seconds');

        $sentLastHour = PhoneOtp::where('phone', $phone)
            ->where('created_at', '>=', now()->subHour())
            ->count();

        if ($sentLastHour >= (int) config('otp.max_sends_per_hour')) {
            throw new OtpThrottledException('Too many codes requested for this number.');
        }

        $code = $this->generateCode();

        $otp = DB::transaction(function () use ($phone, $code, $ttl) {
            PhoneOtp::where('phone', $phone)
                ->whereNull('consumed_at')
                ->update(['consumed_at' => now()]);

            return PhoneOtp::create([
                'phone' => $phone,
                'code_hash' => $this->hash($phone, $code),
                'attempts' => 0,
                'expires_at' => now()->addSeconds($ttl),
            ]);
        });

        // Development helper: deliver to one fixed number instead.
        $recipient = config('otp.test_recipient') ?: $phone;

        try {
            $this->sender->send($recipient, $code, $ttl);
        } catch (OtpDeliveryException $e) {
            // Don't count (or leave usable) a code the person never received.
            $otp->delete();
            throw $e;
        }

        return $ttl;
    }

    public function verify(string $phone, string $code): VerifyResult
    {
        return DB::transaction(function () use ($phone, $code) {
            $otp = PhoneOtp::where('phone', $phone)
                ->whereNull('consumed_at')
                ->latest('id')
                ->lockForUpdate()
                ->first();

            if (!$otp) {
                return VerifyResult::Invalid;
            }

            if ($otp->expires_at->isPast()) {
                return VerifyResult::Expired;
            }

            if ($otp->attempts >= (int) config('otp.max_attempts')) {
                return VerifyResult::Locked;
            }

            $otp->increment('attempts');

            if (!hash_equals($otp->code_hash, $this->hash($phone, $code))) {
                return VerifyResult::Invalid;
            }

            $otp->update(['consumed_at' => now()]);

            return VerifyResult::Ok;
        });
    }

    private function generateCode(): string
    {
        $length = max(4, (int) config('otp.length'));

        return str_pad((string) random_int(0, (10 ** $length) - 1), $length, '0', STR_PAD_LEFT);
    }

    // Keyed hash: a stolen table doesn't hand out valid codes.
    private function hash(string $phone, string $code): string
    {
        return hash_hmac('sha256', $phone . '|' . $code, (string) config('app.key'));
    }
}
