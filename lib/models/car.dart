import 'package:flutter/material.dart';

import '../utils/format.dart';

class Car {
  final int id;
  final String brand;
  final String model;
  final int year;
  final String color;
  final String category;
  final double dailyPrice;
  final int seats;
  final String transmission;
  final String fuelType;
  final String? description;
  final String? imageUrl;

  /// False when the rental company has taken the car off the road.
  final bool isAvailable;

  /// Only sent by the API when the user is signed in.
  final bool? isFavorite;

  /// Dates that are already booked (only included on the car details endpoint).
  final List<DateTimeRange> bookedRanges;

  const Car({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    required this.color,
    required this.category,
    required this.dailyPrice,
    this.seats = 5,
    this.transmission = 'automatic',
    this.fuelType = 'petrol',
    this.description,
    this.imageUrl,
    this.isAvailable = true,
    this.isFavorite,
    this.bookedRanges = const [],
  });

  factory Car.fromJson(Map<String, dynamic> json) {
    return Car(
      id: json['id'] as int,
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      year: json['year'] as int? ?? 0,
      color: json['color'] as String? ?? '',
      category: json['category'] as String? ?? '',
      dailyPrice: (json['daily_price'] as num?)?.toDouble() ?? 0,
      seats: json['seats'] as int? ?? 5,
      transmission: json['transmission'] as String? ?? 'automatic',
      fuelType: json['fuel_type'] as String? ?? 'petrol',
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      isAvailable: json['is_available'] as bool? ?? true,
      isFavorite: json['is_favorite'] as bool?,
      bookedRanges: (json['booked_ranges'] as List? ?? const [])
          .map(
            (range) => DateTimeRange(
              start: DateTime.parse(range['start_date'] as String),
              end: DateTime.parse(range['end_date'] as String),
            ),
          )
          .toList(),
    );
  }

  String get name => '$brand $model';

  /// "$66/day"
  String get priceLabel => '${formatMoney(dailyPrice)}/day';

  String get transmissionLabel =>
      transmission.isEmpty ? '' : transmission[0].toUpperCase() + transmission.substring(1);

  String get fuelLabel =>
      fuelType.isEmpty ? '' : fuelType[0].toUpperCase() + fuelType.substring(1);

  bool isBookedOn(DateTime day) {
    final d = dateOnly(day);
    return bookedRanges.any(
      (range) => !d.isBefore(dateOnly(range.start)) && !d.isAfter(dateOnly(range.end)),
    );
  }
}
