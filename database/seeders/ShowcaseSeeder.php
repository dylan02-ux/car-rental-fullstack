<?php

namespace Database\Seeders;

use App\Enums\BookingStatus;
use App\Enums\CarCategory;
use App\Models\Booking;
use App\Models\Car;
use App\Models\User;
use App\Services\BookingQuote;
use Carbon\CarbonImmutable;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

/**
 * Realistic customers and bookings so the app and admin dashboard look lived-in for
 * portfolio screenshots: 10 customers and ~50 bookings from 6 months ago to next month.
 *
 * Safe to run on an existing database (it never touches the demo account and skips
 * if the showcase customers already exist):
 *     php artisan db:seed --class=ShowcaseSeeder
 *
 * Uses a fixed random seed, so it produces the same pattern every time (dates are
 * relative to today).
 */
class ShowcaseSeeder extends Seeder
{
    private const CUSTOMERS = [
        ['Emma Johnson', 'emma.johnson@example.com', '+1 555 0111'],
        ['Liam Carter', 'liam.carter@example.com', '+1 555 0112'],
        ['Sofia Martinez', 'sofia.martinez@example.com', '+1 555 0113'],
        ['Noah Williams', 'noah.williams@example.com', '+1 555 0114'],
        ['Ava Thompson', 'ava.thompson@example.com', '+1 555 0115'],
        ['Omar Haddad', 'omar.haddad@example.com', '+1 555 0116'],
        ['Mia Chen', 'mia.chen@example.com', '+1 555 0117'],
        ['Lucas Silva', 'lucas.silva@example.com', '+1 555 0118'],
        ['Hannah Müller', 'hannah.muller@example.com', '+1 555 0119'],
        ['Daniel Okafor', 'daniel.okafor@example.com', '+1 555 0120'],
    ];

    /** Everyday cars are rented far more often than supercars. */
    private const CATEGORY_WEIGHTS = [
        'Economy' => 30,
        'Family' => 25,
        'SUV' => 25,
        'Luxury' => 10,
        'Sports' => 10,
    ];

    /**
     * Revenue to aim for in each of the last 5 full months (oldest first), then the current
     * month so far: steady growth, so the revenue chart and "% up on last month" look real.
     */
    private const MONTHLY_REVENUE_TARGETS = [1800, 2100, 2500, 2800, 3200, 1500];

    private const MAX_BOOKINGS_PER_MONTH = 9;

    /** Rentals happening today ("On the road today"). */
    private const ACTIVE_NOW = 4;

    /** Paid trips in the next month. */
    private const UPCOMING = 6;

    private CarbonImmutable $today;

    public function run(): void
    {
        if (User::where('email', self::CUSTOMERS[0][1])->exists()) {
            $this->command?->info('Showcase data already exists, skipping.');

            return;
        }

        mt_srand(2026);
        $this->today = CarbonImmutable::today();

        $customers = $this->createCustomers();
        $carsByCategory = Car::active()->get()->groupBy(fn (Car $car) => $car->category->value);

        $created = 0;

        // Past months: trips start a week or more into the month, so they are also paid
        // (1–7 days before pick-up) in that month, which is how the revenue chart groups them.
        $months = count(self::MONTHLY_REVENUE_TARGETS);
        foreach (self::MONTHLY_REVENUE_TARGETS as $i => $target) {
            $month = $this->today->startOfMonth()->subMonthsNoOverflow($months - 1 - $i);
            $from = $month->addDays(7);
            $to = $month->isSameMonth($this->today) ? $this->today->subDay() : $month->endOfMonth()->startOfDay();

            if ($from->greaterThan($to)) {
                continue;
            }

            $revenue = 0.0;
            $made = 0;
            $attempts = 0;

            while ($revenue < $target && $made < self::MAX_BOOKINGS_PER_MONTH && $attempts++ < 150) {
                $start = $from->addDays(mt_rand(0, (int) $from->diffInDays($to)));
                // Don't let one expensive rental blow past the month's target.
                $booking = $this->tryBooking($customers, $carsByCategory, $start, mt_rand(1, 7), maxTotal: $target - $revenue + 500);

                if ($booking) {
                    $made++;
                    if ($booking->status === BookingStatus::Confirmed) {
                        $revenue += (float) $booking->total_price;
                    }
                }
            }

            $created += $made;
        }

        // A few rentals happening right now, so "On the road today" isn't empty.
        $created += $this->createSeveral(self::ACTIVE_NOW, function () use ($customers, $carsByCategory) {
            $start = $this->today->subDays(mt_rand(0, 3));

            return $this->tryBooking($customers, $carsByCategory, $start, mt_rand(4, 7), forceConfirmed: true, maxTotal: 900);
        });

        // Upcoming trips in the next month (plus the odd cancellation).
        $created += $this->createSeveral(self::UPCOMING, function () use ($customers, $carsByCategory) {
            $start = $this->today->addDays(mt_rand(3, 32));

            return $this->tryBooking($customers, $carsByCategory, $start, mt_rand(2, 6), maxTotal: 900);
        });

        $this->command?->info("Showcase data: 10 customers, {$created} bookings.");
    }

    private function createSeveral(int $wanted, callable $attempt): int
    {
        $made = 0;
        $attempts = 0;

        while ($made < $wanted && $attempts++ < 50) {
            if ($attempt()) {
                $made++;
            }
        }

        return $made;
    }

    /** @return list<User> */
    private function createCustomers(): array
    {
        $customers = [];

        foreach (self::CUSTOMERS as $i => [$name, $email, $phone]) {
            $user = User::create([
                'name' => $name,
                'email' => $email,
                'phone' => $phone,
                'password' => Str::random(24), // showcase customers aren't meant to sign in
            ]);

            // Most joined 6–7 months ago, a few later, and 3 in the last month (for the
            // "joined in the last 30 days" stat).
            $daysAgo = match (true) {
                $i < 3 => mt_rand(5, 28),
                $i < 5 => mt_rand(60, 140),
                default => mt_rand(190, 220),
            };
            $joined = $this->today->subDays($daysAgo)->setTime(mt_rand(8, 21), mt_rand(0, 59));
            $user->forceFill(['created_at' => $joined, 'updated_at' => $joined])->save();

            $customers[] = $user;
        }

        return $customers;
    }

    private function tryBooking(array $customers, $carsByCategory, CarbonImmutable $start, int $days, bool $forceConfirmed = false, ?float $maxTotal = null): ?Booking
    {
        $category = $this->weightedCategory();
        $cars = $carsByCategory->get($category);
        if (! $cars || $cars->isEmpty()) {
            return null;
        }

        /** @var Car $car */
        $car = $cars[mt_rand(0, $cars->count() - 1)];

        // Supercars are rented for shorter trips.
        if (in_array($category, [CarCategory::Luxury->value, CarCategory::Sports->value], true)) {
            $days = min($days, 3);
        }

        $end = $start->addDays($days - 1);
        $quote = BookingQuote::for($car, $start->toDateString(), $end->toDateString());

        // Status: mostly completed in the past, mostly confirmed in the future, some cancelled.
        $cancelled = ! $forceConfirmed && mt_rand(1, 100) <= ($start->isFuture() ? 20 : 18);

        if (! $cancelled && $maxTotal !== null && (float) $quote->totalPrice > $maxTotal) {
            return null;
        }

        // Real (non-cancelled) bookings must never overlap, just like in the app.
        if (! $cancelled && $car->isBookedBetween($quote->startDate->toDateString(), $quote->endDate->toDateString())) {
            return null;
        }

        // Booked 1–7 days before pick-up (4–14 for ones later cancelled, so there was time to
        // cancel before the pick-up day), but never in the future.
        $bookedAt = $start->subDays($cancelled ? mt_rand(4, 14) : mt_rand(1, 7))->setTime(mt_rand(8, 22), mt_rand(0, 59));
        $now = CarbonImmutable::now();
        if ($bookedAt->greaterThan($now)) {
            $bookedAt = $now->subHours(mt_rand(1, 48));
        }

        // Only customers who already had an account at that time.
        $eligible = array_values(array_filter($customers, fn (User $u) => $u->created_at->lessThan($bookedAt)));
        if ($eligible === []) {
            return null;
        }
        $customer = $eligible[mt_rand(0, count($eligible) - 1)];

        $paidAt = $bookedAt->addMinutes(mt_rand(2, 15));

        $booking = new Booking([
            'user_id' => $customer->id,
            'car_id' => $car->id,
            'start_date' => $quote->startDate,
            'end_date' => $quote->endDate,
            'days' => $quote->days,
            'daily_price' => $quote->dailyPrice,
            'total_price' => $quote->totalPrice,
            'currency' => 'usd',
            'status' => $cancelled ? BookingStatus::Cancelled : BookingStatus::Confirmed,
            'stripe_payment_intent_id' => 'DEMO-PAY-'.Str::upper(Str::random(8)),
            'paid_at' => $paidAt,
        ]);

        if ($cancelled) {
            // Cancelled some time after booking, before pick-up, and refunded.
            $latest = CarbonImmutable::createFromTimestamp(min($start->subDay()->getTimestamp(), $now->getTimestamp()));
            $cancelledAt = $paidAt->lessThan($latest)
                ? CarbonImmutable::createFromTimestamp(mt_rand($paidAt->getTimestamp(), $latest->getTimestamp()))
                : $paidAt->addMinutes(30);
            $booking->cancelled_at = $cancelledAt;
            $booking->stripe_refund_id = 'DEMO-REFUND-'.Str::upper(Str::random(8));
        }

        $booking->created_at = $bookedAt;
        $booking->updated_at = $booking->cancelled_at ?? $paidAt;
        $booking->save();

        return $booking;
    }

    private function weightedCategory(): string
    {
        $roll = mt_rand(1, array_sum(self::CATEGORY_WEIGHTS));

        foreach (self::CATEGORY_WEIGHTS as $category => $weight) {
            if (($roll -= $weight) <= 0) {
                return $category;
            }
        }

        return 'Economy';
    }
}
