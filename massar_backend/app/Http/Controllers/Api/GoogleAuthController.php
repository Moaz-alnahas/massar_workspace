<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\Google\GoogleIdentity;
use App\Services\Google\GoogleTokenVerifier;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

/**
 * "Continue with Google" in the app: the app signs in with Google and sends
 * the ID token here. Google has already confirmed the email, so no code is
 * needed. Signs up on first use, logs in after that.
 */
class GoogleAuthController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly GoogleTokenVerifier $verifier)
    {
    }

    public function signIn(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'id_token' => 'required|string|max:4096',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $google = $this->verifier->verify($request->id_token);

        if (!$google) {
            return $this->unauthorizedResponse('Google sign-in failed. Please try again.');
        }

        [$user, $isNew] = $this->findOrCreate($google);

        return $this->successResponse([
            'user' => new UserResource($user),
            'token' => $user->createToken('auth_token')->plainTextToken,
            'token_type' => 'Bearer',
            'is_new' => $isNew,
        ], 'Google login successful', $isNew ? 201 : 200);
    }

    /** @return array{0: User, 1: bool} the user, and whether it was just created */
    private function findOrCreate(GoogleIdentity $google): array
    {
        $user = User::where('provider', 'google')->where('provider_id', $google->id)->first();

        if ($user) {
            return [$user, false];
        }

        // Same address as an existing account (an email sign-up, say):
        // Google has proved the person owns it, so it is the same person.
        $user = User::where('email', $google->email)->first();

        if ($user) {
            if (!$user->email_verified_at) {
                $user->forceFill(['email_verified_at' => now()])->save();
            }

            return [$user, false];
        }

        $user = User::create([
            'name' => $this->uniqueName($google->name ?: Str::before($google->email, '@')),
            'email' => $google->email,
            // Never typed by anyone: the account signs in with Google.
            'password' => Str::random(40),
            'provider' => 'google',
            'provider_id' => $google->id,
            'profile_image' => $google->picture,
        ]);
        $user->forceFill(['email_verified_at' => now()])->save();

        return [$user, true];
    }

    // Display names are unique in this app.
    private function uniqueName(string $base): string
    {
        $base = Str::limit(trim($base), 200, '') ?: 'user';
        $name = $base;

        while (User::where('name', $name)->exists()) {
            $name = $base . random_int(100, 99999);
        }

        return $name;
    }
}
