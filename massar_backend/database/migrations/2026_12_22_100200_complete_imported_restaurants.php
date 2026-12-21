<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Artisan;

return new class extends Migration
{
    /** The restaurants already online get the details the other places have. */
    public function up(): void
    {
        if (app()->runningUnitTests()) {
            return; // tests start empty and run it themselves
        }

        Artisan::call('places:complete-restaurants');
    }

    public function down(): void
    {
        // Text only; there is nothing to take back.
    }
};
