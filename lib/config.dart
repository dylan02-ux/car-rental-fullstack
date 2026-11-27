/// App-wide settings.
///
/// Override the API address without editing code:
///   flutter run -d chrome --web-port 5050 --dart-define=API_BASE_URL=http://localhost:8000/api
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api',
  );

  /// Shown on the sign-in screen so the app is easy to demo.
  static const String demoEmail = 'demo@driveeasy.test';
  static const String demoPassword = 'Demo12345';
}
