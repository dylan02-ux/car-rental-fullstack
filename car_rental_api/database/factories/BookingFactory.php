<?php

namespace Database\Factories;

use App\Enums\BookingStatus;
use App\Models\Booking;
use App\Models\Car;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Booking> */
class BookingFactory extends Factory
{
    public function definition(): array
    {
        $start = today()->addDays(10);

        return [
            'user_id' => User::factory(),
            'car_id' => Car::factory(),
            'start_date' => $start,
            'end_date' => $start->copy()->addDays(2),
            'days' => 3,
            'daily_price' => 50,
            'total_price' => 150,
            'currency' => 'usd',
            'status' => BookingStatus::Confirmed,
            'stripe_checkout_session_id' => 'cs_test_'.fake()->unique()->bothify('########'),
            'stripe_payment_intent_id' => 'pi_test_'.fake()->unique()->bothify('########'),
            'paid_at' => now(),
        ];
    }

    public function dates(string $start, string $end): static
    {
        return $this->state(function () use ($start, $end) {
            $days = now()->parse($start)->diffInDays($end) + 1;

            return ['start_date' => $start, 'end_date' => $end, 'days' => $days, 'total_price' => 50 * $days];
        });
    }

    public function pending(?\DateTimeInterface $expiresAt = null): static
    {
        return $this->state([
            'status' => BookingStatus::PendingPayment,
            'stripe_payment_intent_id' => null,
            'paid_at' => null,
            'expires_at' => $expiresAt ?? now()->addMinutes(30),
        ]);
    }
}
