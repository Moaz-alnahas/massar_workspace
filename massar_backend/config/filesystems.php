<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Default Filesystem Disk
    |--------------------------------------------------------------------------
    |
    | Here you may specify the default filesystem disk that should be used
    | by the framework. The "local" disk, as well as a variety of cloud
    | based disks are available to your application for file storage.
    |
    */

    'default' => env('FILESYSTEM_DISK', 'local'),

    /*
    |--------------------------------------------------------------------------
    | Filesystem Disks
    |--------------------------------------------------------------------------
    |
    | Below you may configure as many filesystem disks as necessary, and you
    | may even configure multiple disks for the same driver. Examples for
    | most supported storage drivers are configured here for reference.
    |
    | Supported drivers: "local", "ftp", "sftp", "s3"
    |
    */

    'disks' => [

        'local' => [
            'driver' => 'local',
            'root' => storage_path('app/private'),
            'serve' => true,
            'throw' => false,
            'report' => false,
        ],

        /*
        |----------------------------------------------------------------------
        | Public Disk — storage-provider agnostic
        |----------------------------------------------------------------------
        |
        | Driven entirely by FILESYSTEM_PUBLIC_DRIVER (defaults to "local",
        | i.e. unchanged behavior). Set it to "s3" together with
        | FILESYSTEM_PUBLIC_ENDPOINT/BUCKET/KEY/SECRET/REGION to use any
        | S3-compatible object storage provider — AWS S3, Cloudflare R2,
        | DigitalOcean Spaces, MinIO, Backblaze B2, etc. all speak the same
        | S3 API, so no application code needs to change either way; every
        | controller/model only ever references the "public" disk by name.
        | The S3-specific keys below fall back to Laravel's standard AWS_*
        | env var names when the FILESYSTEM_PUBLIC_* ones aren't set, so
        | existing AWS-style configuration keeps working unchanged too.
        |
        */

        'public' => [
            'driver' => env('FILESYSTEM_PUBLIC_DRIVER', 'local'),

            // Only used when driver=local (the default).
            'root' => env('FILESYSTEM_PUBLIC_DRIVER', 'local') === 'local'
                ? storage_path('app/public')
                : env('FILESYSTEM_PUBLIC_ROOT', ''),

            // Used by every driver to build the public URL for a stored file.
            'url' => env('FILESYSTEM_PUBLIC_URL', rtrim(env('APP_URL', 'http://localhost'), '/').'/storage'),

            'visibility' => 'public',
            'throw' => false,
            'report' => false,

            // Only used when driver=s3 (or any other S3-compatible provider).
            'key' => env('FILESYSTEM_PUBLIC_KEY', env('AWS_ACCESS_KEY_ID')),
            'secret' => env('FILESYSTEM_PUBLIC_SECRET', env('AWS_SECRET_ACCESS_KEY')),
            'region' => env('FILESYSTEM_PUBLIC_REGION', env('AWS_DEFAULT_REGION')),
            'bucket' => env('FILESYSTEM_PUBLIC_BUCKET', env('AWS_BUCKET')),
            'endpoint' => env('FILESYSTEM_PUBLIC_ENDPOINT', env('AWS_ENDPOINT')),
            'use_path_style_endpoint' => env('FILESYSTEM_PUBLIC_USE_PATH_STYLE', env('AWS_USE_PATH_STYLE_ENDPOINT', false)),
        ],

        's3' => [
            'driver' => 's3',
            'key' => env('AWS_ACCESS_KEY_ID'),
            'secret' => env('AWS_SECRET_ACCESS_KEY'),
            'region' => env('AWS_DEFAULT_REGION'),
            'bucket' => env('AWS_BUCKET'),
            'url' => env('AWS_URL'),
            'endpoint' => env('AWS_ENDPOINT'),
            'use_path_style_endpoint' => env('AWS_USE_PATH_STYLE_ENDPOINT', false),
            'throw' => false,
            'report' => false,
        ],

    ],

    /*
    |--------------------------------------------------------------------------
    | Symbolic Links
    |--------------------------------------------------------------------------
    |
    | Here you may configure the symbolic links that will be created when the
    | `storage:link` Artisan command is executed. The array keys should be
    | the locations of the links and the values should be their targets.
    |
    */

    'links' => [
        public_path('storage') => storage_path('app/public'),
    ],

];
