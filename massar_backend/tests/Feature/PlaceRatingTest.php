<?php

namespace Tests\Feature;

use App\Models\Place;
use App\Models\Province;
use App\Models\User;
use Tests\DatabaseTestCase;

/** Stars on a place: one rating per user, average and count kept in step. */
class PlaceRatingTest extends DatabaseTestCase
{
    private function place(array $attributes = []): Place
    {
        $province = Province::firstOrCreate(['name' => 'Damascus'], ['image' => '', 'description' => 'Capital']);

        return Place::create(array_merge([
            'name' => 'Naranj',
            'type' => 'restaurant',
            'description' => 'Test place.',
            'images' => [],
            'province_id' => $province->id,
        ], $attributes));
    }

    private function user(string $email, array $attributes = []): User
    {
        return User::create(array_merge(['name' => $email, 'email' => $email, 'password' => 'secret123'], $attributes));
    }

    private function as(User $user): static
    {
        return $this->withToken($user->createToken('t')->plainTextToken);
    }

    public function test_a_signed_in_user_rates_and_gets_the_new_average(): void
    {
        $place = $this->place();

        $this->as($this->user('a@x.com'))
            ->postJson("/api/places/{$place->id}/rating", ['rating' => 4, 'comment' => ' Great food '])
            ->assertCreated()
            ->assertJsonPath('data.rating_avg', 4)
            ->assertJsonPath('data.ratings_count', 1)
            ->assertJsonPath('data.my_rating', 4)
            ->assertJsonPath('data.my_comment', 'Great food');

        $this->app['auth']->forgetGuards();

        $this->as($this->user('b@x.com'))
            ->postJson("/api/places/{$place->id}/rating", ['rating' => 1])
            ->assertCreated()
            ->assertJsonPath('data.rating_avg', 2.5)
            ->assertJsonPath('data.ratings_count', 2);
    }

    public function test_rating_again_replaces_the_first_one(): void
    {
        $place = $this->place();
        $user = $this->user('a@x.com');

        $this->as($user)->postJson("/api/places/{$place->id}/rating", ['rating' => 2])->assertCreated();
        $this->as($user)
            ->putJson("/api/places/{$place->id}/rating", ['rating' => 5])
            ->assertOk()
            ->assertJsonPath('data.ratings_count', 1)
            ->assertJsonPath('data.rating_avg', 5);

        $this->assertDatabaseCount('ratings', 1);
    }

    public function test_deleting_the_rating_updates_average_and_count(): void
    {
        $place = $this->place();
        $user = $this->user('a@x.com');
        $this->as($user)->postJson("/api/places/{$place->id}/rating", ['rating' => 3]);

        $this->as($user)
            ->deleteJson("/api/places/{$place->id}/rating")
            ->assertOk()
            ->assertJsonPath('data.ratings_count', 0)
            ->assertJsonPath('data.rating_avg', 0)
            ->assertJsonPath('data.my_rating', null);
    }

    public function test_stars_must_be_1_to_5(): void
    {
        $place = $this->place();
        $user = $this->user('a@x.com');

        $this->as($user)->postJson("/api/places/{$place->id}/rating", ['rating' => 6])->assertStatus(422);
        $this->as($user)->postJson("/api/places/{$place->id}/rating", ['rating' => 0])->assertStatus(422);
        $this->as($user)->postJson("/api/places/{$place->id}/rating", [])->assertStatus(422);
    }

    public function test_visitors_and_guest_accounts_cannot_rate(): void
    {
        $place = $this->place();

        $this->postJson("/api/places/{$place->id}/rating", ['rating' => 5])->assertUnauthorized();

        $guest = $this->user('guest@x.com', ['provider' => 'guest']);
        $this->as($guest)->postJson("/api/places/{$place->id}/rating", ['rating' => 5])->assertForbidden();
    }

    public function test_an_unknown_place_is_404(): void
    {
        $this->as($this->user('a@x.com'))->postJson('/api/places/999999/rating', ['rating' => 5])->assertNotFound();
    }

    public function test_place_details_carry_average_count_and_my_rating(): void
    {
        $place = $this->place();
        $user = $this->user('a@x.com');
        $this->as($user)->postJson("/api/places/{$place->id}/rating", ['rating' => 4]);

        $this->as($user)
            ->getJson("/api/places/{$place->id}")
            ->assertOk()
            ->assertJsonPath('data.rating_avg', 4)
            ->assertJsonPath('data.ratings_count', 1)
            ->assertJsonPath('data.my_rating', 4);

        $this->app['auth']->forgetGuards();

        $this->withToken('')->getJson("/api/places/{$place->id}")
            ->assertOk()
            ->assertJsonPath('data.my_rating', null);
    }

    public function test_top_rated_lists_best_first_and_filters_by_type(): void
    {
        $low = $this->place(['name' => 'Low']);
        $high = $this->place(['name' => 'High']);
        $hotel = $this->place(['name' => 'Hotel', 'type' => 'hotel']);
        $unrated = $this->place(['name' => 'Unrated']);

        $a = $this->user('a@x.com');
        $this->as($a)->postJson("/api/places/{$low->id}/rating", ['rating' => 2]);
        $this->as($a)->postJson("/api/places/{$high->id}/rating", ['rating' => 5]);
        $this->as($a)->postJson("/api/places/{$hotel->id}/rating", ['rating' => 5]);

        $names = collect($this->getJson('/api/places/top-rated?type=restaurant')->assertOk()->json('data'))->pluck('name')->all();
        $this->assertSame(['High', 'Low', 'Unrated'], $names);

        $names = collect($this->getJson('/api/places/top-rated?type=restaurant&min_ratings=1')->json('data'))->pluck('name')->all();
        $this->assertSame(['High', 'Low'], $names);

        $this->getJson('/api/places/top-rated?type=hotel')->assertJsonPath('data.0.name', 'Hotel');
        $this->getJson('/api/places/top-rated?type=museum')->assertStatus(422);
    }
}
