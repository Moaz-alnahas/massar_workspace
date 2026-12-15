<?php

namespace App\Services\Otp;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Sends the code through the local WhatsApp bridge (massar_whatsapp_bridge/),
 * a small Node service that is linked to one WhatsApp account by QR code and
 * sends the message from that number.
 *
 * It uses WhatsApp Web's unofficial protocol, which WhatsApp's terms do not
 * allow for automated messages: the linked number can be banned. Use the
 * official Cloud API driver ("whatsapp") for anything beyond a small launch.
 */
class WhatsAppBridgeOtpSender implements OtpSender
{
    public function send(string $recipient, string $code, int $ttlSeconds): void
    {
        $config = config('otp.bridge');

        if (empty($config['url']) || empty($config['key'])) {
            throw new OtpDeliveryException(
                'The WhatsApp bridge is not configured (WHATSAPP_BRIDGE_URL / WHATSAPP_BRIDGE_KEY).'
            );
        }

        try {
            $response = Http::withHeaders(['X-Api-Key' => $config['key']])
                ->acceptJson()
                ->asJson()
                ->timeout(15)
                ->post(rtrim($config['url'], '/') . '/send-otp', [
                    'phone' => $recipient,
                    'otp' => $code,
                    'ttl_seconds' => $ttlSeconds,
                ]);
        } catch (Throwable $e) {
            // Usually "the bridge is not running". The message holds no secret.
            Log::warning('WhatsApp bridge unreachable: ' . $e->getMessage());
            throw new OtpDeliveryException('Could not reach the WhatsApp service.', 0, $e);
        }

        if (!$response->successful()) {
            // Never log the key or the code; the status and the bridge's reason are enough.
            Log::warning('WhatsApp bridge rejected the message', [
                'status' => $response->status(),
                'error' => $response->json('error'),
            ]);

            throw new OtpDeliveryException('The WhatsApp service could not send the message.');
        }
    }
}
