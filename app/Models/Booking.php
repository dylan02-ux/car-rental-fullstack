<?php

namespace App\Models;

use App\Enums\BookingStatus;
use Database\Factories\BookingFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Str;

class Booking extends Model
{
    /** @use HasFactory<BookingFactory> */
    use HasFactory;

    protected $fillable = [
        'reference',
        'user_id',
        'car_id',
        'start_date',
        'end_date',
        'days',
        'daily_price',
        'total_price',
        'currency',
        'status',
        'stripe_checkout_session_id',
        'stripe_payment_intent_id',
        'stripe_refund_id',
        'expires_at',
        'paid_at',
        'cancelled_at',
    ];

    protected function casts(): array
    {
        return [
            'status' => BookingStatus::class,
            'start_date' => 'date',
            'end_date' => 'date',
            'days' => 'integer',
            'daily_price' => 'decimal:2',
            'total_price' => 'decimal:2',
            'expires_at' => 'datetime',
            'paid_at' => 'datetime',
            'cancelled_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::creating(function (Booking $booking) {
            $booking->reference ??= static::generateReference();
        });
    }

    public static function generateReference(): string
    {
        do {
            $reference = 'DR-'.Str::upper(Str::random(8));
        } while (static::where('reference', $reference)->exists());

        return $reference;
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function car(): BelongsTo
    {
        return $this->belongsTo(Car::class);
    }

    /** Confirmed bookings and unexpired payment holds. */
    public function scopeBlocking(Builder $query): Builder
    {
        return $query->where(function (Builder $q) {
            $q->where('status', BookingStatus::Confirmed)
                ->orWhere(function (Builder $q) {
                    $q->where('status', BookingStatus::PendingPayment)
                        ->where('expires_at', '>', now());
                });
        });
    }

    /** Inclusive date ranges: [start, end] overlaps [s, e] when start <= e and end >= s. */
    public function scopeOverlapping(Builder $query, string $startDate, string $endDate): Builder
    {
        return $query->whereDate('start_date', '<=', $endDate)
            ->whereDate('end_date', '>=', $startDate);
    }

    /** A customer may cancel a confirmed booking before its first day, or drop an unpaid hold. */
    public function canBeCancelledByCustomer(): bool
    {
        return match ($this->status) {
            BookingStatus::PendingPayment => true,
            BookingStatus::Confirmed => $this->start_date->isAfter(today()),
            default => false,
        };
    }

    /** Upcoming / Active / Completed / Cancelled, as the Rentals tab shows it. */
    public function displayStatus(): string
    {
        return match (true) {
            $this->status === BookingStatus::Cancelled => 'Cancelled',
            $this->status !== BookingStatus::Confirmed => $this->status->getLabel(),
            today()->lt($this->start_date) => 'Upcoming',
            today()->gt($this->end_date) => 'Completed',
            default => 'Active',
        };
    }

    public function isPaid(): bool
    {
        return $this->paid_at !== null && $this->stripe_payment_intent_id !== null;
    }
}
