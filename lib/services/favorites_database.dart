import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/car.dart';

class FavoritesDatabase {
  static const String key = 'favorite_cars';

  static final ValueNotifier<int> favoritesChanged =
      ValueNotifier<int>(0);

  static Future<void> addFavorite(Car car) async {
    final prefs = await SharedPreferences.getInstance();

    final List<String> favorites =
        prefs.getStringList(key) ?? [];

    final bool alreadySaved = favorites.any((item) {
      final decoded = jsonDecode(item);

      return decoded['id'] == car.id;
    });

    if (!alreadySaved) {
      favorites.add(
        jsonEncode(car.toJson()),
      );

      await prefs.setStringList(
        key,
        favorites,
      );

      favoritesChanged.value++;
    }
  }

  static Future<List<Car>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    final List<String> favorites =
        prefs.getStringList(key) ?? [];

    return favorites.map((item) {
      final decoded = jsonDecode(item);

      return Car.fromJson(decoded);
    }).toList();
  }

  static Future<void> removeFavorite(int id) async {
    final prefs = await SharedPreferences.getInstance();

    final List<String> favorites =
        prefs.getStringList(key) ?? [];

    favorites.removeWhere((item) {
      final decoded = jsonDecode(item);

      return decoded['id'] == id;
    });

    await prefs.setStringList(
      key,
      favorites,
    );

    favoritesChanged.value++;
  }

  static Future<bool> isFavorite(int id) async {
    final prefs = await SharedPreferences.getInstance();

    final List<String> favorites =
        prefs.getStringList(key) ?? [];

    return favorites.any((item) {
      final decoded = jsonDecode(item);

      return decoded['id'] == id;
    });
  }
}