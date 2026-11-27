<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Payments\PaymentGateway;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Throwable;

class StripeWebhookController extends Controller
{
    private const HANDLED = [
        'checkout.session.completed',
        'checkout.session.async_payment_succeeded',
        'checkout.session.expired',
    ];

    public function __invoke(Request $request, PaymentGateway $payments, BookingService $bookings): JsonResponse
    {
        try {
            $event = $payments->parseWebhook($request->getContent(), (string) $request->header('Stripe-Signature'));
        } catch (Throwable $e) {
            Log::warning('Rejected Stripe webhook', ['error' => $e->getMessage()]);

            return response()->json(['message' => 'Invalid signature.'], 400);
        }

        if (in_array($event->type, self::HANDLED, true) && $event->checkoutSession) {
            // Exceptions bubble up as a 500 so Stripe retries the event later.
            $bookings->handleCheckoutSession($event->checkoutSession);
        }

        return response()->json(['received' => true]);
    }
}
