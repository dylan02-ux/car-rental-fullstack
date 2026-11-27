<?php

namespace Tests\Feature;

use App\Enums\BookingStatus;
use App\Mail\BookingCancelled;
use App\Mail\BookingConfirmed;
use App\Models\Booking;
use App\Models\Car;
use App\Models\User;
use App\Payments\DemoPaymentGateway;
use App\Payments\PaymentGateway;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class DemoPaymentTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Car $car;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(now()->parse('2026-12-01 10:00'));
        config(['services.payments.mode' => 'demo']);
        $this->app->instance(PaymentGateway::class, new DemoPaymentGateway);
        Mail::fake();

        $this->user = User::factory()->create();
        $this->car = Car::factory()->create(['daily_price' => 66]);
    }

    private function startBooking(): Booking
    {
        $this->actingAs($this->user, 'sanctum')->postJson('/api/bookings', [
            'car_id' => $this->car->id, 'start_date' => '2026-12-14', 'end_date' => '2026-12-17',
        ])
            ->assertCreated()
            ->assertJsonPath('checkout_url', null)
            ->assertJsonPath('payment_mode', 'demo');

        return Booking::sole();
    }

    public function test_demo_payment_confirms_the_booking_and_sends_the_email(): void
    {
        $booking = $this->startBooking();

        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/pay")
            ->assertOk()
            ->assertJsonPath('data.status', 'confirmed')
            ->assertJsonPath('data.total_price', 264)
            ->assertJsonPath('data.car.id', $this->car->id);

        $this->assertStringStartsWith('DEMO-PAY-', $booking->refresh()->stripe_payment_intent_id);
        Mail::assertSent(BookingConfirmed::class, 1);

        // Paying twice is refused.
        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/pay")->assertUnprocessable();
        Mail::assertSent(BookingConfirmed::class, 1);
    }

    public function test_cannot_pay_someone_elses_booking(): void
    {
        $booking = $this->startBooking();

        $this->actingAs(User::factory()->create(), 'sanctum')->postJson("/api/bookings/{$booking->id}/pay")->assertNotFound();
        $this->assertSame(BookingStatus::PendingPayment, $booking->refresh()->status);
    }

    public function test_cancelling_a_demo_paid_booking_gives_a_demo_refund(): void
    {
        $booking = $this->startBooking();
        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/pay")->assertOk();

        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/cancel")
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled')
            ->assertJsonPath('data.is_refunded', true);

        $this->assertStringStartsWith('DEMO-REFUND-', $booking->refresh()->stripe_refund_id);
        Mail::assertSent(BookingCancelled::class);
    }

    public function test_paying_after_the_hold_expired_works_if_the_dates_are_still_free(): void
    {
        $booking = $this->startBooking();
        $this->travel(40)->minutes();

        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/pay")
            ->assertOk()
            ->assertJsonPath('data.status', 'confirmed');
    }

    public function test_pay_endpoint_is_off_in_stripe_mode(): void
    {
        $booking = $this->startBooking();
        config(['services.payments.mode' => 'stripe']);

        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/pay")->assertNotFound();
    }
}
