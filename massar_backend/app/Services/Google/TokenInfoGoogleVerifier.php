<?php

namespace App\Services\Google;

use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Asks Google's tokeninfo endpoint whether an ID token is genuine, then
 * checks it was issued to one of our OAuth clients (GOOGLE_CLIENT_ID) and
 * that the email address is verified by Google.
 */
class TokenInfoGoogleVerifier implements GoogleTokenVerifier
{
    public function verify(string $idToken): ?GoogleIdentity
    {
        $clientIds = array_filter(array_map('trim', explode(',', (string) config('services.google.client_id'))));

        if ($clientIds === []) {
            report(new \RuntimeException('GOOGLE_CLIENT_ID is not set: Google sign-in is refused.'));

            return null;
        }

        try {
            $response = Http::timeout(10)->get('https://oauth2.googleapis.com/tokeninfo', ['id_token' => $idToken]);
        } catch (Throwable $e) {
            report($e);

            return null;
        }

        if (!$response->successful()) {
            return null;
        }

        $claims = $response->json();

        $validIssuer = in_array($claims['iss'] ?? null, ['accounts.google.com', 'https://accounts.google.com'], true);
        $forUs = in_array($claims['aud'] ?? null, $clientIds, true);
        $notExpired = (int) ($claims['exp'] ?? 0) > time();
        $emailVerified = in_array($claims['email_verified'] ?? null, [true, 'true'], true);

        if (!$validIssuer || !$forUs || !$notExpired || !$emailVerified || empty($claims['sub']) || empty($claims['email'])) {
            return null;
        }

        return new GoogleIdentity(
            id: (string) $claims['sub'],
            email: (string) $claims['email'],
            name: $claims['name'] ?? null,
            picture: $claims['picture'] ?? null,
        );
    }
}
