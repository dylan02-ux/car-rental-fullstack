import 'package:shared_preferences/shared_preferences.dart';

class ProfileDatabase {
  static const String _nameKey = 'profile_name';
  static const String _emailKey = 'profile_email';
  static const String _phoneKey = 'profile_phone';

  static Future<String> getName() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_nameKey) ?? 'Guest User';
  }

  static Future<String> getEmail() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_emailKey) ?? '';
  }

  static Future<String> getPhone() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_phoneKey) ?? '';
  }

  static Future<void> saveProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _nameKey,
      name.trim(),
    );

    await prefs.setString(
      _emailKey,
      email.trim(),
    );

    await prefs.setString(
      _phoneKey,
      phone.trim(),
    );
  }
}