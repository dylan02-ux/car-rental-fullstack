import 'package:car_rental_project/models/booking.dart';
import 'package:car_rental_project/models/car.dart';
import 'package:car_rental_project/pages/payment_page.dart';
import 'package:car_rental_project/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> carJson({List<Map<String, String>> booked = const []}) => {
      'id': 30,
      'brand': 'BMW',
      'model': 'M4 Competition',
      'name': 'BMW M4 Competition',
      'year': 2024,
      'color': 'Portimao Blue',
      'category': 'Sports',
      'daily_price': 330,
      'seats': 4,
      'transmission': 'automatic',
      'fuel_type': 'petrol',
      'description': 'Fast.',
      'image_url': 'http://localhost:8000/api/cars/30/image?v=1',
      'is_available': true,
      'booked_ranges': booked,
    };

void main() {
  group('Car', () {
    test('parses the API response', () {
      final car = Car.fromJson(carJson());

      expect(car.name, 'BMW M4 Competition');
      expect(car.dailyPrice, 330.0);
      expect(car.priceLabel, r'$330/day');
      expect(car.transmissionLabel, 'Automatic');
      expect(car.isFavorite, isNull);
    });

    test('knows which days are booked (inclusive)', () {
      final car = Car.fromJson(carJson(booked: [
        {'start_date': '2026-12-07', 'end_date': '2026-12-09'},
      ]));

      expect(car.isBookedOn(DateTime(2026, 12, 6)), isFalse);
      expect(car.isBookedOn(DateTime(2026, 12, 7)), isTrue);
      expect(car.isBookedOn(DateTime(2026, 12, 9, 18, 30)), isTrue);
      expect(car.isBookedOn(DateTime(2026, 12, 10)), isFalse);
    });
  });

  group('Booking', () {
    Booking booking(String status, String start, String end) => Booking.fromJson({
          'id': 1,
          'reference': 'DR-ABC12345',
          'status': status,
          'start_date': start,
          'end_date': end,
          'days': 3,
          'daily_price': 330,
          'total_price': 990,
          'is_paid': status == 'confirmed',
          'car': carJson(),
        });

    test('shows Upcoming / Active / Completed for paid bookings', () {
      final now = DateTime(2026, 12, 8);

      expect(booking('confirmed', '2026-12-10', '2026-12-12').displayStatus(now), 'Upcoming');
      expect(booking('confirmed', '2026-12-07', '2026-12-09').displayStatus(now), 'Active');
      expect(booking('confirmed', '2026-12-01', '2026-12-03').displayStatus(now), 'Completed');
      expect(booking('pending_payment', '2026-12-10', '2026-12-12').displayStatus(now), 'Awaiting payment');
      expect(booking('cancelled', '2026-12-10', '2026-12-12').displayStatus(now), 'Cancelled');
    });

    test('includes the car', () {
      expect(booking('confirmed', '2026-12-10', '2026-12-12').car?.model, 'M4 Competition');
    });
  });

  group('formatting', () {
    test('money', () {
      expect(formatMoney(1900), r'$1,900');
      expect(formatMoney(264, cents: true), r'$264.00');
      expect(formatMoney(1234567.5, cents: true), r'$1,234,567.50');
    });

    test('dates', () {
      expect(apiDate(DateTime(2026, 9, 4)), '2026-09-04');
      expect(formatDate(DateTime(2026, 9, 14)), '14 Sep 2026');
      expect(pluralDays(1), '1 day');
      expect(pluralDays(4), '4 days');
    });
  });

  group('demo card form', () {
    test('card number uses the Luhn check', () {
      expect(isValidCardNumber('4242 4242 4242 4242'), isTrue);
      expect(isValidCardNumber('4242 4242 4242 4241'), isFalse);
      expect(isValidCardNumber('1234'), isFalse);
    });

    test('expiry must be MM/YY and not in the past', () {
      final now = DateTime(2026, 12, 1);
      expect(isValidExpiry('12/26', now), isTrue);
      expect(isValidExpiry('11/26', now), isFalse);
      expect(isValidExpiry('13/30', now), isFalse);
      expect(isValidExpiry('1230', now), isFalse);
    });
  });
}
