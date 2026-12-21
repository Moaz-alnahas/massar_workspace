<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Landmarks, souqs, museums and nature next to restaurants, with the
     * details the app shows for them in both languages.
     *
     * `is_visible` decides what the app gets. Nothing is deleted: hotels are
     * only hidden, and an admin can show any of them again from the dashboard.
     */
    public function up(): void
    {
        Schema::table('places', function (Blueprint $table) {
            // Was an enum of restaurant/hotel; "landmark" joins them.
            $table->string('type', 20)->change();
        });
        if (DB::getDriverName() === 'pgsql') {
            // Laravel's enum is a check constraint there, which change() keeps.
            DB::statement('ALTER TABLE places DROP CONSTRAINT IF EXISTS places_type_check');
        }

        Schema::table('places', function (Blueprint $table) {
            $table->string('slug', 100)->nullable()->unique();
            $table->string('category', 40)->nullable()->index();
            $table->string('era')->nullable();
            $table->string('era_en')->nullable();
            $table->string('address_en')->nullable();
            $table->text('short_description')->nullable();
            $table->text('short_description_en')->nullable();
            $table->json('highlights')->nullable();
            $table->json('highlights_en')->nullable();
            $table->string('best_time_to_visit')->nullable();
            $table->string('best_time_to_visit_en')->nullable();
            $table->string('price_label', 40)->nullable();
            $table->string('hours_label', 40)->nullable();
            // The rating a place starts with; app users' stars are added to it.
            $table->decimal('base_rating', 3, 2)->nullable();
            $table->unsignedInteger('base_ratings_count')->default(0);
            $table->boolean('is_visible')->default(true)->index();
        });

        Schema::table('provinces', function (Blueprint $table) {
            $table->string('image')->nullable()->change();
            $table->text('description')->nullable()->change();
            $table->string('tagline')->nullable();
            $table->string('tagline_en')->nullable();
            $table->unsignedInteger('sort_order')->default(1000);
        });

        Schema::table('offers', function (Blueprint $table) {
            $table->string('image')->nullable()->change();
            $table->string('title_en')->nullable();
            $table->text('description_en')->nullable();
            $table->date('valid_until')->nullable();
            $table->boolean('is_active')->default(true);
        });

        DB::table('places')->where('type', 'restaurant')->update(['category' => 'restaurants_cafes']);
        DB::table('places')
            ->where('type', 'hotel')
            ->orWhere('name', 'like', 'فندق%')
            ->update(['is_visible' => false]);
    }

    public function down(): void
    {
        Schema::table('offers', function (Blueprint $table) {
            $table->dropColumn(['title_en', 'description_en', 'valid_until', 'is_active']);
        });
        Schema::table('provinces', function (Blueprint $table) {
            $table->dropColumn(['tagline', 'tagline_en', 'sort_order']);
        });
        Schema::table('places', function (Blueprint $table) {
            $table->dropUnique(['slug']);
            $table->dropIndex(['category']);
            $table->dropIndex(['is_visible']);
        });
        Schema::table('places', function (Blueprint $table) {
            $table->dropColumn([
                'slug', 'category', 'era', 'era_en', 'address_en', 'short_description',
                'short_description_en', 'highlights', 'highlights_en', 'best_time_to_visit',
                'best_time_to_visit_en', 'price_label', 'hours_label', 'base_rating',
                'base_ratings_count', 'is_visible',
            ]);
        });
        // `type` stays a plain string: landmarks may exist by now.
    }
};
