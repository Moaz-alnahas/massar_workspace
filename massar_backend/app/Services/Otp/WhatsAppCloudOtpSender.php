<?php

namespace App\Services\Otp;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Sends the code with the WhatsApp Business Cloud API (Meta), using an
 * approved "authentication" message template whose body is the code and
 * whose button copies it.
 *
 * NOTE: written from Meta's documented request format and covered by tests
 * that fake the HTTP call. It has NOT been exercised against Meta's real
 * service (no credentials were available when it was written).
 */
class WhatsAppCloudOtpSender implements OtpSender
{
    public function send(string $recipient, string $code, int $ttlSeconds): void
    {
        $config = config('otp.whatsapp');

        if (empty($config['token']) || empty($config['phone_number_id'])) {
            throw new OtpDeliveryException(
                'WhatsApp is not configured (WHATSAPP_TOKEN / WHATSAPP_PHONE_NUMBER_ID).'
            );
        }

        $url = sprintf(
            'https://graph.facebook.com/%s/%s/messages',
            $config['api_version'],
            $config['phone_number_id']
        );

        try {
            $response = Http::withToken($config['token'])
                ->acceptJson()
                ->timeout(10)
                ->post($url, [
                    'messaging_product' => 'whatsapp',
                    'to' => $recipient,
                    'type' => 'template',
                    'template' => [
                        'name' => $config['template'],
                        'language' => ['code' => $config['language']],
                        'components' => [
                            [
                                'type' => 'body',
                                'parameters' => [['type' => 'text', 'text' => $code]],
                            ],
                            [
                                'type' => 'button',
                                'sub_type' => 'url',
                                'index' => '0',
                                'parameters' => [['type' => 'text', 'text' => $code]],
                            ],
                        ],
                    ],
                ]);
        } catch (Throwable $e) {
            Log::warning('WhatsApp OTP request failed: ' . $e->getMessage());
            throw new OtpDeliveryException('Could not reach WhatsApp.', 0, $e);
        }

        if (!$response->successful()) {
            // Never log the token or the code; the status and Meta's error are enough.
            Log::warning('WhatsApp OTP rejected', [
                'status' => $response->status(),
                'error' => $response->json('error.message'),
            ]);

            throw new OtpDeliveryException('WhatsApp rejected the message.');
        }
    }
}
