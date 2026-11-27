<?php

namespace App\Payments;

use App\Models\Booking;

interface PaymentGateway
{
    public function createCheckoutSession(Booking $booking, string $successUrl, string $cancelUrl): CheckoutSession;

    public function retrieveCheckoutSession(string $sessionId): CheckoutSession;

    public function expireCheckoutSession(string $sessionId): void;

    /** Refunds the full payment and returns the refund id. */
    public function refund(string $paymentIntentId): string;

    /** Verifies the Stripe-Signature header and parses the event. Throws on a bad signature. */
    public function parseWebhook(string $payload, string $signature): WebhookEvent;
}
