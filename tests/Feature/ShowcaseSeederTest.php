<?php

namespace Tests\Feature;

use App\Enums\BookingStatus;
use App\Models\Booking;
use App\Models\User;
use Database\Seeders\CarSeeder;
use Database\Seeders\ShowcaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ShowcaseSeederTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_creates_realistic_non_overlapping_bookings_without_touching_other_users(): void
    {
        Storage::fake('public');
        $this->seed(CarSeeder::class);
        $demo = User::factory()->create(['email' => 'demo@driveeasy.test']);
        $demoBooking = Booking::factory()->for($demo)->create();

        $this->seed(ShowcaseSeeder::class);

        $customers = User::where('email', 'like', '%@example.com')->get();
        $this->assertCount(10, $customers);

        $bookings = Booking::whereIn('user_id', $customers->pluck('id'))->get();
        $this->assertGreaterThanOrEqual(40, $bookings->count());
        $this->assertLessThanOrEqual(60, $bookings->count());

        // Every status the app shows is present.
        $shown = $bookings->map(fn (Booking $b) => $b->displayStatus())->unique();
        foreach (['Completed', 'Active', 'Upcoming', 'Cancelled'] as $status) {
            $this->assertContains($status, $shown, "No {$status} booking");
        }

        // Paid bookings never overlap on the same car, and nothing is paid in the future.
        $paid = Booking::where('status', BookingStatus::Confirmed)->get();
        foreach ($paid as $a) {
            $this->assertTrue($a->paid_at->lessThanOrEqualTo(now()));
            foreach ($paid as $b) {
                if ($a->id < $b->id && $a->car_id === $b->car_id) {
                    $this->assertFalse(
                        $a->start_date->lte($b->end_date) && $a->end_date->gte($b->start_date),
                        "{$a->reference} overlaps {$b->reference}",
                    );
                }
            }
        }

        // The demo account is left alone, and running it again adds nothing.
        $this->assertSame(1, $demo->bookings()->count());
        $this->assertTrue($demoBooking->fresh()->is($demo->bookings()->first()));

        $before = Booking::count();
        $this->seed(ShowcaseSeeder::class);
        $this->assertSame($before, Booking::count());
    }
}
