<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Province extends Model
{
    use HasFactory;

    protected $fillable = ['name', 'name_en', 'image', 'description', 'description_en', 'tagline', 'tagline_en', 'sort_order'];

    public function places(): HasMany
    {
        return $this->hasMany(Place::class);
    }

    public function offers(): HasMany
    {
        return $this->hasMany(Offer::class);
    }

    public function restaurants(): HasMany
    {
        return $this->hasMany(Place::class)->where('type', 'restaurant');
    }

    public function hotels(): HasMany
    {
        return $this->hasMany(Place::class)->where('type', 'hotel');
    }
}
