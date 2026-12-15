<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\DatabaseTestCase;

/** The profile photo sheet in the app: choose / take a photo, delete it. */
class ProfileAvatarTest extends DatabaseTestCase
{
    private function user(array $attributes = []): User
    {
        return User::create(array_merge([
            'name' => 'Jane',
            'email' => 'jane@example.com',
            'password' => 'secret123',
        ], $attributes));
    }

    private function actingAsUser(User $user): static
    {
        return $this->withToken($user->createToken('test')->plainTextToken);
    }

    public function test_a_photo_can_be_uploaded_and_comes_back_as_a_full_url(): void
    {
        Storage::fake('public');
        $user = $this->user();

        $response = $this->actingAsUser($user)
            ->post('/api/profile/avatar', ['avatar' => UploadedFile::fake()->image('me.jpg', 600, 600)], ['Accept' => 'application/json'])
            ->assertOk();

        $path = $user->fresh()->profile_image;
        $this->assertNotNull($path);
        Storage::disk('public')->assertExists($path);
        $response->assertJsonPath('data.profile_image', '/storage/' . $path);
        $this->assertStringStartsWith('http', $response->json('data.profile_image_url'));
        $this->assertStringEndsWith('/storage/' . $path, $response->json('data.profile_image_url'));
    }

    public function test_a_new_photo_replaces_and_deletes_the_old_file(): void
    {
        Storage::fake('public');
        $old = UploadedFile::fake()->image('old.jpg')->store('profiles', 'public');
        $user = $this->user(['profile_image' => $old]);

        $this->actingAsUser($user)
            ->post('/api/profile/avatar', ['avatar' => UploadedFile::fake()->image('new.jpg')], ['Accept' => 'application/json'])
            ->assertOk();

        Storage::disk('public')->assertMissing($old);
        $this->assertNotSame($old, $user->fresh()->profile_image);
    }

    public function test_a_file_that_is_not_an_image_is_refused(): void
    {
        Storage::fake('public');
        $user = $this->user();

        $this->actingAsUser($user)
            ->post('/api/profile/avatar', ['avatar' => UploadedFile::fake()->create('notes.pdf', 10, 'application/pdf')], ['Accept' => 'application/json'])
            ->assertStatus(422);

        $this->assertNull($user->fresh()->profile_image);
    }

    public function test_the_photo_can_be_deleted(): void
    {
        Storage::fake('public');
        $old = UploadedFile::fake()->image('old.jpg')->store('profiles', 'public');
        $user = $this->user(['profile_image' => $old]);

        $this->actingAsUser($user)
            ->deleteJson('/api/profile/avatar')
            ->assertOk()
            ->assertJsonPath('data.profile_image', null)
            ->assertJsonPath('data.profile_image_url', null);

        Storage::disk('public')->assertMissing($old);
        $this->assertNull($user->fresh()->profile_image);
    }

    public function test_a_guest_without_a_token_cannot_change_a_photo(): void
    {
        $this->postJson('/api/profile/avatar')->assertUnauthorized();
        $this->deleteJson('/api/profile/avatar')->assertUnauthorized();
    }
}
