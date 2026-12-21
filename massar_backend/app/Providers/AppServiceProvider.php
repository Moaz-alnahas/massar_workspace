<?php

namespace App\Providers;

use App\Services\Google\GoogleTokenVerifier;
use App\Services\Google\TokenInfoGoogleVerifier;
use App\Services\Otp\BrevoEmailCodeSender;
use App\Services\Otp\EmailCodeSender;
use App\Services\Otp\LogOtpSender;
use App\Services\Otp\MailEmailCodeSender;
use App\Services\Otp\OtpSender;
use App\Services\Otp\WhatsAppBridgeOtpSender;
use App\Services\Otp\WhatsAppCloudOtpSender;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        // OTP_DRIVER decides how codes are delivered; no code change to switch.
        $this->app->bind(OtpSender::class, fn () => match (config('otp.driver')) {
            'whatsapp' => new WhatsAppCloudOtpSender(),
            'whatsapp_bridge' => new WhatsAppBridgeOtpSender(),
            default => new LogOtpSender(),
        });

        // EMAIL_CODE_DRIVER decides how email sign-up codes are sent.
        $this->app->bind(EmailCodeSender::class, fn () => match (config('otp.email.driver')) {
            'brevo' => new BrevoEmailCodeSender(),
            default => new MailEmailCodeSender(),
        });

        $this->app->bind(GoogleTokenVerifier::class, TokenInfoGoogleVerifier::class);
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        //
    }
}
