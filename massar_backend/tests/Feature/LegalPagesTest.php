<?php

namespace Tests\Feature;

use Tests\TestCase;

/** The public pages Google Play asks for: a privacy policy and how to delete an account. */
class LegalPagesTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        config(['app.support_email' => 'support@massar.test']);
    }

    public function test_the_privacy_policy_is_public_and_bilingual(): void
    {
        $this->get('/privacy')
            ->assertOk()
            ->assertSee('Privacy Policy')
            ->assertSee('سياسة الخصوصية')
            ->assertSee('support@massar.test');
    }

    public function test_the_privacy_policy_says_what_is_really_collected(): void
    {
        $text = $this->get('/privacy')->assertOk()->getContent();

        foreach (['phone number', 'email', 'name', 'photo', 'favourites', 'ratings', 'WhatsApp', 'Google Maps'] as $word) {
            $this->assertStringContainsStringIgnoringCase($word, $text);
        }
    }

    public function test_the_delete_account_page_is_public_and_explains_both_ways(): void
    {
        $this->get('/delete-account')
            ->assertOk()
            ->assertSee('Delete your account')
            ->assertSee('حذف الحساب')
            ->assertSee('Profile')
            ->assertSee('support@massar.test');
    }

    public function test_the_pages_say_so_when_no_contact_address_is_configured(): void
    {
        config(['app.support_email' => null]);

        $this->get('/privacy')->assertOk()->assertDontSee('mailto:');
    }

    public function test_the_pages_are_not_indexed_as_admin_or_need_a_login(): void
    {
        $this->get('/privacy')->assertOk();
        $this->get('/delete-account')->assertOk();
    }
}
