<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\BookingDatesRequest;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class BookingController extends Controller
{
    public function __construct(private readonly BookingService $bookings) {}

    /** Price and availability for a date range. Public, so guests can see the total too. */
    public function quote(BookingDatesRequest $request): JsonResponse
    {
        $car = $request->car();
        $quote = $this->bookings->quote($car, $request->start_date, $request->end_date);

        return response()->json(['data' => $quote->toArray() + [
            'available' => $car->is_active
                && ! $car->isBookedBetween($quote->startDate->toDateString(), $quote->endDate->toDateString()),
        ]]);
    }

    public function index(Request $request): AnonymousResourceCollection
    {
        $this->bookings->expireStaleHolds();

        $bookings = $request->user()->bookings()
            ->with('car')
            ->whereIn('status', ['pending_payment', 'confirmed', 'cancelled'])
            ->orderByDesc('start_date')
            ->get();

        return BookingResource::collection($bookings);
    }

    /** Creates a payment hold and returns the Stripe Checkout URL the app should open. */
    public function store(BookingDatesRequest $request): JsonResponse
    {
        [$booking, $checkoutUrl] = $this->bookings->startCheckout(
            $request->user(),
            $request->car(),
            $request->start_date,
            $request->end_date,
        );

        return response()->json([
            'data' => new BookingResource($booking->load('car')),
            // null in demo mode: the app shows its own payment screen and then calls /pay.
            'checkout_url' => $checkoutUrl ?: null,
            'payment_mode' => config('services.payments.mode'),
        ], 201);
    }

    /** Also checks Stripe, so the confirmation screen works even before the webhook arrives. */
    public function show(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);

        return new BookingResource($this->bookings->syncWithStripe($booking)->load('car'));
    }

    /** Demo mode only: completes the payment from the app's demo card screen. */
    public function pay(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);

        return new BookingResource($this->bookings->payDemo($booking)->load('car'));
    }

    public function cancel(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);

        return new BookingResource($this->bookings->cancel($booking)->load('car'));
    }

    private function authorizeOwner(Request $request, Booking $booking): void
    {
        abort_unless($booking->user_id === $request->user()->id, 404);
    }
}
