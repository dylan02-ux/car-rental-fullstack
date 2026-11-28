<?php

namespace Database\Seeders;

use App\Enums\BookingStatus;
use App\Models\Booking;
use App\Models\Car;
use App\Models\User;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call(CarSeeder::class);

        // Admin account for /admin. Change these in .env before going anywhere near production.
        $admin = User::updateOrCreate(
            ['email' => env('ADMIN_EMAIL', 'admin@driveeasy.test')],
            ['name' => 'DriveEasy Admin', 'password' => env('ADMIN_PASSWORD', 'Admin12345')],
        );
        $admin->forceFill(['is_admin' => true])->save();

        // A demo customer with some history, so the app and the admin dashboard aren't empty.
        $demo = User::updateOrCreate(
            ['email' => 'demo@driveeasy.test'],
            ['name' => 'Demo Customer', 'phone' => '+1 555 0100', 'password' => 'Demo12345'],
        );

        if ($demo->bookings()->doesntExist()) {
            // One of each status the Rentals tab shows (dates are relative to today):
            $this->demoBooking($demo, 'Toyota', 'RAV4', now()->subDays(20), 4, BookingStatus::Confirmed);       // Completed
            $this->demoBooking($demo, 'Subaru', 'Outback', now()->subDay(), 4, BookingStatus::Confirmed);       // Active
            $this->demoBooking($demo, 'BMW', 'M4 Competition', now()->addDays(10), 3, BookingStatus::Confirmed); // Upcoming
            $this->demoBooking($demo, 'Honda', 'Civic', now()->subDays(40), 2, BookingStatus::Cancelled);       // Cancelled
        }

        $demo->favoriteCars()->syncWithoutDetaching(
            Car::whereIn('model', ['911 Carrera', 'S-Class', 'Outback'])->pluck('id')
        );

        // Extra customers and bookings so the dashboard and lists look realistic.
        $this->call(ShowcaseSeeder::class);
    }

    private function demoBooking(User $user, string $brand, string $model, $start, int $days, BookingStatus $status): void
    {
        $car = Car::where(compact('brand', 'model'))->firstOrFail();
        $start = $start->copy()->startOfDay();

        Booking::create([
            'user_id' => $user->id,
            'car_id' => $car->id,
            'start_date' => $start,
            'end_date' => $start->copy()->addDays($days - 1),
            'days' => $days,
            'daily_price' => $car->daily_price,
            'total_price' => $car->daily_price * $days,
            'currency' => 'usd',
            'status' => $status,
            // Paid a few days before pick-up, but never in the future; with a demo payment id so
            // cancelling it from the app or admin gives a (demo) refund like a real booking.
            'paid_at' => $status === BookingStatus::Confirmed ? min($start->copy()->subDays(5), now()->subDay()) : null,
            'stripe_payment_intent_id' => $status === BookingStatus::Confirmed ? 'DEMO-PAY-SEED'.$car->id : null,
            'cancelled_at' => $status === BookingStatus::Cancelled ? $start->copy()->subDays(3) : null,
        ]);
    }
}
