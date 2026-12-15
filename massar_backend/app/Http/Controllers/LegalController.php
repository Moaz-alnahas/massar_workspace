<?php

namespace App\Http\Controllers;

/** Public pages Google Play requires: privacy policy and how to delete an account. */
class LegalController extends Controller
{
    public function privacy()
    {
        return view('legal.privacy', ['supportEmail' => config('app.support_email')]);
    }

    public function deleteAccount()
    {
        return view('legal.delete-account', ['supportEmail' => config('app.support_email')]);
    }
}
