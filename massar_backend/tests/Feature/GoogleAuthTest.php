<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\Google\GoogleIdentity;
use App\Services\Google\GoogleTokenVerifier;
use Tests\DatabaseTestCase;

class GoogleAuthTest extends DatabaseTestCase
{
    private ?GoogleIdentity $identity;

    protected function setUp(): void
    {
        parent::setUp();

        $this->identity = new GoogleIdentity('g-123', 'jane@gmail.com', 'Jane Doe', 'https://lh3.googleusercontent.com/a/jane');

        $this->app->instance(GoogleTokenVerifier::class, new class($this) implements GoogleTokenVerifier {
            public function __construct(private GoogleAuthTest $test)
            {
            }

            public function verify(string $idToken): ?GoogleIdentity
            {
                return $idToken === 'good-token' ? $this->test->identity() : null;
            }
        });
    }

    public function identity(): ?GoogleIdentity
    {
        return $this->identity;
    }

    private function signIn(string $token = 'good-token')
    {
        return $this->postJson('/api/auth/google', ['id_token' => $token]);
    }

    public function test_first_sign_in_creates_a_confirmed_account_and_logs_in(): void
    {
        $this->signIn()
            ->assertStatus(201)
            ->assertJsonPath('data.is_new', true)
            ->assertJsonPath('data.user.email', 'jane@gmail.com')
            ->assertJsonPath('data.user.name', 'Jane Doe')
            ->assertJsonStructure(['data' => ['token', 'token_type']]);

        $user = User::firstOrFail();
        $this->assertSame('google', $user->provider);
        $this->assertSame('g-123', $user->provider_id);
        $this->assertNotNull($user->email_verified_at);
        $this->assertFalse($user->needsEmailCode());
    }

    public function test_the_next_sign_in_logs_into_the_same_account(): void
    {
        $this->signIn();

        $this->signIn()->assertOk()->assertJsonPath('data.is_new', false);
        $this->assertSame(1, User::count());
    }

    public function test_an_email_account_with_the_same_address_is_used_and_confirmed(): void
    {
        $existing = User::create(['name' => 'Jane', 'email' => 'jane@gmail.com', 'password' => 'secret1']);

        $this->signIn()->assertOk()->assertJsonPath('data.user.id', $existing->id);

        $this->assertSame(1, User::count());
        $this->assertNotNull($existing->fresh()->email_verified_at);
    }

    public function test_a_taken_display_name_gets_digits(): void
    {
        User::create(['name' => 'Jane Doe', 'email' => 'other@example.com', 'password' => 'secret1']);

        $this->signIn()->assertStatus(201);

        $this->assertNotSame('Jane Doe', User::where('email', 'jane@gmail.com')->value('name'));
    }

    public function test_a_bad_token_is_refused(): void
    {
        $this->signIn('forged')->assertStatus(401);
        $this->assertSame(0, User::count());
    }

    public function test_a_token_is_required(): void
    {
        $this->postJson('/api/auth/google', [])->assertStatus(422);
    }
}
