<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PlaceResource;
use App\Http\Resources\ProvinceResource;
use App\Models\Province;
use App\Traits\ApiResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class ProvinceController extends Controller
{
    use ApiResponse;

    public function index()
    {
        $provinces = Province::withCount('places')->get();
        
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

    public function show(string $id)
    {
        $province = Province::with(['places' => function($query) {
            $query->withCount('ratings')->orderBy('rating', 'desc');
        }, 'offers'])->find($id);

        if (!$province) {
            return $this->notFoundResponse('Province not found');
        }

        $response = [
            'province' => new ProvinceResource($province),
            'places' => PlaceResource::collection($province->places),
            'offers' => $province->offers,
        ];

        return $this->successResponse($response);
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
