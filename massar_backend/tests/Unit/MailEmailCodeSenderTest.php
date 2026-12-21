<?php

namespace Tests\Unit;

use App\Services\Otp\MailEmailCodeSender;
use App\Services\Otp\OtpDeliveryException;
use Illuminate\Mail\Events\MessageSent;
use Illuminate\Support\Facades\Event;
use Tests\TestCase;

class MailEmailCodeSenderTest extends TestCase
{
    public function test_it_emails_the_code(): void
    {
        config(['mail.default' => 'array']);
        Event::fake([MessageSent::class]);

        (new MailEmailCodeSender())->send('jane@example.com', '123456', 300);

        Event::assertDispatched(MessageSent::class, function (MessageSent $event) {
            $message = $event->message;

            return $message->getTo()[0]->getAddress() === 'jane@example.com'
                && str_contains($message->getSubject(), '123456')
                && str_contains($message->getTextBody(), '123456');
        });
    }

    public function test_a_mailer_that_sends_nothing_is_refused_in_production(): void
    {
        config(['mail.default' => 'log']);
        $this->app->detectEnvironment(fn () => 'production');

        $this->expectException(OtpDeliveryException::class);

        (new MailEmailCodeSender())->send('jane@example.com', '123456', 300);
    }
}
