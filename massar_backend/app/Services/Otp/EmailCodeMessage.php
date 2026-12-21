<?php

namespace App\Services\Otp;

/** The sign-up code email, in Arabic and English. */
final class EmailCodeMessage
{
    public static function subject(string $code): string
    {
        return "{$code} - " . config('app.name') . ' verification code';
    }

    public static function body(string $code, int $ttlSeconds): string
    {
        $app = (string) config('app.name');
        $minutes = max(1, intdiv($ttlSeconds, 60));

        return "رمز التحقق الخاص بك في {$app}: {$code}\n"
            . "صالح لمدة {$minutes} دقائق. لا تشاركه مع أحد.\n\n"
            . "Your {$app} verification code is {$code}\n"
            . "It is valid for {$minutes} minutes. Do not share it with anyone.\n";
    }
}
