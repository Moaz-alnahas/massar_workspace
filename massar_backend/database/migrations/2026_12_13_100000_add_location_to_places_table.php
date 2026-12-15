<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Where a restaurant or hotel is, so the app can put it on the map and
     * draw the route to it. Both nullable: places added before this have no
     * location until an admin sets one.
     */
    public function up(): void
    {
        Schema::table('places', function (Blueprint $table) {
            if (! Schema::hasColumn('places', 'latitude')) {
                $table->decimal('latitude', 10, 7)->nullable()->after('phone');
            }
            if (! Schema::hasColumn('places', 'longitude')) {
                $table->decimal('longitude', 10, 7)->nullable()->after('latitude');
            }
        });
    }

    public function down(): void
    {
        Schema::table('places', function (Blueprint $table) {
            foreach (['latitude', 'longitude'] as $column) {
                if (Schema::hasColumn('places', $column)) {
                    $table->dropColumn($column);
                }
            }
        });
    }
};
