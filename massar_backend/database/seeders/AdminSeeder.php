<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\User;
use Illuminate\Support\Facades\Hash;

class AdminSeeder extends Seeder
{
    public function run(): void
    {
        User::updateOrCreate(
            ['email' => 'admin@syria-tourism.com'],
            [
                'name' => 'Admin User',
                'email' => 'admin@syria-tourism.com',
                'password' => Hash::make('admin123'),
                'role' => 'admin',
                'provider' => null,
                'provider_id' => null,
            ]
        );
    }
}
