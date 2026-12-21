<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PlaceResource;
use App\Models\Place;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class PlaceController extends Controller
{
    use ApiResponse;
    public function index(Request $request)
    {
        // Public route: read the Bearer token (if any) through Sanctum so
        // signed-in users get their own is_favorite flags.
        $userId = $request->user('sanctum')?->id;

        $query = Place::visible()
            ->with(['province'])
            ->withMyRating($userId)
            ->withExists([
                'favorites as is_favorite' => function ($query) use ($userId) {
                    $query->where('user_id', $userId ?? 0);
                }
            ]);

        if ($request->has('province_id')) {
            $query->where('province_id', $request->province_id);
        }

        if ($request->has('type')) {
            $query->where('type', $request->type);
        }

        if ($request->has('min_rating')) {
            $query->where('rating', '>=', $request->min_rating);
        }

        $places = $query->paginate(15);

        return $this->successResponse($places);
    }

    /**
     * GET /api/places/top-rated?type=restaurant|landmark&limit=10&min_ratings=0
     * Highest average first, then the most rated. With min_ratings=0 (the
     * default) places nobody rated yet fill the list after the rated ones.
     */
    public function topRated(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'type' => 'nullable|in:restaurant,landmark,hotel',
            'limit' => 'nullable|integer|min:1|max:30',
            'min_ratings' => 'nullable|integer|min:0|max:1000',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $userId = $request->user('sanctum')?->id;

        $places = Place::visible()
            ->with('province')
            ->withMyRating($userId)
            ->withExists([
                'favorites as is_favorite' => fn ($q) => $q->where('user_id', $userId ?? 0),
            ])
            ->when($request->filled('type'), fn ($q) => $q->where('type', $request->type))
            ->where('ratings_count', '>=', (int) $request->input('min_ratings', 0))
            ->orderByDesc('rating')
            ->orderByDesc('ratings_count')
            // among equals, places people can call or find on a map first
            ->orderByRaw('CASE WHEN phone IS NULL OR phone = \'\' THEN 1 ELSE 0 END')
            ->orderByRaw('CASE WHEN latitude IS NULL THEN 1 ELSE 0 END')
            ->orderBy('id')
            ->limit((int) $request->input('limit', 10))
            ->get();

        return $this->successResponse(PlaceResource::collection($places));
    }

    public function show(Request $request, string $id)
    {
        // Public route: read the Bearer token (if any) through Sanctum so
        // signed-in users get their own is_favorite flags.
        $userId = $request->user('sanctum')?->id;

        $place = Place::visible()->withMyRating($userId)->with([
            'province',
            'offers' => fn ($query) => $query->running()->latest(),
        ])
        ->withExists([
            'favorites as is_favorite' => function ($query) use ($userId) {
                $query->where('user_id', $userId ?? 0);
            }
        ])
        ->find($id);

        if (!$place) {
            return $this->notFoundResponse('Place not found');
        }

        return $this->successResponse(new PlaceResource($place));
    }

    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name' => 'required|string|max:255',
            'type' => 'required|in:restaurant,hotel',
            'description' => 'required|string',
            'phone' => 'nullable|string|max:30',
            'latitude' => 'nullable|numeric|between:-90,90|required_with:longitude',
            'longitude' => 'nullable|numeric|between:-180,180|required_with:latitude',
            'images' => 'required|array',
            'images.*' => 'image|mimes:jpeg,png,jpg,gif|max:2048',
            'min_price' => 'required|numeric|min:0',
            'max_price' => 'required|numeric|min:0',
            'opening_time' => 'required|date_format:H:i',
            'closing_time' => 'required|date_format:H:i',
            'province_id' => 'required|exists:provinces,id',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $imagePaths = [];
        if ($request->hasFile('images')) {
            foreach ($request->file('images') as $image) {
                $imagePaths[] = $image->store('places', 'public');
            }
        }

        $place = Place::create([
            'name' => $request->name,
            'type' => $request->type,
            'description' => $request->description,
            'phone' => $request->phone,
            'latitude' => $request->latitude,
            'longitude' => $request->longitude,
            'images' => $imagePaths,
            'min_price' => $request->min_price,
            'max_price' => $request->max_price,
            'opening_time' => $request->opening_time,
            'closing_time' => $request->closing_time,
            'province_id' => $request->province_id,
        ]);

        return $this->successResponse(new PlaceResource($place), 'Place created successfully', 201);
    }

    public function update(Request $request, string $id)
    {
        $place = Place::find($id);

        if (!$place) {
            return $this->notFoundResponse('Place not found');
        }

        $validator = Validator::make($request->all(), [
            'name' => 'sometimes|string|max:255',
            'type' => 'sometimes|in:restaurant,hotel',
            'description' => 'sometimes|string',
            'phone' => 'nullable|string|max:30',
            'latitude' => 'nullable|numeric|between:-90,90|required_with:longitude',
            'longitude' => 'nullable|numeric|between:-180,180|required_with:latitude',
            'images' => 'sometimes|array',
            'images.*' => 'image|mimes:jpeg,png,jpg,gif|max:2048',
            'min_price' => 'sometimes|numeric|min:0',
            'max_price' => 'sometimes|numeric|min:0',
            'opening_time' => 'sometimes|date_format:H:i',
            'closing_time' => 'sometimes|date_format:H:i',
            'province_id' => 'sometimes|exists:provinces,id',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $data = $request->except('images');

        if ($request->hasFile('images')) {
            $imagePaths = [];
            foreach ($request->file('images') as $image) {
                $imagePaths[] = $image->store('places', 'public');
            }
            $data['images'] = $imagePaths;
        }

        $place->update($data);

        return $this->successResponse(new PlaceResource($place), 'Place updated successfully');
    }

    public function destroy(string $id)
    {
        $place = Place::find($id);

        if (!$place) {
            return $this->notFoundResponse('Place not found');
        }

        $place->delete();

        return $this->successResponse(null, 'Place deleted successfully');
    }
}
