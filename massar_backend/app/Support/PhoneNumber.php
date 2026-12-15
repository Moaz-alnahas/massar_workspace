<?php

namespace App\Support;

/**
 * Turns whatever a person typed into one canonical form: digits only, with
 * the country code, no "+" (e.g. 963981174823). That is the form WhatsApp
 * needs and it makes "0981174823", "+963 981 174 823" and "00963981174823"
 * the same account.
 */
final class PhoneNumber
{
    public static function normalize(?string $input, ?string $defaultCountry = null): ?string
    {
        if ($input === null) {
            return null;
        }

        $defaultCountry ??= (string) config('otp.default_country_code', '963');

        $raw = trim($input);
        $digits = preg_replace('/\D+/', '', $raw);

        if ($digits === '' || $digits === null) {
            return null;
        }

        if (str_starts_with($raw, '+')) {
            // Already international.
        } elseif (str_starts_with($digits, '00')) {
            $digits = substr($digits, 2);
        } elseif (str_starts_with($digits, '0')) {
            // National format, e.g. 0981174823.
            $digits = $defaultCountry . substr($digits, 1);
        } elseif ($defaultCountry === '963' && strlen($digits) === 9 && $digits[0] === '9') {
            // Syrian mobile typed without the leading zero.
            $digits = $defaultCountry . $digits;
        }

        // E.164 allows at most 15 digits; nothing sensible has fewer than 8.
        if (!preg_match('/^[1-9]\d{7,14}$/', $digits)) {
            return null;
        }

        // Syrian mobiles are 963 + 9xx xxx xxx.
        if (str_starts_with($digits, '963') && !preg_match('/^9639\d{8}$/', $digits)) {
            return null;
        }

        return $digits;
    }
}
