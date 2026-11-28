# 🚗 DriveEasy: Full-Stack Car Rental App

A complete car rental system: a **Flutter** app for customers, a **Laravel** REST API with a **MySQL**
database, and an **admin panel** for employees.

Customers browse and search cars without an account, save favorites, sign up when they want to rent,
pick their dates, pay on a demo payment screen and get a confirmation screen plus a confirmation email.
Employees manage the fleet, bookings and customers from the admin dashboard.

<!-- Screenshots: add images to docs/screenshots/ and list them here, e.g.
![Home](docs/screenshots/app-home.png)
-->

---

## 📦 What's inside

| Folder | What it is | Built with |
|---|---|---|
| [`flutter_Car_Rental_project/`](flutter_Car_Rental_project) | Customer app (runs in Chrome) | Flutter, Dart |
| [`car_rental_api/`](car_rental_api) | REST API + admin panel | PHP, Laravel 12, Filament 4, MySQL |

Each folder has its own README with full details.

---

## ✨ Features

**Customer app**
- Browse 46 cars in 5 categories: Economy, Family, Luxury, Sports, SUV
- Search (brand, model, color, year) and filters (category, price range, sort, available only)
- Car details with photos, specs and the dates already booked
- Favorites without an account, moved into the account after signing in
- Sign in / sign up only when renting, and back to the same car afterwards
- 3-step booking: dates → payment → confirmation, with a confirmation email
- My Rentals: Upcoming, Active, Completed and Cancelled, with cancel & refund before pick-up
- Light and dark mode

**Backend & admin panel**
- REST API with token authentication (Laravel Sanctum)
- Server-side booking rules: price calculation, no double bookings, 30-minute payment holds
- Demo payment mode for showcasing, plus a switch for real Stripe test payments
- Booking confirmation and cancellation emails
- Admin dashboard: revenue chart, bookings by category, live stats, latest bookings
- Manage cars (photos, prices, availability), bookings (cancel & refund) and users
- 42 automated tests

---

## 🛠 Tech stack

| Layer | Technology |
|---|---|
| Mobile / web app | Flutter, Dart, Material Design 3 |
| Backend | PHP 8.4, Laravel 12 |
| Admin panel | Filament 4 (Livewire, Tailwind CSS) |
| Database | MySQL |
| Authentication | Laravel Sanctum |
| Payments | Demo mode / Stripe Checkout (test mode) |
| Emails | Laravel Mail |
| Tests | PHPUnit, Flutter test |

---

## ▶️ Run it locally

You need Flutter, PHP 8.2+ (with the `intl` extension), Composer and MySQL (e.g. XAMPP).

**1. Backend + admin panel**
```bash
cd car_rental_api
composer install
cp .env.example .env          # set your MySQL database name, user, password and port
php artisan key:generate
php artisan migrate --seed    # 46 cars, demo accounts, demo bookings
php artisan storage:link
php artisan serve             # http://localhost:8000
```

**2. App**
```bash
cd flutter_Car_Rental_project
flutter pub get
flutter run -d chrome --web-port 5050
```

**3. Try it, no typing needed**
- **App:** tap **Continue with demo account** on the sign-in screen.
- **Admin panel:** open http://localhost:8000/admin. The demo employee login is already filled in, so just press **Sign in**.
