<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Symfony\Component\HttpFoundation\Response;

class SanitizeInput
{
    public function handle(Request $request, Closure $next): Response
    {
        $input = $request->all();

        $sanitized = $this->sanitize($input);

        $request->merge($sanitized);

        return $next($request);
    }

    /**
     * Passwords are never touched: they are hashed, not shown, and cleaning
     * them silently changes what the person typed ("pass<word1" -> "pass").
     */
    protected const UNTOUCHED = [
        'password',
        'password_confirmation',
        'old_password',
        'new_password',
        'new_password_confirmation',
        'current_password',
    ];

    protected function sanitize(array $input): array
    {
        $sanitized = [];

        foreach ($input as $key => $value) {
            if (in_array($key, self::UNTOUCHED, true)) {
                $sanitized[$key] = $value;
            } elseif (is_array($value)) {
                $sanitized[$key] = $this->sanitize($value);
            } elseif (is_string($value)) {
                $sanitized[$key] = $this->sanitizeString($value);
            } else {
                $sanitized[$key] = $value;
            }
        }

        return $sanitized;
    }

    protected function sanitizeString(string $value): string
    {
        $value = trim($value);
        
        $value = strip_tags($value);
        
        $value = htmlspecialchars($value, ENT_QUOTES, 'UTF-8');
        
        $value = preg_replace('/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/', '', $value);
        
        $value = preg_replace('/\s+/', ' ', $value);
        
        return $value;
    }
}
