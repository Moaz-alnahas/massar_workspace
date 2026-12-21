<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PlaceResource;
use App\Models\Favorite;
use App\Models\Place;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class FavoriteController extends Controller
{
    use ApiResponse;

    public function index(Request $request)
    {
        $perPage = min(max((int) $request->query('per_page', 15), 1), 100);

        $favorites = Favorite::where('user_id', $request->user()->id)
            ->whereHas('place', fn ($q) => $q->visible())
            ->with('place.province')
            ->latest()
            ->paginate($perPage);

        $places = $favorites->getCollection()->map(function ($favorite) {
            // Everything in this list is a favorite of this user.
            $favorite->place->setAttribute('is_favorite', true);
            return new PlaceResource($favorite->place);
        })->values();

        return $this->successResponse([
            'data' => $places,
            'pagination' => [
                'current_page' => $favorites->currentPage(),
                'last_page' => $favorites->lastPage(),
                'per_page' => $favorites->perPage(),
                'total' => $favorites->total(),
            ]
        ]);
    }

    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'place_id' => 'required|exists:places,id',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $user = $request->user();
        $place = Place::find($request->place_id);

        $existingFavorite = Favorite::where('user_id', $user->id)
            ->where('place_id', $request->place_id)
            ->first();

        if ($existingFavorite) {
            return $this->errorResponse('Place already in favorites', 409);
        }

        $favorite = Favorite::create([
            'user_id' => $user->id,
            'place_id' => $request->place_id,
        ]);

        return $this->successResponse(new PlaceResource($place), 'Place added to favorites', 201);
    }

    public function destroy(Request $request, string $id)
    {
        $user = $request->user();
        
        $favorite = Favorite::where('user_id', $user->id)
            ->where('place_id', $id)
            ->first();

        if (!$favorite) {
            return $this->notFoundResponse('Favorite not found');
        }

        $favorite->delete();

        return $this->successResponse(null, 'Place removed from favorites');
    }

    public function checkFavorite(Request $request, string $placeId)
    {
        $isFavorite = Favorite::where('user_id', $request->user()->id)
            ->where('place_id', $placeId)
            ->exists();

        return $this->successResponse([
            'is_favorite' => $isFavorite
        ]);
    }

    public function toggleFavorite(Request $request, string $placeId)
    {
        $user = $request->user();
        $place = Place::find($placeId);

        if (!$place) {
            return $this->notFoundResponse('Place not found');
        }

        $favorite = Favorite::where('user_id', $user->id)
            ->where('place_id', $placeId)
            ->first();

        if ($favorite) {
            $favorite->delete();
            $message = 'Place removed from favorites';
            $isFavorite = false;
        } else {
            Favorite::create([
                'user_id' => $user->id,
                'place_id' => $placeId,
            ]);
            $message = 'Place added to favorites';
            $isFavorite = true;
        }

        return $this->successResponse([
            'is_favorite' => $isFavorite
        ], $message);
    }
}
