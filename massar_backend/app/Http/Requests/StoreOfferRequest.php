<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Foundation\Http\FormRequest;

class StoreOfferRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'title' => 'required|string|max:255',
            'description' => 'required|string|min:10',
            'image' => 'required|image|mimes:jpeg,png,jpg,gif|max:2048',
            'discount' => 'required|numeric|min:0|max:100',
            'price' => 'required|numeric|min:0',
            'province_id' => 'nullable|exists:provinces,id',
            'place_id' => 'nullable|exists:places,id',
        ];
    }

    public function messages(): array
    {
        return [
            'title.required' => 'Offer title is required.',
            'description.required' => 'Offer description is required.',
            'description.min' => 'Description must be at least 10 characters.',
            'image.required' => 'Offer image is required.',
            'image.image' => 'The file must be an image.',
            'image.mimes' => 'The image must be a jpeg, png, jpg, or gif file.',
            'image.max' => 'The image may not be greater than 2MB.',
            'discount.required' => 'Discount is required.',
            'discount.min' => 'Discount must be at least 0.',
            'discount.max' => 'Discount may not be greater than 100.',
            'price.required' => 'Price is required.',
            'price.min' => 'Price must be at least 0.',
            'province_id.exists' => 'Selected province does not exist.',
            'place_id.exists' => 'Selected place does not exist.',
        ];
    }

    public function withValidator($validator)
    {
        $validator->after(function ($validator) {
            $provinceId = $this->input('province_id');
            $placeId = $this->input('place_id');

            if (!$provinceId && !$placeId) {
                $validator->errors()->add('province_id', 'Offer must belong to either a province or a place.');
                $validator->errors()->add('place_id', 'Offer must belong to either a province or a place.');
            }

            if ($provinceId && $placeId) {
                $validator->errors()->add('province_id', 'Offer cannot belong to both province and place.');
                $validator->errors()->add('place_id', 'Offer cannot belong to both province and place.');
            }
        });
    }
}
