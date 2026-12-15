<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Ratings: an optional short comment with the stars (one rating per user
     * per place stays enforced by the existing unique index), and a cached
     * ratings_count on places next to the cached average (`rating`), so lists
     * and "top rated" can sort without counting every time.
     */
    public function up(): void
    {
        if (! Schema::hasColumn('ratings', 'comment')) {
            Schema::table('ratings', function (Blueprint $table) {
                $table->string('comment', 500)->nullable()->after('rating');
            });
        }

        if (! Schema::hasColumn('places', 'ratings_count')) {
            Schema::table('places', function (Blueprint $table) {
                $table->unsignedInteger('ratings_count')->default(0)->after('rating');
            });
        }

        // Fill the new count (and refresh the average) from existing ratings.
        foreach (DB::table('places')->pluck('id') as $placeId) {
            $count = DB::table('ratings')->where('place_id', $placeId)->count();
            $avg = DB::table('ratings')->where('place_id', $placeId)->avg('rating') ?? 0;
            DB::table('places')->where('id', $placeId)->update([
                'ratings_count' => $count,
                'rating' => round((float) $avg, 2),
            ]);
        }
    }

    public function down(): void
    {
        if (Schema::hasColumn('ratings', 'comment')) {
            Schema::table('ratings', function (Blueprint $table) {
                $table->dropColumn('comment');
            });
        }
        if (Schema::hasColumn('places', 'ratings_count')) {
            Schema::table('places', function (Blueprint $table) {
                $table->dropColumn('ratings_count');
            });
        }
    }
};
