<?php

namespace App\Services\Google;

interface GoogleTokenVerifier
{
    /**
     * Checks an ID token from "Sign in with Google" in the app.
     *
     * @return GoogleIdentity|null null when the token is not valid for this app
     */
    public function verify(string $idToken): ?GoogleIdentity;
}
