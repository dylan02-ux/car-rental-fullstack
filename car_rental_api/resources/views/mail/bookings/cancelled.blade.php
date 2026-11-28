@php($car = $booking->car)
<x-mail::message>
# Your booking was cancelled

Hi {{ $booking->user->name }}, booking **{{ $booking->reference }}** for the
**{{ $car->year }} {{ $car->brand }} {{ $car->model }}**
({{ $booking->start_date->format('M j, Y') }} to {{ $booking->end_date->format('M j, Y') }}) has been cancelled.

@if ($note)
{{ $note }}

@endif
@if ($booking->stripe_refund_id)
<x-mail::panel>
A full refund of **${{ number_format($booking->total_price, 2) }} {{ strtoupper($booking->currency) }}** is on its way to your card.
It usually shows up within 5–10 business days.<br>
Refund reference: {{ $booking->stripe_refund_id }}
</x-mail::panel>
@endif

We hope to see you again soon,<br>
{{ config('app.name') }}
</x-mail::message>
