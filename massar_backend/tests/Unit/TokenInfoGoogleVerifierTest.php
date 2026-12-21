<?php

namespace Tests\Unit;

use App\Services\Google\TokenInfoGoogleVerifier;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class TokenInfoGoogleVerifierTest extends TestCase
{
    private function claims(array $overrides = []): array
    {
        return $overrides + [
            'iss' => 'https://accounts.google.com',
            'aud' => 'web-client.apps.googleusercontent.com',
            'sub' => '1234567890',
            'email' => 'jane@gmail.com',
            'email_verified' => 'true',
            'name' => 'Jane Doe',
            'picture' => 'https://lh3.googleusercontent.com/a/jane',
            'exp' => (string) (time() + 3600),
        ];
    }

    protected function setUp(): void
    {
        parent::setUp();
        config(['services.google.client_id' => 'web-client.apps.googleusercontent.com']);
    }

    public function test_a_genuine_token_for_our_client_is_accepted(): void
    {
        Http::fake(['oauth2.googleapis.com/*' => Http::response($this->claims())]);

        $identity = (new TokenInfoGoogleVerifier())->verify('token');

        $this->assertNotNull($identity);
        $this->assertSame('1234567890', $identity->id);
        $this->assertSame('jane@gmail.com', $identity->email);
        Http::assertSent(fn ($r) => str_starts_with($r->url(), 'https://oauth2.googleapis.com/tokeninfo'));
    }

    public function test_a_token_for_another_app_is_refused(): void
    {
        Http::fake(['oauth2.googleapis.com/*' => Http::response($this->claims(['aud' => 'someone-else']))]);

        $this->assertNull((new TokenInfoGoogleVerifier())->verify('token'));
    }

    public function test_an_unverified_email_is_refused(): void
    {
        Http::fake(['oauth2.googleapis.com/*' => Http::response($this->claims(['email_verified' => 'false']))]);

        $this->assertNull((new TokenInfoGoogleVerifier())->verify('token'));
    }

    public function test_an_expired_token_is_refused(): void
    {
        Http::fake(['oauth2.googleapis.com/*' => Http::response($this->claims(['exp' => (string) (time() - 10)]))]);

        $this->assertNull((new TokenInfoGoogleVerifier())->verify('token'));
    }

    public function test_a_token_google_rejects_is_refused(): void
    {
        Http::fake(['oauth2.googleapis.com/*' => Http::response(['error' => 'invalid_token'], 400)]);

        $this->assertNull((new TokenInfoGoogleVerifier())->verify('token'));
    }

    public function test_without_a_client_id_nothing_is_accepted(): void
    {
        config(['services.google.client_id' => null]);
        Http::fake();

        $this->assertNull((new TokenInfoGoogleVerifier())->verify('token'));
        Http::assertNothingSent();
    }
}
