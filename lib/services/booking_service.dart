import 'package:flutter/foundation.dart';

import '../models/booking.dart';
import '../utils/format.dart';
import 'api_client.dart';

class BookingCheckout {
  final Booking booking;

  /// Stripe Checkout page (Stripe mode only).
  final String? checkoutUrl;

  /// 'demo' or 'stripe', decided by the backend's PAYMENT_MODE.
  final String paymentMode;

  const BookingCheckout({
    required this.booking,
    required this.checkoutUrl,
    required this.paymentMode,
  });

  bool get usesStripe => paymentMode == 'stripe' && checkoutUrl != null;
}

/// The signed-in user's rentals, saved in MySQL through the API.
class BookingService {
  BookingService._();

  static final ValueNotifier<List<Booking>> bookings = ValueNotifier<List<Booking>>([]);

  static Future<List<Booking>> refresh() async {
    final data = await ApiClient.get('/bookings');
    final list = [
      for (final json in data['data'] as List) Booking.fromJson(json as Map<String, dynamic>),
    ];
    bookings.value = list;
    return list;
  }

  /// Price and availability, calculated by the server. Works for guests too.
  static Future<BookingQuote> quote({
    required int carId,
    required DateTime start,
    required DateTime end,
  }) async {
    final data = await ApiClient.post('/bookings/quote', {
      'car_id': carId,
      'start_date': apiDate(start),
      'end_date': apiDate(end),
    });
    return BookingQuote.fromJson(data['data'] as Map<String, dynamic>);
  }

  /// Holds the dates and starts payment.
  static Future<BookingCheckout> startCheckout({
    required int carId,
    required DateTime start,
    required DateTime end,
  }) async {
    final data = await ApiClient.post('/bookings', {
      'car_id': carId,
      'start_date': apiDate(start),
      'end_date': apiDate(end),
    });

    final checkout = BookingCheckout(
      booking: Booking.fromJson(data['data'] as Map<String, dynamic>),
      checkoutUrl: data['checkout_url'] as String?,
      paymentMode: data['payment_mode'] as String? ?? 'demo',
    );

    _upsert(checkout.booking);
    return checkout;
  }

  /// Demo mode: completes the payment. No card details are sent.
  static Future<Booking> payDemo(int bookingId) async {
    final data = await ApiClient.post('/bookings/$bookingId/pay');
    final booking = Booking.fromJson(data['data'] as Map<String, dynamic>);
    _upsert(booking);
    return booking;
  }

  /// Also checks Stripe for the latest payment status (Stripe mode).
  static Future<Booking> fetchBooking(int bookingId) async {
    final data = await ApiClient.get('/bookings/$bookingId');
    final booking = Booking.fromJson(data['data'] as Map<String, dynamic>);
    _upsert(booking);
    return booking;
  }

  static Future<Booking> cancel(int bookingId) async {
    final data = await ApiClient.post('/bookings/$bookingId/cancel');
    final booking = Booking.fromJson(data['data'] as Map<String, dynamic>);
    _upsert(booking);
    return booking;
  }

  static void clear() {
    bookings.value = [];
  }

  static void _upsert(Booking booking) {
    final list = List<Booking>.from(bookings.value);
    final index = list.indexWhere((b) => b.id == booking.id);
    index == -1 ? list.insert(0, booking) : list[index] = booking;
    bookings.value = list;
  }
}
