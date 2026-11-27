<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Car */
class CarResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'brand' => $this->brand,
            'model' => $this->model,
            'name' => $this->name,
            'year' => $this->year,
            'color' => $this->color,
            'category' => $this->category->value,
            'daily_price' => (float) $this->daily_price,
            'seats' => $this->seats,
            'transmission' => $this->transmission,
            'fuel_type' => $this->fuel_type,
            'description' => $this->description,
            // Served through the API (not /storage) so Flutter web gets CORS headers on images.
            'image_url' => $this->image_path
                ? route('cars.image', ['car' => $this->id, 'v' => $this->updated_at?->timestamp])
                : null,
            'is_available' => $this->is_active,
            'is_favorite' => $this->when(isset($this->is_favorite), fn () => (bool) $this->is_favorite),
            'booked_ranges' => $this->whenLoaded('blockingBookings', fn () => $this->blockingBookings
                ->map(fn ($b) => [
                    'start_date' => $b->start_date->toDateString(),
                    'end_date' => $b->end_date->toDateString(),
                ])->values()),
        ];
    }
}
