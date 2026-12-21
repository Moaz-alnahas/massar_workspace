<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Offer extends Model
{
    use HasFactory;

    protected $fillable = ['title', 'title_en', 'description', 'description_en', 'valid_until', 'is_active', 'image', 'discount', 'price', 'province_id', 'place_id'];

    protected function casts(): array
    {
        return [
            'discount' => 'decimal:2',
            'price' => 'decimal:2',
            'valid_until' => 'date:Y-m-d',
            'is_active' => 'boolean',
        ];
    }

    public function province(): BelongsTo
    {
        return $this->belongsTo(Province::class);
    }

    public function place(): BelongsTo
    {
        return $this->belongsTo(Place::class);
    }

    /** Offers the app may show: on, not past their last day, place not hidden. */
    public function scopeRunning($query)
    {
        return $query->where('is_active', true)
            ->where(fn ($q) => $q->whereNull('valid_until')
                ->orWhere('valid_until', '>=', now('Asia/Damascus')->toDateString()))
            ->where(fn ($q) => $q->whereNull('place_id')
                ->orWhereHas('place', fn ($place) => $place->visible()));
    }

    public function isProvinceOffer(): bool
    {
        return $this->province_id !== null && $this->place_id === null;
    }

    public function isPlaceOffer(): bool
    {
        return $this->place_id !== null;
    }
}
