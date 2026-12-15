<?php

namespace Tests;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use RuntimeException;

/**
 * Base class for tests that need a real database.
 *
 * RefreshDatabase wipes every table, so this refuses to run unless the
 * database name starts with "massar_test" -- the development database can
 * never be erased by accident. Run with, for example:
 *   DB_CONNECTION=mysql DB_DATABASE=massar_test php artisan test
 */
abstract class DatabaseTestCase extends TestCase
{
    use RefreshDatabase;

    protected function beforeRefreshingDatabase(): void
    {
        $name = DB::connection()->getDatabaseName();

        if (!str_starts_with((string) $name, 'massar_test')) {
            throw new RuntimeException(
                "Refusing to wipe database '{$name}'. Use a throwaway database whose name starts with 'massar_test'."
            );
        }
    }
}
