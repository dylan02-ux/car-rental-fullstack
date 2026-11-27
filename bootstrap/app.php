<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // API guests get a 401 JSON response; only the admin panel redirects to its login page.
        $middleware->redirectGuestsTo(fn (Illuminate\Http\Request $request) => $request->is('api/*') ? null : route('filament.admin.auth.login'));
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        // Expected business errors (dates taken, etc.) are not bugs; keep them out of the log.
        $exceptions->dontReport(App\Exceptions\BookingException::class);

        // Always answer API calls with JSON, even if the client forgets the Accept header.
        $exceptions->shouldRenderJsonWhen(
            fn (Illuminate\Http\Request $request) => $request->is('api/*') || $request->expectsJson()
        );
    })->create();
