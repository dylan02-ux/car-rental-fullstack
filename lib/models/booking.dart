import 'car.dart';

class Booking {
  final Car car;
  final DateTime startDate;
  final DateTime endDate;
  final int numberOfDays;
  final double totalPrice;
  final String status;

  const Booking({
    required this.car,
    required this.startDate,
    required this.endDate,
    required this.numberOfDays,
    required this.totalPrice,
    this.status = 'Active',
  });

  Map<String, dynamic> toJson() {
    return {
      'car': car.toJson(),
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'numberOfDays': numberOfDays,
      'totalPrice': totalPrice,
      'status': status,
    };
  }

  factory Booking.fromJson(
    Map<String, dynamic> json,
  ) {
    return Booking(
      car: Car.fromJson(
        Map<String, dynamic>.from(
          json['car'],
        ),
      ),
      startDate: DateTime.parse(
        json['startDate'],
      ),
      endDate: DateTime.parse(
        json['endDate'],
      ),
      numberOfDays:
          json['numberOfDays'] ?? 1,
      totalPrice:
          (json['totalPrice'] ?? 0)
              .toDouble(),
      status:
          json['status'] ?? 'Active',
    );
  }
}