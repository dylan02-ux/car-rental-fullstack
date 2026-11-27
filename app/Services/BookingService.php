<?php

namespace App\Services;

use App\Enums\BookingStatus;
use App\Exceptions\BookingException;
use App\Mail\BookingCancelled;
use App\Mail\BookingConfirmed;
use App\Models\Booking;
use App\Models\Car;
use App\Models\User;
use App\Payments\CheckoutSession;
use App\Payments\DemoPaymentGateway;
use App\Payments\PaymentGateway;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Throwable;

class BookingService
{
    /** How long unpaid dates are held for the customer. Stripe needs at least 30 minutes. */
    public const HOLD_MINUTES = 31;

    public function __construct(private readonly PaymentGateway $payments) {}

    public function quote(Car $car, string $startDate, string $endDate): BookingQuote
    {
        return BookingQuote::for($car, $startDate, $endDate);
    }

    /**
     * Holds the dates and opens a Stripe Checkout Session.
     *
     * @return array{0: Booking, 1: string} the booking and the Stripe checkout URL
     */
    public function startCheckout(User $user, Car $car, string $startDate, string $endDate): array
    {
        $booking = DB::transaction(function () use ($user, $car, $startDate, $endDate) {
            // Lock the car row so two customers can't grab the same dates at the same moment.
            $car = Car::whereKey($car->id)->lockForUpdate()->firstOrFail();

            if (! $car->is_active) {
                throw BookingException::carUnavailable();
            }

            $quote = BookingQuote::for($car, $startDate, $endDate);

            if ($car->isBookedBetween($quote->startDate->toDateString(), $quote->endDate->toDateString())) {
                throw BookingException::datesUnavailable();
            }

            return Booking::create([
                'user_id' => $user->id,
                'car_id' => $car->id,
                'start_date' => $quote->startDate,
                'end_date' => $quote->endDate,
                'days' => $quote->days,
                'daily_price' => $quote->dailyPrice,
                'total_price' => $quote->totalPrice,
                'currency' => $quote->currency,
                'status' => BookingStatus::PendingPayment,
                'expires_at' => now()->addMinutes(self::HOLD_MINUTES),
            ]);
        });

        $frontend = config('services.frontend.url');

        try {
            $session = $this->payments->createCheckoutSession(
                $booking->load('car', 'user'),
                successUrl: "{$frontend}/?payment=success&booking={$booking->id}&session_id={CHECKOUT_SESSION_ID}",
                cancelUrl: "{$frontend}/?payment=cancelled&booking={$booking->id}",
            );
        } catch (Throwable $e) {
            // Release the dates; nothing was charged.
            $booking->update(['status' => BookingStatus::Expired]);
            Log::error('Stripe checkout session failed', ['booking' => $booking->id, 'error' => $e->getMessage()]);

            throw BookingException::paymentProvider();
        }

        $booking->update(['stripe_checkout_session_id' => $session->id]);

        return [$booking, (string) $session->url];
    }

    /** Demo mode: the app's own payment screen was submitted. Card details never reach the server. */
    public function payDemo(Booking $booking): Booking
    {
        if (config('services.payments.mode') !== 'demo') {
            throw new BookingException('Demo payments are turned off.', 404);
        }

        if (! in_array($booking->status, [BookingStatus::PendingPayment, BookingStatus::Expired], true)) {
            throw new BookingException('This booking is not waiting for payment.', 422);
        }

        $booking = $this->markPaid($booking, DemoPaymentGateway::newPaymentId());

        if ($booking->status !== BookingStatus::Confirmed) {
            throw new BookingException('Sorry, someone else booked this car for those dates while you were paying. You have not been charged.', 409);
        }

        return $booking;
    }

    /** Called when the customer comes back from Stripe. Safe to call any number of times. */
    public function syncWithStripe(Booking $booking): Booking
    {
        if ($booking->status !== BookingStatus::PendingPayment || ! $booking->stripe_checkout_session_id) {
            return $booking;
        }

        try {
            $session = $this->payments->retrieveCheckoutSession($booking->stripe_checkout_session_id);
        } catch (Throwable $e) {
            Log::warning('Could not retrieve checkout session', ['booking' => $booking->id, 'error' => $e->getMessage()]);

            return $booking;
        }

        return $this->handleCheckoutSession($session) ?? $booking->refresh();
    }

    /** Applies a Checkout Session's state (from a webhook or a sync) to its booking. */
    public function handleCheckoutSession(CheckoutSession $session): ?Booking
    {
        $booking = Booking::where('stripe_checkout_session_id', $session->id)->first()
            ?? ($session->bookingId ? Booking::find($session->bookingId) : null);

        if (! $booking) {
            Log::warning('Checkout session has no matching booking', ['session' => $session->id]);

            return null;
        }

        if ($session->isPaid() && $session->paymentIntentId) {
            return $this->markPaid($booking, $session->paymentIntentId);
        }

        if ($session->status === 'expired' && $booking->status === BookingStatus::PendingPayment) {
            $booking->update(['status' => BookingStatus::Expired]);
        }

        return $booking->refresh();
    }

    public function markPaid(Booking $booking, string $paymentIntentId): Booking
    {
        $outcome = DB::transaction(function () use ($booking, $paymentIntentId) {
            Car::whereKey($booking->car_id)->lockForUpdate()->first();
            $booking = Booking::whereKey($booking->id)->lockForUpdate()->firstOrFail();

            if ($booking->status === BookingStatus::Confirmed) {
                return [$booking, null]; // already handled (webhook + sync both arrive)
            }

            if ($booking->status === BookingStatus::Cancelled) {
                // Cancelled before the payment landed: keep it cancelled and give the money back.
                // On a repeated webhook this retries a refund that failed earlier.
                if ($booking->stripe_refund_id) {
                    return [$booking, null];
                }

                $alreadyRecorded = $booking->stripe_payment_intent_id !== null;
                $booking->stripe_payment_intent_id = $paymentIntentId;
                $booking->paid_at ??= now();
                $booking->save();

                return [$booking, $alreadyRecorded ? 'refund_retry' : 'refund_late'];
            }

            // Normally still pending. If the hold expired before payment landed, only confirm
            // when nobody else has taken the dates in the meantime.
            $conflict = $booking->car->isBookedBetween(
                $booking->start_date->toDateString(),
                $booking->end_date->toDateString(),
                ignoreBookingId: $booking->id,
            );

            $booking->stripe_payment_intent_id = $paymentIntentId;
            $booking->paid_at = now();

            if ($conflict) {
                $booking->status = BookingStatus::Cancelled;
                $booking->cancelled_at = now();
                $booking->save();

                return [$booking, 'refund'];
            }

            $booking->status = BookingStatus::Confirmed;
            $booking->expires_at = null;
            $booking->save();

            return [$booking, 'confirmed'];
        });

        [$booking, $action] = $outcome;

        if ($action === 'confirmed') {
            $this->sendMail($booking, new BookingConfirmed($booking));
        }

        if (in_array($action, ['refund', 'refund_late', 'refund_retry'], true)) {
            $this->refund($booking);
        }

        if ($action === 'refund') {
            $this->sendMail($booking, new BookingCancelled($booking, 'Your payment arrived after the reservation hold expired and the car had been booked by someone else, so we refunded you in full.'));
        }

        if ($action === 'refund_late') {
            $this->sendMail($booking, new BookingCancelled($booking, 'This booking was cancelled before your payment finished processing, so we refunded you in full.'));
        }

        return $booking;
    }

    /** Cancels a booking and refunds it when it was paid. */
    public function cancel(Booking $booking, bool $byAdmin = false): Booking
    {
        if (! $byAdmin && ! $booking->canBeCancelledByCustomer()) {
            throw BookingException::cannotCancel();
        }

        if (! in_array($booking->status, [BookingStatus::PendingPayment, BookingStatus::Confirmed], true)) {
            throw BookingException::cannotCancel();
        }

        $wasPending = $booking->status === BookingStatus::PendingPayment;

        if ($wasPending && $booking->stripe_checkout_session_id) {
            try {
                $this->payments->expireCheckoutSession($booking->stripe_checkout_session_id);
            } catch (Throwable $e) {
                // The session may already be complete or expired; a late payment is then refunded by markPaid.
                Log::info('Could not expire checkout session', ['booking' => $booking->id, 'error' => $e->getMessage()]);
            }
        }

        // Refund first: if Stripe refuses, the booking stays confirmed and can be retried.
        if ($booking->isPaid()) {
            $this->refund($booking);
        }

        $booking->update([
            'status' => BookingStatus::Cancelled,
            'cancelled_at' => now(),
        ]);

        if (! $wasPending) {
            $this->sendMail($booking, new BookingCancelled(
                $booking,
                $byAdmin ? 'This booking was cancelled by our team.' : null,
            ));
        }

        return $booking->refresh();
    }

    /** Marks unpaid holds whose time ran out as expired (also run by the scheduler). */
    public function expireStaleHolds(): int
    {
        return Booking::where('status', BookingStatus::PendingPayment)
            ->where('expires_at', '<=', now())
            ->update(['status' => BookingStatus::Expired]);
    }

    private function refund(Booking $booking): void
    {
        if ($booking->stripe_refund_id || ! $booking->stripe_payment_intent_id) {
            return;
        }

        try {
            $refundId = $this->payments->refund($booking->stripe_payment_intent_id);
        } catch (Throwable $e) {
            Log::error('Stripe refund failed', ['booking' => $booking->id, 'error' => $e->getMessage()]);

            throw BookingException::paymentProvider('The refund could not be sent to Stripe. Please try again.');
        }

        $booking->update(['stripe_refund_id' => $refundId]);
    }

    private function sendMail(Booking $booking, $mailable): void
    {
        try {
            Mail::to($booking->user)->send($mailable);
        } catch (Throwable $e) {
            // A mail problem must never undo a payment or a cancellation.
            Log::error('Booking email failed', ['booking' => $booking->id, 'error' => $e->getMessage()]);
        }
    }
}
