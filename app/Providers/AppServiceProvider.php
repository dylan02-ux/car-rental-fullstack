<?php

namespace App\Providers;

use App\Payments\DemoPaymentGateway;
use App\Payments\PaymentGateway;
use App\Payments\StripePaymentGateway;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use Stripe\StripeClient;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(PaymentGateway::class, fn () => config('services.payments.mode') === 'stripe'
            ? new StripePaymentGateway(
                new StripeClient((string) config('services.stripe.secret')),
                config('services.stripe.webhook_secret'),
            )
            : new DemoPaymentGateway);
    }

    public function boot(): void
    {
        // Sign-in / sign-up: 10 attempts per minute per email + IP.
        RateLimiter::for('auth', fn (Request $request) => Limit::perMinute(10)->by(
            strtolower((string) $request->input('email')).'|'.$request->ip()
        ));
    }
}
