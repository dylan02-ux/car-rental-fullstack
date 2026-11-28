<?php

namespace App\Services;

use App\Models\Car;
use Carbon\CarbonImmutable;

final readonly class BookingQuote
{
    public function __construct(
        public Car $car,
        public CarbonImmutable $startDate,
        public CarbonImmutable $endDate,
        public int $days,
        public string $dailyPrice,
        public string $totalPrice,
        public string $currency,
    ) {}

    /**
     * Both the pickup day and the return day are charged (same rule the app has always used):
     * 14 Sep → 17 Sep = 4 days. Money is kept as a 2-decimal string to avoid float drift.
     */
    public static function for(Car $car, string $startDate, string $endDate): self
    {
        $start = CarbonImmutable::parse($startDate)->startOfDay();
        $end = CarbonImmutable::parse($endDate)->startOfDay();

        $days = (int) $start->diffInDays($end) + 1;
        $daily = number_format((float) $car->daily_price, 2, '.', '');
        $totalCents = (int) round(((float) $daily) * 100) * $days;

        return new self(
            car: $car,
            startDate: $start,
            endDate: $end,
            days: $days,
            dailyPrice: $daily,
            totalPrice: number_format($totalCents / 100, 2, '.', ''),
            currency: config('services.stripe.currency', 'usd'),
        );
    }

    public function toArray(): array
    {
        return [
            'car_id' => $this->car->id,
            'start_date' => $this->startDate->toDateString(),
            'end_date' => $this->endDate->toDateString(),
            'days' => $this->days,
            'daily_price' => (float) $this->dailyPrice,
            'total_price' => (float) $this->totalPrice,
            'currency' => $this->currency,
        ];
    }
}
