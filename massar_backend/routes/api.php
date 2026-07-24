<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ProvinceController;
use App\Http\Controllers\Api\PlaceController;
use App\Http\Controllers\Api\OfferController;
use App\Http\Controllers\Api\RatingController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\SearchController;

Route::prefix('auth')->middleware(['api.rate_limit:10,1', 'sanitize.input'])->group(function () {
    Route::post('login', [AuthController::class, 'login']);
    Route::post('register', [AuthController::class, 'register']);
    Route::post('guest', [AuthController::class, 'guestLogin']);
    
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
        Route::post('logout', [AuthController::class, 'logout']);
    });

    Route::apiResource('provinces', ProvinceController::class)->middleware('api.rate_limit:30,1');
    
    Route::get('places/{id}', [PlaceController::class, 'show']);
    
    Route::post('ratings', [RatingController::class, 'store'])->middleware('api.rate_limit:10,1');
    Route::put('ratings/{id}', [RatingController::class, 'update'])->middleware('api.rate_limit:10,1');
    Route::delete('ratings/{id}', [RatingController::class, 'destroy'])->middleware('api.rate_limit:10,1');
    
    Route::get('favorites', [FavoriteController::class, 'index'])->middleware('api.rate_limit:30,1');
    Route::post('favorites', [FavoriteController::class, 'store'])->middleware('api.rate_limit:20,1');
    Route::delete('favorites/{id}', [FavoriteController::class, 'destroy'])->middleware('api.rate_limit:20,1');
    
    Route::get('search', [SearchController::class, 'index'])->middleware('api.rate_limit:60,1');
});
Route::middleware('sanitize.input')->group(function () {

    Route::get('offers', [OfferController::class, 'index'])
        ->middleware('api.rate_limit:60,1');

    Route::get('provinces', [ProvinceController::class, 'index'])
        ->middleware('api.rate_limit:60,1');

    Route::get('provinces/{id}', [ProvinceController::class, 'show'])
        ->middleware('api.rate_limit:60,1');

    Route::get('places', [PlaceController::class, 'index'])
        ->middleware('api.rate_limit:60,1');
});

Route::middleware('sanitize.input')->group(function () {
    Route::get('provinces', [ProvinceController::class, 'index'])->middleware('api.rate_limit:60,1');
    Route::get('provinces/{id}', [ProvinceController::class, 'show'])->middleware('api.rate_limit:60,1');
    Route::get('places', [PlaceController::class, 'index'])->middleware('api.rate_limit:60,1');
});
