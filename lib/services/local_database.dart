import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/booking.dart';

class LocalDatabase {
  static const String key = 'saved_bookings';

  static final ValueNotifier<List<Booking>>
      bookingsNotifier =
      ValueNotifier<List<Booking>>([]);

  static bool _initialized = false;

  // ------------------------------------------------------------
  // INITIALIZE DATABASE
  // ------------------------------------------------------------

  static Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    final prefs =
        await SharedPreferences.getInstance();

    await prefs.reload();

    final List<String> savedBookings =
        prefs.getStringList(key) ?? [];

    final List<Booking> loadedBookings = [];

    bool bookingDataChanged = false;

    for (final item in savedBookings) {
      try {
        final decoded =
            jsonDecode(item);

        final oldBooking =
            Booking.fromJson(
          Map<String, dynamic>.from(
            decoded,
          ),
        );

        // Recalculate old bookings using
        // the new inclusive date system.
        final updatedBooking =
            _recalculateBooking(
          oldBooking,
        );

        if (updatedBooking.numberOfDays !=
                oldBooking.numberOfDays ||
            updatedBooking.totalPrice !=
                oldBooking.totalPrice) {
          bookingDataChanged = true;
        }

        loadedBookings.add(
          updatedBooking,
        );
      } catch (error) {
        debugPrint(
          'Error loading booking: $error',
        );
      }
    }

    bookingsNotifier.value =
        List<Booking>.from(
      loadedBookings,
    );

    _initialized = true;

    debugPrint(
      'Database initialized with '
      '${loadedBookings.length} bookings.',
    );

    // If old bookings had the old day
    // calculation, save the corrected
    // values back into SharedPreferences.
    if (bookingDataChanged) {
      await _saveToStorage();

      debugPrint(
        'Old booking totals were updated.',
      );
    }
  }

  // ------------------------------------------------------------
  // GET DAILY PRICE FROM CAR PRICE STRING
  // ------------------------------------------------------------

  static double _getDailyPrice(
    Booking booking,
  ) {
    final match = RegExp(
      r'[\d.]+',
    ).firstMatch(
      booking.car.price,
    );

    if (match == null) {
      return 0;
    }

    return double.tryParse(
          match.group(0)!,
        ) ??
        0;
  }

  // ------------------------------------------------------------
  // RECALCULATE BOOKING
  // ------------------------------------------------------------

  static Booking _recalculateBooking(
    Booking booking,
  ) {
    final difference =
        booking.endDate
            .difference(
              booking.startDate,
            )
            .inDays;

    // Inclusive date calculation:
    //
    // 14 Sep → 17 Sep
    // = 4 rental days
    final int correctedDays =
        difference + 1;

    final double dailyPrice =
        _getDailyPrice(
      booking,
    );

    final double correctedTotal =
        dailyPrice *
            correctedDays;

    return Booking(
      car: booking.car,
      startDate:
          booking.startDate,
      endDate:
          booking.endDate,
      numberOfDays:
          correctedDays,
      totalPrice:
          correctedTotal,
      status:
          booking.status,
    );
  }

  // ------------------------------------------------------------
  // SAVE LIVE LIST TO SHARED PREFERENCES
  // ------------------------------------------------------------

  static Future<void> _saveToStorage() async {
    final prefs =
        await SharedPreferences.getInstance();

    final List<String> encodedBookings =
        bookingsNotifier.value.map(
      (booking) {
        return jsonEncode(
          booking.toJson(),
        );
      },
    ).toList();

    final bool saved =
        await prefs.setStringList(
      key,
      encodedBookings,
    );

    debugPrint(
      'Booking storage updated: $saved',
    );

    debugPrint(
      'Bookings in live database: '
      '${bookingsNotifier.value.length}',
    );
  }

  // ------------------------------------------------------------
  // SAVE BOOKING
  // ------------------------------------------------------------

  static Future<void> saveBooking(
    Booking booking,
  ) async {
    await initialize();

    final List<Booking> updated =
        List<Booking>.from(
      bookingsNotifier.value,
    );

    updated.add(
      booking,
    );

    bookingsNotifier.value =
        updated;

    await _saveToStorage();

    debugPrint(
      'Booking added: '
      '${booking.car.brand} '
      '${booking.car.model}',
    );
  }

  // ------------------------------------------------------------
  // GET SAVED BOOKINGS
  // ------------------------------------------------------------

  static Future<List<Booking>>
      getSavedBookings() async {
    await initialize();

    return List<Booking>.from(
      bookingsNotifier.value,
    );
  }

  // ------------------------------------------------------------
  // CHECK OVERLAPPING BOOKING
  // ------------------------------------------------------------

  static Future<bool>
      hasOverlappingBooking({
    required int carId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await initialize();

    for (final booking
        in bookingsNotifier.value) {
      if (booking.car.id != carId) {
        continue;
      }

      final bool overlaps =
          !startDate.isAfter(
            booking.endDate,
          ) &&
          !endDate.isBefore(
            booking.startDate,
          );

      if (overlaps) {
        return true;
      }
    }

    return false;
  }

  // ------------------------------------------------------------
  // CHECK IF TWO BOOKINGS ARE THE SAME
  // ------------------------------------------------------------

  static bool _sameBooking(
    Booking first,
    Booking second,
  ) {
    return first.car.id ==
            second.car.id &&
        first.startDate ==
            second.startDate &&
        first.endDate ==
            second.endDate;
  }

  // ------------------------------------------------------------
  // DELETE ONE EXACT BOOKING
  // ------------------------------------------------------------

  static Future<void> deleteBooking(
    Booking bookingToDelete,
  ) async {
    await initialize();

    final List<Booking> updated =
        List<Booking>.from(
      bookingsNotifier.value,
    );

    final index =
        updated.indexWhere(
      (booking) => _sameBooking(
        booking,
        bookingToDelete,
      ),
    );

    if (index == -1) {
      debugPrint(
        'Booking not found.',
      );

      return;
    }

    final removedBooking =
        updated.removeAt(
      index,
    );

    bookingsNotifier.value =
        updated;

    await _saveToStorage();

    debugPrint(
      'Booking removed: '
      '${removedBooking.car.brand} '
      '${removedBooking.car.model} '
      '${removedBooking.startDate} '
      'to ${removedBooking.endDate}',
    );
  }

  // ------------------------------------------------------------
  // CLEAR ALL BOOKINGS
  // ------------------------------------------------------------

  static Future<void> clearBookings() async {
    await initialize();

    bookingsNotifier.value =
        <Booking>[];

    final prefs =
        await SharedPreferences.getInstance();

    await prefs.remove(
      key,
    );

    debugPrint(
      'All bookings cleared.',
    );
  }
}