<?php

namespace App\Console\Commands;

use App\Models\Offer;
use App\Models\Place;
use App\Models\Province;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

/**
 * Loads database/data/massar_catalog.json: the governorates' order and
 * taglines, the places and the offers. Safe to run again: it only adds what
 * is missing and fills empty governorate texts, so dashboard edits stay.
 *
 *   php artisan catalog:import
 */
class ImportCatalog extends Command
{
    protected $signature = 'catalog:import';

    protected $description = "Add Massar's own places and offers (never overwrites or duplicates)";

    public function handle(): int
    {
        $data = json_decode(
            file_get_contents(database_path('data/massar_catalog.json')),
            true,
            flags: JSON_THROW_ON_ERROR
        );

        [$places, $offers] = DB::transaction(function () use ($data) {
            $provinces = $this->provinces($data['governorates']);

            return [
                $this->places($data['places'], $provinces),
                $this->offers($data['offers']),
            ];
        });

        $this->info("Added {$places} places and {$offers} offers.");

        return self::SUCCESS;
    }

    /** @return array<string, int> governorate name in the file => province id */
    private function provinces(array $governorates): array
    {
        $existing = Province::orderBy('id')->get()
            ->keyBy(fn (Province $p) => Place::normalizeText($p->name));
        $ids = [];

        foreach ($governorates as $i => $item) {
            $province = $existing[Place::normalizeText($item['name_ar'])]
                ?? new Province(['name' => $item['name_ar'], 'description' => $item['tagline_ar']]);

            $province->sort_order = $i + 1;
            $province->name_en = $province->name_en ?: $item['name_en'];
            $province->tagline = $province->tagline ?: $item['tagline_ar'];
            $province->tagline_en = $province->tagline_en ?: $item['tagline_en'];
            $province->save();

            $ids[$item['id']] = $province->id;
        }

        return $ids;
    }

    private function places(array $items, array $provinces): int
    {
        $added = 0;

        foreach ($items as $item) {
            if (Place::where('slug', $item['id'])->exists()) {
                continue;
            }

            $hours = trim($item['opening_hours']);
            $range = preg_match('/^(\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})$/', $hours, $m) ? $m : null;
            $photo = 'catalog/' . basename($item['image_local']);

            Place::create([
                'slug' => $item['id'],
                'province_id' => $provinces[$item['governorate_id']],
                'category' => $item['category_id'],
                'name' => $item['name_ar'],
                'name_en' => $item['name_en'],
                'era' => $item['era'],
                'era_en' => $item['era_en'],
                'address' => $item['location'],
                'address_en' => $item['location_en'],
                'short_description' => $item['short_description'],
                'short_description_en' => $item['short_description_en'],
                'description' => $item['full_description'],
                'description_en' => $item['full_description_en'],
                'highlights' => $item['highlights'],
                'highlights_en' => $item['highlights_en'],
                'best_time_to_visit' => $item['best_time_to_visit'],
                'best_time_to_visit_en' => $item['best_time_to_visit_en'],
                'phone' => $item['phone'],
                'latitude' => $item['coordinates']['lat'],
                'longitude' => $item['coordinates']['lng'],
                'images' => is_file(public_path($photo)) ? [$photo] : [],
                'price_label' => $item['price_range'],
                'opening_time' => $range[1] ?? null,
                'closing_time' => $range[2] ?? null,
                'hours_label' => $range ? null : $hours,
                'base_rating' => $item['rating'],
                'base_ratings_count' => $item['reviews_count'],
                'is_visible' => true,
            ])->updateRating();
            $added++;
        }

        return $added;
    }

    private function offers(array $items): int
    {
        $added = 0;

        foreach ($items as $item) {
            $place = Place::where('slug', $item['place_id'])->first();
            if (! $place || $place->offers()->where('title', $item['title_ar'])->exists()) {
                continue;
            }

            Offer::create([
                'place_id' => $place->id,
                'title' => $item['title_ar'],
                'title_en' => $item['title_en'],
                'description' => $item['subtitle_ar'],
                'description_en' => $item['subtitle_en'],
                'discount' => $item['discount_percentage'],
                'price' => 0,
                'valid_until' => $item['valid_until'],
                'is_active' => $item['is_active'],
            ]);
            $added++;
        }

        return $added;
    }
}
