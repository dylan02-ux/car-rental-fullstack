<?php

namespace App\Filament\Auth;

use Filament\Auth\Pages\Login as BaseLogin;
use Illuminate\Contracts\Support\Htmlable;

/**
 * Admin login for showcasing: the demo employee account is already filled in,
 * so visitors only press "Sign in". Turn off with DEMO_LOGINS=false in .env.
 */
class Login extends BaseLogin
{
    public function mount(): void
    {
        parent::mount();

        if (config('app.demo_logins')) {
            $this->form->fill([
                'email' => config('app.demo_admin.email'),
                'password' => config('app.demo_admin.password'),
                'remember' => true,
            ]);
        }
    }

    public function getSubheading(): string|Htmlable|null
    {
        return config('app.demo_logins')
            ? 'Demo employee account filled in. Just press Sign in.'
            : parent::getSubheading();
    }
}
