<?php

namespace App\Http\Requests;

use App\Models\Car;
use Illuminate\Foundation\Http\FormRequest;

class BookingDatesRequest extends FormRequest
{
    public const MAX_DAYS = 60;

    public function rules(): array
    {
        return [
            'car_id' => ['required', 'integer', 'exists:cars,id'],
            'start_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
            'end_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:start_date'],
        ];
    }

    public function after(): array
    {
        return [function ($validator) {
            if ($validator->errors()->isNotEmpty()) {
                return;
            }

            $days = now()->parse($this->start_date)->diffInDays($this->end_date) + 1;

            if ($days > self::MAX_DAYS) {
                $validator->errors()->add('end_date', 'Rentals can be at most '.self::MAX_DAYS.' days.');
            }
        }];
    }

    public function car(): Car
    {
        return Car::findOrFail($this->integer('car_id'));
    }
}
