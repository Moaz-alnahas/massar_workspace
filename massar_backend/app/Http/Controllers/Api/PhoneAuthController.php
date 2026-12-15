<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\Otp\OtpDeliveryException;
use App\Services\Otp\OtpService;
use App\Services\Otp\OtpThrottledException;
use App\Services\Otp\VerifyResult;
use App\Support\PhoneNumber;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

/**
 * Sign up / log in with a phone number. The number is confirmed with a
 * short-lived code sent over WhatsApp. (Email accounts keep using AuthController.)
 */
class PhoneAuthController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly OtpService $otp)
    {
    }

    public function register(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'phone' => 'required|string|max:30',
            'password' => 'required|string|min:6',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $phone = PhoneNumber::normalize($request->phone);

        if ($phone === null) {
            return $this->invalidPhoneResponse();
        }

        $user = User::where('phone', $phone)->first();

        if ($user && $user->phone_verified_at) {
            return $this->errorResponse(
                'This number is already registered. Please log in.',
                422,
                ['phone' => ['This number is already registered.']]
            );
        }

        if ($user) {
            // A sign-up that was never confirmed: let the person start over.
            $user->update(['password' => $request->password]);
        } else {
            $user = User::create([
                'name' => 'user_' . $phone,
                'phone' => $phone,
                'password' => $request->password,
            ]);
        }

        return $this->sendCode($user->phone, 'Verification code sent', 201);
    }

    public function verify(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'phone' => 'required|string|max:30',
            'code' => 'required|digits:' . (int) config('otp.length'),
        ]);

        if ($validator->fails()) {
            return $this->errorResponse(
                'Enter the ' . (int) config('otp.length') . '-digit code.',
                422,
                $validator->errors()->toArray()
            );
        }

        $phone = PhoneNumber::normalize($request->phone);
        $user = $phone ? User::where('phone', $phone)->first() : null;

        if (!$user) {
            return $this->notFoundResponse('No account found with this number');
        }

        $result = $this->otp->verify($phone, (string) $request->code);

        if ($result !== VerifyResult::Ok) {
            return match ($result) {
                VerifyResult::Expired => $this->errorResponse(
                    'The code has expired. Request a new one.', 422, ['reason' => 'expired']
                ),
                VerifyResult::Locked => $this->errorResponse(
                    'Too many wrong attempts. Request a new code.', 429, ['reason' => 'locked']
                ),
                default => $this->errorResponse(
                    'The code is incorrect.', 422, ['reason' => 'invalid']
                ),
            };
        }

        if (!$user->phone_verified_at) {
            $user->forceFill(['phone_verified_at' => now()])->save();
        }

        return $this->tokenResponse($user, 'Phone number verified');
    }

    public function resend(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'phone' => 'required|string|max:30',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $phone = PhoneNumber::normalize($request->phone);

        if ($phone === null) {
            return $this->invalidPhoneResponse();
        }

        $user = User::where('phone', $phone)->first();

        if (!$user) {
            return $this->notFoundResponse('No account found with this number');
        }

        if ($user->phone_verified_at) {
            return $this->errorResponse('This number is already verified. Please log in.', 422);
        }

        return $this->sendCode($phone, 'Verification code sent');
    }

    public function login(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'phone' => 'required|string|max:30',
            'password' => 'required|string',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $phone = PhoneNumber::normalize($request->phone);

        if ($phone === null) {
            return $this->invalidPhoneResponse();
        }

        $user = User::where('phone', $phone)->first();

        if (!$user) {
            return $this->notFoundResponse('No account found with this number');
        }

        if (!Hash::check($request->password, $user->password)) {
            return $this->unauthorizedResponse('Invalid credentials');
        }

        if (!$user->phone_verified_at) {
            return $this->errorResponse(
                'Please confirm your phone number first.',
                403,
                ['requires_verification' => true, 'phone' => $phone]
            );
        }

        return $this->tokenResponse($user, 'Login successful');
    }

    private function sendCode(string $phone, string $message, int $status = 200): JsonResponse
    {
        try {
            $expiresIn = $this->otp->issue($phone);
        } catch (OtpThrottledException) {
            return $this->errorResponse(
                'Too many codes requested for this number. Try again later.',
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
            ['phone' => $phone, 'expires_in' => $expiresIn],
            $message,
            $status
        );
    }

    private function tokenResponse(User $user, string $message): JsonResponse
    {
        return $this->successResponse([
            'user' => new UserResource($user),
            'token' => $user->createToken('auth_token')->plainTextToken,
            'token_type' => 'Bearer',
        ], $message);
    }

    private function invalidPhoneResponse(): JsonResponse
    {
        return $this->errorResponse(
            'Enter a valid phone number.',
            422,
            ['phone' => ['Enter a valid phone number.']]
        );
    }
}
