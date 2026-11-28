import '../utils/format.dart';
import 'car.dart';

enum BookingStatus { pendingPayment, confirmed, cancelled, expired }

BookingStatus _parseStatus(String? value) {
  switch (value) {
    case 'confirmed':
      return BookingStatus.confirmed;
    case 'cancelled':
      return BookingStatus.cancelled;
    case 'expired':
      return BookingStatus.expired;
    case 'pending_payment':
    default:
      return BookingStatus.pendingPayment;
  }
}

class Booking {
  final int id;
  final String reference;
  final BookingStatus status;
  final DateTime startDate;
  final DateTime endDate;
  final int days;
  final double dailyPrice;
  final double totalPrice;
  final String currency;
  final bool isPaid;
  final bool isRefunded;
  final bool canCancel;
  final DateTime? expiresAt;
  final Car? car;

  const Booking({
    required this.id,
    required this.reference,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.dailyPrice,
    required this.totalPrice,
    this.currency = 'usd',
    this.isPaid = false,
    this.isRefunded = false,
    this.canCancel = false,
    this.expiresAt,
    this.car,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'] as int,
      reference: json['reference'] as String? ?? '',
      status: _parseStatus(json['status'] as String?),
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      days: json['days'] as int? ?? 1,
      dailyPrice: (json['daily_price'] as num?)?.toDouble() ?? 0,
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'usd',
      isPaid: json['is_paid'] as bool? ?? false,
      isRefunded: json['is_refunded'] as bool? ?? false,
      canCancel: json['can_cancel'] as bool? ?? false,
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.parse(json['expires_at'] as String).toLocal(),
      car: json['car'] is Map<String, dynamic>
          ? Car.fromJson(json['car'] as Map<String, dynamic>)
          : null,
    );
  }

  /// What the Rentals tab shows: Upcoming / Active / Completed for paid bookings.
  String displayStatus([DateTime? now]) {
    switch (status) {
      case BookingStatus.pendingPayment:
        return 'Awaiting payment';
      case BookingStatus.cancelled:
        return 'Cancelled';
      case BookingStatus.expired:
        return 'Expired';
      case BookingStatus.confirmed:
        final today = dateOnly(now ?? DateTime.now());
        if (today.isBefore(dateOnly(startDate))) return 'Upcoming';
        if (today.isAfter(dateOnly(endDate))) return 'Completed';
        return 'Active';
    }
  }
}

/// Server-calculated price for a date range.
class BookingQuote {
  final DateTime startDate;
  final DateTime endDate;
  final int days;
  final double dailyPrice;
  final double totalPrice;
  final bool available;

  const BookingQuote({
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.dailyPrice,
    required this.totalPrice,
    required this.available,
  });

  factory BookingQuote.fromJson(Map<String, dynamic> json) {
    return BookingQuote(
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      days: json['days'] as int,
      dailyPrice: (json['daily_price'] as num).toDouble(),
      totalPrice: (json['total_price'] as num).toDouble(),
      available: json['available'] as bool? ?? true,
    );
  }
}
