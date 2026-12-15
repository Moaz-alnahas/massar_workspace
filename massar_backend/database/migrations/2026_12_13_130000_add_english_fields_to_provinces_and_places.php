<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * English name and description for cities, and an English description
     * for places, so the app can show each language on its own.
     *
     * Places imported from OpenStreetMap kept both languages in one
     * description ("Arabic line\nEnglish line"); they are split here.
     */
    public function up(): void
    {
        Schema::table('provinces', function (Blueprint $table) {
            if (! Schema::hasColumn('provinces', 'name_en')) {
                $table->string('name_en')->nullable()->after('name');
            }
            if (! Schema::hasColumn('provinces', 'description_en')) {
                $table->text('description_en')->nullable()->after('description');
            }
        });

        Schema::table('places', function (Blueprint $table) {
            if (! Schema::hasColumn('places', 'description_en')) {
                $table->text('description_en')->nullable()->after('description');
            }
        });

        DB::table('places')
            ->whereNotNull('osm_id')
            ->whereNull('description_en')
            ->where('description', 'like', "%\n%")
            ->orderBy('id')
            ->chunkById(500, function ($places) {
                foreach ($places as $place) {
                    [$ar, $en] = array_pad(explode("\n", $place->description, 2), 2, null);
                    DB::table('places')->where('id', $place->id)->update([
                        'description' => trim($ar),
                        'description_en' => $en !== null ? trim($en) : null,
                    ]);
                }
            });
    }

    public function down(): void
    {
        DB::table('places')
            ->whereNotNull('osm_id')
            ->whereNotNull('description_en')
            ->orderBy('id')
            ->chunkById(500, function ($places) {
                foreach ($places as $place) {
                    DB::table('places')->where('id', $place->id)->update([
                        'description' => $place->description . "\n" . $place->description_en,
                    ]);
                }
            });

        Schema::table('places', function (Blueprint $table) {
            if (Schema::hasColumn('places', 'description_en')) {
                $table->dropColumn('description_en');
            }
        });
        Schema::table('provinces', function (Blueprint $table) {
            foreach (['name_en', 'description_en'] as $column) {
                if (Schema::hasColumn('provinces', $column)) {
                    $table->dropColumn($column);
                }
            }
        });
    }
};
