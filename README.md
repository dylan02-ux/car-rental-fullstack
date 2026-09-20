# 🚗 Flutter Car Rental App

A modern car rental application built with Flutter.

This project allows users to browse cars by category, view car details, save favorite cars, select rental dates, confirm bookings, manage rental history, edit profile information, and switch between light and dark mode.

---

## ✨ Features

- Browse cars from multiple categories
- Economy, Family, Luxury, Sports, and SUV sections
- Search cars by:
  - Brand
  - Model
  - Category
  - Color
  - Year
- View detailed car information
- Add and remove favorite cars
- Favorites saved locally
- Select rental pickup and return dates
- Automatic rental day calculation
- Automatic total price calculation
- Prevent overlapping bookings for the same car
- Rental history
- Upcoming, Active, and Completed rental statuses
- Cancel active/upcoming rentals
- Editable user profile
- Light mode
- Dark mode
- Theme preference saved locally
- Responsive mobile-style user interface

---

## 📱 Main Screens

### Home
The Home page provides:

- Car search
- Category navigation
- Featured cars
- Favorite controls
- Quick access to car details

### Categories

Cars are separated into:

- Economy
- Family
- Luxury
- Sports
- SUV

Each category contains its own collection of cars.

### Car Details

The car details screen displays:

- Car image
- Brand and model
- Year
- Color
- Category
- Price per day
- Availability
- Rental date selection
- Number of rental days
- Total rental price

### Favorites

Users can save cars to their Favorites page and remove them whenever they want.

Favorite cars are stored locally using SharedPreferences.

### Rentals

Confirmed rentals appear in the My Rentals page.

Each rental displays:

- Car information
- Pickup date
- Return date
- Number of days
- Total price
- Rental status

Rental statuses include:

- Upcoming
- Active
- Completed

### Profile

The Profile page includes:

- Personal Information
- Favorites
- Rental History
- Notifications
- Appearance
- About

Users can edit their:

- Name
- Email
- Phone number

Profile information is stored locally.

---

## 🌙 Light & Dark Mode

The application supports:

- Light Mode
- Dark Mode

The selected theme is stored locally and restored when the application starts again.

---

## 💾 Local Storage

The application uses `SharedPreferences` to store:

- Favorite cars
- Rental bookings
- User profile information
- Theme preference

This means the application can preserve user data between sessions without requiring an external database.

---

## 🚘 Car Categories

The application currently includes cars from five categories:

| Category | Examples |
|---|---|
| Economy | Honda Civic, Honda Fit, Toyota Corolla |
| Family | Honda Accord, Toyota RAV4, Subaru Outback |
| Luxury | Aston Martin DB12, Audi A8, BMW 7 Series |
| Sports | Porsche 911, Audi R8, Lamborghini Huracán |
| SUV | Jeep Grand Cherokee, Ford Explorer, Toyota Highlander |

---

## 🛠 Technologies Used

- Flutter
- Dart
- Material Design
- SharedPreferences
- Local asset images
- Git
- GitHub

---

## 📂 Project Structure

```text
lib/
├── models/
│   ├── booking.dart
│   └── car.dart
│
├── pages/
│   ├── car_details_page.dart
│   ├── category_cars_page.dart
│   ├── favorites_page.dart
│   ├── home_page.dart
│   ├── profile_page.dart
│   └── saved_cars_page.dart
│
├── services/
│   ├── car_data.dart
│   ├── favorites_database.dart
│   ├── local_database.dart
│   ├── profile_database.dart
│   └── theme_database.dart
│
├── home_screen.dart
└── main.dart
