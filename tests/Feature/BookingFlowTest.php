<?php

namespace Tests\Feature;

use App\Enums\BookingStatus;
use App\Mail\BookingCancelled;
use App\Mail\BookingConfirmed;
use App\Models\Booking;
use App\Models\Car;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class BookingFlowTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Car $car;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(now()->parse('2026-12-01 10:00'));
        Mail::fake();

        $this->user = User::factory()->create();
        $this->car = Car::factory()->create(['daily_price' => 66]);
    }

    private function book(string $start = '2026-12-14', string $end = '2026-12-17', ?User $as = null)
    {
        return $this->actingAs($as ?? $this->user, 'sanctum')->postJson('/api/bookings', [
            'car_id' => $this->car->id, 'start_date' => $start, 'end_date' => $end,
        ]);
    }

    public function test_quote_counts_pickup_and_return_day(): void
    {
        $this->postJson('/api/bookings/quote', ['car_id' => $this->car->id, 'start_date' => '2026-12-14', 'end_date' => '2026-12-17'])
            ->assertOk()
            ->assertJsonPath('data.days', 4)
            ->assertJsonPath('data.total_price', 264)
            ->assertJsonPath('data.available', true);

        $this->postJson('/api/bookings/quote', ['car_id' => $this->car->id, 'start_date' => '2026-12-14', 'end_date' => '2026-12-14'])
            ->assertJsonPath('data.days', 1);
    }

    public function test_dates_must_be_valid(): void
    {
        $this->book('2026-11-30', '2026-12-02')->assertJsonValidationErrors('start_date');
        $this->book('2026-12-05', '2026-12-04')->assertJsonValidationErrors('end_date');
        $this->book('2026-12-05', '2027-03-01')->assertJsonValidationErrors('end_date'); // > 60 days
    }

    public function test_server_computes_the_price_and_returns_a_checkout_url(): void
    {
        $response = $this->actingAs($this->user, 'sanctum')->postJson('/api/bookings', [
            'car_id' => $this->car->id, 'start_date' => '2026-12-14', 'end_date' => '2026-12-17', 'total_price' => 1,
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.status', 'pending_payment')
            ->assertJsonPath('data.total_price', 264)
            ->assertJsonPath('data.days', 4);

        $booking = Booking::sole();
        $this->assertSame("https://checkout.stripe.test/cs_test_{$booking->id}", $response->json('checkout_url'));
        $this->assertSame("cs_test_{$booking->id}", $booking->stripe_checkout_session_id);
        Mail::assertNothingSent();
    }

    public function test_overlapping_dates_are_rejected_including_unpaid_holds(): void
    {
        $this->book('2026-12-14', '2026-12-17')->assertCreated(); // pending hold

        $other = User::factory()->create();
        $this->book('2026-12-17', '2026-12-20', $other)->assertStatus(409);  // touches the last day
        $this->book('2026-12-10', '2026-12-14', $other)->assertStatus(409);  // touches the first day
        $this->book('2026-12-18', '2026-12-20', $other)->assertCreated();   // the day after is free
    }

    public function test_expired_holds_and_cancelled_bookings_do_not_block(): void
    {
        Booking::factory()->for($this->car)->dates('2026-12-14', '2026-12-17')->pending(now()->subMinute())->create();
        Booking::factory()->for($this->car)->dates('2026-12-14', '2026-12-17')->create(['status' => BookingStatus::Cancelled]);

        $this->book()->assertCreated();
    }

    public function test_inactive_cars_cannot_be_booked(): void
    {
        $this->car->update(['is_active' => false]);

        $this->book()->assertStatus(409);
    }

    public function test_stripe_failure_releases_the_dates(): void
    {
        $this->payments->failCheckout = true;

        $this->book()->assertStatus(502);

        $this->assertSame(BookingStatus::Expired, Booking::sole()->status);
        $this->payments->failCheckout = false;
        $this->book()->assertCreated();
    }

    public function test_webhook_confirms_the_booking_and_sends_one_email(): void
    {
        $this->book()->assertCreated();
        $booking = Booking::sole();
        $session = $this->payments->completePayment($booking->stripe_checkout_session_id, 'pi_abc');

        $payload = json_encode(['type' => 'checkout.session.completed', 'data' => ['object' => [
            'id' => $session->id, 'status' => 'complete', 'payment_status' => 'paid', 'payment_intent' => 'pi_abc',
            'metadata' => ['booking_id' => (string) $booking->id],
        ]]]);

        $this->call('POST', '/api/stripe/webhook', [], [], [], ['HTTP_STRIPE_SIGNATURE' => 'valid', 'CONTENT_TYPE' => 'application/json'], $payload)
            ->assertOk();
        // Stripe may deliver the same event twice.
        $this->call('POST', '/api/stripe/webhook', [], [], [], ['HTTP_STRIPE_SIGNATURE' => 'valid', 'CONTENT_TYPE' => 'application/json'], $payload)
            ->assertOk();

        $booking->refresh();
        $this->assertSame(BookingStatus::Confirmed, $booking->status);
        $this->assertSame('pi_abc', $booking->stripe_payment_intent_id);
        $this->assertNull($booking->expires_at);

        Mail::assertSent(BookingConfirmed::class, 1);
        Mail::assertSent(BookingConfirmed::class, fn ($mail) => $mail->hasTo($this->user->email));
    }

    public function test_webhook_with_bad_signature_is_rejected(): void
    {
        $this->call('POST', '/api/stripe/webhook', [], [], [], ['HTTP_STRIPE_SIGNATURE' => 'forged'], '{}')
            ->assertStatus(400);
    }

    public function test_returning_from_stripe_confirms_even_before_the_webhook(): void
    {
        $this->book()->assertCreated();
        $booking = Booking::sole();

        $this->actingAs($this->user, 'sanctum')->getJson("/api/bookings/{$booking->id}")
            ->assertJsonPath('data.status', 'pending_payment');

        $this->payments->completePayment($booking->stripe_checkout_session_id);

        $this->actingAs($this->user, 'sanctum')->getJson("/api/bookings/{$booking->id}")
            ->assertOk()
            ->assertJsonPath('data.status', 'confirmed')
            ->assertJsonPath('data.is_paid', true)
            ->assertJsonPath('data.car.id', $this->car->id);

        Mail::assertSent(BookingConfirmed::class, 1);
    }

    public function test_users_cannot_see_or_cancel_other_peoples_bookings(): void
    {
        $booking = Booking::factory()->for($this->car)->create();

        $this->actingAs($this->user, 'sanctum')->getJson("/api/bookings/{$booking->id}")->assertNotFound();
        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/cancel")->assertNotFound();
        $this->actingAs($this->user, 'sanctum')->getJson('/api/bookings')->assertJsonCount(0, 'data');
    }

    public function test_cancelling_a_paid_booking_before_pickup_refunds_and_emails(): void
    {
        $booking = Booking::factory()->for($this->user)->for($this->car)->dates('2026-12-14', '2026-12-17')->create();

        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/cancel")
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled')
            ->assertJsonPath('data.is_refunded', true)
            ->assertJsonPath('data.can_cancel', false);

        $this->assertSame([$booking->stripe_payment_intent_id], $this->payments->refunds);
        Mail::assertSent(BookingCancelled::class, fn ($mail) => $mail->booking->stripe_refund_id === 're_test_1');

        // Dates are free again.
        $this->book('2026-12-14', '2026-12-17')->assertCreated();
    }

    public function test_cannot_cancel_on_or_after_the_pickup_day(): void
    {
        $booking = Booking::factory()->for($this->user)->for($this->car)->dates('2026-12-01', '2026-12-03')->create();

        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/cancel")->assertUnprocessable();
        $this->assertSame([], $this->payments->refunds);
    }

    public function test_failed_refund_keeps_the_booking_confirmed(): void
    {
        $booking = Booking::factory()->for($this->user)->for($this->car)->create();
        $this->payments->failRefund = true;

        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/cancel")->assertStatus(502);

        $this->assertSame(BookingStatus::Confirmed, $booking->refresh()->status);
        Mail::assertNothingSent();
    }

    public function test_payment_that_lands_after_the_customer_cancelled_is_refunded(): void
    {
        $this->book()->assertCreated();
        $booking = Booking::sole();

        $this->actingAs($this->user, 'sanctum')->postJson("/api/bookings/{$booking->id}/cancel")->assertOk();
        $this->assertSame([$booking->stripe_checkout_session_id], $this->payments->expiredSessions);

        $session = $this->payments->completePayment($booking->stripe_checkout_session_id, 'pi_late');
        app(\App\Services\BookingService::class)->handleCheckoutSession($session);

        $this->assertSame(BookingStatus::Cancelled, $booking->refresh()->status);
        $this->assertSame(['pi_late'], $this->payments->refunds);
    }

    public function test_late_payment_for_dates_someone_else_took_is_refunded(): void
    {
        $this->book()->assertCreated();
        $late = Booking::sole();

        $this->travel(40)->minutes(); // hold expired
        $this->book('2026-12-15', '2026-12-16', User::factory()->create())->assertCreated();
        $other = Booking::latest('id')->first();
        $this->payments->completePayment($other->stripe_checkout_session_id, 'pi_other');
        app(\App\Services\BookingService::class)->syncWithStripe($other);

        $session = $this->payments->completePayment($late->stripe_checkout_session_id, 'pi_late');
        app(\App\Services\BookingService::class)->handleCheckoutSession($session);

        $this->assertSame(BookingStatus::Cancelled, $late->refresh()->status);
        $this->assertSame(['pi_late'], $this->payments->refunds);
        $this->assertSame(BookingStatus::Confirmed, $other->refresh()->status);
    }

    public function test_my_bookings_list_hides_expired_holds(): void
    {
        Booking::factory()->for($this->user)->for($this->car)->create();
        Booking::factory()->for($this->user)->for($this->car)->pending(now()->subMinute())->create();

        $this->actingAs($this->user, 'sanctum')->getJson('/api/bookings')->assertJsonCount(1, 'data');
    }
}
