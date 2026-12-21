<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\User;
use Illuminate\Support\Facades\Hash;
use RuntimeException;

class AdminSeeder extends Seeder
{
    /** The throwaway password local development used to get; never acceptable in production. */
    private const LOCAL_DEFAULT = 'admin123';

    public function run(): void
    {
        $email = config('app.admin_seed.email');
        $password = config('app.admin_seed.password');

        if (app()->isProduction()) {
            if (empty($password) || $password === self::LOCAL_DEFAULT || strlen($password) < 12) {
                throw new RuntimeException(
                    'Set ADMIN_PASSWORD (at least 12 characters, not the old default) before seeding the admin in production.'
                );
            }
        } else {
            $password = $password ?: self::LOCAL_DEFAULT;
        }

        $admin = User::updateOrCreate(
            ['email' => $email],
            [
                'name' => 'Admin User',
                'email' => $email,
                'password' => Hash::make($password),
                'role' => 'admin',
                'provider' => null,
                'provider_id' => null,
            ]
        );

        // The admin's address is set by us, not typed in a sign-up: no code needed.
        if (!$admin->email_verified_at) {
            $admin->forceFill(['email_verified_at' => now()])->save();
        }
    }
}
