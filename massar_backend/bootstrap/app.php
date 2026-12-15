<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'api.rate_limit' => \App\Http\Middleware\ApiRateLimiting::class,
            'sanitize.input' => \App\Http\Middleware\SanitizeInput::class,
            'admin' => \App\Http\Middleware\AdminMiddleware::class,
            'api.admin' => \App\Http\Middleware\EnsureApiAdmin::class,
        ]);

        // Trust the platform's edge reverse proxy (Render, and any similar
        // PaaS) so Laravel correctly detects HTTPS and the real client IP
        // from X-Forwarded-* headers instead of the proxy's internal
        // connection. No effect when running locally without a proxy.
        $middleware->trustProxies(at: '*');
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        //
    })->create();
