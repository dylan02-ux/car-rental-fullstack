<?php

namespace App\Payments;

final readonly class WebhookEvent
{
    public function __construct(
        public string $type,
        public ?CheckoutSession $checkoutSession,
    ) {}
}
