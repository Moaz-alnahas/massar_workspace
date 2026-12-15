<?php

namespace Tests\Feature;

use App\Console\Commands\EnrichPlacePhones;
use App\Models\Place;
use App\Models\Province;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\DatabaseTestCase;

/** places:enrich-phones, with Google faked: no real (billed) request is made. */
class EnrichPlacePhonesTest extends DatabaseTestCase
{
    private Province $city;

    protected function setUp(): void
    {
        parent::setUp();
        config(['services.google_places.key' => 'test-key']);
        Http::preventStrayRequests();
        $this->city = Province::create(['name' => 'دمشق', 'name_en' => 'Damascus', 'image' => '', 'description' => 'x']);
    }

    private function place(array $attributes = []): Place
    {
        return Place::create(array_merge([
            'name' => 'نارنج',
            'name_en' => 'Naranj',
            'type' => 'restaurant',
            'description' => 'x',
            'images' => [],
            'province_id' => $this->city->id,
            'latitude' => 33.5100,
            'longitude' => 36.3100,
        ], $attributes));
    }

    /** A Google result $metresNorth of (33.51, 36.31). */
    private static function googleResult(string $name, ?string $phone, int $metresNorth): array
    {
        return array_filter([
            'id' => 'g-' . $name,
            'displayName' => ['text' => $name],
            'internationalPhoneNumber' => $phone,
            'location' => ['latitude' => 33.5100 + $metresNorth / 111195, 'longitude' => 36.3100],
        ], fn ($v) => $v !== null);
    }

    public function test_it_fills_the_phone_of_the_nearest_match_and_sends_the_field_mask(): void
    {
        $place = $this->place();
        Http::fake([EnrichPlacePhones::ENDPOINT => Http::response(['places' => [
            self::googleResult('Far away', '+963 11 999 9999', 900),
            self::googleResult('Naranj', '+963 11 123 4567', 40),
            self::googleResult('No phone', null, 5),
        ]])]);

        $this->artisan('places:enrich-phones', ['--limit' => 5])->assertSuccessful();

        $this->assertSame('+963 11 123 4567', $place->fresh()->phone);
        Http::assertSent(function (Request $request) {
            return $request->hasHeader('X-Goog-FieldMask', EnrichPlacePhones::FIELD_MASK)
                && $request->hasHeader('X-Goog-Api-Key', 'test-key')
                && $request['textQuery'] === 'Naranj, Damascus, Syria';
        });
    }

    public function test_dry_run_saves_nothing(): void
    {
        $place = $this->place();
        Http::fake([EnrichPlacePhones::ENDPOINT => Http::response(['places' => [self::googleResult('Naranj', '+963 11 123 4567', 10)]])]);

        $this->artisan('places:enrich-phones', ['--dry-run' => true])->assertSuccessful();

        $this->assertNull($place->fresh()->phone);
    }

    public function test_nothing_is_invented_when_no_result_is_close_enough(): void
    {
        $place = $this->place();
        Http::fake([EnrichPlacePhones::ENDPOINT => Http::response(['places' => [self::googleResult('Elsewhere', '+963 11 123 4567', 350)]])]);

        $this->artisan('places:enrich-phones')->assertSuccessful();

        $this->assertNull($place->fresh()->phone);
    }

    public function test_places_with_a_phone_or_without_a_location_are_skipped_and_limit_is_kept(): void
    {
        $this->place(['phone' => '+963 11 000 0000']);
        $this->place(['latitude' => null, 'longitude' => null]);
        $this->place(['name_en' => 'A']);
        $this->place(['name_en' => 'B']);
        Http::fake([EnrichPlacePhones::ENDPOINT => Http::response(['places' => []])]);

        $this->artisan('places:enrich-phones', ['--limit' => 1])->assertSuccessful();

        Http::assertSentCount(1);
    }

    public function test_it_stops_when_google_refuses_the_key(): void
    {
        $this->place(['name_en' => 'A']);
        $this->place(['name_en' => 'B']);
        Http::fake([EnrichPlacePhones::ENDPOINT => Http::response(
            ['error' => ['status' => 'PERMISSION_DENIED', 'message' => 'Places API (New) has not been used']], 403
        )]);

        $this->artisan('places:enrich-phones')->assertFailed();

        Http::assertSentCount(1);
    }

    public function test_it_needs_a_key(): void
    {
        config(['services.google_places.key' => null]);

        $this->artisan('places:enrich-phones')->assertFailed();
    }
}
