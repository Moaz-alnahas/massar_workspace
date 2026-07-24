<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

class PlaceResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $images = [];
        if ($this->images && is_array($this->images)) {
            foreach ($this->images as $image) {
                $images[] = Storage::disk('public')->url($image);
            }
        }

        return [
            'id' => $this->id,
            'name' => $this->name,
            'type' => $this->type,
            'description' => $this->description,
            'images' => $images,
            'min_price' => $this->min_price,
            'max_price' => $this->max_price,
            'opening_time' => $this->opening_time,
            'closing_time' => $this->closing_time,
            'rating' => (float) $this->rating,
            'province' => new ProvinceResource($this->whenLoaded('province')),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
