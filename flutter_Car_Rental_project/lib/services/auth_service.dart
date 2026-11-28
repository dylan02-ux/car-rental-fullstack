import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import 'api_client.dart';
import 'booking_service.dart';
import 'favorites_service.dart';

/// Who is signed in. Guests can browse; signing in is only needed to rent or favorite.
class AuthService {
  AuthService._();

  static const String _tokenKey = 'auth_token';

  static final ValueNotifier<AppUser?> currentUser = ValueNotifier<AppUser?>(null);

  static bool get isLoggedIn => currentUser.value != null;

  /// Restores a saved session when the app starts.
  static Future<void> initialize() async {
    ApiClient.onUnauthorized = () {
      if (ApiClient.token != null) _clearSession();
    };

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    if (token == null) {
      await FavoritesService.loadGuest();
      return;
    }

    ApiClient.token = token;

    try {
      final data = await ApiClient.get('/me');
      currentUser.value = AppUser.fromJson(data['data'] as Map<String, dynamic>);
      await _loadUserData();
    } on ApiException catch (error) {
      // 401 = token expired (already cleared). Otherwise the server is just unreachable.
      debugPrint('Could not restore session: $error');
    }
  }

  static Future<void> login({
    required String email,
    required String password,
  }) async {
    final data = await ApiClient.post('/login', {
      'email': email.trim(),
      'password': password,
      'device_name': 'flutter-web',
    });

    await _startSession(data as Map<String, dynamic>);
  }

  static Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
  }) async {
    final data = await ApiClient.post('/register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'password_confirmation': passwordConfirmation,
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      'device_name': 'flutter-web',
    });

    await _startSession(data as Map<String, dynamic>);
  }

  static Future<void> updateProfile({
    required String name,
    required String email,
    String? phone,
  }) async {
    final data = await ApiClient.patch('/me', {
      'name': name.trim(),
      'email': email.trim(),
      'phone': (phone ?? '').trim().isEmpty ? null : phone!.trim(),
    });

    currentUser.value = AppUser.fromJson(data['data'] as Map<String, dynamic>);
  }

  static Future<void> logout() async {
    try {
      await ApiClient.post('/logout');
    } catch (_) {
      // Signing out locally is what matters.
    }

    await _clearSession();
  }

  static Future<void> _startSession(Map<String, dynamic> data) async {
    final token = data['token'] as String;

    ApiClient.token = token;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);

    currentUser.value = AppUser.fromJson(data['user'] as Map<String, dynamic>);

    await _loadUserData();
  }

  static Future<void> _loadUserData() async {
    try {
      // Hearts tapped as a guest are added to the account first.
      await FavoritesService.mergeGuestFavoritesIntoAccount();

      await Future.wait([
        FavoritesService.load(),
        BookingService.refresh(),
      ]);
    } catch (error) {
      debugPrint('Could not load favorites/bookings: $error');
    }
  }

  static Future<void> _clearSession() async {
    ApiClient.token = null;
    currentUser.value = null;
    BookingService.clear();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);

    await FavoritesService.clear();
  }
}
