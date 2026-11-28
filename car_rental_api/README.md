# DriveEasy Rentals: API & Admin

Laravel 12 backend for the Flutter car rental app (`../flutter_Car_Rental_project`).

- **REST API** for the Flutter app (Sanctum bearer tokens)
- **Admin panel** at `/admin` (Filament 4): cars, bookings, users, dashboard
- **Payments**: demo mode for showcasing (default), or Stripe Checkout test mode (`PAYMENT_MODE=stripe`)
- **Emails** for booking confirmed / cancelled (Laravel Mail)

## Logins (for the showcase)

| Who | Where | Email | Password |
|---|---|---|---|
| Customer (demo) | the Flutter app: tap **Continue with demo account**, or type it in | `demo@driveeasy.test` | `Demo12345` |
| Employee (admin) | admin panel: http://localhost:8000/admin | `admin@driveeasy.test` | `Admin12345` |

These are demo accounts created by the database seeder (`php artisan migrate:fresh --seed`).
With `DEMO_LOGINS=true` (default) the admin login page comes pre-filled with the employee account, so visitors only press **Sign in**. Set it to `false` for real use.
Visitors can also create their own customer account in the app.

## Built with

| Part | Technology |
|---|---|
| Language | **PHP 8.4** |
| Framework | **Laravel 12** |
| Admin panel | **Filament 4** (built on Laravel Livewire, Blade and Tailwind CSS) |
| Database | **MySQL** (MariaDB via XAMPP) |
| API login | **Laravel Sanctum** (bearer tokens for the Flutter app) |
| Payments | Demo mode, or **Stripe Checkout** test mode (`stripe/stripe-php`) |
| Emails | **Laravel Mail** (Markdown email templates) |
| Tests | **PHPUnit** (41 feature tests) |

## Where things are

```text
car_rental_api/
├── app/
│   ├── Filament/                 # the admin panel
│   │   ├── Resources/Cars/       #   cars: list, add/edit form, details
│   │   ├── Resources/Bookings/   #   bookings: list with tabs, details, cancel & refund
│   │   ├── Resources/Users/      #   users and their booking history
│   │   ├── Widgets/              #   dashboard: stats, revenue chart, latest bookings
│   │   └── Auth/Login.php        #   admin login (pre-filled demo account)
│   ├── Http/Controllers/Api/     # the REST API the Flutter app calls
│   ├── Models/                   # Car, Booking, User
│   ├── Services/BookingService.php  # booking rules: price, overlaps, payment, refunds, emails
│   ├── Payments/                 # demo and Stripe payment gateways
│   └── Mail/                     # confirmation and cancellation emails
├── database/
│   ├── migrations/               # MySQL tables
│   └── seeders/                  # 46 cars, demo + admin accounts, demo bookings (+ car photos)
├── resources/views/mail/         # email templates
├── routes/api.php                # all API routes
└── tests/Feature/                # automated tests
```

## Requirements

- PHP 8.2+ with `intl`, `pdo_mysql` (Herd's PHP 8.4 has everything)
- Composer
- MySQL / MariaDB: XAMPP works. **XAMPP here listens on port 3308**, see `.env`.

## First-time setup

```bash
composer install
cp .env.example .env        # then check DB_PORT (3308 for this XAMPP) and the Stripe keys
php artisan key:generate
php artisan migrate --seed  # 46 cars, an admin, and a demo customer
php artisan storage:link
```

## Run it

```bash
php artisan serve           # http://localhost:8000
```

> **On this Mac:** the default `php` (XAMPP 8.2) is missing the `intl` extension the admin panel needs.
> Use Herd's PHP 8.4 instead:
> ```bash
> HERD_PHP_84_INI_SCAN_DIR= ~/Library/Application\ Support/Herd/bin/php84 artisan serve
> ```

| What | Where |
|---|---|
| API | `http://localhost:8000/api` |
| Admin panel | `http://localhost:8000/admin` (login above) |

Change `ADMIN_EMAIL` / `ADMIN_PASSWORD` in `.env` before re-seeding if you want a different admin login.

## Payments: demo mode (default)

`PAYMENT_MODE=demo` in `.env` needs no account. The app shows its own demo card screen and calls
`POST /api/bookings/{id}/pay`; the booking is marked paid with a `DEMO-PAY-...` reference, emails are sent,
and cancelling gives a `DEMO-REFUND-...`. No card details are sent to the server.

## Stripe (optional, `PAYMENT_MODE=stripe`)

1. Create a free Stripe account → **Developers → API keys** (make sure "Test mode" is on).
2. Put the keys in `.env`:
   ```
   STRIPE_KEY=pk_test_...
   STRIPE_SECRET=sk_test_...
   ```
3. Forward webhooks to your machine with the [Stripe CLI](https://docs.stripe.com/stripe-cli):
   ```bash
   brew install stripe/stripe-cli/stripe
   stripe login
   stripe listen --forward-to localhost:8000/api/stripe/webhook
   ```
   It prints a `whsec_...` secret: put it in `STRIPE_WEBHOOK_SECRET`.
4. Pay with test card **4242 4242 4242 4242**, any future date, any CVC.

The webhook isn't strictly required in development: when the app returns from Stripe it calls
`GET /api/bookings/{id}`, which checks the payment with Stripe directly.

## Emails

`MAIL_MAILER=log` (default) writes every email to `storage/logs/laravel.log`.
To see them in a real inbox, switch `.env` to Mailtrap or Gmail SMTP. No code changes are needed.

## Booking rules

- Price = daily rate × days, counting **both** pick-up and return day (14 → 17 Sep = 4 days). Always computed on the server.
- Starting checkout holds the dates for 31 minutes. Overlapping bookings are refused (HTTP 409).
- Customers can cancel up to the day before pick-up → full Stripe refund + cancellation email.
- Admins can cancel any active booking from the panel (also refunds).
- Unpaid holds expire automatically (`php artisan schedule:work` runs the clean-up every 5 min; it's also done lazily).

## API overview

| Method | Path | Auth |
|---|---|---|
| GET | `/api/cars?search=&category=&min_price=&max_price=&seats=&transmission=&available_only=&sort=` | – |
| GET | `/api/cars/{id}` (includes `booked_ranges`) | – |
| GET | `/api/cars/{id}/image` | – |
| GET | `/api/categories` | – |
| POST | `/api/bookings/quote` `{car_id, start_date, end_date}` | – |
| POST | `/api/register` `{name, email, password, password_confirmation, phone?}` | – |
| POST | `/api/login` `{email, password}` → `{token, user}` | – |
| POST | `/api/logout` | token |
| GET/PATCH | `/api/me` | token |
| GET | `/api/favorites` | token |
| POST/DELETE | `/api/favorites/{car}` | token |
| GET | `/api/bookings` | token |
| POST | `/api/bookings` `{car_id, start_date, end_date}` → `{data, checkout_url}` | token |
| GET | `/api/bookings/{id}` (syncs with Stripe) | token |
| POST | `/api/bookings/{id}/pay` (demo mode only) | token |
| POST | `/api/bookings/{id}/cancel` | token |
| POST | `/api/stripe/webhook` | Stripe signature |

Send `Accept: application/json` and `Authorization: Bearer <token>`.

## Tests

```bash
php artisan test
```

Tests use an in-memory SQLite database and a fake Stripe gateway, so they never touch MySQL or Stripe.
