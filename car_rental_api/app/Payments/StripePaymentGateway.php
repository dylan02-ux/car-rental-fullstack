<?php

namespace App\Payments;

use App\Models\Booking;
use Stripe\Checkout\Session;
use Stripe\StripeClient;
use Stripe\Webhook;

class StripePaymentGateway implements PaymentGateway
{
    public function __construct(
        private readonly StripeClient $stripe,
        private readonly ?string $webhookSecret,
    ) {}

    public function createCheckoutSession(Booking $booking, string $successUrl, string $cancelUrl): CheckoutSession
    {
        $car = $booking->car;

        $session = $this->stripe->checkout->sessions->create([
            'mode' => 'payment',
            'customer_email' => $booking->user->email,
            'client_reference_id' => (string) $booking->id,
            'metadata' => ['booking_id' => (string) $booking->id, 'reference' => $booking->reference],
            'payment_intent_data' => [
                'metadata' => ['booking_id' => (string) $booking->id, 'reference' => $booking->reference],
            ],
            'line_items' => [[
                'quantity' => 1,
                'price_data' => [
                    'currency' => $booking->currency,
                    'unit_amount' => (int) round(((float) $booking->total_price) * 100),
                    'product_data' => [
                        'name' => "{$car->year} {$car->brand} {$car->model}",
                        'description' => sprintf(
                            '%s to %s (%d %s) · Ref %s',
                            $booking->start_date->format('M j, Y'),
                            $booking->end_date->format('M j, Y'),
                            $booking->days,
                            $booking->days === 1 ? 'day' : 'days',
                            $booking->reference,
                        ),
                    ],
                ],
            ]],
            'success_url' => $successUrl,
            'cancel_url' => $cancelUrl,
            'expires_at' => $booking->expires_at->getTimestamp(),
        ], ['idempotency_key' => "booking-{$booking->id}-checkout"]);

        return $this->map($session);
    }

    public function retrieveCheckoutSession(string $sessionId): CheckoutSession
    {
        return $this->map($this->stripe->checkout->sessions->retrieve($sessionId));
    }

    public function expireCheckoutSession(string $sessionId): void
    {
        $this->stripe->checkout->sessions->expire($sessionId);
    }

    public function refund(string $paymentIntentId): string
    {
        $refund = $this->stripe->refunds->create(
            ['payment_intent' => $paymentIntentId],
            ['idempotency_key' => "refund-{$paymentIntentId}"],
        );

        return $refund->id;
    }

    public function parseWebhook(string $payload, string $signature): WebhookEvent
    {
        $event = Webhook::constructEvent($payload, $signature, (string) $this->webhookSecret);

        $object = $event->data->object ?? null;

        return new WebhookEvent(
            type: $event->type,
            checkoutSession: $object instanceof Session ? $this->map($object) : null,
        );
    }

    private function map(Session $session): CheckoutSession
    {
        $paymentIntent = $session->payment_intent;

        return new CheckoutSession(
            id: $session->id,
            url: $session->url,
            status: (string) $session->status,
            paymentStatus: (string) $session->payment_status,
            paymentIntentId: is_string($paymentIntent) ? $paymentIntent : ($paymentIntent->id ?? null),
            bookingId: isset($session->metadata['booking_id']) ? (int) $session->metadata['booking_id'] : null,
        );
    }
}
