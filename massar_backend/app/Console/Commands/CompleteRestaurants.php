<?php

namespace App\Console\Commands;

use App\Models\Place;
use App\Support\RestaurantDetails;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

/**
 * Fills the app's texts, in both languages, for the restaurants imported from
 * OpenStreetMap. Only empty fields and the import's own one-line description
 * are written, so nothing an admin typed changes. Safe to run again.
 */
class CompleteRestaurants extends Command
{
    protected $signature = 'places:complete-restaurants';

    protected $description = 'Fill the missing texts of restaurants imported from OpenStreetMap';

    public function handle(): int
    {
        $snapshot = json_decode(file_get_contents(base_path(ImportOsmPlaces::SNAPSHOT)), true);
        $records = collect($snapshot['places'])->keyBy('osm_id');
        $changed = 0;

        DB::transaction(function () use ($records, &$changed) {
            $restaurants = Place::with('province')
                ->where('type', 'restaurant')
                ->whereNotNull('osm_id')
                ->lazyById(200);

            foreach ($restaurants as $place) {
                $details = RestaurantDetails::for([
                    'name' => $place->name,
                    'name_en' => $place->name_en,
                    'address' => $place->address,
                    'cuisine' => $records[$place->osm_id]['cuisine'] ?? null,
                ], $place->province->name, $place->province->name_en ?? $place->province->name);

                foreach ($details as $field => $value) {
                    $isImports = match ($field) {
                        'description' => str_starts_with((string) $place->description, 'مطعم في '),
                        'description_en' => str_starts_with((string) $place->description_en, 'Restaurant in '),
                        // Some map records have Arabic typed as the English.
                        'name_en' => (bool) preg_match('/\p{Arabic}/u', (string) $place->name_en),
                        // The raw map address, until its English is written.
                        'address' => empty($place->address_en),
                        default => false,
                    };
                    if (empty($place->$field) || $isImports) {
                        $place->$field = $value;
                    }
                }

                if ($place->isDirty()) {
                    $place->save();
                    $changed++;
                }
            }
        });

        $this->info("Completed {$changed} restaurants.");

        return self::SUCCESS;
    }
}
