<?php

namespace App\Filament\Resources\Bookings\Pages;

use App\Filament\Actions\CancelBookingAction;
use App\Filament\Resources\Bookings\BookingResource;
use Filament\Resources\Pages\ViewRecord;

class ViewBooking extends ViewRecord
{
    protected static string $resource = BookingResource::class;

    protected function getHeaderActions(): array
    {
        return [
            CancelBookingAction::make()->after(fn () => $this->refreshFormData(['status', 'cancelled_at', 'stripe_refund_id'])),
        ];
    }
}
