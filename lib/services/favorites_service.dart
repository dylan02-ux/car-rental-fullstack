import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/car.dart';
import 'api_client.dart';
import 'auth_service.dart';
import 'car_service.dart';

/// Favorite cars.
///
/// - Guests: no account needed. Saved in this browser (car ids in SharedPreferences).
/// - Signed in: saved in MySQL through the API, so they follow the account.
/// - When a guest signs in, their device favorites are added to the account.
class FavoritesService {
  FavoritesService._();

  static const String _guestKey = 'guest_favorite_ids';

  static final ValueNotifier<Set<int>> favoriteIds = ValueNotifier<Set<int>>({});

  static bool isFavorite(int carId) => favoriteIds.value.contains(carId);

  /// Guest mode: load the favorites saved in this browser.
  static Future<void> loadGuest() async {
    favoriteIds.value = await _readGuestIds();
  }

  /// Signed in: load the account's favorites.
  static Future<void> load() async {
    await fetchFavorites();
  }

  static Future<List<Car>> fetchFavorites() async {
    if (!AuthService.isLoggedIn) {
      final ids = favoriteIds.value;
      if (ids.isEmpty) return [];
      final cars = await CarService.fetchCars(ids: ids);
      // Newest favorite first (ids are stored in the order they were added).
      final order = ids.toList().reversed.toList();
      cars.sort((a, b) => order.indexOf(a.id).compareTo(order.indexOf(b.id)));
      return cars;
    }

    final data = await ApiClient.get('/favorites');
    final cars = [
      for (final json in data['data'] as List) Car.fromJson(json as Map<String, dynamic>),
    ];
    favoriteIds.value = {for (final car in cars) car.id};
    return cars;
  }

  /// Returns the new state. Updates the heart immediately and rolls back if the request fails.
  static Future<bool> toggle(Car car) async {
    final wasFavorite = isFavorite(car.id);
    _set(car.id, !wasFavorite);

    if (!AuthService.isLoggedIn) {
      await _writeGuestIds(favoriteIds.value);
      return !wasFavorite;
    }

    try {
      if (wasFavorite) {
        await ApiClient.delete('/favorites/${car.id}');
      } else {
        await ApiClient.post('/favorites/${car.id}');
      }
    } catch (_) {
      _set(car.id, wasFavorite);
      rethrow;
    }

    return !wasFavorite;
  }

  /// Called right after signing in: moves this browser's favorites into the account.
  static Future<void> mergeGuestFavoritesIntoAccount() async {
    final guestIds = await _readGuestIds();
    if (guestIds.isEmpty) return;

    for (final id in guestIds) {
      try {
        await ApiClient.post('/favorites/$id');
      } on ApiException catch (error) {
        // A car that no longer exists shouldn't block the rest.
        debugPrint('Could not move favorite $id to the account: $error');
      }
    }

    await _writeGuestIds({});
  }

  /// Signed out: show this browser's guest favorites again (empty after a merge).
  static Future<void> clear() async {
    favoriteIds.value = {};
    await loadGuest();
  }

  static void _set(int carId, bool favorite) {
    // A LinkedHashSet keeps insertion order, used for "newest first" in guest mode.
    final updated = Set<int>.from(favoriteIds.value);
    favorite ? updated.add(carId) : updated.remove(carId);
    favoriteIds.value = updated;
  }

  static Future<Set<int>> _readGuestIds() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_guestKey) ?? const [];
    return {for (final id in stored) ?int.tryParse(id)};
  }

  static Future<void> _writeGuestIds(Set<int> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_guestKey, [for (final id in ids) '$id']);
  }
}
