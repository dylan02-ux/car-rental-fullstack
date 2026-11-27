# Car Rental App (Flutter)

Flutter front end for the car rental project. It talks to the Laravel API in
[`../car_rental_api`](../car_rental_api) for cars, accounts, favorites and bookings.

## What it does

- **Guests can browse**: search, filter (category, price, sort), car details.
- **Favorites without an account**: guests can tap ♥ any time; favorites are saved in the browser and
  added to their account when they sign in.
- **Sign in only to rent**: tapping *Rent this car* asks guests to sign in or sign up, then brings them
  straight back to the car they picked.
- **Booking**: pick dates (already-booked days are greyed out), see the total calculated by the server.
- **Payment**: demo card screen (no real money, card details never leave the device).
  The backend can also be switched to real Stripe test mode (`PAYMENT_MODE=stripe`).
- **Confirmation** screen + confirmation email (sent by Laravel).
- Favorites and rentals are saved per user in MySQL. Rentals can be cancelled before pick-up (refunded).

## Logins (for the showcase)

| Who | Where | Email | Password |
|---|---|---|---|
| Customer (demo) | the Flutter app: tap **Continue with demo account**, or type it in | `demo@driveeasy.test` | `Demo12345` |
| Employee (admin) | admin panel: http://localhost:8000/admin | `admin@driveeasy.test` | `Admin12345` |

These are demo accounts created by the database seeder (`php artisan migrate:fresh --seed`).
Visitors can also create their own customer account in the app.

## Run it

1. Start MySQL in **XAMPP Manager**.
2. Start the backend (see `../car_rental_api/README.md`):
   ```bash
   cd ../car_rental_api
   php artisan serve
   ```
3. Start the app:
   ```bash
   flutter run -d chrome --web-port 5050
   ```
   Port **5050**, not 5000: on macOS, port 5000 is used by AirPlay Receiver.

Different API address? `flutter run -d chrome --web-port 5050 --dart-define=API_BASE_URL=http://my-server/api`

## Code map

| Folder | What's in it |
|---|---|
| `lib/services/` | `api_client` (HTTP + token), `auth_service`, `car_service`, `favorites_service`, `booking_service`, `theme_database` |
| `lib/models/` | `Car`, `Booking`, `BookingQuote`, `AppUser` (parsed from the API's JSON) |
| `lib/pages/` | Screens: home, category, car details, auth, booking → payment → confirmation, favorites, rentals, profile |
| `lib/widgets/` | Shared UI: car image, empty/error states, favorite button, `requireAuth()` sign-in gate |

## Tests

```bash
flutter test
```
