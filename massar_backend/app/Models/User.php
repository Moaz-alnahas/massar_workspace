<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasFactory, Notifiable, HasApiTokens;

    protected $fillable = ['name', 'email', 'phone', 'password', 'provider', 'provider_id', 'profile_image', 'role'];
    protected $hidden = ['password', 'remember_token'];

    public function ratings(): HasMany
    {
        return $this->hasMany(Rating::class);
    }

    public function favorites(): HasMany
    {
        return $this->hasMany(Favorite::class);
    }

    /** A password account whose email sign-up was never confirmed with a code. */
    public function needsEmailCode(): bool
    {
        return $this->provider === null
            && $this->email !== null
            && $this->email_verified_at === null;
    }

    public function hasRatedPlace(int $placeId): bool
    {
        return $this->ratings()->where('place_id', $placeId)->exists();
    }

    public function hasFavoritedPlace(int $placeId): bool
    {
        return $this->favorites()->where('place_id', $placeId)->exists();
    }

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'phone_verified_at' => 'datetime',
            'password' => 'hashed',
        ];
    }
}
