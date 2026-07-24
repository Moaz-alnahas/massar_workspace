<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Place;
use App\Models\Province;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class PlaceController extends Controller
{
    public function __construct()
    {
        $this->middleware('auth');
        $this->middleware('admin');
    }

    public function index()
    {
        $places = Place::with('province')->latest()->paginate(10);
        $provinces = Province::all();
        
        return view('admin.places.index', compact('places', 'provinces'));
    }

    public function create()
    {
        $provinces = Province::all();
        return view('admin.places.create', compact('provinces'));
    }

    public function store(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'type' => 'required|in:restaurant,hotel',
            'description' => 'required|string',
            'images' => 'nullable|array',
            'images.*' => 'image|mimes:jpeg,png,jpg,gif|max:2048',
            'min_price' => 'required|numeric|min:0',
            'max_price' => 'required|numeric|min:0',
            'opening_time' => 'required|string',
            'closing_time' => 'required|string',
            'province_id' => 'required|exists:provinces,id',
        ]);

        $data = $request->only(['name', 'type', 'description', 'min_price', 'max_price', 'opening_time', 'closing_time', 'province_id']);

        // Handle multiple images
        if ($request->hasFile('images')) {
            $imagePaths = [];
            foreach ($request->file('images') as $image) {
                $path = $image->store('places', 'public');
                $imagePaths[] = $path;
            }
            $data['images'] = json_encode($imagePaths);
        }

        Place::create($data);

        return redirect()->route('admin.places.index')
            ->with('success', 'Place created successfully.');
    }

    public function edit(Place $place)
    {
        $provinces = Province::all();
        $place->images = $place->images ? json_decode($place->images, true) : [];
        
        return view('admin.places.edit', compact('place', 'provinces'));
    }

    public function update(Request $request, Place $place)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'type' => 'required|in:restaurant,hotel',
            'description' => 'required|string',
            'images' => 'nullable|array',
            'images.*' => 'image|mimes:jpeg,png,jpg,gif|max:2048',
            'min_price' => 'required|numeric|min:0',
            'max_price' => 'required|numeric|min:0',
            'opening_time' => 'required|string',
            'closing_time' => 'required|string',
            'province_id' => 'required|exists:provinces,id',
        ]);

        $data = $request->only(['name', 'type', 'description', 'min_price', 'max_price', 'opening_time', 'closing_time', 'province_id']);

        // Handle multiple images
        if ($request->hasFile('images')) {
            // Delete old images
            $oldImages = json_decode($place->images, true) ?? [];
            foreach ($oldImages as $oldImage) {
                Storage::disk('public')->delete($oldImage);
            }

            $imagePaths = [];
            foreach ($request->file('images') as $image) {
                $path = $image->store('places', 'public');
                $imagePaths[] = $path;
            }
            $data['images'] = json_encode($imagePaths);
        }

        $place->update($data);

        return redirect()->route('admin.places.index')
            ->with('success', 'Place updated successfully.');
    }

    public function destroy(Place $place)
    {
        // Delete images
        $images = json_decode($place->images, true) ?? [];
        foreach ($images as $image) {
            Storage::disk('public')->delete($image);
        }

        $place->delete();

        return redirect()->route('admin.places.index')
            ->with('success', 'Place deleted successfully.');
    }
}
