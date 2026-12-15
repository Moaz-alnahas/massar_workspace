<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OfferResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'description' => $this->description,
            'image' => $this->image ? '/storage/' . $this->image : null,
            // discount is a percentage of price; final_price is what the
            // customer pays with the offer.
            'discount' => (float) $this->discount,
            'price' => (float) $this->price,
            'final_price' => round((float) $this->price * (1 - min(100, max(0, (float) $this->discount)) / 100), 2),
            'place_id' => $this->place_id,
            'province_id' => $this->province_id,
            'province' => new ProvinceResource($this->whenLoaded('province')),
            'place' => new PlaceResource($this->whenLoaded('place')),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}