<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Rating;
use App\Models\Place;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class RatingController extends Controller
{
    use ApiResponse;

    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'place_id' => 'required|exists:places,id',
            'rating' => 'required|integer|min:1|max:5',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $user = $request->user();
        $place = Place::find($request->place_id);

        $existingRating = Rating::where('user_id', $user->id)
            ->where('place_id', $request->place_id)
            ->first();

        if ($existingRating) {
            $existingRating->rating = $request->rating;
            $existingRating->save();

            return $this->successResponse($existingRating, 'Rating updated successfully');
        }

        $rating = Rating::create([
            'user_id' => $user->id,
            'place_id' => $request->place_id,
            'rating' => $request->rating,
        ]);

        return $this->successResponse($rating, 'Rating created successfully', 201);
    }

    public function update(Request $request, string $id)
    {
        $rating = Rating::find($id);

        if (!$rating) {
            return $this->notFoundResponse('Rating not found');
        }

        if ($rating->user_id !== $request->user()->id) {
            return $this->forbiddenResponse('You can only update your own ratings');
        }

        $validator = Validator::make($request->all(), [
            'rating' => 'required|integer|min:1|max:5',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $rating->rating = $request->rating;
        $rating->save();

        return $this->successResponse($rating, 'Rating updated successfully');
    }

    public function destroy(Request $request, string $id)
    {
        $rating = Rating::find($id);

        if (!$rating) {
            return $this->notFoundResponse('Rating not found');
        }

        if ($rating->user_id !== $request->user()->id) {
            return $this->forbiddenResponse('You can only delete your own ratings');
        }

        $rating->delete();

        return $this->successResponse(null, 'Rating deleted successfully');
    }

    public function userRatings(Request $request)
    {
        $ratings = Rating::where('user_id', $request->user()->id)
            ->with('place')
            ->latest()
            ->paginate(15);

        return $this->successResponse($ratings);
    }

    public function placeRatings(string $placeId)
    {
        $place = Place::find($placeId);

        if (!$place) {
            return $this->notFoundResponse('Place not found');
        }

        $ratings = Rating::where('place_id', $placeId)
            ->with('user')
            ->latest()
            ->paginate(15);

        return $this->successResponse($ratings);
    }
}
