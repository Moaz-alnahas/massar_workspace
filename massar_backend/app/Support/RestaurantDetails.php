<?php

namespace App\Support;

/**
 * The app's details (both languages) for a restaurant imported from
 * OpenStreetMap, made only from what its record says: the name, address and
 * cuisine. What the map does not know (prices, hours, photos, a rating) stays
 * empty for an admin to fill.
 */
class RestaurantDetails
{
    /** What it serves: [pattern in the name, cuisine tags, Arabic, English]. */
    private const KINDS = [
        ['/بيتزا|pizza/iu', ['pizza', 'italian_pizza'], 'بيتزا', 'Pizza'],
        ['/برغر|burger/iu', ['burger'], 'برغر', 'Burgers'],
        ['/مشاوي|مشويات|grill|bbq|باربكيو/iu', ['grill', 'barbecue', 'kebab', 'steak_house'], 'مشاوي', 'Grills'],
        ['/شاورما|shawarma/iu', ['shawarma'], 'شاورما', 'Shawarma'],
        ['/بروستد|broast/iu', ['fried_chicken'], 'بروستد', 'Broasted chicken'],
        ['/فروج|فراريج|دجاج|تشكن|chicken/iu', ['chicken', 'wings'], 'فروج ودجاج', 'Chicken'],
        ['/فلافل|falafel/iu', ['falafel', 'فلافل'], 'فلافل', 'Falafel'],
        ['/(^|\s|و)(ال)?فول(\s|$)|الفوال|حمص متبل|مسبحة|تسقية/u', ['فول_+_مسبحة'], 'فول وحمص', 'Foul and hummus'],
        ['/مندي|كبسة|مجبوس|mandi/iu', ['مندي'], 'مندي', 'Mandi'],
        ['/كبة/u', [], 'كبة', 'Kibbeh'],
        ['/بحرية|سمك|اسماك|مسمكة|fish|seafood/iu', ['fish', 'seafood', 'fish_and_chips'], 'سمك ومأكولات بحرية', 'Fish and seafood'],
        ['/معجنات|فطائر|فطاير|pastr/iu', [], 'معجنات وفطائر', 'Pastries and pies'],
        ['/حلويات|شوكولات|قطايف|sweets/iu', ['cake', 'donut'], 'حلويات', 'Sweets'],
        ['/بوظة|آيس كريم|ice cream/iu', ['ice_cream'], 'بوظة', 'Ice cream'],
        ['/كوكتيل|cocktail|juice|جويز/iu', ['juice'], 'عصائر وكوكتيل', 'Juices and cocktails'],
        ['/كافيه|كافتيريا|كافيتيريا|كافتريا|مقهى|cafe|café|coffee/iu', ['coffee_shop', 'tea'], 'مقهى', 'Cafe'],
        ['/سناك|snack/iu', ['sandwich', 'snacks', 'hotdog', 'hot_dog', 'fries', 'وجبات_سريعة'], 'سندويش ووجبات سريعة', 'Sandwiches and fast food'],
        [null, ['breakfast'], 'فطور', 'Breakfast'],
        [null, ['arab', 'syrian', 'lebanese', 'middle_eastern', 'oriental', 'regional', 'local'], 'مأكولات شرقية', 'Middle Eastern food'],
        [null, ['italian', 'pasta'], 'مأكولات إيطالية', 'Italian food'],
        [null, ['western', 'american', 'french', 'international', 'mexican'], 'مأكولات غربية', 'Western food'],
        [null, ['turkish'], 'مأكولات تركية', 'Turkish food'],
        [null, ['indian', 'curry'], 'مأكولات هندية', 'Indian food'],
        [null, ['japanese', 'sushi', 'asian', 'thai', 'noodles', 'noodle'], 'مأكولات آسيوية', 'Asian food'],
        ['/مسبح|مسابح|pool/iu', [], 'مسبح', 'Swimming pool'],
    ];

    /**
     * @param array $record name, name_en, address, cuisine (OpenStreetMap's)
     * @param string $province its Arabic name, $provinceEn its English one
     * @return array<string, mixed> columns of `places`
     */
    public static function for(array $record, string $province, string $provinceEn): array
    {
        $name = $record['name'];
        $nameEn = $record['name_en'] ?? null;
        if (empty($nameEn) || preg_match('/\p{Arabic}/u', $nameEn)) {
            $nameEn = self::list('restaurant_names_en')[$name] ?? $nameEn;
        }
        [$address, $addressEn] = self::address($record['address'] ?? null, $province, $provinceEn);
        [$kinds, $kindsEn] = self::kinds($name . ' ' . $nameEn, $record['cuisine'] ?? null);

        $about = "{$name} في محافظة {$province}.";
        $aboutEn = ($nameEn ?? $name) . ", in {$provinceEn} Governorate.";
        $short = "مطعم في محافظة {$province}";
        $shortEn = "Restaurant in {$provinceEn} Governorate";
        if ($kinds !== []) {
            $about .= ' تلاقي فيه: ' . implode('، ', $kinds) . '.';
            $aboutEn .= ' You will find: ' . implode(', ', $kindsEn) . '.';
            $short = implode(' · ', array_slice($kinds, 0, 3)) . " في محافظة {$province}";
            $shortEn = implode(' · ', array_slice($kindsEn, 0, 3)) . " in {$provinceEn} Governorate";
        }

        return [
            'name_en' => $nameEn,
            'address' => $address,
            'address_en' => $addressEn,
            'short_description' => $short,
            'short_description_en' => $shortEn,
            'description' => $about,
            'description_en' => $aboutEn,
            'highlights' => $kinds,
            'highlights_en' => $kindsEn,
        ];
    }

    /** @return array{0: list<string>, 1: list<string>} [Arabic, English] */
    private static function kinds(string $names, ?string $cuisine): array
    {
        $tags = array_map('trim', explode(';', mb_strtolower((string) $cuisine)));
        $ar = $en = [];
        foreach (self::KINDS as [$pattern, $cuisines, $kindAr, $kindEn]) {
            if (($pattern !== null && preg_match($pattern, $names)) || array_intersect($cuisines, $tags)) {
                $ar[] = $kindAr;
                $en[] = $kindEn;
            }
        }

        return [$ar, $en];
    }

    /**
     * The street parts without the phone numbers and map codes people typed
     * there, ending with the province.
     *
     * @return array{0: string, 1: string} [Arabic, English]
     */
    private static function address(?string $raw, string $province, string $provinceEn): array
    {
        $raw = preg_replace('/[\x{200E}\x{200F}\x{202A}-\x{202E}]/u', '', (string) $raw);
        $known = self::list('street_names');
        $ar = $en = [];
        foreach (preg_split('/[,،]/u', $raw) as $part) {
            $part = trim($part);
            // Only parts we have in both languages: the rest are numbers,
            // codes or the province itself, which is added below.
            if (isset($known[$part])) {
                [$ar[], $en[]] = $known[$part];
            }
        }
        $ar[] = $province;
        $en[] = $provinceEn;

        return [implode('، ', array_unique($ar)), implode(', ', array_unique($en))];
    }

    private static function list(string $file): array
    {
        static $lists = [];

        return $lists[$file] ??= json_decode(file_get_contents(database_path("data/{$file}.json")), true);
    }
}
