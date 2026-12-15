<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Place extends Model
{
    use HasFactory;

    protected $fillable = ['osm_id', 'name', 'name_en', 'description_en', 'address', 'type', 'description', 'phone', 'latitude', 'longitude', 'images', 'min_price', 'max_price', 'opening_time', 'closing_time', 'province_id'];

    protected function casts(): array
    {
        return [
            'images' => 'array',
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

    /** Refreshes the cached average (`rating`) and `ratings_count`. */
    public function updateRating(): void
    {
        $this->rating = round((float) ($this->ratings()->avg('rating') ?? 0), 2);
        $this->ratings_count = $this->ratings()->count();
        $this->save();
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
