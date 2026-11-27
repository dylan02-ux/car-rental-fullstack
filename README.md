# 🚗 Flutter Car Rental App

A modern car rental application built with Flutter, connected to a **Laravel + MySQL backend**
([`car_rental_api`](../car_rental_api)).

Guests can browse cars by category, search and filter, view car details and save favorites without an account.
To rent a car they sign in or sign up, pick their dates, pay on a demo payment screen and get a
confirmation screen plus a confirmation email. Rentals and favorites are saved per user in MySQL,
and employees manage cars and bookings in an admin panel.

---

## 🔑 Logins (for the showcase)

| Who | Where | Email | Password |
|---|---|---|---|
| Customer (demo) | the app: tap **Continue with demo account**, or type it in | `demo@driveeasy.test` | `Demo12345` |
| Employee (admin) | admin panel: http://localhost:8000/admin | `admin@driveeasy.test` | `Admin12345` |

These are demo accounts created by the backend's database seeder. Visitors can also create their own customer account in the app.

---

## ▶️ Run it

1. Start MySQL in **XAMPP Manager**.
2. Start the backend (full steps in the backend README):
   ```bash
   cd ../car_rental_api
   php artisan serve
   ```
3. Start the app:
   ```bash
   flutter run -d chrome --web-port 5050
   ```
   Use port **5050**, not 5000: on macOS, port 5000 is used by AirPlay Receiver.

Different API address? `flutter run -d chrome --web-port 5050 --dart-define=API_BASE_URL=http://my-server/api`

---

## ✨ Features

- Browse cars from five categories: Economy, Family, Luxury, Sports and SUV
- Search cars by brand, model, category, color or year (searched on the server)
- Filters: category, price range, sort order, available cars only
- Detailed car information: year, color, seats, transmission, fuel, description, dates already booked
- **Favorites without an account**: saved in the browser for guests, added to the account after signing in
- **Sign in / sign up** with email and password, only needed to rent
- After signing in, users go straight back to the car they picked
- Booking: pick-up and return dates, booked days greyed out, total price calculated by the server
- Overlapping bookings for the same car are blocked on the server
- **Demo payment** screen (no real money, card details never leave the device);
  the backend can also switch to real Stripe test mode
- Confirmation screen + confirmation email with the booking details
- My Rentals: Upcoming, Active, Completed, Awaiting payment and Cancelled statuses
- Cancel upcoming rentals for a full (demo) refund, with a cancellation email
- Profile with real account details (edit name, email, phone) and log out
- Light mode and dark mode (theme saved locally)

---

## 📱 Main Screens

### Home
Car search, filter sheet, category navigation, popular cars and favorite hearts.

### Categories
Each category (Economy, Family, Luxury, Sports, SUV) loads its own cars from the API.

### Car Details
Car image, brand and model, year, color, seats, transmission, fuel, price per day, availability,
description and the dates that are already booked. **Rent this car** starts the booking.

### Sign in / Sign up
Opens on top of the current screen when a guest tries to rent.
Includes a one-tap **Continue with demo account** button for showcasing.

### Booking → Payment → Confirmation
1. **Dates**: pick rental dates and see the server-calculated price
2. **Payment**: demo card form (pre-filled test card), dates are held for 30 minutes
3. **Done**: booking reference, dates, total paid, and a note that the confirmation email was sent

### Favorites
Saved cars, for guests (on this device) and signed-in users (in their account).

### My Rentals
Each rental shows the car, pick-up and return dates, number of days, total price and status,
with **Cancel** (before pick-up) or **Pay now** (for unpaid bookings).

### Profile
Personal information, favorites, rental history, notifications, appearance and log out.

---

## 🚘 Car Categories

The backend is seeded with 46 cars:

| Category | Examples |
|---|---|
| Economy | Honda Civic, Honda Fit, Toyota Corolla |
| Family | Honda Accord, Toyota RAV4, Subaru Outback |
| Luxury | Aston Martin DB12, Audi A8, BMW 7 Series |
| Sports | Porsche 911, Audi R8, Lamborghini Huracán |
| SUV | Jeep Grand Cherokee, Ford Explorer, Toyota Highlander |

---

## 🛠 Technologies Used

- Flutter / Dart, Material Design 3
- `http` for the REST API, `shared_preferences` for the login token, guest favorites and theme
- Laravel 12 API with Sanctum authentication (separate project)
- MySQL (XAMPP)
- Filament admin panel for employees
- Laravel Mail for booking emails
- Git / GitHub

---

## 📂 Project Structure

```text
lib/
├── models/
│   ├── app_user.dart
│   ├── booking.dart          # Booking + BookingQuote
│   └── car.dart
│
├── pages/
│   ├── auth_page.dart                 # sign in / sign up
│   ├── booking_page.dart              # step 1: dates
│   ├── payment_page.dart              # step 2: demo payment
│   ├── booking_confirmation_page.dart # step 3: done
│   ├── car_details_page.dart
│   ├── category_cars_page.dart
│   ├── favorites_page.dart
│   ├── home_page.dart
│   ├── profile_page.dart
│   └── saved_cars_page.dart           # My Rentals
│
├── services/
│   ├── api_client.dart        # HTTP + login token
│   ├── auth_service.dart
│   ├── booking_service.dart
│   ├── car_service.dart
│   ├── favorites_service.dart
│   └── theme_database.dart
│
├── utils/format.dart          # dates and money
├── widgets/                   # car image, empty states, favorite button, sign-in gate
├── config.dart                # API address
├── home_screen.dart           # bottom navigation
└── main.dart
```

---

## 🧪 Tests

```bash
flutter test
```
