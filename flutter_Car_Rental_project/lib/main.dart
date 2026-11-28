import 'package:flutter/material.dart';

import 'home_screen.dart';
import 'pages/booking_confirmation_page.dart';
import 'services/auth_service.dart';
import 'services/booking_service.dart';
import 'services/theme_database.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load the saved app theme and restore the signed-in user (if any)
  // before the UI starts.
  await ThemeDatabase.initialize();
  await AuthService.initialize();

  runApp(const MyApp());

  _handleStripeReturn();
}

/// Stripe mode only: Stripe sends the browser back to
/// `/?payment=success&booking=12` (or `payment=cancelled`) after checkout.
void _handleStripeReturn() {
  final params = Uri.base.queryParameters;
  final bookingId = int.tryParse(params['booking'] ?? '');
  final payment = params['payment'];

  if (bookingId == null || payment == null) return;

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (payment == 'cancelled') {
      messengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Payment cancelled. Your card was not charged.')),
      );
      return;
    }

    if (!AuthService.isLoggedIn) return;

    try {
      // Also asks Stripe for the payment status, so this works before the webhook arrives.
      final booking = await BookingService.fetchBooking(bookingId);
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => BookingConfirmationPage(booking: booking)),
      );
    } catch (error) {
      messengerKey.currentState?.showSnackBar(SnackBar(content: Text('$error')));
    }
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeDatabase.themeNotifier,
      builder: (context, themeMode, child) {
        return MaterialApp(
          title: 'Car Rental App',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          scaffoldMessengerKey: messengerKey,
          themeMode: themeMode,
          theme: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          home: const HomeScreen(),
        );
      },
    );
  }
}
