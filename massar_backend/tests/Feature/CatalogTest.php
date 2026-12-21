<?php

namespace Tests\Feature;

use App\Models\Offer;
use App\Models\Place;
use App\Models\Province;
use App\Models\User;
use Tests\DatabaseTestCase;

/** Massar's own places and offers, served online and edited on the dashboard. */
class CatalogTest extends DatabaseTestCase
{
    private function province(): Province
    {
        return Province::create(['name' => 'دمشق', 'image' => '', 'description' => 'Long text.']);
    }

    private function admin(): User
    {
        $user = User::create(['name' => 'Admin', 'email' => 'admin@x.com', 'password' => 'secret123']);
        $user->forceFill(['role' => 'admin'])->save();

        return $user;
    }

    public function test_import_adds_everything_once_and_keeps_edits(): void
    {
        $damascus = $this->province();
        $this->artisan('catalog:import')->assertSuccessful();

        $this->assertSame(14, Province::count());
        $this->assertSame(46, Place::count());
        $this->assertSame(2, Offer::count());
        $this->assertSame(0, Place::whereNull('category')->count());
        $damascus->refresh();
        $this->assertSame('Long text.', $damascus->description);
        $this->assertNotEmpty($damascus->tagline);

        Place::where('slug', 'umayyad_mosque')->first()->update(['phone' => '123']);
        $this->artisan('catalog:import')->assertSuccessful();
        $this->assertSame(46, Place::count());
        $this->assertSame(2, Offer::count());
        $this->assertSame('123', Place::where('slug', 'umayyad_mosque')->value('phone'));
    }

    public function test_no_english_text_is_missing_or_still_arabic(): void
    {
        $this->artisan('catalog:import');

        foreach ([Place::class, Province::class, Offer::class] as $model) {
            foreach ($model::all() as $item) {
                foreach ($item->getAttributes() as $field => $value) {
                    // The provinces' long English text is a separate seeder's.
                    if (str_ends_with($field, '_en') && !($item instanceof Province && $field === 'description_en')) {
                        $text = is_array($item->$field) ? implode(' ', $item->$field) : (string) $item->$field;
                        $this->assertNotSame('', $text, "$model {$item->id} $field");
                        $this->assertDoesNotMatchRegularExpression('/\p{Arabic}/u', $text);
                    }
                }
            }
        }
    }

    public function test_the_app_gets_every_field_in_both_languages(): void
    {
        $this->artisan('catalog:import');
        $id = Place::where('slug', 'umayyad_mosque')->value('id');

        $place = $this->getJson("/api/places/{$id}")->assertOk()->json('data');
        $this->assertSame('landmark', $place['type']);
        $this->assertSame('religious_historical', $place['category']);
        $this->assertSame('مجاني', $place['price_label']);
        $this->assertCount(3, $place['highlights']);
        $this->assertCount(3, $place['highlights_en']);
        $this->assertStringContainsString('08:00', $place['opening_time']);
        $this->assertSame(['/catalog/umayyad_mosque.jpg'], $place['images']);
        $this->assertFileExists(public_path('catalog/umayyad_mosque.jpg'));
        foreach (['name_en', 'era_en', 'address_en', 'short_description_en', 'description_en', 'best_time_to_visit_en'] as $field) {
            $this->assertNotEmpty($place[$field], $field);
        }

        $provinces = $this->getJson('/api/provinces')->json('data');
        $this->assertSame(['دمشق', 'ريف دمشق', 'حلب'], array_column(array_slice($provinces, 0, 3), 'name'));
        $this->assertSame(46, array_sum(array_column($provinces, 'places_count')));
        $this->assertNotEmpty($provinces[0]['tagline_en']);
    }

    public function test_city_filters_by_category_and_finds_loose_spelling(): void
    {
        $this->artisan('catalog:import');
        $url = '/api/provinces/' . Province::where('name', 'دمشق')->value('id') . '/places';

        $all = $this->getJson($url)->assertOk()->json('data');
        $this->assertSame(7, $all['meta']['total']);
        $this->assertSame(2, $all['counts']['restaurants_cafes']);
        $this->assertSame(1, $all['counts']['heritage_souqs']);

        $this->getJson("$url?category=heritage_souqs")
            ->assertJsonPath('data.meta.total', 1)
            ->assertJsonPath('data.places.0.name_en', 'Al-Hamidiyah Souq');
        $this->getJson("$url?category=hotels")->assertStatus(422);

        foreach (['الاموي', 'UMAYYAD mosq'] as $text) {
            $names = array_column($this->getJson("$url?q=" . urlencode($text))->json('data.places'), 'name_en');
            $this->assertContains('Umayyad Mosque', $names, $text);
        }
        // Wildcards are plain characters.
        $this->getJson("$url?q=" . urlencode('%'))->assertJsonPath('data.meta.total', 0);
        $this->getJson("$url?q=" . urlencode('!_'))->assertJsonPath('data.meta.total', 0);

        $this->getJson('/api/search?category=nature_views&query=' . urlencode('جبل'))
            ->assertOk()
            ->assertJsonPath('data.data.0.category', 'nature_views');
    }

    public function test_hidden_places_are_nowhere_in_the_app(): void
    {
        $province = $this->province();
        $place = Place::create([
            'name' => 'Hidden', 'type' => 'restaurant', 'description' => 'x', 'images' => [],
            'province_id' => $province->id, 'is_visible' => false,
        ]);
        Offer::create(['title' => 'o', 'description' => 'o', 'discount' => 5, 'price' => 1, 'place_id' => $place->id]);

        $this->getJson("/api/places/{$place->id}")->assertNotFound();
        $this->getJson('/api/places')->assertJsonPath('data.total', 0);
        $this->getJson('/api/places/top-rated')->assertJsonCount(0, 'data');
        $this->getJson('/api/search')->assertJsonPath('data.pagination.total', 0);
        $this->getJson('/api/offers')->assertJsonCount(0, 'data');
        $this->getJson("/api/provinces/{$province->id}")->assertJsonCount(0, 'data.places');
        $this->getJson('/api/provinces')->assertJsonPath('data.0.places_count', 0);

        $user = User::create(['name' => 'U', 'email' => 'u@x.com', 'password' => 'secret123']);
        $user->favorites()->create(['place_id' => $place->id]);
        $this->withToken($user->createToken('t')->plainTextToken)
            ->getJson('/api/favorites')->assertJsonCount(0, 'data.data');
    }

    public function test_offers_stop_after_their_last_day_or_when_turned_off(): void
    {
        $province = $this->province();
        $offer = fn (array $more) => Offer::create($more + [
            'title' => 'x', 'description' => 'x', 'discount' => 5, 'price' => 0, 'province_id' => $province->id,
        ]);
        $today = now('Asia/Damascus');
        $offer(['title' => 'today', 'valid_until' => $today->toDateString()]);
        $offer(['title' => 'over', 'valid_until' => $today->copy()->subDay()->toDateString()]);
        $offer(['title' => 'off', 'is_active' => false]);

        $titles = array_column($this->getJson('/api/offers')->json('data'), 'title');
        $this->assertSame(['today'], $titles);
    }

    public function test_stars_join_the_rating_a_place_started_with(): void
    {
        $place = Place::create([
            'name' => 'P', 'type' => 'landmark', 'description' => 'x', 'images' => [],
            'province_id' => $this->province()->id, 'base_rating' => 5, 'base_ratings_count' => 3,
        ]);
        $user = User::create(['name' => 'U', 'email' => 'u@x.com', 'password' => 'secret123']);

        $this->withToken($user->createToken('t')->plainTextToken)
            ->postJson("/api/places/{$place->id}/rating", ['rating' => 1])
            ->assertJsonPath('data.rating_avg', 4)
            ->assertJsonPath('data.ratings_count', 4);
    }

    public function test_an_admin_adds_a_landmark_and_the_app_shows_it(): void
    {
        $province = $this->province();
        $this->actingAs($this->admin());
        $this->get('/admin/places/create')->assertOk()->assertSee('Details in the app')->assertDontSee('Hotel');

        $this->post('/admin/places', [
            'name' => 'باب شرقي', 'name_en' => 'Bab Sharqi', 'category' => 'religious_historical',
            'province_id' => $province->id, 'description' => 'باب روماني.',
            'highlights' => "الأعمدة\r\n\r\nالقوس ", 'highlights_en' => '',
            'price_label' => 'مجاني', 'hours_label' => 'مفتوح 24 ساعة', 'is_visible' => '1',
        ])->assertSessionHasNoErrors()->assertRedirect();

        $place = Place::firstWhere('name_en', 'Bab Sharqi');
        $this->getJson("/api/places/{$place->id}")
            ->assertJsonPath('data.type', 'landmark')
            ->assertJsonPath('data.highlights', ['الأعمدة', 'القوس'])
            ->assertJsonPath('data.hours_label', 'مفتوح 24 ساعة');

        $this->get("/admin/places/{$place->id}/edit")->assertOk()->assertSee('القوس');
        $this->put("/admin/places/{$place->id}", [
            'name' => 'باب شرقي', 'category' => 'religious_historical',
            'province_id' => $province->id, 'description' => 'x', 'is_visible' => '0',
        ])->assertSessionHasNoErrors();
        $this->getJson("/api/places/{$place->id}")->assertNotFound();
        $this->get('/admin/places?visible=0')->assertOk()->assertSee('Bab Sharqi');
        $this->get('/admin/places?visible=1')->assertOk()->assertDontSee('باب شرقي');
    }

    public function test_an_admin_edits_offers_and_the_banner_line(): void
    {
        $province = $this->province();
        $this->actingAs($this->admin());

        $this->post('/admin/offers', [
            'title' => 'خصم', 'title_en' => 'Sale', 'description' => 'x', 'discount' => 10, 'price' => 0,
            'province_id' => $province->id, 'valid_until' => '2099-01-31', 'is_active' => '1',
        ])->assertSessionHasNoErrors();
        $this->getJson('/api/offers')
            ->assertJsonPath('data.0.title_en', 'Sale')
            ->assertJsonPath('data.0.valid_until', '2099-01-31');
        $this->get('/admin/offers/' . Offer::value('id') . '/edit')->assertOk()->assertSee('2099-01-31');

        $this->put("/admin/provinces/{$province->id}", ['name' => 'دمشق', 'tagline' => 'سطر جديد'])
            ->assertSessionHasNoErrors();
        $this->getJson('/api/provinces')->assertJsonPath('data.0.tagline', 'سطر جديد');
    }

    public function test_imported_restaurants_get_both_languages_and_keep_edits(): void
    {
        $province = $this->province();
        $province->update(['name' => 'دمشق', 'name_en' => 'Damascus']);
        $plain = Place::create([
            'osm_id' => 'node/1', 'type' => 'restaurant', 'province_id' => $province->id, 'images' => [],
            'name' => 'فروج الزين', 'address' => 'شارع بدر, دمشق', 'phone' => '0111234567',
            'description' => 'مطعم في دمشق، شارع بدر, دمشق.', 'description_en' => 'Restaurant in Damascus.',
        ]);
        $edited = Place::create([
            'osm_id' => 'node/2', 'type' => 'restaurant', 'province_id' => $province->id, 'images' => [],
            'name' => 'السلطان', 'name_en' => 'My Sultan', 'description' => 'وصف كتبه المدير',
        ]);

        $this->artisan('places:complete-restaurants')->assertSuccessful();

        $plain->refresh();
        $this->assertSame('Al-Zain Chicken', $plain->name_en);
        $this->assertSame('شارع بدر، دمشق', $plain->address);
        $this->assertSame('Badr Street, Damascus', $plain->address_en);
        $this->assertSame(['فروج ودجاج'], $plain->highlights);
        $this->assertSame(['Chicken'], $plain->highlights_en);
        $this->assertSame('Al-Zain Chicken, in Damascus Governorate. You will find: Chicken.', $plain->description_en);
        $this->assertSame('0111234567', $plain->phone);
        // Nothing the map does not know is made up.
        $this->assertNull($plain->price_label);
        $this->assertNull($plain->opening_time);
        $this->assertSame(0, (int) $plain->ratings_count);

        $edited->refresh();
        $this->assertSame('My Sultan', $edited->name_en);
        $this->assertSame('وصف كتبه المدير', $edited->description);

        $this->artisan('places:complete-restaurants')->expectsOutput('Completed 0 restaurants.');
    }

    public function test_photos_can_be_links_that_the_app_opens_online(): void
    {
        $province = $this->province();
        $this->actingAs($this->admin());
        $form = [
            'name' => 'Linked', 'category' => 'nature_views', 'province_id' => $province->id, 'description' => 'x',
        ];

        $this->post('/admin/places', $form + ['image_links' => 'http://example.com/a.jpg'])
            ->assertSessionHasErrors('image_links');
        $this->post('/admin/places', $form + ['image_links' => "https://example.com/a.jpg\nhttps://example.com/b.jpg"])
            ->assertSessionHasNoErrors();

        $place = Place::firstOrFail();
        $this->getJson("/api/places/{$place->id}")
            ->assertJsonPath('data.images', ['https://example.com/a.jpg', 'https://example.com/b.jpg']);

        // An uploaded or catalogue photo stays when only the links change.
        $place->update(['images' => ['catalog/x.jpg', 'https://example.com/a.jpg']]);
        $this->get("/admin/places/{$place->id}/edit")->assertOk()->assertSee('https://example.com/a.jpg');
        $this->put("/admin/places/{$place->id}", $form + ['image_links' => 'https://example.com/c.jpg']);
        $this->assertSame(['https://example.com/c.jpg', 'catalog/x.jpg'], $place->fresh()->images);
        $this->put("/admin/places/{$place->id}", $form + ['image_links' => '']);
        $this->assertSame(['catalog/x.jpg'], $place->fresh()->images);

        $this->put("/admin/provinces/{$province->id}", [
            'name' => $province->name, 'image_link' => 'https://example.com/city.jpg',
        ])->assertSessionHasNoErrors();
        $this->getJson('/api/provinces')->assertJsonPath('data.0.image', 'https://example.com/city.jpg');
        $this->get("/admin/provinces/{$province->id}/edit")->assertOk();
        $this->get('/admin/provinces/create')->assertOk();
        $this->get('/admin/offers/create')->assertOk();
        $this->get('/admin/places/create')->assertOk();
    }
}
