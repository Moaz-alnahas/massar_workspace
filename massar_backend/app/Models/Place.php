<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Place extends Model
{
    use HasFactory;

    protected $fillable = ['name', 'type', 'description', 'images', 'min_price', 'max_price', 'opening_time', 'closing_time', 'province_id'];

    protected function casts(): array
    {
        return [
            'images' => 'array',
            'min_price' => 'decimal:2',
            'max_price' => 'decimal:2',
            'rating' => 'decimal:2',
            'opening_time' => 'datetime:H:i',
            'closing_time' => 'datetime:H:i',
        ];
    }

    protected function getImagesAttribute($value)
    {
        // Ensure images is always an array
        if (is_string($value)) {
            $decoded = json_decode($value, true);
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

    public function updateRating(): void
    {
        $this->rating = $this->ratings()->avg('rating') ?? 0;
        $this->save();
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
