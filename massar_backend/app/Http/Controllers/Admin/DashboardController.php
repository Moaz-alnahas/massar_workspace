<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\Offer;
use App\Models\Place;
use App\Models\Province;
use App\Models\Rating;
use App\Models\Favorite;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    public function __construct()
    {
        $this->middleware('auth');
        $this->middleware('admin');
    }

    public function index()
    {
        $stats = [
            'users' => User::count(),
            'offers' => Offer::count(),
            'places' => Place::count(),
            'provinces' => Province::count(),
            'ratings' => Rating::count(),
            'favorites' => Favorite::count(),
        ];

        $recentUsers = User::latest()->take(5)->get();
        $recentOffers = Offer::with(['province', 'place'])->latest()->take(5)->get();

        return view('admin.dashboard', compact('stats', 'recentUsers', 'recentOffers'));
    }
}
