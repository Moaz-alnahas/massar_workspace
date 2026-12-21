<?php

namespace App\Http\Resources;

use App\Models\Place;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ProvinceResource extends JsonResource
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
            'name' => $this->name,
            'name_en' => $this->name_en,
            'image' => $this->image ? Place::imageUrl($this->image) : null,
            'description' => $this->description,
            'description_en' => $this->description_en,
            // One line for the banner; the description is the long text.
            'tagline' => $this->tagline,
            'tagline_en' => $this->tagline_en,
            'restaurants_count' => $this->whenCounted('restaurants'),
            'hotels_count' => $this->whenCounted('hotels'),
            'places_count' => $this->whenCounted('places'),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
