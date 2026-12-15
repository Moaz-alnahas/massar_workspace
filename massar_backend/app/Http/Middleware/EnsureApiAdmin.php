<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * API routes only an admin may use. Runs after `auth:sanctum`, so the token's
 * user is on the request (AdminMiddleware is for the session-based dashboard).
 */
class EnsureApiAdmin
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->user()?->role !== 'admin') {
            return response()->json([
                'status' => false,
                'message' => 'This action is not allowed.',
                'data' => null,
            ], 403);
        }

        return $next($request);
    }
}
