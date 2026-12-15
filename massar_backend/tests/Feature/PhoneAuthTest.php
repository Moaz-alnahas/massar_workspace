<?php

namespace Tests\Feature;

use App\Models\PhoneOtp;
use App\Models\User;
use App\Services\Otp\OtpSender;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Hash;
use Tests\DatabaseTestCase;
use Tests\Support\FakeOtpSender;

class PhoneAuthTest extends DatabaseTestCase
{
    private FakeOtpSender $sender;

    protected function setUp(): void
    {
        parent::setUp();

        $this->sender = new FakeOtpSender();
        $this->app->instance(OtpSender::class, $this->sender);

        // The developer's local .env may divert codes to one number.
        config(['otp.test_recipient' => null]);
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    private function register(string $phone = '0981174823', string $password = 'secret1'): \Illuminate\Testing\TestResponse
    {
        return $this->postJson('/api/auth/phone/register', ['phone' => $phone, 'password' => $password]);
    }

    private function verifiedUser(string $phone = '963981174823', string $password = 'secret1'): User
    {
        $user = User::create([
            'name' => 'user_' . $phone,
            'phone' => $phone,
            'password' => $password,
        ]);
        $user->forceFill(['phone_verified_at' => now()])->save();

        return $user;
    }

    // ---------------------------------------------------------------- register

    public function test_register_creates_an_unverified_account_and_sends_a_code(): void
    {
        $this->register('0981174823')
            ->assertStatus(201)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.phone', '963981174823')
            ->assertJsonPath('data.expires_in', 300)
            ->assertJsonMissingPath('data.token')
            ->assertJsonMissingPath('data.code');

        $user = User::where('phone', '963981174823')->first();
        $this->assertNotNull($user);
        $this->assertNull($user->phone_verified_at);
        $this->assertNull($user->email);
        $this->assertSame('user_963981174823', $user->name);

        $this->assertCount(1, $this->sender->sent);
        $this->assertSame('963981174823', $this->sender->sent[0]['recipient']);
        $this->assertMatchesRegularExpression('/^\d{6}$/', $this->sender->sent[0]['code']);
        $this->assertSame(300, $this->sender->sent[0]['ttl']);
    }

    public function test_the_code_is_never_stored_in_plain_text(): void
    {
        $this->register();
        $code = $this->sender->lastCode();

        $row = PhoneOtp::first();
        $this->assertNotSame($code, $row->code_hash);
        $this->assertStringNotContainsString($code, $row->code_hash);
        $this->assertSame(64, strlen($row->code_hash));
    }

    public function test_every_code_can_be_diverted_to_a_test_number(): void
    {
        config(['otp.test_recipient' => '963999999999']);

        $this->register('0981174823')->assertStatus(201);

        $this->assertSame('963999999999', $this->sender->sent[0]['recipient']);
        // ...but the code still belongs to the number that signed up.
        $this->postJson('/api/auth/phone/verify', [
            'phone' => '0981174823',
            'code' => $this->sender->lastCode(),
        ])->assertOk();
    }

    public function test_register_rejects_a_number_that_is_not_valid(): void
    {
        $this->register('12345')
            ->assertStatus(422)
            ->assertJsonPath('message', 'Enter a valid phone number.');

        $this->assertSame(0, User::count());
        $this->assertCount(0, $this->sender->sent);
    }

    public function test_register_requires_a_password_of_six_characters(): void
    {
        $this->register('0981174823', '123')->assertStatus(422);
        $this->assertSame(0, User::count());
    }

    public function test_register_rejects_a_number_that_is_already_verified(): void
    {
        $this->verifiedUser('963981174823');

        $this->register('0981174823')
            ->assertStatus(422)
            ->assertJsonPath('message', 'This number is already registered. Please log in.');
    }

    public function test_registering_again_before_confirming_restarts_the_sign_up(): void
    {
        $this->register('0981174823', 'first-pass')->assertStatus(201);
        $firstCode = $this->sender->lastCode();

        $this->register('0981174823', 'second-pass')->assertStatus(201);

        $this->assertSame(1, User::count(), 'no duplicate account');
        $this->assertTrue(Hash::check('second-pass', User::first()->password));

        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $firstCode])
            ->assertStatus(422);
        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $this->sender->lastCode()])
            ->assertOk();
    }

    public function test_the_same_number_in_different_formats_is_one_account(): void
    {
        $this->register('0981174823')->assertStatus(201);
        $this->register('+963 981 174 823')->assertStatus(201);
        $this->register('00963981174823')->assertStatus(201);

        $this->assertSame(1, User::count());
    }

    // ------------------------------------------------------------------ verify

    public function test_the_right_code_confirms_the_number_and_logs_in(): void
    {
        $this->register();

        $this->postJson('/api/auth/phone/verify', [
            'phone' => '0981174823',
            'code' => $this->sender->lastCode(),
        ])
            ->assertOk()
            ->assertJsonPath('message', 'Phone number verified')
            ->assertJsonPath('data.user.phone', '963981174823')
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonStructure(['data' => ['token', 'user' => ['id', 'name', 'email', 'phone']]]);

        $this->assertNotNull(User::first()->phone_verified_at);
    }

    public function test_the_returned_token_really_authenticates(): void
    {
        $this->register();
        $token = $this->postJson('/api/auth/phone/verify', [
            'phone' => '0981174823',
            'code' => $this->sender->lastCode(),
        ])->json('data.token');

        $this->withToken($token)->getJson('/api/auth/profile')
            ->assertOk()
            ->assertJsonPath('data.phone', '963981174823');
    }

    public function test_a_code_works_only_once(): void
    {
        $this->register();
        $code = $this->sender->lastCode();
        $payload = ['phone' => '0981174823', 'code' => $code];

        $this->postJson('/api/auth/phone/verify', $payload)->assertOk();
        $this->postJson('/api/auth/phone/verify', $payload)->assertStatus(422);
    }

    public function test_a_wrong_code_is_rejected_with_a_clear_message(): void
    {
        $this->register();
        $wrong = $this->sender->lastCode() === '000000' ? '111111' : '000000';

        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $wrong])
            ->assertStatus(422)
            ->assertJsonPath('message', 'The code is incorrect.');

        $this->assertNull(User::first()->phone_verified_at);
    }

    public function test_a_code_expires_after_five_minutes(): void
    {
        Carbon::setTestNow('2026-10-31 12:00:00');
        $this->register();
        $code = $this->sender->lastCode();

        Carbon::setTestNow('2026-10-31 12:04:59');
        // still valid at 4:59 (checked without consuming: use a wrong code)
        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $code === '000000' ? '111111' : '000000'])
            ->assertJsonPath('message', 'The code is incorrect.');

        Carbon::setTestNow('2026-10-31 12:05:01');
        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $code])
            ->assertStatus(422)
            ->assertJsonPath('message', 'The code has expired. Request a new one.');

        $this->assertNull(User::first()->phone_verified_at);
    }

    public function test_five_wrong_guesses_lock_the_code_even_for_the_right_answer(): void
    {
        $this->register();
        $code = $this->sender->lastCode();
        $wrong = $code === '000000' ? '111111' : '000000';

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $wrong])
                ->assertStatus(422);
        }

        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $code])
            ->assertStatus(429)
            ->assertJsonPath('message', 'Too many wrong attempts. Request a new code.');
    }

    public function test_a_new_code_replaces_a_locked_one(): void
    {
        $this->register();
        $wrong = $this->sender->lastCode() === '000000' ? '111111' : '000000';
        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $wrong]);
        }

        $this->postJson('/api/auth/phone/resend', ['phone' => '0981174823'])->assertOk();

        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $this->sender->lastCode()])
            ->assertOk();
    }

    public function test_verifying_an_unknown_number_says_there_is_no_account(): void
    {
        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => '123456'])
            ->assertStatus(404)
            ->assertJsonPath('message', 'No account found with this number');
    }

    public function test_the_code_must_be_six_digits(): void
    {
        $this->register();

        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => '12ab'])
            ->assertStatus(422)
            ->assertJsonPath('message', 'Enter the 6-digit code.');
    }

    // ------------------------------------------------------------------ resend

    public function test_resend_sends_a_new_code_and_the_old_one_stops_working(): void
    {
        $this->register();
        $oldCode = $this->sender->lastCode();

        $this->postJson('/api/auth/phone/resend', ['phone' => '0981174823'])
            ->assertOk()
            ->assertJsonPath('data.expires_in', 300);

        $this->assertCount(2, $this->sender->sent);
        $newCode = $this->sender->lastCode();

        if ($oldCode !== $newCode) {
            $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $oldCode])
                ->assertStatus(422);
        }
        $this->postJson('/api/auth/phone/verify', ['phone' => '0981174823', 'code' => $newCode])->assertOk();
    }

    public function test_resend_for_an_unknown_number_says_there_is_no_account(): void
    {
        $this->postJson('/api/auth/phone/resend', ['phone' => '0981174823'])
            ->assertStatus(404)
            ->assertJsonPath('message', 'No account found with this number');
    }

    public function test_resend_is_refused_for_an_already_verified_number(): void
    {
        $this->verifiedUser();

        $this->postJson('/api/auth/phone/resend', ['phone' => '0981174823'])->assertStatus(422);
        $this->assertCount(0, $this->sender->sent);
    }

    public function test_at_most_five_codes_per_hour_per_number(): void
    {
        $this->register()->assertStatus(201);                       // 1
        for ($i = 0; $i < 4; $i++) {                                // 2..5
            $this->postJson('/api/auth/phone/resend', ['phone' => '0981174823'])->assertOk();
        }

        $this->postJson('/api/auth/phone/resend', ['phone' => '0981174823'])
            ->assertStatus(429)
            ->assertJsonPath('message', 'Too many codes requested for this number. Try again later.');

        $this->assertCount(5, $this->sender->sent);
    }

    public function test_the_hourly_limit_resets_after_an_hour(): void
    {
        Carbon::setTestNow('2026-10-31 12:00:00');
        $this->register();
        for ($i = 0; $i < 4; $i++) {
            $this->postJson('/api/auth/phone/resend', ['phone' => '0981174823']);
        }

        Carbon::setTestNow('2026-10-31 13:00:05');
        $this->postJson('/api/auth/phone/resend', ['phone' => '0981174823'])->assertOk();
    }

    public function test_a_delivery_failure_is_reported_and_leaves_no_usable_code(): void
    {
        $this->sender->fail = true;

        $this->register()
            ->assertStatus(503)
            ->assertJsonPath('message', 'We could not send the code right now. Please try again in a moment.');

        $this->assertSame(0, PhoneOtp::count());
    }

    // ------------------------------------------------------------------- login

    public function test_login_with_an_unknown_number_says_there_is_no_account(): void
    {
        $this->postJson('/api/auth/phone/login', ['phone' => '0981174823', 'password' => 'secret1'])
            ->assertStatus(404)
            ->assertJsonPath('message', 'No account found with this number');
    }

    public function test_login_with_a_wrong_password_is_rejected(): void
    {
        $this->verifiedUser();

        $this->postJson('/api/auth/phone/login', ['phone' => '0981174823', 'password' => 'nope-nope'])
            ->assertStatus(401)
            ->assertJsonPath('message', 'Invalid credentials');
    }

    public function test_login_before_confirming_the_number_asks_for_verification(): void
    {
        $this->register();

        $this->postJson('/api/auth/phone/login', ['phone' => '0981174823', 'password' => 'secret1'])
            ->assertStatus(403)
            ->assertJsonPath('data.requires_verification', true)
            ->assertJsonPath('data.phone', '963981174823')
            ->assertJsonMissingPath('data.token');
    }

    public function test_a_wrong_password_is_reported_before_the_verification_state(): void
    {
        $this->register();

        // Do not reveal "unverified" to someone who doesn't know the password.
        $this->postJson('/api/auth/phone/login', ['phone' => '0981174823', 'password' => 'wrong-pass'])
            ->assertStatus(401);
    }

    public function test_login_with_a_verified_number_returns_a_token(): void
    {
        $this->verifiedUser();

        $this->postJson('/api/auth/phone/login', ['phone' => '0981174823', 'password' => 'secret1'])
            ->assertOk()
            ->assertJsonPath('message', 'Login successful')
            ->assertJsonPath('data.user.phone', '963981174823')
            ->assertJsonStructure(['data' => ['token', 'token_type']]);
    }

    public function test_login_accepts_every_way_of_writing_the_number(): void
    {
        $this->verifiedUser();

        foreach (['0981174823', '+963981174823', '963 981 174 823'] as $typed) {
            $this->postJson('/api/auth/phone/login', ['phone' => $typed, 'password' => 'secret1'])
                ->assertOk();
        }
    }

    public function test_login_rejects_an_invalid_number(): void
    {
        $this->postJson('/api/auth/phone/login', ['phone' => 'abc', 'password' => 'secret1'])
            ->assertStatus(422)
            ->assertJsonPath('message', 'Enter a valid phone number.');
    }
}
