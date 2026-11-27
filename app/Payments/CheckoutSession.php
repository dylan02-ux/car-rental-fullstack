<?php

namespace App\Payments;

/** The parts of a Stripe Checkout Session this app cares about. */
final readonly class CheckoutSession
{
    public function __construct(
        public string $id,
        public ?string $url,
        public string $status,          // open | complete | expired
        public string $paymentStatus,   // paid | unpaid | no_payment_required
        public ?string $paymentIntentId,
        public ?int $bookingId,
    ) {}

    public function isPaid(): bool
    {
        return $this->paymentStatus === 'paid';
    }
}
