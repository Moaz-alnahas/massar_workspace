<?php

namespace App\Console\Commands;

use App\Models\Place;
use App\Models\Province;
use App\Support\RestaurantDetails;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

/**
 * Restaurants and hotels across Syria from OpenStreetMap.
 *
 *   php artisan places:import-osm             # from the saved snapshot (offline)
 *   php artisan places:import-osm --refresh   # fetch fresh data from Overpass first
 *   php artisan places:import-osm --dry-run   # show what would change, write nothing
 *   php artisan places:import-osm --only-existing  # never create governorates
 *
 * Re-running is safe: places are matched by their OSM id and updated, never
 * duplicated. Fields an admin may have edited are kept: the phone is only
 * filled when empty, and images, prices, hours and descriptions written on
 * the dashboard are not touched.
 *
 * Each place goes to its governorate by the nearest of a few known towns per
 * governorate (good almost everywhere; places right on a border can land on
 * the neighbouring side). Missing governorates are created (without a photo)
 * unless --only-existing is given, in which case the nearest existing
 * province is used.
 *
 * Data © OpenStreetMap contributors, ODbL (https://www.openstreetmap.org/copyright).
 */
class ImportOsmPlaces extends Command
{
    protected $signature = 'places:import-osm
        {--refresh : Download fresh data from the Overpass API and update the snapshot}
        {--dry-run : Report what would happen without writing to the database}
        {--only-existing : Use only provinces already in the database}';

    protected $description = 'Import restaurants and hotels in Syria from OpenStreetMap (upsert by OSM id)';

    public const SNAPSHOT = 'database/data/osm_syria_places.json';

    private const OVERPASS_URL = 'https://overpass-api.de/api/interpreter';

    private const OVERPASS_QUERY = '[out:json][timeout:180];'
        . 'area["ISO3166-1"="SY"][admin_level=2]->.sy;'
        . '(nwr["amenity"="restaurant"](area.sy);nwr["tourism"="hotel"](area.sy););'
        . 'out center tags;';

    /**
     * The 14 governorates: Arabic and English names, and a few towns in each
     * (lat, lng) used to decide which one a place belongs to.
     */
    public const GOVERNORATES = [
        'DI' => ['ar' => 'دمشق', 'en' => 'Damascus', 'towns' => [[33.5138, 36.2765], [33.5050, 36.2450], [33.5110, 36.3100], [33.5330, 36.2950]]],
        'RD' => ['ar' => 'ريف دمشق', 'en' => 'Rif Dimashq', 'towns' => [[33.5711, 36.4019], [33.4381, 36.0781], [33.9672, 36.6575], [33.7247, 36.0997], [33.3600, 36.2300], [33.5300, 36.1800], [33.4866, 36.3462], [33.4440, 36.3400], [33.6100, 36.3100], [34.0200, 36.7300], [33.6400, 36.6900]]],
        'HL' => ['ar' => 'حلب', 'en' => 'Aleppo', 'towns' => [[36.2021, 37.1343], [36.5280, 37.9550], [36.5860, 37.0460], [36.3700, 37.5100], [36.5100, 36.8700]]],
        'ID' => ['ar' => 'إدلب', 'en' => 'Idlib', 'towns' => [[35.9306, 36.6339], [35.6400, 36.6700], [35.8100, 36.3200], [36.2100, 36.5200]]],
        'LA' => ['ar' => 'اللاذقية', 'en' => 'Latakia', 'towns' => [[35.5317, 35.7901], [35.3600, 35.9300], [35.4500, 36.0600], [35.9200, 35.9900]]],
        'TA' => ['ar' => 'طرطوس', 'en' => 'Tartus', 'towns' => [[34.8890, 35.8866], [35.1800, 35.9400], [34.8200, 36.1200], [34.8900, 36.1300]]],
        'HM' => ['ar' => 'حماة', 'en' => 'Hama', 'towns' => [[35.1318, 36.7578], [35.0650, 36.3400], [35.0100, 37.0500], [35.2500, 36.5700], [35.3700, 36.3900]]],
        'HI' => ['ar' => 'حمص', 'en' => 'Homs', 'towns' => [[34.7324, 36.7137], [34.5600, 38.2800], [34.6700, 36.2600], [34.5100, 36.5800], [34.7700, 36.3300]]],
        'DR' => ['ar' => 'درعا', 'en' => 'Daraa', 'towns' => [[32.6189, 36.1021], [32.8600, 36.2500], [32.8900, 36.0400], [32.5200, 36.4800], [33.0700, 36.1800]]],
        'SU' => ['ar' => 'السويداء', 'en' => 'As-Suwayda', 'towns' => [[32.7089, 36.5695], [32.8500, 36.6300], [32.4900, 36.7100]]],
        'QU' => ['ar' => 'القنيطرة', 'en' => 'Quneitra', 'towns' => [[33.1258, 35.8236], [33.1800, 35.8900]]],
        'RA' => ['ar' => 'الرقة', 'en' => 'Raqqa', 'towns' => [[35.9528, 39.0079], [35.8400, 38.5500], [36.6900, 38.9500]]],
        'DY' => ['ar' => 'دير الزور', 'en' => 'Deir ez-Zor', 'towns' => [[35.3359, 40.1408], [35.0200, 40.4500], [34.4500, 40.9200]]],
        'HA' => ['ar' => 'الحسكة', 'en' => 'Al-Hasakah', 'towns' => [[36.5024, 40.7477], [37.0500, 41.2300], [36.8500, 40.0700], [37.1800, 42.1300]]],
    ];

    public function handle(): int
    {
        if ($this->option('refresh')) {
            $records = $this->download();
            if ($records === null) {
                return self::FAILURE;
            }
            file_put_contents(base_path(self::SNAPSHOT), json_encode([
                'source' => 'OpenStreetMap via Overpass API',
                'license' => 'ODbL 1.0, © OpenStreetMap contributors (https://www.openstreetmap.org/copyright)',
                'fetched_at' => now()->toIso8601String(),
                'places' => $records,
            ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRETTY_PRINT));
            $this->info('Snapshot saved: ' . self::SNAPSHOT . ' (' . count($records) . ' places)');
        } else {
            $path = base_path(self::SNAPSHOT);
            if (!is_file($path)) {
                $this->error('No snapshot at ' . self::SNAPSHOT . '. Run with --refresh first.');
                return self::FAILURE;
            }
            $records = json_decode(file_get_contents($path), true)['places'] ?? [];
        }

        return $this->import($records);
    }

    /** Fetches and maps the OSM data; null (with an error shown) on failure. */
    private function download(): ?array
    {
        $this->info('Downloading restaurants and hotels in Syria from Overpass...');

        try {
            $response = Http::timeout(240)
                ->withHeaders(['User-Agent' => 'MassarImport/1.0'])
                ->asForm()
                ->post(self::OVERPASS_URL, ['data' => self::OVERPASS_QUERY]);
        } catch (\Throwable $e) {
            $this->error('Overpass request failed: ' . $e->getMessage());
            return null;
        }

        if (!$response->ok()) {
            $this->error('Overpass answered HTTP ' . $response->status() . '. Try again later; the snapshot was kept.');
            return null;
        }

        return self::mapElements($response->json('elements') ?? []);
    }

    /** OSM elements -> the compact records the snapshot stores. */
    public static function mapElements(array $elements): array
    {
        $records = [];

        foreach ($elements as $element) {
            $tags = $element['tags'] ?? [];
            $type = ($tags['tourism'] ?? null) === 'hotel' ? 'hotel'
                : (($tags['amenity'] ?? null) === 'restaurant' ? 'restaurant' : null);
            $lat = $element['lat'] ?? ($element['center']['lat'] ?? null);
            $lng = $element['lon'] ?? ($element['center']['lon'] ?? null);

            $nameAr = self::clean($tags['name:ar'] ?? null);
            $nameEn = self::clean($tags['name:en'] ?? null);
            $name = self::clean($tags['name'] ?? null);
            $display = $nameAr ?? $name ?? $nameEn;

            // Unnamed points are not useful in the app.
            if ($type === null || $lat === null || $lng === null || $display === null) {
                continue;
            }

            if ($nameEn === null && $name !== null && !preg_match('/\p{Arabic}/u', $name)) {
                $nameEn = $name;
            }

            $records[] = [
                'osm_id' => ($element['type'] ?? 'node') . '/' . $element['id'],
                'type' => $type,
                'name' => mb_substr($display, 0, 255),
                'name_en' => $nameEn !== null && $nameEn !== $display ? mb_substr($nameEn, 0, 255) : null,
                'lat' => round((float) $lat, 7),
                'lng' => round((float) $lng, 7),
                'phone' => self::phone($tags),
                'address' => self::address($tags),
                'cuisine' => self::clean($tags['cuisine'] ?? null),
                'stars' => self::clean($tags['stars'] ?? null),
            ];
        }

        return $records;
    }

    private function import(array $records): int
    {
        $dryRun = (bool) $this->option('dry-run');
        $provinces = $this->provinces($dryRun);

        $stats = ['restaurant' => 0, 'hotel' => 0, 'created' => 0, 'updated' => 0, 'with_phone' => 0];
        $perProvince = [];

        $run = function () use ($records, $provinces, $dryRun, &$stats, &$perProvince) {
            foreach ($records as $record) {
                $code = self::governorateFor((float) $record['lat'], (float) $record['lng']);
                $province = $provinces[$code] ?? null;
                if ($province === null) {
                    continue;
                }

                $stats[$record['type']]++;
                if (!empty($record['phone'])) {
                    $stats['with_phone']++;
                }
                $perProvince[$province['name']] = ($perProvince[$province['name']] ?? 0) + 1;

                $existing = Place::where('osm_id', $record['osm_id'])->first();
                $stats[$existing ? 'updated' : 'created']++;
                if ($dryRun) {
                    continue;
                }

                $data = [
                    'name' => $record['name'],
                    'name_en' => $record['name_en'],
                    'type' => $record['type'],
                    'latitude' => $record['lat'],
                    'longitude' => $record['lng'],
                    'address' => $record['address'],
                    'province_id' => $province['id'],
                ];

                if ($existing) {
                    // Keep what an admin added on the dashboard.
                    if (empty($existing->phone) && !empty($record['phone'])) {
                        $data['phone'] = $record['phone'];
                    }
                    // Texts made for the app, or by an admin, stay.
                    foreach (['name_en', 'address'] as $field) {
                        if (!empty($existing->$field)) {
                            unset($data[$field]);
                        }
                    }
                    $existing->update($data);
                } else {
                    [$descriptionAr, $descriptionEn] = self::description($record, $province['code_names']);
                    $isHotel = $record['type'] === 'hotel';
                    // The app has no hotels; restaurants get its details.
                    $details = $isHotel ? [] : RestaurantDetails::for(
                        $record,
                        $province['code_names']['ar'],
                        $province['code_names']['en'],
                    );
                    Place::create($details + $data + [
                        'osm_id' => $record['osm_id'],
                        'is_visible' => !$isHotel && !str_starts_with($record['name'], 'فندق'),
                        'phone' => $record['phone'],
                        'description' => $descriptionAr,
                        'description_en' => $descriptionEn,
                        'images' => [],
                    ]);
                }
            }
        };

        $dryRun ? $run() : DB::transaction($run);

        $this->newLine();
        $this->info(($dryRun ? '[dry run] ' : '') . 'Restaurants: ' . $stats['restaurant'] . ', hotels: ' . $stats['hotel']
            . ', with a phone: ' . $stats['with_phone']);
        $this->info('New: ' . $stats['created'] . ', updated: ' . $stats['updated']);
        arsort($perProvince);
        $this->table(['Province', 'Places'], collect($perProvince)->map(fn ($n, $p) => [$p, $n])->values()->all());
        $this->line('Data © OpenStreetMap contributors (ODbL).');

        return self::SUCCESS;
    }

    /**
     * Governorate code => ['id', 'name', 'code_names'] of the province used
     * for it, creating missing ones unless --only-existing.
     */
    private function provinces(bool $dryRun): array
    {
        $existing = Province::all();
        $result = [];

        foreach (self::GOVERNORATES as $code => $gov) {
            $match = $existing->first(fn ($p) => in_array(
                self::normalize($p->name),
                [self::normalize($gov['ar']), self::normalize($gov['en'])],
                true
            ));

            if (!$match && !$this->option('only-existing')) {
                if ($dryRun) {
                    $this->line("Would create province {$gov['ar']} ({$gov['en']})");
                    $result[$code] = ['id' => 0, 'name' => $gov['ar'] . ' (new)', 'code_names' => $gov];
                    continue;
                }
                $match = Province::create([
                    'name' => $gov['ar'],
                    'name_en' => $gov['en'],
                    'image' => '',
                    'description' => "محافظة {$gov['ar']} في سوريا. {$gov['en']} governorate, Syria.",
                ]);
                $this->line("Created province {$gov['ar']} ({$gov['en']})");
            }

            if ($match) {
                $result[$code] = ['id' => $match->id, 'name' => $match->name, 'code_names' => $gov];
            }
        }

        // --only-existing: a governorate with no province goes to the
        // province whose governorate centre is nearest.
        foreach (self::GOVERNORATES as $code => $gov) {
            if (isset($result[$code]) || $result === []) {
                continue;
            }
            [$lat, $lng] = $gov['towns'][0];
            $best = null;
            $bestDistance = INF;
            foreach ($result as $otherCode => $province) {
                [$olat, $olng] = self::GOVERNORATES[$otherCode]['towns'][0];
                $d = self::distanceKm($lat, $lng, $olat, $olng);
                if ($d < $bestDistance) {
                    $bestDistance = $d;
                    $best = $province;
                }
            }
            $result[$code] = $best;
        }

        return $result;
    }

    public static function governorateFor(float $lat, float $lng): string
    {
        $bestCode = 'DI';
        $best = INF;
        foreach (self::GOVERNORATES as $code => $gov) {
            foreach ($gov['towns'] as [$tlat, $tlng]) {
                $d = self::distanceKm($lat, $lng, $tlat, $tlng);
                if ($d < $best) {
                    $best = $d;
                    $bestCode = $code;
                }
            }
        }
        return $bestCode;
    }

    public static function distanceKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) ** 2 + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;
        return 6371 * 2 * asin(min(1, sqrt($a)));
    }

    /** @return array{0: string, 1: string} [Arabic, English] */
    public static function description(array $record, array $gov): array
    {
        $isHotel = $record['type'] === 'hotel';
        $ar = ($isHotel ? 'فندق' : 'مطعم') . ' في ' . $gov['ar'];
        $en = ($isHotel ? 'Hotel' : 'Restaurant') . ' in ' . $gov['en'];

        if (!empty($record['address'])) {
            $ar .= '، ' . $record['address'];
            $en .= ', ' . $record['address'];
        }
        $ar .= '.';
        $en .= '.';

        if (!empty($record['cuisine'])) {
            $cuisine = str_replace(['_', ';'], [' ', ', '], $record['cuisine']);
            $ar .= ' المطبخ: ' . $cuisine . '.';
            $en .= ' Cuisine: ' . $cuisine . '.';
        }
        if ($isHotel && !empty($record['stars']) && is_numeric($record['stars'])) {
            $ar .= ' تصنيف ' . (int) $record['stars'] . ' نجوم.';
            $en .= ' ' . (int) $record['stars'] . ' stars.';
        }

        return [$ar, $en];
    }

    private static function phone(array $tags): ?string
    {
        foreach (['phone', 'contact:phone', 'contact:mobile', 'mobile'] as $key) {
            $value = self::clean($tags[$key] ?? null);
            if ($value !== null) {
                // "a; b" or "a, b": keep the first number.
                $first = trim(preg_split('/[;,]/', $value)[0]);
                return $first === '' ? null : mb_substr($first, 0, 30);
            }
        }
        return null;
    }

    private static function address(array $tags): ?string
    {
        $parts = array_filter([
            self::clean($tags['addr:street'] ?? null),
            self::clean($tags['addr:housenumber'] ?? null),
            self::clean($tags['addr:suburb'] ?? null) ?? self::clean($tags['addr:district'] ?? null),
            self::clean($tags['addr:city'] ?? null),
        ]);
        $address = $parts ? implode(', ', $parts) : self::clean($tags['addr:full'] ?? null);
        return $address === null ? null : mb_substr($address, 0, 255);
    }

    private static function clean(?string $value): ?string
    {
        if ($value === null) {
            return null;
        }
        $value = trim(preg_replace('/\s+/u', ' ', $value));
        return $value === '' ? null : $value;
    }

    /** Compares province names loosely (أ/إ/آ = ا, ة = ه, ى = ي, case). */
    private static function normalize(string $name): string
    {
        $name = mb_strtolower(trim($name));
        $name = str_replace(['أ', 'إ', 'آ', 'ة', 'ى', 'ـ'], ['ا', 'ا', 'ا', 'ه', 'ي', ''], $name);
        return preg_replace('/[\x{064B}-\x{0652}\s\-]/u', '', $name);
    }
}
