<?php

namespace Tests\Unit;

use App\Services\Otp\BrevoEmailCodeSender;
use App\Services\Otp\OtpDeliveryException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class BrevoEmailCodeSenderTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        config([
            'otp.email.brevo_key' => 'test-key',
            'mail.from.address' => 'codes@massar.test',
            'mail.from.name' => 'Massar',
        ]);
    }

    public function test_it_posts_the_code_to_brevo(): void
    {
        Http::fake(['api.brevo.com/*' => Http::response(['messageId' => 'x'], 201)]);

        (new BrevoEmailCodeSender())->send('jane@example.com', '123456', 300);

        Http::assertSent(fn (Request $r) => $r->url() === 'https://api.brevo.com/v3/smtp/email'
            && $r->hasHeader('api-key', 'test-key')
            && $r['to'][0]['email'] === 'jane@example.com'
            && $r['sender']['email'] === 'codes@massar.test'
            && str_contains($r['subject'], '123456')
            && str_contains($r['textContent'], '123456'));
    }

    public function test_a_refused_email_is_a_delivery_failure(): void
    {
        Http::fake(['api.brevo.com/*' => Http::response(['message' => 'sender not verified'], 400)]);

        $this->expectException(OtpDeliveryException::class);

        (new BrevoEmailCodeSender())->send('jane@example.com', '123456', 300);
    }

    public function test_missing_settings_are_a_delivery_failure(): void
    {
        config(['otp.email.brevo_key' => null]);
        Http::fake();

        $this->expectException(OtpDeliveryException::class);

        try {
            (new BrevoEmailCodeSender())->send('jane@example.com', '123456', 300);
        } finally {
            Http::assertNothingSent();
        }
    }
}
