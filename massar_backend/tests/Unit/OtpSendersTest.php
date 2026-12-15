<?php

namespace Tests\Unit;

use App\Services\Otp\LogOtpSender;
use App\Services\Otp\OtpDeliveryException;
use App\Services\Otp\OtpSender;
use App\Services\Otp\WhatsAppBridgeOtpSender;
use App\Services\Otp\WhatsAppCloudOtpSender;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Tests\TestCase;

class OtpSendersTest extends TestCase
{
    private function configureWhatsApp(): void
    {
        config([
            'otp.whatsapp.token' => 'TEST_TOKEN',
            'otp.whatsapp.phone_number_id' => '123456',
            'otp.whatsapp.template' => 'otp_code',
            'otp.whatsapp.language' => 'en',
            'otp.whatsapp.api_version' => 'v21.0',
        ]);
    }

    public function test_whatsapp_sender_posts_the_documented_template_payload(): void
    {
        $this->configureWhatsApp();
        Http::fake(['graph.facebook.com/*' => Http::response(['messages' => [['id' => 'wamid.1']]], 200)]);

        (new WhatsAppCloudOtpSender())->send('963981174823', '482913', 60);

        Http::assertSent(function (Request $request) {
            $data = $request->data();

            return $request->url() === 'https://graph.facebook.com/v21.0/123456/messages'
                && $request->hasHeader('Authorization', 'Bearer TEST_TOKEN')
                && $data['messaging_product'] === 'whatsapp'
                && $data['to'] === '963981174823'
                && $data['type'] === 'template'
                && $data['template']['name'] === 'otp_code'
                && $data['template']['language']['code'] === 'en'
                && $data['template']['components'][0]['parameters'][0]['text'] === '482913'
                && $data['template']['components'][1]['parameters'][0]['text'] === '482913';
        });
    }

    public function test_whatsapp_rejection_becomes_a_delivery_exception_without_leaking_secrets(): void
    {
        $this->configureWhatsApp();
        Http::fake(['graph.facebook.com/*' => Http::response(['error' => ['message' => 'Invalid token']], 401)]);

        Log::shouldReceive('warning')->once()->withArgs(function ($message, $context = []) {
            $logged = json_encode([$message, $context]);

            return !str_contains($logged, 'TEST_TOKEN') && !str_contains($logged, '482913');
        });

        $this->expectException(OtpDeliveryException::class);
        (new WhatsAppCloudOtpSender())->send('963981174823', '482913', 60);
    }

    public function test_whatsapp_sender_refuses_when_not_configured(): void
    {
        config(['otp.whatsapp.token' => null, 'otp.whatsapp.phone_number_id' => null]);
        Http::fake();

        $this->expectException(OtpDeliveryException::class);
        try {
            (new WhatsAppCloudOtpSender())->send('963981174823', '482913', 60);
        } finally {
            Http::assertNothingSent();
        }
    }

    public function test_the_log_sender_writes_the_code_outside_production(): void
    {
        Log::shouldReceive('info')->once()->with('[OTP] code 482913 for 963981174823 (valid 60s)');

        (new LogOtpSender())->send('963981174823', '482913', 60);
    }

    public function test_the_log_sender_refuses_to_run_in_production(): void
    {
        $this->app['env'] = 'production';
        Log::shouldReceive('info')->never();

        $this->expectException(OtpDeliveryException::class);
        (new LogOtpSender())->send('963981174823', '482913', 60);
    }

    // ----------------------------------------------------- local WhatsApp bridge

    private function configureBridge(): void
    {
        config([
            'otp.bridge.url' => 'http://127.0.0.1:3001',
            'otp.bridge.key' => 'BRIDGE_SECRET_KEY_123',
        ]);
    }

    public function test_bridge_sender_posts_phone_code_and_ttl_with_the_api_key(): void
    {
        $this->configureBridge();
        Http::fake(['127.0.0.1:3001/*' => Http::response(['ok' => true], 200)]);

        (new WhatsAppBridgeOtpSender())->send('963981174823', '482913', 300);

        Http::assertSent(function (Request $request) {
            return $request->method() === 'POST'
                && $request->url() === 'http://127.0.0.1:3001/send-otp'
                && $request->hasHeader('X-Api-Key', 'BRIDGE_SECRET_KEY_123')
                && $request->data() === [
                    'phone' => '963981174823',
                    'otp' => '482913',
                    'ttl_seconds' => 300,
                ];
        });
    }

    public function test_bridge_url_with_a_trailing_slash_still_works(): void
    {
        $this->configureBridge();
        config(['otp.bridge.url' => 'http://127.0.0.1:3001/']);
        Http::fake(['*' => Http::response(['ok' => true], 200)]);

        (new WhatsAppBridgeOtpSender())->send('963981174823', '482913', 300);

        Http::assertSent(fn (Request $request) => $request->url() === 'http://127.0.0.1:3001/send-otp');
    }

    public function test_bridge_rejection_becomes_a_delivery_exception_without_leaking_secrets(): void
    {
        $this->configureBridge();
        Http::fake(['127.0.0.1:3001/*' => Http::response(['error' => 'not_connected'], 503)]);

        Log::shouldReceive('warning')->once()->withArgs(function ($message, $context = []) {
            $logged = json_encode([$message, $context]);

            return str_contains($logged, 'not_connected')
                && !str_contains($logged, 'BRIDGE_SECRET_KEY_123')
                && !str_contains($logged, '482913');
        });

        $this->expectException(OtpDeliveryException::class);
        (new WhatsAppBridgeOtpSender())->send('963981174823', '482913', 300);
    }

    public function test_bridge_not_running_becomes_a_delivery_exception(): void
    {
        $this->configureBridge();
        Http::fake(fn () => throw new ConnectionException('Connection refused'));
        Log::shouldReceive('warning')->once();

        $this->expectException(OtpDeliveryException::class);
        (new WhatsAppBridgeOtpSender())->send('963981174823', '482913', 300);
    }

    public function test_bridge_sender_refuses_when_not_configured(): void
    {
        config(['otp.bridge.url' => 'http://127.0.0.1:3001', 'otp.bridge.key' => null]);
        Http::fake();

        $this->expectException(OtpDeliveryException::class);
        try {
            (new WhatsAppBridgeOtpSender())->send('963981174823', '482913', 300);
        } finally {
            Http::assertNothingSent();
        }
    }

    public function test_the_driver_setting_chooses_the_sender(): void
    {
        config(['otp.driver' => 'whatsapp_bridge']);
        $this->assertInstanceOf(WhatsAppBridgeOtpSender::class, $this->app->make(OtpSender::class));

        config(['otp.driver' => 'whatsapp']);
        $this->assertInstanceOf(WhatsAppCloudOtpSender::class, $this->app->make(OtpSender::class));

        config(['otp.driver' => 'log']);
        $this->assertInstanceOf(LogOtpSender::class, $this->app->make(OtpSender::class));
    }
}
