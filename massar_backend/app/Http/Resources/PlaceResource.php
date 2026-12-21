<?php

namespace App\Http\Resources;

use App\Models\Place;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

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
                $images[] = Place::imageUrl($image);
            }
        }

        return [
            'id' => $this->id,
            'name' => $this->name,
            'name_en' => $this->name_en,
            'type' => $this->type,
            'description' => $this->description,
            'description_en' => $this->description_en,
            'category' => $this->category,
            'era' => $this->era,
            'era_en' => $this->era_en,
            'short_description' => $this->short_description,
            'short_description_en' => $this->short_description_en,
            'highlights' => $this->highlights ?? [],
            'highlights_en' => $this->highlights_en ?? [],
            'best_time_to_visit' => $this->best_time_to_visit,
            'best_time_to_visit_en' => $this->best_time_to_visit_en,
            'phone' => $this->phone,
            'address' => $this->address,
            'address_en' => $this->address_en,
            // Null until an admin sets the place's location on the dashboard.
            'latitude' => $this->latitude !== null ? (float) $this->latitude : null,
            'longitude' => $this->longitude !== null ? (float) $this->longitude : null,
            'images' => $images,
            'min_price' => $this->min_price,
            'max_price' => $this->max_price,
            // In words, for places without exact prices or times.
            'price_label' => $this->price_label,
            'hours_label' => $this->hours_label,
            'opening_time' => $this->opening_time,
            'closing_time' => $this->closing_time,
            'is_favorite' => (bool) $this->is_favorite,
            'rating' => (float) $this->rating,
            // Same average under a clearer name, with how many ratings it
            // comes from and the signed-in user's own (null when none).
            'rating_avg' => (float) $this->rating,
            'ratings_count' => (int) ($this->ratings_count ?? 0),
            'my_rating' => $this->resource->getAttribute('my_rating') !== null
                ? (int) $this->resource->getAttribute('my_rating')
                : null,
            'my_comment' => $this->resource->getAttribute('my_comment'),
            'province_id' => $this->province_id,
            'province' => new ProvinceResource($this->whenLoaded('province')),
            // The restaurant's own offers (only on the details endpoint).
            'offers' => OfferResource::collection($this->whenLoaded('offers')),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
