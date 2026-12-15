<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Place;
use App\Models\Rating;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

/**
 * The signed-in user's stars for one place:
 *   POST|PUT /api/places/{id}/rating  {rating: 1-5, comment?: string}
 *   DELETE   /api/places/{id}/rating
 * One rating per user per place (POST and PUT both create or replace it).
 * Every answer carries the place's new average and count, so the app can
 * show them without reloading the place.
 */
class PlaceRatingController extends Controller
{
    use ApiResponse;

    public function upsert(Request $request, string $id): JsonResponse
    {
        $place = Place::find($id);
        if (!$place) {
            return $this->notFoundResponse('Place not found');
        }

        $user = $request->user();
        if ($user->provider === 'guest') {
            return $this->forbiddenResponse('Please sign in to rate places.');
        }

        $validator = Validator::make($request->all(), [
            'rating' => 'required|integer|min:1|max:5',
            'comment' => 'nullable|string|max:500',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $comment = trim((string) $request->input('comment', ''));

        $rating = Rating::updateOrCreate(
            ['user_id' => $user->id, 'place_id' => $place->id],
            ['rating' => (int) $request->rating, 'comment' => $comment === '' ? null : $comment],
        );

        $status = $rating->wasRecentlyCreated ? 201 : 200;
        $message = $rating->wasRecentlyCreated ? 'Rating saved' : 'Rating updated';

        return $this->successResponse($this->summary($place->fresh(), $rating), $message, $status);
    }

    public function destroy(Request $request, string $id): JsonResponse
    {
        $place = Place::find($id);
        if (!$place) {
            return $this->notFoundResponse('Place not found');
        }

        Rating::where('user_id', $request->user()->id)
            ->where('place_id', $place->id)
            ->first()
            ?->delete(); // the model event refreshes the place's average

        return $this->successResponse($this->summary($place->fresh(), null), 'Rating removed');
    }

    private function summary(Place $place, ?Rating $mine): array
    {
        return [
            'place_id' => $place->id,
            'rating_avg' => (float) $place->rating,
            'ratings_count' => (int) $place->ratings_count,
            'my_rating' => $mine?->rating,
            'my_comment' => $mine?->comment,
        ];
    }
}
