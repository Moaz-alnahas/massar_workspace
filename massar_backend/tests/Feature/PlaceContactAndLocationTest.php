<?php

namespace Tests\Feature;

use App\Models\Place;
use App\Models\Province;
use Tests\DatabaseTestCase;

/** The phone (Call button) and location (map route) the app reads for every place type. */
class PlaceContactAndLocationTest extends DatabaseTestCase
{
    private function place(array $attributes = []): Place
    {
        $province = Province::create(['name' => 'Damascus', 'image' => 'provinces/damascus.jpg', 'description' => 'Capital']);

        return Place::create(array_merge([
            'name' => 'Test Place',
            'type' => 'hotel',
            'description' => 'A place used by the tests only.',
            'images' => [],
            'min_price' => 10,
            'max_price' => 20,
            'opening_time' => '09:00',
            'closing_time' => '22:00',
            'province_id' => $province->id,
        ], $attributes));
    }

    public function test_a_hotel_returns_its_phone_and_location(): void
    {
        $place = $this->place(['phone' => '+963 11 123 4567', 'latitude' => 33.5138, 'longitude' => 36.2765]);

        $this->getJson("/api/places/{$place->id}")
            ->assertOk()
            ->assertJsonPath('data.phone', '+963 11 123 4567')
            ->assertJsonPath('data.latitude', 33.5138)
            ->assertJsonPath('data.longitude', 36.2765);
    }

    public function test_a_place_without_phone_or_location_returns_nulls(): void
    {
        $place = $this->place(['type' => 'restaurant']);

        $this->getJson("/api/places/{$place->id}")
            ->assertOk()
            ->assertJsonPath('data.phone', null)
            ->assertJsonPath('data.latitude', null)
            ->assertJsonPath('data.longitude', null);
    }
}
