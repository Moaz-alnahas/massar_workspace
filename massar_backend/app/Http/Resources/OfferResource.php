<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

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
            'image' => $this->image ? Storage::disk('public')->url($this->image) : null,
            'discount' => (float) $this->discount,
            'price' => (float) $this->price,
            'province' => new ProvinceResource($this->whenLoaded('province')),
            'place' => new PlaceResource($this->whenLoaded('place')),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
