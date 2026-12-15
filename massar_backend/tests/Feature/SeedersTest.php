<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\AdminSeeder;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Support\Facades\Hash;
use RuntimeException;
use Tests\DatabaseTestCase;

class SeedersTest extends DatabaseTestCase
{
    public function test_production_refuses_to_seed_an_admin_without_a_password(): void
    {
        $this->app['env'] = 'production';
        config(['app.admin_seed.password' => null]);

        $this->expectException(RuntimeException::class);
        try {
            (new AdminSeeder())->run();
        } finally {
            $this->assertSame(0, User::where('role', 'admin')->count());
        }
    }

    public function test_production_uses_the_password_from_the_environment(): void
    {
        $this->app['env'] = 'production';
        config([
            'app.admin_seed.email' => 'owner@massar.test',
            'app.admin_seed.password' => 'a-long-private-password',
        ]);

        (new AdminSeeder())->run();

        $admin = User::where('email', 'owner@massar.test')->firstOrFail();
        $this->assertSame('admin', $admin->role);
        $this->assertTrue(Hash::check('a-long-private-password', $admin->password));
        $this->assertFalse(Hash::check('admin123', $admin->password), 'the old public default is gone');
    }

    public function test_production_refuses_the_old_public_default_even_when_set(): void
    {
        $this->app['env'] = 'production';
        config(['app.admin_seed.password' => 'admin123']);

        $this->expectException(RuntimeException::class);
        (new AdminSeeder())->run();
    }

    public function test_local_development_still_gets_a_working_admin(): void
    {
        config(['app.admin_seed.password' => null]);

        (new AdminSeeder())->run();

        $admin = User::where('role', 'admin')->firstOrFail();
        $this->assertTrue(Hash::check('admin123', $admin->password));
    }

    public function test_the_demo_user_is_not_created_in_production(): void
    {
        $this->app['env'] = 'production';

        (new DatabaseSeeder())->run();

        $this->assertSame(0, User::where('email', 'test@example.com')->count());
    }
}
