<?php

namespace Tests\Unit;

use App\Console\Commands\ImportOsmPlaces;
use PHPUnit\Framework\TestCase;

/** Mapping OpenStreetMap elements for `php artisan places:import-osm`. */
class OsmImportTest extends TestCase
{
    public function test_elements_are_mapped_with_arabic_name_first_phone_and_address(): void
    {
        $records = ImportOsmPlaces::mapElements([
            ['type' => 'node', 'id' => 1, 'lat' => 33.51, 'lon' => 36.28, 'tags' => [
                'amenity' => 'restaurant', 'name' => 'Naranj', 'name:ar' => 'نارنج',
                'contact:phone' => '+963 11 541 3443; +963 944 000000',
                'addr:street' => 'Straight Street', 'addr:city' => 'Damascus',
            ]],
            ['type' => 'way', 'id' => 2, 'center' => ['lat' => 35.53, 'lon' => 35.79], 'tags' => [
                'tourism' => 'hotel', 'name' => 'Blue Beach', 'stars' => '4',
            ]],
            ['type' => 'node', 'id' => 3, 'lat' => 33.5, 'lon' => 36.3, 'tags' => ['amenity' => 'restaurant']],
            ['type' => 'node', 'id' => 4, 'lat' => 33.5, 'lon' => 36.3, 'tags' => ['amenity' => 'cafe', 'name' => 'X']],
        ]);

        $this->assertCount(2, $records, 'unnamed places and cafes are skipped');

        $this->assertSame('node/1', $records[0]['osm_id']);
        $this->assertSame('نارنج', $records[0]['name']);
        $this->assertSame('Naranj', $records[0]['name_en']);
        $this->assertSame('+963 11 541 3443', $records[0]['phone']);
        $this->assertSame('Straight Street, Damascus', $records[0]['address']);

        $this->assertSame('way/2', $records[1]['osm_id']);
        $this->assertSame('hotel', $records[1]['type']);
        $this->assertSame(35.53, $records[1]['lat']);
        $this->assertNull($records[1]['phone']);
    }

    public function test_places_go_to_the_right_governorate(): void
    {
        $this->assertSame('DI', ImportOsmPlaces::governorateFor(33.5130, 36.2900)); // Old Damascus
        $this->assertSame('HL', ImportOsmPlaces::governorateFor(36.1990, 37.1630)); // Aleppo citadel
        $this->assertSame('LA', ImportOsmPlaces::governorateFor(35.5200, 35.7800)); // Latakia
        $this->assertSame('TA', ImportOsmPlaces::governorateFor(34.8900, 35.8800)); // Tartus
        $this->assertSame('HI', ImportOsmPlaces::governorateFor(34.5510, 38.2690)); // Palmyra
        $this->assertSame('RD', ImportOsmPlaces::governorateFor(33.7240, 36.1000)); // Zabadani
    }
}
