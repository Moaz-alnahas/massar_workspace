<?php

namespace Tests\Feature;

use App\Models\EmailOtp;
use App\Models\User;
use App\Services\Otp\EmailCodeSender;
use Illuminate\Support\Carbon;
use Illuminate\Testing\TestResponse;
use Tests\DatabaseTestCase;
use Tests\Support\FakeEmailCodeSender;

/** Email sign-up: the account only logs in after the emailed code is entered. */
class EmailAuthTest extends DatabaseTestCase
{
    private FakeEmailCodeSender $mail;

    protected function setUp(): void
    {
        parent::setUp();

        $this->mail = new FakeEmailCodeSender();
        $this->app->instance(EmailCodeSender::class, $this->mail);
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    private function register(array $payload = []): TestResponse
    {
        return $this->postJson('/api/auth/register', $payload + ['email' => 'jane.doe@example.com', 'password' => 'secret1']);
    }

    private function verify(string $email = 'jane.doe@example.com', ?string $code = null): TestResponse
    {
        return $this->postJson('/api/auth/email/verify', ['email' => $email, 'code' => $code ?? $this->mail->lastCode()]);
    }

    // ---------------------------------------------------------------- register

    public function test_sign_up_sends_a_code_and_gives_no_token(): void
    {
        $this->register()
            ->assertStatus(201)
            ->assertJsonPath('data.email', 'jane.doe@example.com')
            ->assertJsonPath('data.expires_in', 300)
            ->assertJsonMissingPath('data.token')
            ->assertJsonMissingPath('data.code');

        $user = User::firstOrFail();
        $this->assertNull($user->email_verified_at);
        $this->assertSame('jane.doe', $user->name);
        $this->assertSame(0, $user->tokens()->count());

        $this->assertCount(1, $this->mail->sent);
        $this->assertSame('jane.doe@example.com', $this->mail->sent[0]['email']);
        $this->assertMatchesRegularExpression('/^\d{6}$/', $this->mail->sent[0]['code']);
    }

    public function test_the_code_is_never_stored_in_plain_text(): void
    {
        $this->register();

        $this->assertNotSame($this->mail->lastCode(), EmailOtp::firstOrFail()->code_hash);
        $this->assertSame(64, strlen(EmailOtp::firstOrFail()->code_hash));
    }

    public function test_the_original_full_payload_still_works(): void
    {
        $this->register([
            'name' => 'Jane',
            'email' => 'jane@example.com',
            'password' => 'secret1',
            'password_confirmation' => 'secret1',
        ])->assertStatus(201);

        $this->assertSame('Jane', User::firstOrFail()->name);
    }

    public function test_a_mismatched_confirmation_is_still_rejected_when_sent(): void
    {
        $this->register(['password_confirmation' => 'different'])->assertStatus(422);

        $this->assertSame(0, User::count());
        $this->assertCount(0, $this->mail->sent);
    }

    public function test_two_emails_with_the_same_start_get_different_display_names(): void
    {
        $this->register(['email' => 'sam@a.com'])->assertStatus(201);
        $this->register(['email' => 'sam@b.com'])->assertStatus(201);

        $names = User::pluck('name');
        $this->assertNotSame($names[0], $names[1]);
    }

    public function test_a_confirmed_email_cannot_sign_up_again(): void
    {
        $this->register();
        $this->verify()->assertOk();

        $this->register()
            ->assertStatus(422)
            ->assertJsonPath('data.email.0', 'The email has already been taken.');
    }

    public function test_a_google_account_email_cannot_be_taken_by_a_password_sign_up(): void
    {
        User::create(['name' => 'Jane G', 'email' => 'jane.doe@example.com', 'password' => 'x-unused-1', 'provider' => 'google', 'provider_id' => 'g1']);

        $this->register()->assertStatus(422);
        $this->assertCount(0, $this->mail->sent);
    }

    public function test_an_unconfirmed_sign_up_can_start_over_with_a_new_password(): void
    {
        $this->register(['password' => 'first-pass']);
        $this->register(['password' => 'second-pass'])->assertStatus(201);

        $this->assertSame(1, User::count());
        $this->assertCount(2, $this->mail->sent);

        $this->verify()->assertOk();
        $this->postJson('/api/auth/login', ['email' => 'jane.doe@example.com', 'password' => 'second-pass'])->assertOk();
    }

    public function test_a_taken_name_is_rejected(): void
    {
        User::create(['name' => 'Jane', 'email' => 'other@example.com', 'password' => 'secret1']);

        $this->register(['name' => 'Jane'])->assertStatus(422)->assertJsonPath('data.name.0', 'The name has already been taken.');
    }

    public function test_a_failed_email_is_reported_and_the_code_is_not_kept(): void
    {
        $this->mail->fail = true;

        $this->register()->assertStatus(503);
        $this->assertSame(0, EmailOtp::count());
    }

    // ------------------------------------------------------------------ verify

    public function test_the_right_code_confirms_the_email_and_logs_in(): void
    {
        $this->register();

        $this->verify()
            ->assertOk()
            ->assertJsonPath('message', 'Email verified')
            ->assertJsonPath('data.user.email', 'jane.doe@example.com')
            ->assertJsonStructure(['data' => ['token', 'token_type', 'user']]);

        $this->assertNotNull(User::firstOrFail()->email_verified_at);
    }

    public function test_a_wrong_code_is_rejected(): void
    {
        $this->register();
        $wrong = $this->mail->lastCode() === '000000' ? '111111' : '000000';

        $this->verify(code: $wrong)->assertStatus(422)->assertJsonPath('data.reason', 'invalid');
        $this->assertNull(User::firstOrFail()->email_verified_at);
    }

    public function test_an_expired_code_is_rejected(): void
    {
        $this->register();
        Carbon::setTestNow(now()->addSeconds(301));

        $this->verify()->assertStatus(422)->assertJsonPath('data.reason', 'expired');
    }

    public function test_too_many_wrong_codes_lock_it(): void
    {
        $this->register();
        $wrong = $this->mail->lastCode() === '000000' ? '111111' : '000000';

        for ($i = 0; $i < 5; $i++) {
            $this->verify(code: $wrong);
        }

        $this->verify()->assertStatus(429)->assertJsonPath('data.reason', 'locked');
    }

    public function test_a_code_works_only_once(): void
    {
        $this->register();
        $code = $this->mail->lastCode();

        $this->verify(code: $code)->assertOk();
        $this->verify(code: $code)->assertStatus(422);
    }

    public function test_an_unknown_email_cannot_be_verified(): void
    {
        $this->verify('nobody@example.com', '123456')->assertStatus(404);
    }

    // ------------------------------------------------------------------ resend

    public function test_resend_sends_a_new_code_and_the_old_one_stops_working(): void
    {
        $this->register();
        $old = $this->mail->lastCode();

        $this->postJson('/api/auth/email/resend', ['email' => 'jane.doe@example.com'])
            ->assertOk()
            ->assertJsonPath('data.email', 'jane.doe@example.com');

        $this->assertCount(2, $this->mail->sent);

        if ($old !== $this->mail->lastCode()) {
            $this->verify(code: $old)->assertStatus(422);
        }
        $this->verify()->assertOk();
    }

    public function test_resend_is_refused_for_a_confirmed_email(): void
    {
        $this->register();
        $this->verify();

        $this->postJson('/api/auth/email/resend', ['email' => 'jane.doe@example.com'])->assertStatus(422);
    }

    public function test_codes_per_hour_are_limited(): void
    {
        $this->register();

        for ($i = 0; $i < 4; $i++) {
            $this->postJson('/api/auth/email/resend', ['email' => 'jane.doe@example.com'])->assertOk();
        }

        $this->postJson('/api/auth/email/resend', ['email' => 'jane.doe@example.com'])->assertStatus(429);
    }

    // ------------------------------------------------------------------- login

    public function test_login_before_the_code_asks_for_it(): void
    {
        $this->register();

        $this->postJson('/api/auth/login', ['email' => 'jane.doe@example.com', 'password' => 'secret1'])
            ->assertStatus(403)
            ->assertJsonPath('data.requires_verification', true)
            ->assertJsonPath('data.email', 'jane.doe@example.com')
            ->assertJsonMissingPath('data.token');
    }

    public function test_login_before_the_code_with_a_wrong_password_says_nothing_about_it(): void
    {
        $this->register();

        $this->postJson('/api/auth/login', ['email' => 'jane.doe@example.com', 'password' => 'wrong-pass'])
            ->assertStatus(401)
            ->assertJsonPath('message', 'Invalid credentials');
    }

    public function test_login_after_the_code_works(): void
    {
        $this->register();
        $this->verify();

        $this->postJson('/api/auth/login', ['email' => 'jane.doe@example.com', 'password' => 'secret1'])
            ->assertOk()
            ->assertJsonPath('message', 'Login successful');
    }

    public function test_accounts_from_before_codes_existed_still_log_in(): void
    {
        // The migration marks existing email accounts as confirmed.
        $user = User::create(['name' => 'Old', 'email' => 'old@example.com', 'password' => 'secret1']);
        $user->forceFill(['email_verified_at' => now()])->save();

        $this->postJson('/api/auth/login', ['email' => 'old@example.com', 'password' => 'secret1'])->assertOk();
    }

    public function test_a_phone_only_account_does_not_break_email_flows(): void
    {
        User::create(['name' => 'user_963981174823', 'phone' => '963981174823', 'password' => 'secret1']);

        // A second phone-only user (email NULL twice) must be allowed by the unique index.
        User::create(['name' => 'user_963981174824', 'phone' => '963981174824', 'password' => 'secret1']);

        $this->register()->assertStatus(201);
        $this->assertSame(3, User::count());
    }
}
