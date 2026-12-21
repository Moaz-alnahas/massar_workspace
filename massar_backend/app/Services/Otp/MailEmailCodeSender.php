<?php

namespace App\Services\Otp;

use Illuminate\Mail\Message;
use Illuminate\Support\Facades\Mail;
use Throwable;

/**
 * Sends the sign-up code with Laravel's mailer (MAIL_* settings in .env).
 * The "log" and "array" mailers deliver nothing, so they are refused in
 * production: a person would wait for a code that never comes.
 *
 * Note: Render's free plan blocks SMTP, so use the "brevo" driver there.
 */
class MailEmailCodeSender implements EmailCodeSender
{
    public function send(string $email, string $code, int $ttlSeconds): void
    {
        if (app()->isProduction() && in_array(config('mail.default'), ['log', 'array'], true)) {
            throw new OtpDeliveryException(
                'MAIL_MAILER is "' . config('mail.default') . '", which sends nothing. Set EMAIL_CODE_DRIVER=brevo or configure SMTP.'
            );
        }

        try {
            Mail::raw(EmailCodeMessage::body($code, $ttlSeconds), function (Message $message) use ($email, $code) {
                $message->to($email)->subject(EmailCodeMessage::subject($code));
            });
        } catch (Throwable $e) {
            throw new OtpDeliveryException('Could not email the code: ' . $e->getMessage(), 0, $e);
        }
    }
}
