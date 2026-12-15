<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Foundation\Http\FormRequest;

class StorePlaceRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => 'required|string|max:255',
            'type' => 'required|in:restaurant,hotel',
            'description' => 'required|string|min:20',
            'phone' => 'nullable|string|max:30',
            'latitude' => 'nullable|numeric|between:-90,90|required_with:longitude',
            'longitude' => 'nullable|numeric|between:-180,180|required_with:latitude',
            'images' => 'required|array|min:1',
            'images.*' => 'image|mimes:jpeg,png,jpg,gif|max:2048',
            'min_price' => 'required|numeric|min:0',
            'max_price' => 'required|numeric|min:0|gte:min_price',
            'opening_time' => 'required|date_format:H:i',
            'closing_time' => 'required|date_format:H:i|after:opening_time',
            'province_id' => 'required|exists:provinces,id',
        ];
    }

    public function messages(): array
    {
        return [
            'name.required' => 'Place name is required.',
            'type.required' => 'Place type is required.',
            'type.in' => 'Place type must be either restaurant or hotel.',
            'description.required' => 'Description is required.',
            'description.min' => 'Description must be at least 20 characters.',
            'phone.max' => 'The phone number may not be longer than 30 characters.',
            'latitude.between' => 'Latitude must be between -90 and 90.',
            'longitude.between' => 'Longitude must be between -180 and 180.',
            'images.required' => 'At least one image is required.',
            'images.min' => 'At least one image is required.',
            'images.*.image' => 'All files must be images.',
            'images.*.mimes' => 'Images must be jpeg, png, jpg, or gif files.',
            'images.*.max' => 'Images may not be greater than 2MB each.',
            'min_price.required' => 'Minimum price is required.',
            'max_price.required' => 'Maximum price is required.',
            'max_price.gte' => 'Maximum price must be greater than or equal to minimum price.',
            'opening_time.required' => 'Opening time is required.',
            'closing_time.required' => 'Closing time is required.',
            'closing_time.after' => 'Closing time must be after opening time.',
            'province_id.required' => 'Province is required.',
            'province_id.exists' => 'Selected province does not exist.',
        ];
    }
}
