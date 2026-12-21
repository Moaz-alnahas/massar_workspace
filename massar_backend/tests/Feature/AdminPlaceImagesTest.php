<?php

namespace Tests\Feature;

use App\Models\Place;
use App\Models\Province;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Tests\DatabaseTestCase;

/** Adding, replacing and removing a place's images in the admin panel. */
class AdminPlaceImagesTest extends DatabaseTestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        Storage::fake('public');

        $admin = User::create([
            'name' => 'Admin',
            'email' => 'admin@example.com',
            'password' => 'secret123',
            'role' => 'admin',
        ]);

        $this->actingAs($admin);
    }

    private function province(): Province
    {
        return Province::create(['name' => 'Damascus', 'image' => 'x.jpg', 'description' => 'Capital']);
    }

    private function form(Province $province, array $overrides = []): array
    {
        return array_merge([
            'name' => 'Sultan',
            'category' => 'restaurants_cafes',
            'description' => 'Old city dining',
            'min_price' => 10,
            'max_price' => 50,
            'opening_time' => '09:00',
            'closing_time' => '23:00',
            'province_id' => $province->id,
        ], $overrides);
    }

    private function photo(string $name): UploadedFile
    {
        return UploadedFile::fake()->image($name, 40, 40);
    }

    private function place(Province $province, array $images = []): Place
    {
        return Place::create($this->form($province, ['images' => $images]));
    }

    // ---------------------------------------------------------------- create

    public function test_a_place_can_be_created_with_images(): void
    {
        $province = $this->province();

        $this->post('/admin/places', $this->form($province, [
            'images' => [$this->photo('a.jpg'), $this->photo('b.png')],
        ]))->assertRedirect(route('admin.places.index'));

        $images = Place::firstOrFail()->images;

        $this->assertCount(2, $images);
        foreach ($images as $path) {
            $this->assertIsString($path);
            Storage::disk('public')->assertExists($path);
        }
    }

    public function test_a_place_can_be_created_without_images(): void
    {
        $this->post('/admin/places', $this->form($this->province()))
            ->assertRedirect(route('admin.places.index'));

        $this->assertSame([], Place::firstOrFail()->images);
    }

    public function test_places_saved_with_the_old_double_encoded_format_still_show_their_images(): void
    {
        $province = $this->province();
        $place = $this->place($province);

        // What the old admin form wrote: a JSON string that contains JSON.
        DB::table('places')->where('id', $place->id)->update([
            'images' => json_encode(json_encode(['places/legacy.jpg'])),
        ]);

        $this->assertSame(['places/legacy.jpg'], $place->fresh()->images);

        $this->get("/admin/places/{$place->id}/edit")
            ->assertOk()
            ->assertSee('storage/places/legacy.jpg', false);
    }

    // ------------------------------------------------------------------ edit

    public function test_the_edit_page_shows_the_current_images(): void
    {
        $place = $this->place($this->province(), ['places/one.jpg']);

        $this->get("/admin/places/{$place->id}/edit")
            ->assertOk()
            ->assertSee('storage/places/one.jpg', false);
    }

    public function test_the_edit_page_opens_for_a_place_without_images(): void
    {
        $place = $this->place($this->province());

        $this->get("/admin/places/{$place->id}/edit")->assertOk();
    }

    // ---------------------------------------------------------------- update

    public function test_adding_images_to_a_place_that_has_none(): void
    {
        $province = $this->province();
        $place = $this->place($province);

        $this->put("/admin/places/{$place->id}", $this->form($province, [
            'images' => [$this->photo('new.jpg')],
        ]))->assertRedirect(route('admin.places.index'));

        $images = $place->fresh()->images;
        $this->assertCount(1, $images);
        Storage::disk('public')->assertExists($images[0]);
    }

    public function test_new_images_replace_the_old_ones_and_delete_their_files(): void
    {
        $province = $this->province();
        Storage::disk('public')->put('places/old.jpg', 'old');
        $place = $this->place($province, ['places/old.jpg']);

        $this->put("/admin/places/{$place->id}", $this->form($province, [
            'images' => [$this->photo('new1.jpg'), $this->photo('new2.jpg')],
        ]))->assertRedirect(route('admin.places.index'));

        $images = $place->fresh()->images;
        $this->assertCount(2, $images);
        $this->assertNotContains('places/old.jpg', $images);
        Storage::disk('public')->assertMissing('places/old.jpg');
        foreach ($images as $path) {
            Storage::disk('public')->assertExists($path);
        }
    }

    public function test_updating_without_new_images_keeps_the_old_ones(): void
    {
        $province = $this->province();
        Storage::disk('public')->put('places/keep.jpg', 'keep');
        $place = $this->place($province, ['places/keep.jpg']);

        $this->put("/admin/places/{$place->id}", $this->form($province, ['name' => 'Renamed']))
            ->assertRedirect(route('admin.places.index'));

        $place->refresh();
        $this->assertSame('Renamed', $place->name);
        $this->assertSame(['places/keep.jpg'], $place->images);
        Storage::disk('public')->assertExists('places/keep.jpg');
    }

    public function test_a_file_that_is_not_an_image_is_rejected_and_nothing_changes(): void
    {
        $province = $this->province();
        $place = $this->place($province, ['places/keep.jpg']);

        $this->put("/admin/places/{$place->id}", $this->form($province, [
            'images' => [UploadedFile::fake()->create('notes.pdf', 10, 'application/pdf')],
        ]))->assertSessionHasErrors('images.0');

        $this->assertSame(['places/keep.jpg'], $place->fresh()->images);
    }

    // --------------------------------------------------------------- destroy

    public function test_deleting_a_place_deletes_its_image_files(): void
    {
        Storage::disk('public')->put('places/gone.jpg', 'x');
        $place = $this->place($this->province(), ['places/gone.jpg']);

        $this->delete("/admin/places/{$place->id}")
            ->assertRedirect(route('admin.places.index'));

        $this->assertNull(Place::find($place->id));
        Storage::disk('public')->assertMissing('places/gone.jpg');
    }

    public function test_deleting_a_place_without_images_works(): void
    {
        $place = $this->place($this->province());

        $this->delete("/admin/places/{$place->id}")
            ->assertRedirect(route('admin.places.index'));

        $this->assertNull(Place::find($place->id));
    }

    // ------------------------------------------------------------------ list

    public function test_the_places_list_shows_the_first_image(): void
    {
        $this->place($this->province(), ['places/cover.jpg']);

        $this->get('/admin/places')
            ->assertOk()
            ->assertSee('storage/places/cover.jpg', false);
    }
}
