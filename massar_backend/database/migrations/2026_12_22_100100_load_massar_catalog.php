<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Artisan;

return new class extends Migration
{
    /**
     * Puts Massar's own places and offers online. A migration runs once, so a
     * place an admin edits or deletes later is never brought back by a deploy.
     */
    public function up(): void
    {
        if (app()->runningUnitTests()) {
            return; // tests start empty and load it themselves
        }

        Artisan::call('catalog:import');
    }

    public function down(): void
    {
        // The places stay: by now they carry people's ratings and favorites.
    }
};
