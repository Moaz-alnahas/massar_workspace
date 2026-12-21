<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\OfferResource;
use App\Models\Offer;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class OfferController extends Controller
{
    use ApiResponse;

    public function index(Request $request)
    {
        $query = Offer::running()->with(['province', 'place']);

        if ($request->has('province_id')) {
            $query->where('province_id', $request->province_id);
        }

        if ($request->has('place_id')) {
            $query->where('place_id', $request->place_id);
        }

        $offers = $query->latest()->paginate(15);

        return $this->successResponse(OfferResource::collection($offers));
    }

    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'title' => 'required|string|max:255',
            'description' => 'required|string',
            'image' => 'required|image|mimes:jpeg,png,jpg,gif|max:2048',
            'discount' => 'required|numeric|min:0|max:100',
            'price' => 'required|numeric|min:0',
            'province_id' => 'nullable|exists:provinces,id',
            'place_id' => 'nullable|exists:places,id',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        if (!$request->province_id && !$request->place_id) {
            return $this->errorResponse('Offer must belong to either a province or a place', 400);
        }

        if ($request->province_id && $request->place_id) {
            return $this->errorResponse('Offer cannot belong to both province and place', 400);
        }

        $imagePath = $request->file('image')->store('offers', 'public');

        $offer = Offer::create([
            'title' => $request->title,
            'description' => $request->description,
            'image' => $imagePath,
            'discount' => $request->discount,
            'price' => $request->price,
            'province_id' => $request->province_id,
            'place_id' => $request->place_id,
        ]);

        return $this->successResponse(new OfferResource($offer), 'Offer created successfully', 201);
    }

    public function show(string $id)
    {
        $offer = Offer::with(['province', 'place'])->find($id);

        if (!$offer) {
            return $this->notFoundResponse('Offer not found');
        }

        return $this->successResponse(new OfferResource($offer));
    }

    public function update(Request $request, string $id)
    {
        $offer = Offer::find($id);

        if (!$offer) {
            return $this->notFoundResponse('Offer not found');
        }

        $validator = Validator::make($request->all(), [
            'title' => 'sometimes|string|max:255',
            'description' => 'sometimes|string',
            'image' => 'sometimes|image|mimes:jpeg,png,jpg,gif|max:2048',
            'discount' => 'sometimes|numeric|min:0|max:100',
            'price' => 'sometimes|numeric|min:0',
            'province_id' => 'nullable|exists:provinces,id',
            'place_id' => 'nullable|exists:places,id',
        ]);

        if ($validator->fails()) {
            return $this->validationErrorResponse($validator->errors());
        }

        $data = $request->except(['province_id', 'place_id']);

        if ($request->hasFile('image')) {
            $data['image'] = $request->file('image')->store('offers', 'public');
        }

        if ($request->has('province_id') || $request->has('place_id')) {
            $provinceId = $request->province_id ?? $offer->province_id;
            $placeId = $request->place_id ?? $offer->place_id;

            if (!$provinceId && !$placeId) {
                return $this->errorResponse('Offer must belong to either a province or a place', 400);
            }

            if ($provinceId && $placeId) {
                return $this->errorResponse('Offer cannot belong to both province and place', 400);
            }

            $data['province_id'] = $provinceId;
            $data['place_id'] = $placeId;
        }

        $offer->update($data);

        return $this->successResponse(new OfferResource($offer), 'Offer updated successfully');
    }

    public function destroy(string $id)
    {
        $offer = Offer::find($id);

        if (!$offer) {
            return $this->notFoundResponse('Offer not found');
        }

        $offer->delete();

        return $this->successResponse(null, 'Offer deleted successfully');
    }
}
