<?php

namespace App\Services\Otp;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

/**
 * Short-lived, single-use codes for one key (a phone number or an email).
 * Codes are random digits, stored only as a keyed hash, and limited in how
 * often they can be sent and guessed. Subclasses say where codes are stored
 * and how they are delivered.
 */
abstract class OneTimeCodeService
{
    /** @return class-string<Model> model with a key column, code_hash, attempts, expires_at, consumed_at */
    abstract protected function model(): string;

    /** Name of the column that holds the phone number / email. */
    abstract protected function keyColumn(): string;

    /** @throws OtpDeliveryException */
    abstract protected function deliver(string $key, string $code, int $ttl): void;

    /**
     * Create a fresh code for a key and deliver it. Any earlier unused code
     * for the same key stops working.
     *
     * @return int seconds the new code is valid for
     * @throws OtpThrottledException  too many codes requested for this key
     * @throws OtpDeliveryException   the code could not be delivered
     */
    public function issue(string $key): int
    {
        $ttl = (int) config('otp.ttl_seconds');
        $model = $this->model();
        $column = $this->keyColumn();

        $sentLastHour = $model::where($column, $key)
            ->where('created_at', '>=', now()->subHour())
            ->count();

        if ($sentLastHour >= (int) config('otp.max_sends_per_hour')) {
            throw new OtpThrottledException('Too many codes requested.');
        }

        $code = $this->generateCode();

        $otp = DB::transaction(function () use ($model, $column, $key, $code, $ttl) {
            $model::where($column, $key)
                ->whereNull('consumed_at')
                ->update(['consumed_at' => now()]);

            return $model::create([
                $column => $key,
                'code_hash' => $this->hash($key, $code),
                'attempts' => 0,
                'expires_at' => now()->addSeconds($ttl),
            ]);
        });

        try {
            $this->deliver($key, $code, $ttl);
        } catch (OtpDeliveryException $e) {
            // Don't count (or leave usable) a code the person never received.
            $otp->delete();
            throw $e;
        }

        return $ttl;
    }

    public function verify(string $key, string $code): VerifyResult
    {
        $model = $this->model();
        $column = $this->keyColumn();

        return DB::transaction(function () use ($model, $column, $key, $code) {
            $otp = $model::where($column, $key)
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

            if (!hash_equals($otp->code_hash, $this->hash($key, $code))) {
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
    private function hash(string $key, string $code): string
    {
        return hash_hmac('sha256', $key . '|' . $code, (string) config('app.key'));
    }
}
