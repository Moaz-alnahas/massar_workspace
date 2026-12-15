<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Tests\DatabaseTestCase;

/** "Edit name" and "Change password" in the app's Profile tab. */
class ProfileTest extends DatabaseTestCase
{
    private function user(array $attributes = []): User
    {
        return User::create(array_merge([
            'name' => 'Jane',
            'email' => 'jane@example.com',
            'password' => 'oldsecret',
        ], $attributes));
    }

    private function actingAsUser(User $user): static
    {
        return $this->withToken($user->createToken('test')->plainTextToken);
    }

    // ------------------------------------------------------------------ name

    public function test_the_name_can_be_changed(): void
    {
        $user = $this->user();

        $this->actingAsUser($user)
            ->putJson('/api/auth/profile', ['name' => 'Jane Doe'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Jane Doe')
            ->assertJsonPath('data.email', 'jane@example.com');

        $this->assertSame('Jane Doe', $user->fresh()->name);
    }

    public function test_changing_only_the_name_leaves_the_email_alone(): void
    {
        $user = $this->user();

        $this->actingAsUser($user)->putJson('/api/auth/profile', ['name' => 'New Name'])->assertOk();

        $this->assertSame('jane@example.com', $user->fresh()->email);
    }

    public function test_a_phone_account_without_an_email_can_change_its_name(): void
    {
        $user = $this->user(['name' => 'user_963981174823', 'email' => null, 'phone' => '963981174823']);

        $this->actingAsUser($user)
            ->putJson('/api/auth/profile', ['name' => 'Moaz'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Moaz')
            ->assertJsonPath('data.phone', '963981174823');

        $this->assertNull($user->fresh()->email);
    }

    public function test_a_name_that_is_taken_is_refused_with_the_field_error(): void
    {
        $this->user(['name' => 'Taken', 'email' => 'other@example.com']);
        $user = $this->user();

        $this->actingAsUser($user)
            ->putJson('/api/auth/profile', ['name' => 'Taken'])
            ->assertStatus(422)
            ->assertJsonPath('message', 'Validation failed')
            ->assertJsonStructure(['data' => ['name']]);

        $this->assertSame('Jane', $user->fresh()->name);
    }

    public function test_keeping_your_own_name_is_not_a_conflict(): void
    {
        $user = $this->user();

        $this->actingAsUser($user)->putJson('/api/auth/profile', ['name' => 'Jane'])->assertOk();
    }

    public function test_an_empty_name_is_refused(): void
    {
        $user = $this->user();

        $this->actingAsUser($user)->putJson('/api/auth/profile', ['name' => ''])->assertStatus(422);

        $this->assertSame('Jane', $user->fresh()->name);
    }

    public function test_a_guest_cannot_change_a_name(): void
    {
        $this->putJson('/api/auth/profile', ['name' => 'Nope'])->assertStatus(401);
    }

    // ----------------------------------------------------------------- image

    /**
     * The app sends the photo as multipart. PHP only reads multipart on POST,
     * so it posts with `_method=PUT` and reaches the same PUT route.
     */
    private function uploadProfile(User $user, array $fields)
    {
        return $this->actingAsUser($user)
            ->post('/api/auth/profile', array_merge(['_method' => 'PUT'], $fields), ['Accept' => 'application/json']);
    }

    public function test_a_profile_image_can_be_uploaded_with_the_name(): void
    {
        Storage::fake('public');
        $user = $this->user(['email' => null, 'phone' => '963981174823', 'name' => 'user_963981174823']);

        $response = $this->uploadProfile($user, [
            'name' => 'Jane Doe',
            'image' => UploadedFile::fake()->image('me.jpg', 80, 80),
        ])->assertOk()
            ->assertJsonPath('data.name', 'Jane Doe');

        $path = $user->fresh()->profile_image;
        $this->assertNotNull($path);
        $this->assertStringStartsWith('profiles/', $path);
        Storage::disk('public')->assertExists($path);
        // The API shows it as a relative /storage/... path like every other image.
        $response->assertJsonPath('data.profile_image', '/storage/' . $path);
    }

    public function test_an_image_alone_is_enough(): void
    {
        Storage::fake('public');
        $user = $this->user();

        $this->uploadProfile($user, ['image' => UploadedFile::fake()->image('me.png', 80, 80)])
            ->assertOk()
            ->assertJsonPath('data.name', 'Jane');

        $path = $user->fresh()->profile_image;
        $this->assertNotNull($path);
        Storage::disk('public')->assertExists($path);
    }

    public function test_a_new_image_replaces_and_deletes_the_old_file(): void
    {
        Storage::fake('public');
        Storage::disk('public')->put('profiles/old.jpg', 'old');
        $user = $this->user(['profile_image' => 'profiles/old.jpg']);

        $this->uploadProfile($user, ['image' => UploadedFile::fake()->image('new.jpg', 80, 80)])->assertOk();

        $new = $user->fresh()->profile_image;
        $this->assertNotSame('profiles/old.jpg', $new);
        Storage::disk('public')->assertExists($new);
        Storage::disk('public')->assertMissing('profiles/old.jpg');
    }

    public function test_updating_only_the_name_keeps_the_image(): void
    {
        Storage::fake('public');
        Storage::disk('public')->put('profiles/keep.jpg', 'keep');
        $user = $this->user(['profile_image' => 'profiles/keep.jpg']);

        $this->actingAsUser($user)
            ->putJson('/api/auth/profile', ['name' => 'Jane Doe'])
            ->assertOk()
            ->assertJsonPath('data.profile_image', '/storage/profiles/keep.jpg');

        Storage::disk('public')->assertExists('profiles/keep.jpg');
    }

    public function test_a_social_avatar_url_is_returned_as_is_and_never_deleted_as_a_file(): void
    {
        Storage::fake('public');
        $user = $this->user(['profile_image' => 'https://lh3.googleusercontent.com/a/photo']);

        $this->actingAsUser($user)
            ->getJson('/api/auth/profile')
            ->assertJsonPath('data.profile_image', 'https://lh3.googleusercontent.com/a/photo');

        // Replacing it must not try to delete "https://..." from the disk.
        $this->uploadProfile($user, ['image' => UploadedFile::fake()->image('me.jpg', 80, 80)])->assertOk();
        $this->assertStringStartsWith('profiles/', $user->fresh()->profile_image);
    }

    public function test_a_file_that_is_not_an_image_is_rejected(): void
    {
        Storage::fake('public');
        $user = $this->user();

        $this->uploadProfile($user, ['image' => UploadedFile::fake()->create('notes.pdf', 10, 'application/pdf')])
            ->assertStatus(422)
            ->assertJsonPath('status', false)
            ->assertJsonStructure(['data' => ['image']]);

        $this->assertNull($user->fresh()->profile_image);
    }

    public function test_an_image_over_2mb_is_rejected_and_the_name_is_not_changed(): void
    {
        Storage::fake('public');
        $user = $this->user();

        $this->uploadProfile($user, [
            'name' => 'Changed',
            'image' => UploadedFile::fake()->image('big.jpg', 200, 200)->size(3000),
        ])->assertStatus(422)
            ->assertJsonStructure(['data' => ['image']]);

        $this->assertSame('Jane', $user->fresh()->name);
        $this->assertNull($user->fresh()->profile_image);
    }

    public function test_a_guest_cannot_upload_an_image(): void
    {
        Storage::fake('public');

        $this->post('/api/auth/profile', [
            '_method' => 'PUT',
            'image' => UploadedFile::fake()->image('me.jpg', 80, 80),
        ], ['Accept' => 'application/json'])->assertStatus(401);
    }

    // -------------------------------------------------------------- password

    private function passwordPayload(array $override = []): array
    {
        return array_merge([
            'old_password' => 'oldsecret',
            'new_password' => 'newsecret',
            'new_password_confirmation' => 'newsecret',
        ], $override);
    }

    public function test_the_password_can_be_changed(): void
    {
        $user = $this->user();

        $this->actingAsUser($user)
            ->postJson('/api/auth/change-password', $this->passwordPayload())
            ->assertOk()
            ->assertJsonPath('message', 'Password changed successfully');

        $this->assertTrue(Hash::check('newsecret', $user->fresh()->password));

        $this->assertFalse(Hash::check('oldsecret', $user->fresh()->password));
    }

    public function test_a_wrong_current_password_changes_nothing(): void
    {
        $user = $this->user();

        $this->actingAsUser($user)
            ->postJson('/api/auth/change-password', $this->passwordPayload(['old_password' => 'wrong']))
            ->assertStatus(400)
            ->assertJsonPath('message', 'Current password is incorrect');

        $this->assertTrue(Hash::check('oldsecret', $user->fresh()->password));
    }

    public function test_a_mismatched_confirmation_is_refused(): void
    {
        $user = $this->user();

        $this->actingAsUser($user)
            ->postJson('/api/auth/change-password', $this->passwordPayload(['new_password_confirmation' => 'different']))
            ->assertStatus(422);

        $this->assertTrue(Hash::check('oldsecret', $user->fresh()->password));
    }

    public function test_a_short_new_password_is_refused(): void
    {
        $user = $this->user();

        $this->actingAsUser($user)
            ->postJson('/api/auth/change-password', $this->passwordPayload([
                'new_password' => '12345',
                'new_password_confirmation' => '12345',
            ]))
            ->assertStatus(422);
    }

    public function test_a_phone_account_can_change_its_password_too(): void
    {
        $user = $this->user(['email' => null, 'phone' => '963981174823', 'name' => 'user_963981174823']);

        $this->actingAsUser($user)
            ->postJson('/api/auth/change-password', $this->passwordPayload())
            ->assertOk();

        $this->postJson('/api/auth/phone/login', ['phone' => '0981174823', 'password' => 'newsecret'])
            ->assertStatus(403); // right password, number not confirmed yet - proves the new password is the one checked
    }

    public function test_a_guest_cannot_change_a_password(): void
    {
        $this->postJson('/api/auth/change-password', $this->passwordPayload())->assertStatus(401);
    }
}
