<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Release dates held by checkouts that were never paid.
Schedule::call(fn () => app(App\Services\BookingService::class)->expireStaleHolds())
    ->name('bookings:expire-holds')
    ->everyFiveMinutes()
    ->withoutOverlapping();
