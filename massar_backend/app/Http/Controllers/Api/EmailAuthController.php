<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Api\Concerns\SendsEmailCode;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\Otp\EmailOtpService;
use App\Services\Otp\VerifyResult;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

/**
 * Confirms an email sign-up with the code that was emailed to it.
 * (Sign-up and login themselves stay in AuthController.)
 */
class EmailAuthController extends Controller
{
    use ApiResponse, SendsEmailCode;

    public function __construct(private readonly EmailOtpService $codes)
    {
    }

    public function verify(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email|max:255',
            'code' => 'required|digits:' . (int) config('otp.length'),
        ]);

        if ($validator->fails()) {
            return $this->errorResponse(
                'Enter the ' . (int) config('otp.length') . '-digit code.',
                422,
                $validator->errors()->toArray()
            );
        }

        $user = User::where('email', $request->email)->first();

        if (!$user) {
            return $this->notFoundResponse('No account found with this email');
        }

        $result = $this->codes->verify($user->email, (string) $request->code);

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

        if (!$user->email_verified_at) {
            $user->forceFill(['email_verified_at' => now()])->save();
        }

        return $this->successResponse([
            'user' => new UserResource($user),
            'token' => $user->createToken('auth_token')->plainTextToken,
            'token_type' => 'Bearer',
        ], 'Email verified');
    }

    public function resend(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email|max:255',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $user = User::where('email', $request->email)->first();

        if (!$user) {
            return $this->notFoundResponse('No account found with this email');
        }

        if (!$user->needsEmailCode()) {
            return $this->errorResponse('This email is already verified. Please log in.', 422);
        }

        return $this->sendEmailCode($this->codes, $user->email, 'Verification code sent');
    }
}
