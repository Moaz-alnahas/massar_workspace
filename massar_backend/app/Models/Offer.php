<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Offer extends Model
{
    use HasFactory;

    protected $fillable = ['title', 'description', 'image', 'discount', 'price', 'province_id', 'place_id'];

    protected function casts(): array
    {
        return [
            'discount' => 'decimal:2',
            'price' => 'decimal:2',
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

    public function isProvinceOffer(): bool
    {
        return $this->province_id !== null && $this->place_id === null;
    }

    public function isPlaceOffer(): bool
    {
        return $this->place_id !== null;
    }
}
