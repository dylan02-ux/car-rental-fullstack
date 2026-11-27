<?php

namespace App\Enums;

use Filament\Support\Contracts\HasColor;
use Filament\Support\Contracts\HasLabel;

enum BookingStatus: string implements HasColor, HasLabel
{
    /** Created, waiting for the customer to finish Stripe Checkout. Holds the dates until expires_at. */
    case PendingPayment = 'pending_payment';

    /** Paid. */
    case Confirmed = 'confirmed';

    /** Cancelled by the customer or an admin (refunded if it was paid). */
    case Cancelled = 'cancelled';

    /** Checkout was never completed in time. */
    case Expired = 'expired';

    public function getLabel(): string
    {
        return match ($this) {
            self::PendingPayment => 'Awaiting payment',
            self::Confirmed => 'Confirmed',
            self::Cancelled => 'Cancelled',
            self::Expired => 'Expired',
        };
    }

    public function getColor(): string
    {
        return match ($this) {
            self::PendingPayment => 'warning',
            self::Confirmed => 'success',
            self::Cancelled => 'danger',
            self::Expired => 'gray',
        };
    }
}
