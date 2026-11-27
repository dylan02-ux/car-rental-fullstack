@php($car = $booking->car)
<x-mail::message>
# You're all set, {{ $booking->user->name }}!

Your payment went through and your car is reserved.

<x-mail::panel>
**{{ $car->year }} {{ $car->brand }} {{ $car->model }}**<br>
{{ $car->category->value }} · {{ $car->color }} · {{ $car->seats }} seats · {{ ucfirst($car->transmission) }}
</x-mail::panel>

<x-mail::table>
| | |
|:--|--:|
| Booking reference | **{{ $booking->reference }}** |
| Pick-up | {{ $booking->start_date->format('l, M j, Y') }} |
| Return | {{ $booking->end_date->format('l, M j, Y') }} |
| Rental length | {{ $booking->days }} {{ Str::plural('day', $booking->days) }} |
| Daily rate | ${{ number_format($booking->daily_price, 2) }} |
| **Total paid** | **${{ number_format($booking->total_price, 2) }} {{ strtoupper($booking->currency) }}** |
</x-mail::table>

Payment reference: {{ $booking->stripe_payment_intent_id }}

You can cancel for a full refund any time before your pick-up day from the **Rentals** tab in the app.

Have a great trip,<br>
{{ config('app.name') }}
</x-mail::message>
