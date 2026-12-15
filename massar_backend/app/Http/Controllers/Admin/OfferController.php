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

    /**
     * Display all offers.
     */
    public function index()
    {
        $offers = Offer::with(['province', 'place'])
            ->latest()
            ->paginate(10);

        return view('admin.offers.index', compact('offers'));
    }

    /**
     * Show create offer form.
     */
    public function create()
    {
        $provinces = Province::orderBy('name')->get();

        $places = Place::with('province')
            ->orderBy('name')
            ->get();

        return view('admin.offers.create', compact(
            'provinces',
            'places'
        ));
    }

    /**
     * Store a new offer.
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'title' => 'required|string|max:255',

            'description' => 'required|string',

            'image' => 'nullable|image|mimes:jpeg,png,jpg,gif|max:2048',

            'discount' => 'required|numeric|min:0|max:100',

            'price' => 'required|numeric|min:0',

            'province_id' => 'nullable|exists:provinces,id',

            'place_id' => 'nullable|exists:places,id',
        ]);

        /*
         * An offer must belong to either:
         *
         * 1. A province
         * OR
         * 2. A place
         *
         * It cannot belong to neither.
         */
        if (!$request->province_id && !$request->place_id) {

            return back()
                ->withErrors([
                    'relation' => 'Please select a province or a place.'
                ])
                ->withInput();
        }

        /*
         * If a Place is selected:
         *
         * The Offer belongs to the Place only.
         *
         * We do NOT store province_id because
         * the Place already belongs to a Province.
         */
        if ($request->place_id) {

            $place = Place::findOrFail($request->place_id);

            $data = [
                'title' => $validated['title'],
                'description' => $validated['description'],
                'discount' => $validated['discount'],
                'price' => $validated['price'],

                'province_id' => null,

                'place_id' => $place->id,
            ];

        } else {

            /*
             * General Province Offer.
             */
            $data = [
                'title' => $validated['title'],
                'description' => $validated['description'],
                'discount' => $validated['discount'],
                'price' => $validated['price'],

                'province_id' => $validated['province_id'],

                'place_id' => null,
            ];
        }

        /*
         * Upload image.
         */
        if ($request->hasFile('image')) {

            $image = $request->file('image');

            $path = $image->store('offers', 'public');

            $data['image'] = $path;
        }

        Offer::create($data);

        return redirect()
            ->route('admin.offers.index')
            ->with('success', 'Offer created successfully.');
    }

    /**
     * Show edit offer form.
     */
    public function edit(Offer $offer)
    {
        $provinces = Province::orderBy('name')->get();

        $places = Place::with('province')
            ->orderBy('name')
            ->get();

        /*
         * Determine which province should be selected.
         *
         * For a Province Offer:
         *     $offer->province_id
         *
         * For a Place Offer:
         *     $offer->place->province_id
         */
        $selectedProvinceId = $offer->province_id;

        if ($offer->place_id && $offer->place) {

            $selectedProvinceId = $offer->place->province_id;
        }

        return view('admin.offers.edit', compact(
            'offer',
            'provinces',
            'places',
            'selectedProvinceId'
        ));
    }

    /**
     * Update an existing offer.
     */
    public function update(Request $request, Offer $offer)
    {
        $validated = $request->validate([
            'title' => 'required|string|max:255',

            'description' => 'required|string',

            'image' => 'nullable|image|mimes:jpeg,png,jpg,gif|max:2048',

            'discount' => 'required|numeric|min:0|max:100',

            'price' => 'required|numeric|min:0',

            'province_id' => 'nullable|exists:provinces,id',

            'place_id' => 'nullable|exists:places,id',
        ]);

        /*
         * Must have a Province or Place.
         */
        if (!$request->province_id && !$request->place_id) {

            return back()
                ->withErrors([
                    'relation' => 'Please select a province or a place.'
                ])
                ->withInput();
        }

        /*
         * If Place selected:
         *
         * Offer belongs ONLY to Place.
         */
        if ($request->place_id) {

            $place = Place::findOrFail($request->place_id);

            $data = [
                'title' => $validated['title'],
                'description' => $validated['description'],
                'discount' => $validated['discount'],
                'price' => $validated['price'],

                'province_id' => null,

                'place_id' => $place->id,
            ];

        } else {

            /*
             * General Province Offer.
             */
            $data = [
                'title' => $validated['title'],
                'description' => $validated['description'],
                'discount' => $validated['discount'],
                'price' => $validated['price'],

                'province_id' => $validated['province_id'],

                'place_id' => null,
            ];
        }

        /*
         * New image uploaded.
         */
        if ($request->hasFile('image')) {

            /*
             * Delete old image.
             */
            if ($offer->image) {

                Storage::disk('public')
                    ->delete($offer->image);
            }

            /*
             * Store new image.
             */
            $image = $request->file('image');

            $path = $image->store('offers', 'public');

            $data['image'] = $path;
        }

        $offer->update($data);

        return redirect()
            ->route('admin.offers.index')
            ->with('success', 'Offer updated successfully.');
    }

    /**
     * Delete an offer.
     */
    public function destroy(Offer $offer)
    {
        /*
         * Delete image.
         */
        if ($offer->image) {

            Storage::disk('public')
                ->delete($offer->image);
        }

        /*
         * Delete offer.
         */
        $offer->delete();

        return redirect()
            ->route('admin.offers.index')
            ->with('success', 'Offer deleted successfully.');
    }
}