<?php

namespace App\Http\Controllers\Api\Concerns;

use App\Services\Otp\EmailOtpService;
use App\Services\Otp\OtpDeliveryException;
use App\Services\Otp\OtpThrottledException;
use Illuminate\Http\JsonResponse;

/** Issues and emails a sign-up code; answers with what the app needs to open the code screen. */
trait SendsEmailCode
{
    protected function sendEmailCode(EmailOtpService $codes, string $email, string $message, int $status = 200): JsonResponse
    {
        try {
            $expiresIn = $codes->issue($email);
        } catch (OtpThrottledException) {
            return $this->errorResponse(
                'Too many codes requested for this email. Try again later.',
                429
            );
        } catch (OtpDeliveryException $e) {
            report($e);

            return $this->errorResponse(
                'We could not send the code right now. Please try again in a moment.',
                503
            );
        }

        return $this->successResponse(
            ['email' => $email, 'expires_in' => $expiresIn],
            $message,
            $status
        );
    }
}
