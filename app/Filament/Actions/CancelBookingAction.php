<?php

namespace App\Filament\Actions;

use App\Enums\BookingStatus;
use App\Exceptions\BookingException;
use App\Models\Booking;
use App\Services\BookingService;
use Filament\Actions\Action;
use Filament\Notifications\Notification;

class CancelBookingAction
{
    public static function make(): Action
    {
        return Action::make('cancelBooking')
            ->label(fn (Booking $record) => $record->isPaid() ? 'Cancel & refund' : 'Cancel')
            ->icon('heroicon-o-x-circle')
            ->color('danger')
            ->visible(fn (Booking $record) => in_array($record->status, [BookingStatus::PendingPayment, BookingStatus::Confirmed], true))
            ->requiresConfirmation()
            ->modalHeading(fn (Booking $record) => "Cancel booking {$record->reference}?")
            ->modalDescription(fn (Booking $record) => $record->isPaid()
                ? 'The customer will get a full refund of $'.number_format((float) $record->total_price, 2).' through Stripe and a cancellation email.'
                : 'No payment was taken for this booking, so nothing will be refunded. The dates become free again.')
            ->modalSubmitActionLabel('Yes, cancel booking')
            ->action(function (Booking $record, Action $action) {
                try {
                    $booking = app(BookingService::class)->cancel($record, byAdmin: true);
                } catch (BookingException $e) {
                    Notification::make()->title('Could not cancel')->body($e->getMessage())->danger()->send();
                    $action->halt();

                    return;
                }

                Notification::make()
                    ->title('Booking cancelled')
                    ->body($booking->stripe_refund_id ? 'Refund sent to Stripe.' : null)
                    ->success()
                    ->send();
            });
    }
}
