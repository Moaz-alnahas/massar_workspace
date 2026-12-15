<?php

namespace Tests\Feature;

use App\Models\Province;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\DatabaseTestCase;

/**
 * Creating, changing and deleting provinces through the API is for admins
 * only. Before this, any signed-in user (everyone who signs up, and guests)
 * could do it.
 */
class ProvinceApiAuthorizationTest extends DatabaseTestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        Storage::fake('public');
    }

    private function userWithRole(string $role, array $extra = []): User
    {
        static $n = 0;
        $n++;

        return User::create(array_merge([
            'name' => "{$role} {$n}",
            'email' => "{$role}{$n}@example.com",
            'password' => 'secret123',
            'role' => $role,
        ], $extra));
    }

    private function as(User $user): static
    {
        return $this->withToken($user->createToken('test')->plainTextToken);
    }

    private function province(): Province
    {
        return Province::create(['name' => 'Damascus', 'image' => 'provinces/x.jpg', 'description' => 'Capital']);
    }

    private function newProvince(): array
    {
        return [
            'name' => 'Aleppo',
            'description' => 'Old city',
            'image' => UploadedFile::fake()->image('a.jpg', 40, 40),
        ];
    }

    // ------------------------------------------------------- not allowed

    public function test_a_signed_out_visitor_gets_401(): void
    {
        $province = $this->province();

        $this->postJson('/api/provinces', $this->newProvince())->assertStatus(401);
        $this->putJson("/api/provinces/{$province->id}", ['name' => 'X'])->assertStatus(401);
        $this->deleteJson("/api/provinces/{$province->id}")->assertStatus(401);
    }

    public function test_a_normal_user_cannot_create_change_or_delete_provinces(): void
    {
        $province = $this->province();
        $user = $this->userWithRole('user');

        $this->as($user)->post('/api/provinces', $this->newProvince(), ['Accept' => 'application/json'])
            ->assertStatus(403)
            ->assertJsonPath('status', false);
        $this->as($user)->putJson("/api/provinces/{$province->id}", ['name' => 'Hacked'])->assertStatus(403);
        $this->as($user)->deleteJson("/api/provinces/{$province->id}")->assertStatus(403);

        $this->assertSame(1, Province::count(), 'nothing was created or deleted');
        $this->assertSame('Damascus', $province->fresh()->name);
    }

    public function test_a_guest_cannot_either(): void
    {
        $province = $this->province();
        $guest = $this->userWithRole('user', ['provider' => 'guest', 'email' => null, 'name' => 'Guest-1234']);

        $this->as($guest)->deleteJson("/api/provinces/{$province->id}")->assertStatus(403);

        $this->assertNotNull(Province::find($province->id));
    }

    public function test_a_normal_user_still_reads_provinces(): void
    {
        $this->province();

        $this->as($this->userWithRole('user'))->getJson('/api/provinces')->assertOk();
        $this->getJson('/api/provinces')->assertOk();
    }

    // ----------------------------------------------------------- allowed

    public function test_an_admin_can_create_change_and_delete_a_province(): void
    {
        $admin = $this->userWithRole('admin');

        $this->as($admin)->post('/api/provinces', $this->newProvince(), ['Accept' => 'application/json'])
            ->assertStatus(201)
            ->assertJsonPath('data.name', 'Aleppo');

        $province = Province::where('name', 'Aleppo')->firstOrFail();

        $this->as($admin)->putJson("/api/provinces/{$province->id}", ['name' => 'Halab'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Halab');

        $this->as($admin)->deleteJson("/api/provinces/{$province->id}")->assertOk();
        $this->assertNull(Province::find($province->id));
    }
}
