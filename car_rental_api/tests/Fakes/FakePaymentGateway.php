<?php

namespace Tests\Fakes;

use App\Models\Booking;
use App\Payments\CheckoutSession;
use App\Payments\PaymentGateway;
use App\Payments\WebhookEvent;
use RuntimeException;

/** In-memory stand-in for Stripe. */
class FakePaymentGateway implements PaymentGateway
{
    /** @var array<string, CheckoutSession> */
    public array $sessions = [];

    /** @var list<string> payment intent ids that were refunded */
    public array $refunds = [];

    /** @var list<string> */
    public array $expiredSessions = [];

    public bool $failCheckout = false;

    public bool $failRefund = false;

    public function createCheckoutSession(Booking $booking, string $successUrl, string $cancelUrl): CheckoutSession
    {
        if ($this->failCheckout) {
            throw new RuntimeException('Stripe is down');
        }

        $id = 'cs_test_'.$booking->id;

        return $this->sessions[$id] = new CheckoutSession($id, "https://checkout.stripe.test/{$id}", 'open', 'unpaid', null, $booking->id);
    }

    public function retrieveCheckoutSession(string $sessionId): CheckoutSession
    {
        return $this->sessions[$sessionId] ?? throw new RuntimeException("No such session {$sessionId}");
    }

    public function expireCheckoutSession(string $sessionId): void
    {
        $this->expiredSessions[] = $sessionId;
    }

    public function refund(string $paymentIntentId): string
    {
        if ($this->failRefund) {
            throw new RuntimeException('Refund failed');
        }

        $this->refunds[] = $paymentIntentId;

        return 're_test_'.count($this->refunds);
    }

    public function parseWebhook(string $payload, string $signature): WebhookEvent
    {
        if ($signature !== 'valid') {
            throw new RuntimeException('Bad signature');
        }

        $data = json_decode($payload, true);
        $s = $data['data']['object'];

        return new WebhookEvent($data['type'], new CheckoutSession(
            $s['id'], null, $s['status'], $s['payment_status'], $s['payment_intent'] ?? null, (int) ($s['metadata']['booking_id'] ?? 0) ?: null,
        ));
    }

    /** Simulates the customer finishing payment on Stripe's page. */
    public function completePayment(string $sessionId, string $paymentIntentId = 'pi_test_123'): CheckoutSession
    {
        $s = $this->sessions[$sessionId];

        return $this->sessions[$sessionId] = new CheckoutSession($s->id, $s->url, 'complete', 'paid', $paymentIntentId, $s->bookingId);
    }
}
