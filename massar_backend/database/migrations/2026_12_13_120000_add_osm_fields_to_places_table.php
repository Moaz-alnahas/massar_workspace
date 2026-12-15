<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Places imported from OpenStreetMap (`php artisan places:import-osm`):
     * their OSM id (so a re-run updates instead of duplicating), English
     * name and street address. OSM has no prices or reliable hours, so those
     * become optional; the app shows "Not specified" for them.
     */
    public function up(): void
    {
        Schema::table('places', function (Blueprint $table) {
            if (! Schema::hasColumn('places', 'osm_id')) {
                $table->string('osm_id', 32)->nullable()->unique()->after('id');
            }
            if (! Schema::hasColumn('places', 'name_en')) {
                $table->string('name_en')->nullable()->after('name');
            }
            if (! Schema::hasColumn('places', 'address')) {
                $table->string('address')->nullable()->after('phone');
            }
        });

        Schema::table('places', function (Blueprint $table) {
            $table->decimal('min_price', 10, 2)->nullable()->change();
            $table->decimal('max_price', 10, 2)->nullable()->change();
            $table->time('opening_time')->nullable()->change();
            $table->time('closing_time')->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('places', function (Blueprint $table) {
            if (Schema::hasColumn('places', 'osm_id')) {
                $table->dropUnique(['osm_id']);
            }
        });
        Schema::table('places', function (Blueprint $table) {
            foreach (['osm_id', 'name_en', 'address'] as $column) {
                if (Schema::hasColumn('places', $column)) {
                    $table->dropColumn($column);
                }
            }
        });
        // min/max price and hours stay nullable: imported places have none.
    }
};
