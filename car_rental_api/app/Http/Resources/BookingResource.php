<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Booking */
class BookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'reference' => $this->reference,
            'status' => $this->status->value,
            'status_label' => $this->status->getLabel(),
            'start_date' => $this->start_date->toDateString(),
            'end_date' => $this->end_date->toDateString(),
            'days' => $this->days,
            'daily_price' => (float) $this->daily_price,
            'total_price' => (float) $this->total_price,
            'currency' => $this->currency,
            'is_paid' => $this->paid_at !== null,
            'is_refunded' => $this->stripe_refund_id !== null,
            'can_cancel' => $this->canBeCancelledByCustomer(),
            'expires_at' => $this->expires_at?->toIso8601String(),
            'paid_at' => $this->paid_at?->toIso8601String(),
            'cancelled_at' => $this->cancelled_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
            'car' => new CarResource($this->whenLoaded('car')),
        ];
    }
}
