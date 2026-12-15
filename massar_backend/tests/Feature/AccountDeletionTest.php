<?php

namespace Tests\Feature;

use App\Models\Favorite;
use App\Models\PhoneOtp;
use App\Models\Place;
use App\Models\Province;
use App\Models\Rating;
use App\Models\User;
use Illuminate\Support\Facades\Storage;
use Tests\DatabaseTestCase;

/** "Delete account" in the app (a Google Play requirement for apps with sign-up). */
class AccountDeletionTest extends DatabaseTestCase
{
    private function user(array $attributes = []): User
    {
        return User::create(array_merge([
            'name' => 'Jane',
            'email' => 'jane@example.com',
            'password' => 'secret123',
        ], $attributes));
    }

    private function as(User $user): static
    {
        return $this->withToken($user->createToken('test')->plainTextToken);
    }

    private function place(string $name = 'Sultan'): Place
    {
        $province = Province::firstOrCreate(
            ['name' => 'Damascus'],
            ['image' => 'x.jpg', 'description' => 'Capital']
        );

        return Place::create([
            'name' => $name, 'type' => 'restaurant', 'description' => 'd', 'images' => [],
            'min_price' => 1, 'max_price' => 2, 'opening_time' => '09:00', 'closing_time' => '23:00',
            'province_id' => $province->id,
        ]);
    }

    public function test_the_account_is_deleted_with_the_right_password(): void
    {
        $user = $this->user();

        $this->as($user)->postJson('/api/auth/delete-account', ['password' => 'secret123'])
            ->assertOk()
            ->assertJsonPath('status', true);

        $this->assertNull(User::find($user->id));
        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_everything_that_belongs_to_the_user_goes_with_it(): void
    {
        Storage::fake('public');
        Storage::disk('public')->put('profiles/me.jpg', 'photo');
        $user = $this->user(['phone' => '963981174823', 'profile_image' => 'profiles/me.jpg']);
        $other = $this->user(['email' => 'other@example.com', 'name' => 'Other']);
        $place = $this->place();

        Favorite::create(['user_id' => $user->id, 'place_id' => $place->id]);
        Rating::create(['user_id' => $user->id, 'place_id' => $place->id, 'rating' => 1]);
        Rating::create(['user_id' => $other->id, 'place_id' => $place->id, 'rating' => 5]);
        $place->updateRating();
        $this->assertEquals(3.0, (float) $place->fresh()->rating);

        PhoneOtp::create([
            'phone' => '963981174823', 'code_hash' => str_repeat('a', 64),
            'attempts' => 0, 'expires_at' => now()->addMinutes(5),
        ]);

        $this->as($user)->postJson('/api/auth/delete-account', ['password' => 'secret123'])->assertOk();

        $this->assertSame(0, Favorite::where('user_id', $user->id)->count());
        $this->assertSame(0, Rating::where('user_id', $user->id)->count());
        $this->assertSame(0, PhoneOtp::where('phone', '963981174823')->count());
        Storage::disk('public')->assertMissing('profiles/me.jpg');

        // Other people's data is untouched, and the place's average no longer counts the deleted rating.
        $this->assertNotNull(User::find($other->id));
        $this->assertSame(1, Rating::where('user_id', $other->id)->count());
        $this->assertEquals(5.0, (float) $place->fresh()->rating);
    }

    public function test_a_wrong_password_deletes_nothing(): void
    {
        $user = $this->user();

        $this->as($user)->postJson('/api/auth/delete-account', ['password' => 'not-it'])
            ->assertStatus(400)
            ->assertJsonPath('message', 'Current password is incorrect');

        $this->assertNotNull(User::find($user->id));
    }

    public function test_the_password_is_required(): void
    {
        $user = $this->user();

        $this->as($user)->postJson('/api/auth/delete-account', [])
            ->assertStatus(422)
            ->assertJsonStructure(['data' => ['password']]);

        $this->assertNotNull(User::find($user->id));
    }

    public function test_a_phone_account_confirms_with_its_password_too(): void
    {
        $user = $this->user(['email' => null, 'phone' => '963981174823']);

        $this->as($user)->postJson('/api/auth/delete-account', ['password' => 'secret123'])->assertOk();

        $this->assertNull(User::find($user->id));
    }

    public function test_a_guest_has_no_password_to_confirm(): void
    {
        $guest = $this->user(['email' => null, 'provider' => 'guest', 'name' => 'Guest-4321']);

        $this->as($guest)->postJson('/api/auth/delete-account', [])->assertOk();

        $this->assertNull(User::find($guest->id));
    }

    public function test_a_social_account_has_no_password_to_confirm(): void
    {
        $social = $this->user(['provider' => 'google', 'provider_id' => 'g-1']);

        $this->as($social)->postJson('/api/auth/delete-account', [])->assertOk();

        $this->assertNull(User::find($social->id));
    }

    public function test_an_admin_cannot_delete_itself_this_way(): void
    {
        $admin = $this->user(['role' => 'admin']);

        $this->as($admin)->postJson('/api/auth/delete-account', ['password' => 'secret123'])
            ->assertStatus(403);

        $this->assertNotNull(User::find($admin->id));
    }

    public function test_a_signed_out_visitor_gets_401(): void
    {
        $this->postJson('/api/auth/delete-account', ['password' => 'secret123'])->assertStatus(401);
    }

    public function test_the_old_token_stops_working(): void
    {
        $user = $this->user();
        $token = $user->createToken('t')->plainTextToken;

        $this->withToken($token)->postJson('/api/auth/delete-account', ['password' => 'secret123'])->assertOk();

        // A fresh application instance, as the next request would be.
        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/auth/profile')->assertStatus(401);
    }
}
