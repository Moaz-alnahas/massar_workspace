<?php

namespace Tests\Feature;

use App\Models\User;
use Tests\DatabaseTestCase;

/** People outside Syria keep signing up and logging in with email. */
class EmailAuthTest extends DatabaseTestCase
{
    public function test_a_simple_email_and_password_is_enough_to_sign_up(): void
    {
        $this->postJson('/api/auth/register', ['email' => 'jane.doe@example.com', 'password' => 'secret1'])
            ->assertStatus(201)
            ->assertJsonPath('data.user.email', 'jane.doe@example.com')
            ->assertJsonPath('data.user.name', 'jane.doe')
            ->assertJsonPath('data.user.phone', null)
            ->assertJsonStructure(['data' => ['token', 'token_type']]);
    }

    public function test_the_original_full_payload_still_works(): void
    {
        $this->postJson('/api/auth/register', [
            'name' => 'Jane',
            'email' => 'jane@example.com',
            'password' => 'secret1',
            'password_confirmation' => 'secret1',
        ])
            ->assertStatus(201)
            ->assertJsonPath('data.user.name', 'Jane');
    }

    public function test_a_mismatched_confirmation_is_still_rejected_when_sent(): void
    {
        $this->postJson('/api/auth/register', [
            'email' => 'jane@example.com',
            'password' => 'secret1',
            'password_confirmation' => 'different',
        ])->assertStatus(422);

        $this->assertSame(0, User::count());
    }

    public function test_two_emails_with_the_same_start_get_different_display_names(): void
    {
        $first = $this->postJson('/api/auth/register', ['email' => 'sam@a.com', 'password' => 'secret1']);
        $second = $this->postJson('/api/auth/register', ['email' => 'sam@b.com', 'password' => 'secret1']);

        $first->assertStatus(201);
        $second->assertStatus(201);
        $this->assertNotSame($first->json('data.user.name'), $second->json('data.user.name'));
    }

    public function test_an_email_can_only_be_used_once(): void
    {
        $this->postJson('/api/auth/register', ['email' => 'jane@example.com', 'password' => 'secret1'])->assertStatus(201);
        $this->postJson('/api/auth/register', ['email' => 'jane@example.com', 'password' => 'secret1'])->assertStatus(422);
    }

    public function test_email_login_is_unchanged(): void
    {
        $this->postJson('/api/auth/register', ['email' => 'jane@example.com', 'password' => 'secret1']);

        $this->postJson('/api/auth/login', ['email' => 'jane@example.com', 'password' => 'secret1'])
            ->assertOk()
            ->assertJsonPath('message', 'Login successful');

        $this->postJson('/api/auth/login', ['email' => 'jane@example.com', 'password' => 'wrong-pass'])
            ->assertStatus(401)
            ->assertJsonPath('message', 'Invalid credentials');
    }

    public function test_a_phone_only_account_does_not_break_email_flows(): void
    {
        User::create(['name' => 'user_963981174823', 'phone' => '963981174823', 'password' => 'secret1']);

        // A second phone-only user (email NULL twice) must be allowed by the unique index.
        User::create(['name' => 'user_963981174824', 'phone' => '963981174824', 'password' => 'secret1']);

        $this->postJson('/api/auth/register', ['email' => 'jane@example.com', 'password' => 'secret1'])
            ->assertStatus(201);
        $this->assertSame(3, User::count());
    }
}
