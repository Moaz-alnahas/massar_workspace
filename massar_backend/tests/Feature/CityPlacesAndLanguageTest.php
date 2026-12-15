<?php

namespace Tests\Feature;

use App\Models\Place;
use App\Models\Province;
use Database\Seeders\ProvinceTranslationsSeeder;
use Tests\DatabaseTestCase;

/** A city's English text, its 4-place preview and the paged list behind "Show more". */
class CityPlacesAndLanguageTest extends DatabaseTestCase
{
    private function city(): Province
    {
        return Province::create([
            'name' => 'دمشق',
            'name_en' => 'Damascus',
            'image' => '',
            'description' => 'عاصمة سوريا.',
            'description_en' => 'The capital of Syria.',
        ]);
    }

    private function places(Province $city, int $restaurants, int $hotels): void
    {
        foreach (['restaurant' => $restaurants, 'hotel' => $hotels] as $type => $count) {
            for ($i = 1; $i <= $count; $i++) {
                Place::create([
                    'name' => ucfirst($type) . " $i",
                    'name_en' => ucfirst($type) . " EN $i",
                    'type' => $type,
                    'description' => 'وصف',
                    'description_en' => 'Description',
                    'images' => [],
                    'province_id' => $city->id,
                    'rating' => $i % 5,
                    'phone' => $i % 2 ? '+963 11 000 000' . $i : null,
                ]);
            }
        }
    }

    public function test_the_city_sends_both_languages_and_a_preview_of_four_places(): void
    {
        $city = $this->city();
        $this->places($city, 30, 12);

        $response = $this->getJson("/api/provinces/{$city->id}")->assertOk();

        $response->assertJsonPath('data.province.name_en', 'Damascus')
            ->assertJsonPath('data.province.description_en', 'The capital of Syria.')
            ->assertJsonPath('data.province.places_count', 42)
            ->assertJsonPath('data.province.restaurants_count', 30)
            ->assertJsonPath('data.province.hotels_count', 12)
            ->assertJsonCount(4, 'data.places');

        // Best rated first.
        $ratings = array_column($response->json('data.places'), 'rating');
        $sorted = $ratings;
        rsort($sorted);
        $this->assertSame($sorted, $ratings);
        $this->assertArrayHasKey('description_en', $response->json('data.places.0'));
    }

    public function test_places_limit_can_ask_for_more_or_none(): void
    {
        $city = $this->city();
        $this->places($city, 10, 0);

        $this->getJson("/api/provinces/{$city->id}?places_limit=8")->assertJsonCount(8, 'data.places');
        $this->getJson("/api/provinces/{$city->id}?places_limit=0")->assertJsonCount(0, 'data.places');
        $this->getJson("/api/provinces/{$city->id}?places_limit=500")->assertStatus(422);
    }

    public function test_the_full_list_comes_a_page_at_a_time(): void
    {
        $city = $this->city();
        $this->places($city, 30, 12);

        $first = $this->getJson("/api/provinces/{$city->id}/places")->assertOk();
        $first->assertJsonCount(20, 'data.places')
            ->assertJsonPath('data.meta.current_page', 1)
            ->assertJsonPath('data.meta.last_page', 3)
            ->assertJsonPath('data.meta.total', 42)
            ->assertJsonPath('data.counts.all', 42)
            ->assertJsonPath('data.counts.restaurant', 30)
            ->assertJsonPath('data.counts.hotel', 12);

        $last = $this->getJson("/api/provinces/{$city->id}/places?page=3")->assertOk();
        $last->assertJsonCount(2, 'data.places');

        $ids = array_merge(
            array_column($first->json('data.places'), 'id'),
            array_column($this->getJson("/api/provinces/{$city->id}/places?page=2")->json('data.places'), 'id'),
            array_column($last->json('data.places'), 'id'),
        );
        $this->assertCount(42, array_unique($ids), 'no place twice, none missing');
    }

    public function test_the_type_filter_shows_only_restaurants_or_only_hotels(): void
    {
        $city = $this->city();
        $this->places($city, 30, 12);

        $hotels = $this->getJson("/api/provinces/{$city->id}/places?type=hotel&per_page=50")->assertOk();
        $hotels->assertJsonCount(12, 'data.places')->assertJsonPath('data.meta.total', 12);
        $this->assertSame(['hotel'], array_values(array_unique(array_column($hotels->json('data.places'), 'type'))));

        $restaurants = $this->getJson("/api/provinces/{$city->id}/places?type=restaurant&per_page=50");
        $restaurants->assertJsonPath('data.meta.total', 30);
        $this->assertSame(['restaurant'], array_values(array_unique(array_column($restaurants->json('data.places'), 'type'))));
    }

    public function test_search_matches_arabic_or_english_names(): void
    {
        $city = $this->city();
        $this->places($city, 3, 2);

        $this->getJson("/api/provinces/{$city->id}/places?q=" . urlencode('Hotel EN 2'))
            ->assertJsonPath('data.meta.total', 1)
            ->assertJsonPath('data.places.0.name_en', 'Hotel EN 2');
        $this->getJson("/api/provinces/{$city->id}/places?q=nothing-like-this")
            ->assertJsonPath('data.meta.total', 0);
    }

    public function test_bad_input_and_unknown_cities(): void
    {
        $city = $this->city();

        $this->getJson("/api/provinces/{$city->id}/places?type=bar")->assertStatus(422);
        $this->getJson("/api/provinces/{$city->id}/places?per_page=500")->assertStatus(422);
        $this->getJson('/api/provinces/999999/places')->assertNotFound();
    }

    public function test_the_seeder_adds_english_and_replaces_only_the_placeholder(): void
    {
        $damascus = Province::create(['name' => 'دمشق', 'image' => '', 'description' => 'نص كتبه المشرف.']);
        $latakia = Province::create(['name' => 'اللاذقية', 'image' => '', 'description' => 'محافظة اللاذقية في سوريا. Latakia governorate, Syria.']);
        $custom = Province::create(['name' => 'حمص', 'name_en' => 'Hims', 'image' => '', 'description' => 'x', 'description_en' => 'Admin text']);

        $this->seed(ProvinceTranslationsSeeder::class);
        $this->seed(ProvinceTranslationsSeeder::class); // safe to run twice

        $damascus->refresh();
        $this->assertSame('Damascus', $damascus->name_en);
        $this->assertStringStartsWith('Damascus grew up', $damascus->description_en);
        $this->assertSame('نص كتبه المشرف.', $damascus->description, 'admin text kept');

        $latakia->refresh();
        $this->assertSame('Latakia', $latakia->name_en);
        $this->assertStringStartsWith('اللاذقية هي الميناء', $latakia->description);

        $custom->refresh();
        $this->assertSame('Hims', $custom->name_en);
        $this->assertSame('Admin text', $custom->description_en);
    }

    public function test_every_governorate_has_english_and_arabic_text(): void
    {
        $this->assertCount(14, ProvinceTranslationsSeeder::PROVINCES);
        foreach (ProvinceTranslationsSeeder::PROVINCES as $ar => [$en, $descriptionEn]) {
            $this->assertNotSame('', $en, $ar);
            $sentences = preg_split('/(?<=[.!?])\s+(?=[A-Z])/', $descriptionEn);
            $this->assertGreaterThanOrEqual(2, count($sentences), $en);
            $this->assertLessThanOrEqual(4, count($sentences), $en);
        }
    }
}
