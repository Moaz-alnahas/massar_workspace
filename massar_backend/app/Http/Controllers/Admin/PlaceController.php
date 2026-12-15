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

    public function index(Request $request)
    {
        $query = Place::with('province');

        if ($request->filled('type')) {
            $query->where('type', $request->input('type'));
        }
        if ($request->filled('province_id')) {
            $query->where('province_id', $request->input('province_id'));
        }
        // "Without phone" lists what still needs a number.
        if ($request->input('phone') === 'missing') {
            $query->where(fn ($q) => $q->whereNull('phone')->orWhere('phone', ''));
        } elseif ($request->input('phone') === 'has') {
            $query->whereNotNull('phone')->where('phone', '!=', '');
        }
        if ($request->filled('search')) {
            $term = '%' . addcslashes(trim($request->input('search')), '%_\\') . '%';
            $query->where(function ($q) use ($term) {
                $q->where('name', 'like', $term)
                    ->orWhere('name_en', 'like', $term)
                    ->orWhere('phone', 'like', $term)
                    ->orWhere('address', 'like', $term);
            });
        }

        $places = $query->latest()->paginate(20)->withQueryString();
        $provinces = Province::orderBy('name')->get();
        $missingPhones = Place::where(fn ($q) => $q->whereNull('phone')->orWhere('phone', ''))->count();

        return view('admin.places.index', compact('places', 'provinces', 'missingPhones'));
    }

    /**
     * PATCH /admin/places/{place}/phone: the quick phone edit on the list.
     * An empty value removes the number.
     */
    public function updatePhone(Request $request, Place $place)
    {
        $request->validate([
            'phone' => ['nullable', 'string', 'max:30', 'regex:/^[0-9+()\s\-]*$/'],
        ]);

        $phone = trim((string) $request->input('phone'));
        $place->update(['phone' => $phone === '' ? null : $phone]);

        return back()->with('success', $phone === ''
            ? "Phone removed from {$place->name}."
            : "Phone saved for {$place->name}.");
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
            'name_en' => 'nullable|string|max:255',
            'description_en' => 'nullable|string',
            'address' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:30',
            'latitude' => 'nullable|numeric|between:-90,90|required_with:longitude',
            'longitude' => 'nullable|numeric|between:-180,180|required_with:latitude',
            'images' => 'nullable|array',
            'images.*' => 'image|mimes:jpeg,png,jpg,gif|max:2048',
            'min_price' => 'nullable|numeric|min:0',
            'max_price' => 'nullable|numeric|min:0',
            'opening_time' => 'nullable|string',
            'closing_time' => 'nullable|string',
            'province_id' => 'required|exists:provinces,id',
        ]);

        $data = $request->only(['name', 'name_en', 'type', 'description', 'description_en', 'address', 'phone', 'latitude', 'longitude', 'min_price', 'max_price', 'opening_time', 'closing_time', 'province_id']);

        // Place::images is cast to an array, so pass a plain array (encoding it
        // here would store it twice-encoded). The column has no default, so a
        // place without photos still needs an empty list.
        $data['images'] = $request->hasFile('images')
            ? $this->storeImages($request)
            : [];

        Place::create($data);

        return redirect()->route('admin.places.index')
            ->with('success', 'Place created successfully.');
    }

    public function edit(Place $place)
    {
        $provinces = Province::all();
        return view('admin.places.edit', compact('place', 'provinces'));
    }

    public function update(Request $request, Place $place)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'type' => 'required|in:restaurant,hotel',
            'description' => 'required|string',
            'name_en' => 'nullable|string|max:255',
            'description_en' => 'nullable|string',
            'address' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:30',
            'latitude' => 'nullable|numeric|between:-90,90|required_with:longitude',
            'longitude' => 'nullable|numeric|between:-180,180|required_with:latitude',
            'images' => 'nullable|array',
            'images.*' => 'image|mimes:jpeg,png,jpg,gif|max:2048',
            'min_price' => 'nullable|numeric|min:0',
            'max_price' => 'nullable|numeric|min:0',
            'opening_time' => 'nullable|string',
            'closing_time' => 'nullable|string',
            'province_id' => 'required|exists:provinces,id',
        ]);

        $data = $request->only(['name', 'name_en', 'type', 'description', 'description_en', 'address', 'phone', 'latitude', 'longitude', 'min_price', 'max_price', 'opening_time', 'closing_time', 'province_id']);

        // Handle multiple images
        if ($request->hasFile('images')) {
            // Save the new files first, so a failed upload keeps the old images.
            $newImages = $this->storeImages($request);

            Storage::disk('public')->delete($place->images);

            $data['images'] = $newImages;
        }

        $place->update($data);

        return redirect()->route('admin.places.index')
            ->with('success', 'Place updated successfully.');
    }

    public function destroy(Place $place)
    {
        Storage::disk('public')->delete($place->images);

        $place->delete();

        return redirect()->route('admin.places.index')
            ->with('success', 'Place deleted successfully.');
    }

    /**
     * Stores the uploaded "images[]" files and returns their paths on the
     * public disk.
     *
     * @return array<int, string>
     */
    private function storeImages(Request $request): array
    {
        $paths = [];

        foreach ($request->file('images') as $image) {
            $paths[] = $image->store('places', 'public');
        }

        return $paths;
    }
}
