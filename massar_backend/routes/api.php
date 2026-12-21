<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\EmailAuthController;
use App\Http\Controllers\Api\GoogleAuthController;
use App\Http\Controllers\Api\PhoneAuthController;
use App\Http\Controllers\Api\ProvinceController;
use App\Http\Controllers\Api\PlaceController;
use App\Http\Controllers\Api\OfferController;
use App\Http\Controllers\Api\RatingController;
use App\Http\Controllers\Api\PlaceRatingController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\SearchController;

Route::prefix('auth')->middleware(['api.rate_limit:10,1', 'sanitize.input'])->group(function () {
    Route::post('login', [AuthController::class, 'login']);
    Route::post('register', [AuthController::class, 'register']);
    Route::post('guest', [AuthController::class, 'guestLogin']);

    // An email sign-up is confirmed with a code sent to that address.
    Route::post('email/verify', [EmailAuthController::class, 'verify']);
    Route::post('email/resend', [EmailAuthController::class, 'resend']);

    Route::post('phone/register', [PhoneAuthController::class, 'register']);
    Route::post('phone/verify', [PhoneAuthController::class, 'verify']);
    Route::post('phone/resend', [PhoneAuthController::class, 'resend']);
    Route::post('phone/login', [PhoneAuthController::class, 'login']);

    // "Continue with Google" in the app (sends Google's ID token).
    Route::post('google', [GoogleAuthController::class, 'signIn']);
    Route::get('google', [AuthController::class, 'redirectToGoogle']);
    Route::get('google/callback', [AuthController::class, 'handleGoogleCallback']);
    
    Route::get('facebook', [AuthController::class, 'redirectToFacebook']);
    Route::get('facebook/callback', [AuthController::class, 'handleFacebookCallback']);
});

Route::middleware(['auth:sanctum', 'sanitize.input'])->group(function () {
    Route::prefix('auth')->group(function () {
        Route::get('profile', [AuthController::class, 'profile']);
        Route::put('profile', [AuthController::class, 'updateProfile'])->middleware('api.rate_limit:20,1');
        Route::post('change-password', [AuthController::class, 'changePassword'])->middleware('api.rate_limit:5,1');
        Route::post('delete-account', [AuthController::class, 'deleteAccount'])->middleware('api.rate_limit:5,1');
        Route::post('logout', [AuthController::class, 'logout']);
    });

    // Profile photo: upload (multipart field `avatar`) or remove.
    Route::post('profile/avatar', [AuthController::class, 'uploadAvatar'])->middleware('api.rate_limit:10,1');
    Route::delete('profile/avatar', [AuthController::class, 'deleteAvatar'])->middleware('api.rate_limit:10,1');

    // Changing the catalogue is for admins; a plain signed-in user (or guest) may not.
    Route::apiResource('provinces', ProvinceController::class)
        ->only(['store', 'update', 'destroy'])
        ->middleware(['api.admin', 'api.rate_limit:30,1']);

    // Rate a place (one rating per user per place; POST and PUT both save it).
    Route::post('places/{id}/rating', [PlaceRatingController::class, 'upsert'])->middleware('api.rate_limit:20,1');
    Route::put('places/{id}/rating', [PlaceRatingController::class, 'upsert'])->middleware('api.rate_limit:20,1');
    Route::delete('places/{id}/rating', [PlaceRatingController::class, 'destroy'])->middleware('api.rate_limit:20,1');

    Route::post('ratings', [RatingController::class, 'store'])->middleware('api.rate_limit:10,1');
    Route::put('ratings/{id}', [RatingController::class, 'update'])->middleware('api.rate_limit:10,1');
    Route::delete('ratings/{id}', [RatingController::class, 'destroy'])->middleware('api.rate_limit:10,1');
    
    Route::get('favorites', [FavoriteController::class, 'index'])->middleware('api.rate_limit:30,1');
    Route::post('favorites', [FavoriteController::class, 'store'])->middleware('api.rate_limit:20,1');
    Route::delete('favorites/{id}', [FavoriteController::class, 'destroy'])->middleware('api.rate_limit:20,1');
});
Route::middleware('sanitize.input')->group(function () {

    Route::get('offers', [OfferController::class, 'index'])
        ->middleware('api.rate_limit:60,1');

    Route::get('provinces', [ProvinceController::class, 'index'])
        ->middleware('api.rate_limit:60,1');

    Route::get('provinces/{id}', [ProvinceController::class, 'show'])
        ->middleware('api.rate_limit:60,1');

    // A city's places a page at a time (the app's "Show more").
    Route::get('provinces/{id}/places', [ProvinceController::class, 'places'])
        ->middleware('api.rate_limit:60,1');

    Route::get('places', [PlaceController::class, 'index'])
        ->middleware('api.rate_limit:60,1');

    // Best rated first (Home's "Top rated restaurants / hotels").
    Route::get('places/top-rated', [PlaceController::class, 'topRated'])
        ->middleware('api.rate_limit:60,1');

    Route::get('places/{id}', [PlaceController::class, 'show'])
        ->middleware('api.rate_limit:60,1');

    Route::get('search', [SearchController::class, 'index'])
        ->middleware('api.rate_limit:60,1');
});
