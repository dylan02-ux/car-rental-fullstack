<?php

namespace App\Payments;

use App\Models\Booking;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Showcase mode: no external payment provider and no money.
 * The app shows its own demo card screen and calls POST /api/bookings/{id}/pay,
 * which marks the booking paid with a DEMO- reference.
 */
class DemoPaymentGateway implements PaymentGateway
{
    public function createCheckoutSession(Booking $booking, string $successUrl, string $cancelUrl): CheckoutSession
    {
        return new CheckoutSession(
            id: 'DEMO-CS-'.$booking->id.'-'.Str::upper(Str::random(6)),
            url: null, // the app shows its own payment screen
            status: 'open',
            paymentStatus: 'unpaid',
            paymentIntentId: null,
            bookingId: $booking->id,
        );
    }

    public function retrieveCheckoutSession(string $sessionId): CheckoutSession
    {
        // Demo payments are confirmed directly by BookingService::payDemo(), never by polling.
        return new CheckoutSession($sessionId, null, 'open', 'unpaid', null, null);
    }

    public function expireCheckoutSession(string $sessionId): void
    {
        // Nothing to expire.
    }

    public function refund(string $paymentIntentId): string
    {
        return 'DEMO-REFUND-'.Str::upper(Str::random(8));
    }

    public function parseWebhook(string $payload, string $signature): WebhookEvent
    {
        throw new RuntimeException('Webhooks are not used in demo payment mode.');
    }

    public static function newPaymentId(): string
    {
        return 'DEMO-PAY-'.Str::upper(Str::random(8));
    }
}
