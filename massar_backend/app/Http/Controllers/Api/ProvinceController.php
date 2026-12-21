<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\OfferResource;
use App\Http\Resources\PlaceResource;
use App\Http\Resources\ProvinceResource;
use App\Models\Place;
use App\Models\Province;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class ProvinceController extends Controller
{
    use ApiResponse;

    public function index()
    {
        $provinces = Province::withCount(['places' => fn ($q) => $q->visible()])
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();
        
        return $this->successResponse(ProvinceResource::collection($provinces));
    }

    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:255|unique:provinces',
            'description' => 'required|string',
            'image' => 'required|image|mimes:jpeg,png,jpg,gif|max:2048',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $imagePath = $request->file('image')->store('provinces', 'public');

        $province = Province::create([
            'name' => $request->name,
            'description' => $request->description,
            'image' => $imagePath,
        ]);

        return $this->successResponse(new ProvinceResource($province), 'Province created successfully', 201);
    }

    /**
     * GET /api/provinces/{id}?places_limit=4
     * The city, a short preview of its best places (4 by default; the full
     * list is paged by places() below), its offers, and how many
     * restaurants and hotels it has.
     */
    public function show(Request $request, string $id)
    {
        $validator = Validator::make($request->all(), [
            'places_limit' => 'nullable|integer|min:0|max:100',
        ]);
        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        // Public route: read the Bearer token (if any) through Sanctum so
        // each place carries the signed-in user's is_favorite flag.
        $userId = $request->user('sanctum')?->id;
        $limit = (int) $request->input('places_limit', 4);

        $province = self::withVisibleCounts()
            ->with(['offers' => fn ($q) => $q->running()->latest()])
            ->find($id);

        if (!$province) {
            return $this->notFoundResponse('Province not found');
        }

        $places = $limit > 0
            ? self::placesQuery($province->id, $userId)->limit($limit)->get()
            : collect();

        $response = [
            'province' => new ProvinceResource($province),
            'places' => PlaceResource::collection($places),
            'offers' => OfferResource::collection($province->offers),
        ];

        return $this->successResponse($response);
    }

    /**
     * GET /api/provinces/{id}/places?category=&type=restaurant|landmark|hotel&q=&page=1&per_page=20
     * Every place of the city, a page at a time, best rated first (then
     * those with a phone number, then by name).
     */
    public function places(Request $request, string $id)
    {
        $validator = Validator::make($request->all(), [
            'category' => 'nullable|in:' . implode(',', array_keys(Place::CATEGORIES)),
            'type' => 'nullable|in:restaurant,landmark,hotel',
            'q' => 'nullable|string|max:100',
            'page' => 'nullable|integer|min:1',
            'per_page' => 'nullable|integer|min:1|max:50',
        ]);
        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $province = self::withVisibleCounts()->find($id);
        if (!$province) {
            return $this->notFoundResponse('Province not found');
        }

        $query = self::placesQuery($province->id, $request->user('sanctum')?->id);

        if ($request->filled('category')) {
            $query->where('category', $request->input('category'));
        }
        if ($request->filled('type')) {
            $query->where('type', $request->input('type'));
        }
        if ($request->filled('q')) {
            $query->matching($request->input('q'));
        }

        $perCategory = Place::visible()
            ->where('province_id', $province->id)
            ->whereNotNull('category')
            ->groupBy('category')
            ->selectRaw('category, count(*) as total')
            ->pluck('total', 'category');

        $page = $query->paginate((int) $request->input('per_page', 20));

        return $this->successResponse([
            'places' => PlaceResource::collection($page->items()),
            'meta' => [
                'current_page' => $page->currentPage(),
                'last_page' => $page->lastPage(),
                'per_page' => $page->perPage(),
                'total' => $page->total(),
            ],
            'counts' => [
                'all' => (int) $province->places_count,
                'restaurant' => (int) $province->restaurants_count,
                'hotel' => (int) $province->hotels_count,
                ...array_map(
                    fn ($category) => (int) ($perCategory[$category] ?? 0),
                    array_combine(array_keys(Place::CATEGORIES), array_keys(Place::CATEGORIES)),
                ),
            ],
        ]);
    }

    private static function withVisibleCounts()
    {
        $visible = fn ($q) => $q->visible();

        return Province::withCount(['places' => $visible, 'restaurants' => $visible, 'hotels' => $visible]);
    }

    /** A city's places with the user's flags, in the order the app shows them. */
    private static function placesQuery(int $provinceId, ?int $userId)
    {
        return Place::visible()
            ->where('province_id', $provinceId)
            ->withMyRating($userId)
            ->withExists([
                'favorites as is_favorite' => function ($q) use ($userId) {
                    $q->where('user_id', $userId ?? 0);
                },
            ])
            ->orderByDesc('rating')
            ->orderByDesc('ratings_count')
            ->orderByRaw("CASE WHEN phone IS NULL OR phone = '' THEN 1 ELSE 0 END")
            ->orderBy('name')
            ->orderBy('id');
    }

    public function update(Request $request, string $id)
    {
        $province = Province::find($id);

        if (!$province) {
            return $this->notFoundResponse('Province not found');
        }

        $validator = Validator::make($request->all(), [
            'name' => 'sometimes|string|max:255|unique:provinces,name,' . $id,
            'description' => 'sometimes|string',
            'image' => 'sometimes|image|mimes:jpeg,png,jpg,gif|max:2048',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $data = $request->only(['name', 'description']);

        if ($request->hasFile('image')) {
            $data['image'] = $request->file('image')->store('provinces', 'public');
        }

        $province->update($data);

        return $this->successResponse(new ProvinceResource($province), 'Province updated successfully');
    }

    public function destroy(string $id)
    {
        $province = Province::find($id);

        if (!$province) {
            return $this->notFoundResponse('Province not found');
        }

        $province->delete();

        return $this->successResponse(null, 'Province deleted successfully');
    }
}
