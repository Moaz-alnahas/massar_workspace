<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Rating;
use Illuminate\Http\Request;

class RatingController extends Controller
{
    public function __construct()
    {
        $this->middleware('auth');
        $this->middleware('admin');
    }

    public function index()
    {
        $ratings = Rating::with(['user', 'place'])->latest()->paginate(10);
        return view('admin.ratings.index', compact('ratings'));
    }
}
