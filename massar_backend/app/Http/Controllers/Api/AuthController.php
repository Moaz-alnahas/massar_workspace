<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Api\Concerns\SendsEmailCode;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\EmailOtp;
use App\Models\PhoneOtp;
use App\Models\Place;
use App\Models\User;
use App\Services\Otp\EmailOtpService;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use Laravel\Socialite\Facades\Socialite;

class AuthController extends Controller
{
    use ApiResponse, SendsEmailCode;

    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email',
            'password' => 'required|string|min:6',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        if (!Auth::attempt($request->only('email', 'password'))) {
            return $this->unauthorizedResponse('Invalid credentials');
        }

        $user = Auth::user();

        // An email sign-up that never entered its code: the app sends a new
        // one and opens the code screen.
        if ($user->needsEmailCode()) {
            return $this->errorResponse(
                'Please confirm your email first.',
                403,
                ['requires_verification' => true, 'email' => $user->email]
            );
        }

        $token = $user->createToken('auth_token')->plainTextToken;

        return $this->successResponse([
            'user' => new UserResource($user),
            'token' => $token,
            'token_type' => 'Bearer'
        ], 'Login successful');
    }

    /**
     * Email sign-up: the account is created unconfirmed and a code is sent to
     * the address. POST /api/auth/email/verify with that code logs it in.
     */
    public function register(Request $request, EmailOtpService $codes)
    {
        // `name` and `password_confirmation` are optional so a simple
        // email + password form works; the old full payload still does too.
        $validator = Validator::make($request->all(), [
            'name' => 'nullable|string|max:255',
            'email' => 'required|email|max:255',
            'password' => 'required|string|min:6',
            'password_confirmation' => 'nullable|same:password',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $existing = User::where('email', $request->email)->first();

        // Taken, unless it is an earlier sign-up that never entered its code:
        // that person may start over (new password, new code).
        if ($existing && !$existing->needsEmailCode()) {
            return $this->validationErrorResponse(['email' => ['The email has already been taken.']]);
        }

        if ($request->filled('name')) {
            $nameTaken = User::where('name', $request->name)
                ->when($existing, fn ($q) => $q->where('id', '!=', $existing->id))
                ->exists();

            if ($nameTaken) {
                return $this->validationErrorResponse(['name' => ['The name has already been taken.']]);
            }
        }

        if ($existing) {
            $existing->update(array_filter([
                'password' => $request->password,
                'name' => $request->filled('name') ? $request->name : null,
            ]));
            $user = $existing;
        } else {
            $user = User::create([
                'name' => $request->filled('name') ? $request->name : $this->uniqueNameFromEmail($request->email),
                'email' => $request->email,
                'password' => Hash::make($request->password),
            ]);
        }

        return $this->sendEmailCode($codes, $user->email, 'Verification code sent', 201);
    }

    // Display names are unique in this app: derive one from the email's
    // local part and add digits until it is free.
    private function uniqueNameFromEmail(string $email): string
    {
        $base = Str::limit(Str::before($email, '@'), 200, '');
        $name = $base;

        while (User::where('name', $name)->exists()) {
            $name = $base . random_int(100, 99999);
        }

        return $name;
    }

    public function guestLogin(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'device_id' => 'required|string|unique:users,device_id',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors()->toArray());
        }

        $user = User::firstOrCreate(
            ['device_id' => $request->device_id],
            ['provider' => 'guest', 'name' => 'Guest-' . rand(1000,9999)]
        );

        $token = $user->createToken('auth_token')->plainTextToken;

        return $this->successResponse([
            'user' => new UserResource($user),
            'token' => $token,
            'token_type' => 'Bearer'
        ], 'Guest login successful', 201);
    }

    public function redirectToGoogle()
    {
        return Socialite::driver('google')
            ->stateless()
            ->redirect();
    }

    public function handleGoogleCallback()
    {
        try {
            $googleUser = Socialite::driver('google')->stateless()->user();
            
            $user = User::updateOrCreate([
                'provider_id' => $googleUser->getId(),
                'provider' => 'google',
            ], [
                'name' => $googleUser->getName(),
                'email' => $googleUser->getEmail(),
                'profile_image' => $googleUser->getAvatar(),
            ]);

            $token = $user->createToken('auth_token')->plainTextToken;

            return $this->successResponse([
                'user' => new UserResource($user),
                'token' => $token,
                'token_type' => 'Bearer'
            ], 'Google login successful');

        } catch (\Exception $e) {
            return $this->errorResponse('Google authentication failed', 400);
        }
    }

    public function redirectToFacebook()
    {
        return Socialite::driver('facebook')
            ->stateless()
            ->redirect();
    }

    public function handleFacebookCallback()
    {
        try {
            $facebookUser = Socialite::driver('facebook')->stateless()->user();
            
            $user = User::updateOrCreate([
                'provider_id' => $facebookUser->getId(),
                'provider' => 'facebook',
            ], [
                'name' => $facebookUser->getName(),
                'email' => $facebookUser->getEmail(),
                'profile_image' => $facebookUser->getAvatar(),
            ]);

            $token = $user->createToken('auth_token')->plainTextToken;

            return $this->successResponse([
                'user' => new UserResource($user),
                'token' => $token,
                'token_type' => 'Bearer'
            ], 'Facebook login successful');

        } catch (\Exception $e) {
            return $this->errorResponse('Facebook authentication failed', 400);
        }
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();
        
        return $this->successResponse(null, 'Logout successful');
    }

    public function profile(Request $request)
    {
        return $this->successResponse(new UserResource($request->user()));
    }

    public function updateProfile(Request $request)
    {
        $user = $request->user();
        
        $validator = Validator::make($request->all(), [
            'name' => 'sometimes|string|max:255|unique:users,name,' . $user->id,
            'email' => 'sometimes|email|max:255|unique:users,email,' . $user->id,
            // Sent as multipart (POST with _method=PUT: PHP only reads multipart on POST).
            'image' => 'sometimes|file|image|mimes:jpeg,png,jpg,gif,webp|max:2048',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $data = $request->only(['name', 'email']);

        if ($request->hasFile('image')) {
            $this->deleteStoredProfileImage($user);
            $data['profile_image'] = $request->file('image')->store('profiles', 'public');
        }

        $user->update($data);

        return $this->successResponse(new UserResource($user), 'Profile updated successfully');
    }

    /**
     * POST /api/profile/avatar (multipart, field `avatar`): sets the signed-in
     * user's photo. The file goes to the public disk under profiles/ (served
     * at /storage/profiles/... once `php artisan storage:link` has run) and
     * the previous uploaded photo is deleted. Returns the updated user.
     */
    public function uploadAvatar(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'avatar' => 'required|file|image|mimes:jpeg,png,jpg,gif,webp|max:4096',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $user = $request->user();

        // Store the new file first, so a failed upload keeps the old photo.
        $path = $request->file('avatar')->store('profiles', 'public');

        if (!$path) {
            return $this->errorResponse('Could not save the photo. Please try again.', 500);
        }

        $this->deleteStoredProfileImage($user);
        $user->forceFill(['profile_image' => $path])->save();

        return $this->successResponse(new UserResource($user->fresh()), 'Profile photo updated');
    }

    /**
     * DELETE /api/profile/avatar: removes the signed-in user's photo (the file
     * too, when it is one of ours) and returns the updated user.
     */
    public function deleteAvatar(Request $request)
    {
        $user = $request->user();

        $this->deleteStoredProfileImage($user);
        $user->forceFill(['profile_image' => null])->save();

        return $this->successResponse(new UserResource($user->fresh()), 'Profile photo removed');
    }

    /**
     * "Delete account": removes the signed-in user and everything that is
     * theirs (tokens, favourites, ratings, photo, pending sign-up codes).
     *
     * A password account must confirm with its password; guests and
     * Google/Facebook accounts have none to ask for. Admins cannot delete
     * themselves here, so the dashboard can never be left without one.
     */
    public function deleteAccount(Request $request)
    {
        $user = $request->user();

        if ($user->role === 'admin') {
            return $this->forbiddenResponse('Admin accounts cannot be deleted here.');
        }

        if ($user->provider === null) {
            $validator = Validator::make($request->all(), ['password' => 'required|string']);

            if ($validator->fails()) {
                return $this->validationErrorResponse($validator->errors());
            }

            if (!Hash::check($request->password, $user->password)) {
                return $this->errorResponse('Current password is incorrect', 400);
            }
        }

        $ratedPlaceIds = $user->ratings()->pluck('place_id');

        DB::transaction(function () use ($user) {
            $this->deleteStoredProfileImage($user);

            if ($user->phone) {
                PhoneOtp::where('phone', $user->phone)->delete();
            }

            if ($user->email) {
                EmailOtp::where('email', $user->email)->delete();
            }

            $user->tokens()->delete();
            $user->delete(); // favourites and ratings go with it (cascade)
        });

        // Their ratings no longer count towards a place's average.
        Place::whereIn('id', $ratedPlaceIds)->get()->each->updateRating();

        return $this->successResponse(null, 'Account deleted');
    }

    /** Removes the user's uploaded photo; a Google/Facebook avatar is only a URL, not a file of ours. */
    private function deleteStoredProfileImage(User $user): void
    {
        $path = $user->profile_image;

        if ($path && !str_starts_with($path, 'http')) {
            Storage::disk('public')->delete($path);
        }
    }

    public function changePassword(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'old_password' => 'required|string',
            'new_password' => 'required|string|min:6|confirmed',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $user = $request->user();

        if (!Hash::check($request->old_password, $user->password)) {
            return $this->errorResponse('Current password is incorrect', 400);
        }

        $user->update([
            'password' => Hash::make($request->new_password)
        ]);

        return $this->successResponse(null, 'Password changed successfully');
    }
}
