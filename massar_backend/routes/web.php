<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Admin\DashboardController;
use App\Http\Controllers\Admin\ProvinceController;
use App\Http\Controllers\Admin\PlaceController;
use App\Http\Controllers\Admin\OfferController;
use App\Http\Controllers\Admin\UserController;
use App\Http\Controllers\Admin\RatingController;

Route::get('/', function () {
    return view('welcome');
});

// Public pages Google Play requires for an app with sign-up.
Route::get('/privacy', [\App\Http\Controllers\LegalController::class, 'privacy'])->name('legal.privacy');
Route::get('/delete-account', [\App\Http\Controllers\LegalController::class, 'deleteAccount'])->name('legal.delete-account');

// Authentication routes
Route::middleware('guest')->group(function () {
    Route::get('/login', function () {
        return view('admin.login');
    })->name('login');
    
    Route::post('/login', function (\Illuminate\Http\Request $request) {
        $credentials = $request->validate([
            'email' => 'required|email',
            'password' => 'required',
        ]);

        if (auth()->attempt($credentials)) {
            $request->session()->regenerate();
            
            // Check if user is admin
            if (auth()->user()->role === 'admin') {
                return redirect()->intended(route('admin.dashboard'));
            } else {
                auth()->logout();
                return back()->withErrors([
                    'email' => 'Access denied. Admin privileges required.',
                ]);
            }
        }

        return back()->withErrors([
            'email' => 'The provided credentials do not match our records.',
        ]);
    })->name('login.submit');
});

Route::post('/logout', function () {
    auth()->logout();
    request()->session()->invalidate();
    request()->session()->regenerateToken();
    return redirect('/login');
})->name('logout');

// Admin Dashboard Routes
Route::middleware(['auth', 'admin'])->prefix('admin')->name('admin.')->group(function () {
    // Dashboard
    Route::get('/', [DashboardController::class, 'index'])->name('dashboard');
    
    // Provinces
    Route::resource('provinces', ProvinceController::class);
    
    // Places
    Route::patch('places/{place}/phone', [PlaceController::class, 'updatePhone'])->name('places.phone');
    Route::resource('places', PlaceController::class);
    
    // Offers
    Route::resource('offers', OfferController::class);
    
    // Users
    Route::resource('users', UserController::class)->only(['index', 'edit', 'update']);
    
    // Ratings (Read Only)
    Route::get('ratings', [RatingController::class, 'index'])->name('ratings.index');
});
