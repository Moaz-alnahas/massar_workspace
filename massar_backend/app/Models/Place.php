<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Place extends Model
{
    use HasFactory;

    /** The kinds of place the app filters by: id => name on the dashboard. */
    public const CATEGORIES = [
        'religious_historical' => 'Religious & Historical (ديني وتاريخي)',
        'palaces_museums' => 'Palaces & Museums (قصور ومتاحف)',
        'heritage_souqs' => 'Heritage Souqs (أسواق تراثية)',
        'nature_views' => 'Nature & Views (طبيعي وإطلالات)',
        'restaurants_cafes' => 'Restaurants & Cafes (مطاعم ومقاهي)',
    ];

    /** Prices and hours in words. The app has the English for exactly these. */
    public const PRICE_LABELS = ['مجاني', 'رمزي', 'رمزي (تذكرة القارب)', '$', '$$', '$$$'];
    public const HOURS_LABELS = ['مفتوح 24 ساعة', 'مفتوح طوال اليوم', 'مفتوح نهاراً'];

    protected $fillable = [
        'slug', 'category', 'era', 'era_en', 'address_en', 'short_description', 'short_description_en',
        'highlights', 'highlights_en', 'best_time_to_visit', 'best_time_to_visit_en', 'price_label',
        'hours_label', 'base_rating', 'base_ratings_count', 'is_visible',
        'osm_id', 'name', 'name_en', 'description_en', 'address', 'type', 'description', 'phone', 'latitude', 'longitude', 'images', 'min_price', 'max_price', 'opening_time', 'closing_time', 'province_id',
    ];

    protected static function booted(): void
    {
        // The category decides the type; a restaurant saved without a category
        // (the OpenStreetMap import) gets its own.
        static::saving(function (Place $place) {
            if ($place->category !== null) {
                $place->type = $place->category === 'restaurants_cafes' ? 'restaurant' : 'landmark';
            } elseif ($place->type === 'restaurant') {
                $place->category = 'restaurants_cafes';
            }
        });
    }

    protected function casts(): array
    {
        return [
            'images' => 'array',
            'highlights' => 'array',
            'highlights_en' => 'array',
            'base_rating' => 'decimal:2',
            'base_ratings_count' => 'integer',
            'is_visible' => 'boolean',
            'min_price' => 'decimal:2',
            'max_price' => 'decimal:2',
            'rating' => 'decimal:2',
            'ratings_count' => 'integer',
            'latitude' => 'float',
            'longitude' => 'float',
            'opening_time' => 'datetime:H:i',
            'closing_time' => 'datetime:H:i',
        ];
    }

    protected function getImagesAttribute($value)
    {
        // Ensure images is always an array
        if (is_string($value)) {
            $decoded = json_decode($value, true);

            // Places saved by the old admin form were encoded twice, so the
            // first decode gives back a string that is itself JSON.
            if (is_string($decoded)) {
                $decoded = json_decode($decoded, true);
            }

            return is_array($decoded) ? $decoded : [];
        }
        
        return is_array($value) ? $value : [];
    }

    public function province(): BelongsTo
    {
        return $this->belongsTo(Province::class);
    }

    public function ratings(): HasMany
    {
        return $this->hasMany(Rating::class);
    }

    public function favorites(): HasMany
    {
        return $this->hasMany(Favorite::class);
    }

    public function offers(): HasMany
    {
        return $this->hasMany(Offer::class);
    }

    /**
     * Refreshes the cached average (`rating`) and `ratings_count`: the rating
     * the place started with, plus the stars app users gave.
     */
    public function updateRating(): void
    {
        $base = (int) $this->base_ratings_count;
        $count = $base + $this->ratings()->count();
        $stars = $base * (float) $this->base_rating + (float) $this->ratings()->sum('rating');

        $this->rating = $count > 0 ? round($stars / $count, 2) : 0;
        $this->ratings_count = $count;
        $this->save();
    }

    /** What the app may show. */
    public function scopeVisible($query)
    {
        return $query->where('places.is_visible', true);
    }

    /**
     * Places whose name, address or short text contains [text] in either
     * language, ignoring case and the spellings people mix up (أ/ا, ة/ه, ى/ي).
     */
    public function scopeMatching($query, string $text)
    {
        // "!" escapes LIKE's wildcards: it works the same on every database.
        $term = '%' . strtr(self::normalizeText($text), ['!' => '!!', '%' => '!%', '_' => '!_']) . '%';
        $columns = ['name', 'name_en', 'address', 'address_en', 'short_description', 'short_description_en'];

        return $query->where(function ($q) use ($columns, $term) {
            foreach ($columns as $column) {
                $sql = "LOWER(COALESCE(places.{$column}, ''))";
                foreach (self::SAME_LETTERS as $from => $to) {
                    $sql = "REPLACE({$sql}, '{$from}', '{$to}')";
                }
                $q->orWhereRaw("{$sql} LIKE ? ESCAPE '!'", [$term]);
            }
        });
    }

    /** Letters treated as the same one in a search; tatweel is dropped. */
    private const SAME_LETTERS = ['أ' => 'ا', 'إ' => 'ا', 'آ' => 'ا', 'ة' => 'ه', 'ى' => 'ي', 'ـ' => ''];

    public static function normalizeText(string $text): string
    {
        $text = preg_replace('/[\x{064B}-\x{0652}]/u', '', mb_strtolower(trim($text)));

        return strtr($text, self::SAME_LETTERS);
    }

    /** A photo kept on another website, saved as its full link. */
    public static function isImageLink(string $path): bool
    {
        return str_starts_with($path, 'https://') || str_starts_with($path, 'http://');
    }

    /** Where an image is served: a link, the catalogue's own or an upload. */
    public static function imageUrl(string $path): string
    {
        if (self::isImageLink($path)) {
            return $path;
        }

        return str_starts_with($path, 'catalog/') ? '/' . $path : '/storage/' . $path;
    }

    /**
     * Adds `my_rating` / `my_comment`: what [userId] gave this place (null for
     * guests and for places they have not rated). One subquery, no N+1.
     */
    public function scopeWithMyRating($query, ?int $userId)
    {
        if ($query->getQuery()->columns === null) {
            $query->select('places.*');
        }

        foreach (['rating' => 'my_rating', 'comment' => 'my_comment'] as $column => $alias) {
            $query->selectSub(
                Rating::select($column)
                    ->whereColumn('ratings.place_id', 'places.id')
                    ->where('ratings.user_id', $userId ?? 0)
                    ->limit(1),
                $alias
            );
        }

        return $query;
    }

    public function isRestaurant(): bool
    {
        return $this->type === 'restaurant';
    }

    public function isHotel(): bool
    {
        return $this->type === 'hotel';
    }
}
