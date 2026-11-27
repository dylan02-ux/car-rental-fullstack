<?php

namespace App\Exceptions;

use Illuminate\Http\JsonResponse;
use RuntimeException;

class BookingException extends RuntimeException
{
    public static function datesUnavailable(): self
    {
        return new self('This car is already booked for some of those dates. Please choose different dates.', 409);
    }

    public static function carUnavailable(): self
    {
        return new self('This car is not available for rent right now.', 409);
    }

    public static function cannotCancel(): self
    {
        return new self('This booking can no longer be cancelled.', 422);
    }

    public static function paymentProvider(string $message = 'The payment provider could not be reached. Please try again.'): self
    {
        return new self($message, 502);
    }

    public function render(): JsonResponse
    {
        return response()->json(['message' => $this->getMessage()], $this->getCode() ?: 422);
    }
}
