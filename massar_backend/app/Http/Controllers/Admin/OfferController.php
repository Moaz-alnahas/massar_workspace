<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Offer;
use App\Models\Province;
use App\Models\Place;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class OfferController extends Controller
{
    public function __construct()
    {
        $this->middleware('auth');
        $this->middleware('admin');
    }

    public function index()
    {
        $offers = Offer::with(['province', 'place'])->latest()->paginate(10);
        return view('admin.offers.index', compact('offers'));
    }

    public function create()
    {
        $provinces = Province::all();
        $places = Place::all();
        return view('admin.offers.create', compact('provinces', 'places'));
    }

    public function store(Request $request)
    {
        $request->validate([
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'image' => 'nullable|image|mimes:jpeg,png,jpg,gif|max:2048',
            'discount' => 'required|numeric|min:0|max:100',
            'price' => 'required|numeric|min:0',
            'province_id' => 'nullable|exists:provinces,id',
            'place_id' => 'nullable|exists:places,id',
        ]);

        // Validate that only one relation is selected
        if ($request->province_id && $request->place_id) {
            return back()->withErrors(['relation' => 'Please select either a province OR a place, not both.'])->withInput();
        }

        if (!$request->province_id && !$request->place_id) {
            return back()->withErrors(['relation' => 'Please select either a province or a place.'])->withInput();
        }

        $data = $request->only(['title', 'description', 'discount', 'price', 'province_id', 'place_id']);

        if ($request->hasFile('image')) {
            $image = $request->file('image');
            $path = $image->store('offers', 'public');
            $data['image'] = $path;
        }

        Offer::create($data);

        return redirect()->route('admin.offers.index')
            ->with('success', 'Offer created successfully.');
    }

    public function edit(Offer $offer)
    {
        $provinces = Province::all();
        $places = Place::all();
        return view('admin.offers.edit', compact('offer', 'provinces', 'places'));
    }

    public function update(Request $request, Offer $offer)
    {
        $request->validate([
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'image' => 'nullable|image|mimes:jpeg,png,jpg,gif|max:2048',
            'discount' => 'required|numeric|min:0|max:100',
            'price' => 'required|numeric|min:0',
            'province_id' => 'nullable|exists:provinces,id',
            'place_id' => 'nullable|exists:places,id',
        ]);

        // Validate that only one relation is selected
        if ($request->province_id && $request->place_id) {
            return back()->withErrors(['relation' => 'Please select either a province OR a place, not both.'])->withInput();
        }

        if (!$request->province_id && !$request->place_id) {
            return back()->withErrors(['relation' => 'Please select either a province or a place.'])->withInput();
        }

        $data = $request->only(['title', 'description', 'discount', 'price', 'province_id', 'place_id']);

        if ($request->hasFile('image')) {
            // Delete old image
            if ($offer->image) {
                Storage::disk('public')->delete($offer->image);
            }

            $image = $request->file('image');
            $path = $image->store('offers', 'public');
            $data['image'] = $path;
        }

        $offer->update($data);

        return redirect()->route('admin.offers.index')
            ->with('success', 'Offer updated successfully.');
    }

    public function destroy(Offer $offer)
    {
        // Delete image if exists
        if ($offer->image) {
            Storage::disk('public')->delete($offer->image);
        }

        $offer->delete();

        return redirect()->route('admin.offers.index')
            ->with('success', 'Offer deleted successfully.');
    }
}
