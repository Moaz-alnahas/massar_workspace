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
        $query = Place::with(['province', 'ratings']);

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

    public function show(string $id)
    {
        $place = Place::with(['province', 'ratings.user', 'offers'])->find($id);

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
