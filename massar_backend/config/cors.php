<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Cross-Origin Resource Sharing (CORS) Configuration
    |--------------------------------------------------------------------------
    |
    | Only relevant to browser-based consumers (e.g. the admin dashboard if
    | ever accessed cross-origin, or a future web build of the Flutter app).
    | The mobile app itself is not subject to CORS at all. Allowed origins
    | are environment-driven so this never needs a code change per
    | environment — set CORS_ALLOWED_ORIGINS to a comma-separated list in
    | production; defaults to "*" (open) for local development.
    |
    */

    'paths' => ['api/*', 'sanctum/csrf-cookie'],

    'allowed_methods' => ['*'],

    'allowed_origins' => array_filter(explode(',', (string) env('CORS_ALLOWED_ORIGINS', '*'))),

    'allowed_origins_patterns' => [],

    'allowed_headers' => ['*'],

    'exposed_headers' => [],

    'max_age' => 0,

    // Token-based Sanctum auth is used (bearer tokens), not cookie-based
    // SPA auth, so credentialed CORS requests are not needed.
    'supports_credentials' => false,

];
