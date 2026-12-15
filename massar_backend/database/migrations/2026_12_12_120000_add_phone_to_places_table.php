<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * The number the app's "Call" button dials for a restaurant or hotel.
     */
    public function up(): void
    {
        if (! Schema::hasColumn('places', 'phone')) {
            Schema::table('places', function (Blueprint $table) {
                $table->string('phone', 30)->nullable()->after('description');
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasColumn('places', 'phone')) {
            Schema::table('places', function (Blueprint $table) {
                $table->dropColumn('phone');
            });
        }
    }
};
