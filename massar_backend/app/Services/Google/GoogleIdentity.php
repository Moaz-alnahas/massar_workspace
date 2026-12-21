<?php

namespace App\Services\Google;

/** Who a Google ID token belongs to, once Google has confirmed it. */
final class GoogleIdentity
{
    public function __construct(
        public readonly string $id,
        public readonly string $email,
        public readonly ?string $name,
        public readonly ?string $picture,
    ) {
    }
}
