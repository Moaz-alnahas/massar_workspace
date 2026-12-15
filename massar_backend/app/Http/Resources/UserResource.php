<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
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
            'email' => $this->email,
            'phone' => $this->phone,
            'provider' => $this->provider,
            'profile_image' => $this->profileImageUrl(),
            // The same photo as an absolute URL (APP_URL + /storage/...), for
            // clients that cannot resolve a relative path.
            'profile_image_url' => $this->absoluteProfileImageUrl(),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }

    /**
     * Uploaded photos are files on the public disk and go out as relative
     * /storage/... paths like every other image; a Google/Facebook avatar is
     * already a full URL and is returned unchanged.
     */
    private function profileImageUrl(): ?string
    {
        $image = $this->profile_image;

        if (!$image) {
            return null;
        }

        return str_starts_with($image, 'http') ? $image : '/storage/' . $image;
    }

    private function absoluteProfileImageUrl(): ?string
    {
        $image = $this->profileImageUrl();

        if ($image === null || str_starts_with($image, 'http')) {
            return $image;
        }

        return url($image);
    }
}
