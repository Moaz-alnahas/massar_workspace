<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Rating extends Model
{
    use HasFactory;

    protected $fillable = ['user_id', 'place_id', 'rating', 'comment'];

    protected static function booted(): void
    {
        static::created(function (Rating $rating) {
            $rating->place->updateRating();
        });

        static::updated(function (Rating $rating) {
            $rating->place->updateRating();
        });

        static::deleted(function (Rating $rating) {
            $rating->place->updateRating();
        });
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function place(): BelongsTo
    {
        return $this->belongsTo(Place::class);
    }
}
