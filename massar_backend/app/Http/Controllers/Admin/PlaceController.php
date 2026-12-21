<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Place;
use App\Models\Province;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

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

        if ($request->filled('category')) {
            $query->where('category', $request->input('category'));
        }
        if ($request->filled('visible')) {
            $query->where('is_visible', $request->boolean('visible'));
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
        $missingPhones = Place::visible()->where(fn ($q) => $q->whereNull('phone')->orWhere('phone', ''))->count();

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
        $data = $this->validated($request);

        // Place::images is cast to an array, so pass a plain array (encoding it
        // here would store it twice-encoded). The column has no default, so a
        // place without photos still needs an empty list.
        $data['images'] = [
            ...$this->imageLinks($request),
            ...($request->hasFile('images') ? $this->storeImages($request) : []),
        ];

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
        $data = $this->validated($request);

        // Links come from their own box; files stay until new ones are uploaded.
        [$links, $files] = collect($place->images)->partition(Place::isImageLink(...))->all();
        if ($request->has('image_links')) {
            $links = $this->imageLinks($request);
        }
        if ($request->hasFile('images')) {
            // Save the new files first, so a failed upload keeps the old images.
            $newImages = $this->storeImages($request);

            Storage::disk('public')->delete($files->all());

            $files = $newImages;
        }
        $data['images'] = [...$links, ...$files];

        $place->update($data);

        return redirect()->route('admin.places.index')
            ->with('success', 'Place updated successfully.');
    }

    public function destroy(Place $place)
    {
        Storage::disk('public')->delete(array_filter($place->images, fn ($path) => !Place::isImageLink($path)));

        $place->delete();

        return redirect()->route('admin.places.index')
            ->with('success', 'Place deleted successfully.');
    }

    /** The form's fields, checked and ready to save (photos aside). */
    private function validated(Request $request): array
    {
        $data = $request->validate([
            'name' => 'required|string|max:255',
            'name_en' => 'nullable|string|max:255',
            'category' => ['required', Rule::in(array_keys(Place::CATEGORIES))],
            'province_id' => 'required|exists:provinces,id',
            'description' => 'required|string',
            'description_en' => 'nullable|string',
            'short_description' => 'nullable|string|max:255',
            'short_description_en' => 'nullable|string|max:255',
            'era' => 'nullable|string|max:255',
            'era_en' => 'nullable|string|max:255',
            'best_time_to_visit' => 'nullable|string|max:255',
            'best_time_to_visit_en' => 'nullable|string|max:255',
            'highlights' => 'nullable|string|max:2000',
            'highlights_en' => 'nullable|string|max:2000',
            'address' => 'nullable|string|max:255',
            'address_en' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:30',
            'latitude' => 'nullable|numeric|between:-90,90|required_with:longitude',
            'longitude' => 'nullable|numeric|between:-180,180|required_with:latitude',
            'min_price' => 'nullable|numeric|min:0',
            'max_price' => 'nullable|numeric|min:0',
            'price_label' => ['nullable', Rule::in(Place::PRICE_LABELS)],
            'opening_time' => 'nullable|string',
            'closing_time' => 'nullable|string',
            'hours_label' => ['nullable', Rule::in(Place::HOURS_LABELS)],
            'is_visible' => 'sometimes|boolean',
            'image_links' => ['nullable', 'string', 'max:5000', function ($attribute, $value, $fail) {
                foreach (self::lines($value) as $link) {
                    // Phones refuse plain http pictures.
                    if (!str_starts_with($link, 'https://') || !filter_var($link, FILTER_VALIDATE_URL)) {
                        $fail("Not a photo link (it must start with https://): {$link}");
                    }
                }
            }],
            'images' => 'nullable|array',
            'images.*' => 'image|mimes:jpeg,png,jpg,gif|max:2048',
        ]);
        unset($data['images'], $data['image_links']);

        // One highlight per line.
        foreach (['highlights', 'highlights_en'] as $field) {
            if (array_key_exists($field, $data)) {
                $data[$field] = self::lines($data[$field]);
            }
        }

        return $data;
    }

    /** @return list<string> the non-empty lines of a text box */
    private static function lines(?string $text): array
    {
        return array_values(array_filter(array_map('trim', preg_split('/\R/u', (string) $text)), 'strlen'));
    }

    /** @return list<string> */
    private function imageLinks(Request $request): array
    {
        return self::lines($request->input('image_links'));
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
