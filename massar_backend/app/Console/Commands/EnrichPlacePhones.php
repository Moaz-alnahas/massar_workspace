<?php

namespace App\Console\Commands;

use App\Models\Place;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Http;

/**
 * Fills missing phone numbers from Google Places API (New) Text Search.
 *
 * For each place without a phone (and with a location) it searches Google
 * for "<name>, <city>, Syria" around the place, and takes the phone of the
 * result whose location is within --radius metres. It never invents a
 * number and never overwrites one an admin already set.
 *
 * Every request is billed by Google (Text Search with phone fields is the
 * "Enterprise" SKU), so start with --dry-run --limit=3.
 *
 *   php artisan places:enrich-phones --dry-run --limit=3
 *   php artisan places:enrich-phones --limit=200
 */
class EnrichPlacePhones extends Command
{
    protected $signature = 'places:enrich-phones
        {--limit=50 : Most places to look up in this run}
        {--dry-run : Ask Google and show the matches, but save nothing}
        {--radius=200 : Largest distance in metres between our place and Google\'s}
        {--type= : Only restaurant or hotel}
        {--province= : Only this province id}';

    protected $description = 'Fill missing place phone numbers from Google Places (billed per request)';

    public const ENDPOINT = 'https://places.googleapis.com/v1/places:searchText';

    /** Only these fields are asked for (and billed). */
    public const FIELD_MASK = 'places.id,places.displayName,places.nationalPhoneNumber,places.internationalPhoneNumber,places.location';

    public function handle(): int
    {
        $key = config('services.google_places.key');
        if (blank($key)) {
            $this->error('Set GOOGLE_PLACES_API_KEY in .env (a key with "Places API (New)" enabled).');

            return self::FAILURE;
        }

        $limit = max(1, (int) $this->option('limit'));
        $radius = max(10, (int) $this->option('radius'));
        $dryRun = (bool) $this->option('dry-run');

        $query = Place::with('province')
            ->where(fn ($q) => $q->whereNull('phone')->orWhere('phone', ''))
            ->whereNotNull('latitude')
            ->whereNotNull('longitude')
            ->orderBy('id');
        if ($this->option('type')) {
            $query->where('type', $this->option('type'));
        }
        if ($this->option('province')) {
            $query->where('province_id', (int) $this->option('province'));
        }

        $places = $query->limit($limit)->get();
        $this->info(($dryRun ? '[dry run] ' : '') . "Looking up {$places->count()} place(s), {$places->count()} billed request(s).");

        $stats = ['found' => 0, 'no_match' => 0, 'errors' => 0];
        $rows = [];

        foreach ($places as $place) {
            $response = Http::timeout(20)
                ->withHeaders([
                    'X-Goog-Api-Key' => $key,
                    'X-Goog-FieldMask' => self::FIELD_MASK,
                ])
                ->post(self::ENDPOINT, [
                    'textQuery' => self::textQuery($place),
                    'maxResultCount' => 5,
                    'locationBias' => [
                        'circle' => [
                            'center' => ['latitude' => (float) $place->latitude, 'longitude' => (float) $place->longitude],
                            'radius' => (float) max($radius * 2, 500),
                        ],
                    ],
                ]);

            if ($response->failed()) {
                $stats['errors']++;
                $status = $response->json('error.status') ?? $response->status();
                $message = $response->json('error.message') ?? 'request failed';
                $this->error("#{$place->id} {$place->name}: Google answered {$status}: {$message}");
                if (in_array($response->status(), [401, 403], true)) {
                    $this->error('Stopping: the key is not allowed to use the Places API (New).');
                    break;
                }

                continue;
            }

            $match = self::bestMatch($place, $response->json('places') ?? [], $radius);
            if (!$match) {
                $stats['no_match']++;
                $rows[] = [$place->id, $place->name, '-', 'no result within ' . $radius . ' m with a phone'];

                continue;
            }

            $stats['found']++;
            $rows[] = [$place->id, $place->name, $match['phone'], $match['name'] . ' (' . $match['distance'] . ' m)'];
            if (!$dryRun) {
                // Re-check: an admin may have added a number meanwhile.
                Place::whereKey($place->id)
                    ->where(fn ($q) => $q->whereNull('phone')->orWhere('phone', ''))
                    ->update(['phone' => $match['phone']]);
            }
        }

        if ($rows) {
            $this->table(['ID', 'Place', 'Phone', 'Google match'], $rows);
        }
        $this->info(($dryRun ? '[dry run] Would fill: ' : 'Filled: ') . $stats['found']
            . ', no match: ' . $stats['no_match'] . ', errors: ' . $stats['errors']);

        return $stats['errors'] > 0 && $stats['found'] === 0 && $stats['no_match'] === 0
            ? self::FAILURE
            : self::SUCCESS;
    }

    public static function textQuery(Place $place): string
    {
        $name = $place->name_en ?: $place->name;
        $city = $place->province?->name_en ?: $place->province?->name;

        return trim($name . ($city ? ', ' . $city : '') . ', Syria');
    }

    /**
     * The closest Google result within $radius metres that has a phone, as
     * ['phone', 'name', 'distance'], or null.
     */
    public static function bestMatch(Place $place, array $results, int $radius): ?array
    {
        $best = null;

        foreach ($results as $result) {
            $phone = $result['internationalPhoneNumber'] ?? $result['nationalPhoneNumber'] ?? null;
            $lat = $result['location']['latitude'] ?? null;
            $lng = $result['location']['longitude'] ?? null;
            if (blank($phone) || $lat === null || $lng === null) {
                continue;
            }

            $metres = (int) round(1000 * ImportOsmPlaces::distanceKm(
                (float) $place->latitude, (float) $place->longitude, (float) $lat, (float) $lng
            ));
            if ($metres > $radius) {
                continue;
            }

            if ($best === null || $metres < $best['distance']) {
                $best = [
                    'phone' => mb_substr(trim($phone), 0, 30),
                    'name' => $result['displayName']['text'] ?? '',
                    'distance' => $metres,
                ];
            }
        }

        return $best;
    }
}
