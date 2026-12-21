<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\Otp\EmailCodeSender;
use Illuminate\Support\Facades\Hash;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\DatabaseTestCase;
use Tests\Support\FakeEmailCodeSender;

/**
 * Passwords must reach the hasher exactly as typed. The input sanitizer used
 * to strip tags / escape HTML in them, so "pass<word1" became "pass".
 */
class PasswordCharactersTest extends DatabaseTestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        $this->app->instance(EmailCodeSender::class, new FakeEmailCodeSender());
    }

    /** @return array<string, array{string}> */
    public static function passwords(): array
    {
        return [
            'angle bracket' => ['pass<word123'],
            'tag-like' => ['ab<b>c</b>d1'],
            'ampersand and quotes' => ['Pa&ss"w\'rd1'],
            'inner double space' => ['two  spaces 123'],
            'arabic' => ['كلمةالسر123'],
        ];
    }

    #[DataProvider('passwords')]
    public function test_the_password_is_saved_as_typed_and_logs_in(string $password): void
    {
        $this->postJson('/api/auth/register', [
            'email' => 'jane@example.com',
            'password' => $password,
        ])->assertSuccessful();

        $this->assertTrue(Hash::check($password, User::firstOrFail()->password));

        // Sign-up is confirmed with an emailed code before login works.
        User::firstOrFail()->forceFill(['email_verified_at' => now()])->save();

        $this->postJson('/api/auth/login', [
            'email' => 'jane@example.com',
            'password' => $password,
        ])->assertOk();
    }

    public function test_a_changed_password_is_also_saved_as_typed(): void
    {
        $user = User::create(['name' => 'Jane', 'email' => 'jane@example.com', 'password' => 'oldsecret']);
        $new = 'new<pass&word 1';

        $this->withToken($user->createToken('t')->plainTextToken)
            ->postJson('/api/auth/change-password', [
                'old_password' => 'oldsecret',
                'new_password' => $new,
                'new_password_confirmation' => $new,
            ])->assertOk();

        $this->assertTrue(Hash::check($new, $user->fresh()->password));
    }

    public function test_other_text_is_still_cleaned(): void
    {
        $this->postJson('/api/auth/register', [
            'email' => 'jane@example.com',
            'password' => 'secret123',
            'name' => '<script>alert(1)</script>Jane',
        ])->assertSuccessful();

        $this->assertStringNotContainsString('<script', (string) User::firstOrFail()->name);
    }
}
