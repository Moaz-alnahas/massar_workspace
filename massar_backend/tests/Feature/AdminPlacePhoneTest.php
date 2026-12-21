<?php

namespace Tests\Feature;

use App\Models\Place;
use App\Models\Province;
use App\Models\User;
use Tests\DatabaseTestCase;

/** Adding phone numbers on the dashboard: the list filter, the quick edit and the edit form. */
class AdminPlacePhoneTest extends DatabaseTestCase
{
    private Province $city;

    protected function setUp(): void
    {
        parent::setUp();

        $this->actingAs(User::create([
            'name' => 'Admin',
            'email' => 'admin@example.com',
            'password' => 'secret123',
            'role' => 'admin',
        ]));

        $this->city = Province::create(['name' => 'دمشق', 'image' => '', 'description' => 'x']);
    }

    /** Like an OpenStreetMap place: no prices, no hours. */
    private function imported(string $name, ?string $phone = null): Place
    {
        return Place::create([
            'osm_id' => 'node/' . crc32($name),
            'name' => $name,
            'type' => 'restaurant',
            'description' => 'مطعم في دمشق.',
            'images' => [],
            'province_id' => $this->city->id,
            'phone' => $phone,
        ]);
    }

    public function test_the_list_filters_places_without_a_phone(): void
    {
        $this->imported('Has phone', '+963 11 111 1111');
        $this->imported('Needs phone');

        $this->get('/admin/places?phone=missing')->assertOk()
            ->assertSee('Needs phone')
            ->assertDontSee('Has phone')
            ->assertSee('Without phone (1)', false);

        $this->get('/admin/places?phone=has')->assertOk()
            ->assertSee('Has phone')
            ->assertDontSee('Needs phone');
    }

    public function test_search_finds_a_place_by_name_or_phone(): void
    {
        $this->imported('Naranj', '+963 11 222 3333');
        $this->imported('Other');

        $this->get('/admin/places?search=Naranj')->assertOk()->assertSee('Naranj')->assertDontSee('>Other<', false);
        $this->get('/admin/places?search=222')->assertOk()->assertSee('Naranj');
    }

    public function test_the_quick_edit_saves_and_clears_a_phone(): void
    {
        $place = $this->imported('Naranj');

        $this->from('/admin/places')
            ->patch("/admin/places/{$place->id}/phone", ['phone' => ' +963 11 222 3333 '])
            ->assertRedirect('/admin/places');
        $this->assertSame('+963 11 222 3333', $place->fresh()->phone);

        $this->patch("/admin/places/{$place->id}/phone", ['phone' => '']);
        $this->assertNull($place->fresh()->phone);
    }

    public function test_the_quick_edit_rejects_text_that_is_not_a_number(): void
    {
        $place = $this->imported('Naranj');

        $this->patch("/admin/places/{$place->id}/phone", ['phone' => 'call me maybe'])
            ->assertSessionHasErrors('phone');
        $this->assertNull($place->fresh()->phone);
    }

    public function test_an_imported_place_without_prices_can_be_edited(): void
    {
        $place = $this->imported('Naranj');

        $this->get("/admin/places/{$place->id}/edit")->assertOk()
            ->assertSee('Phone number (shown in the app with a Call button)')
            ->assertSee('Description (English)');

        $this->put("/admin/places/{$place->id}", [
            'name' => 'نارنج',
            'name_en' => 'Naranj',
            'category' => 'restaurants_cafes',
            'description' => 'مطعم في دمشق.',
            'description_en' => 'Restaurant in Damascus.',
            'phone' => '+963 11 222 3333',
            'province_id' => $this->city->id,
        ])->assertSessionHasNoErrors()->assertRedirect(route('admin.places.index'));

        $place->refresh();
        $this->assertSame('+963 11 222 3333', $place->phone);
        $this->assertSame('Naranj', $place->name_en);
        $this->assertSame('Restaurant in Damascus.', $place->description_en);
        $this->assertNull($place->min_price);
    }

    public function test_the_province_form_saves_english_text(): void
    {
        $this->get("/admin/provinces/{$this->city->id}/edit")->assertOk()->assertSee('Description (English)');

        $this->put("/admin/provinces/{$this->city->id}", [
            'name' => 'دمشق',
            'name_en' => 'Damascus',
            'description' => 'x',
            'description_en' => 'The capital.',
        ])->assertSessionHasNoErrors();

        $this->assertSame('The capital.', $this->city->fresh()->description_en);
    }
}
