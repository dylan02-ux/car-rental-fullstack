import 'package:flutter/material.dart';

import '../home_screen.dart';
import '../models/booking.dart';
import '../services/auth_service.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'booking_page.dart';

/// Step 3 of renting: done!
class BookingConfirmationPage extends StatelessWidget {
  final Booking booking;

  const BookingConfirmationPage({super.key, required this.booking});

  void _goToTab(BuildContext context, int tab) {
    HomeScreen.selectedTab.value = tab;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final car = booking.car;
    final email = AuthService.currentUser.value?.email;
    final confirmed = booking.status == BookingStatus.confirmed;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goToTab(context, 0);
      },
      child: Scaffold(
        backgroundColor: pageBackground(context),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const StepIndicator(current: 2),
                    const SizedBox(height: 30),
                    Center(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.4, end: 1),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.elasticOut,
                        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                        child: Container(
                          height: 96,
                          width: 96,
                          decoration: BoxDecoration(
                            color: (confirmed ? Colors.green : Colors.orange).withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            confirmed ? Icons.check_circle : Icons.hourglass_top,
                            size: 64,
                            color: confirmed ? Colors.green : Colors.orange,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      confirmed ? 'Booking confirmed!' : 'Payment is processing',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      confirmed
                          ? 'Your car is reserved. Have a great trip!'
                          : "We'll update your booking as soon as the payment is confirmed.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 26),
                    Container(
                      decoration: cardDecoration(context, radius: 22),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (car != null) CarImage(url: car.imageUrl, height: 170, iconSize: 70),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                if (car != null)
                                  Text(
                                    '${car.year} ${car.name}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                const SizedBox(height: 14),
                                _row(context, 'Booking reference', booking.reference, bold: true),
                                _row(context, 'Pick-up', formatDate(booking.startDate)),
                                _row(context, 'Return', formatDate(booking.endDate)),
                                _row(context, 'Rental length', pluralDays(booking.days)),
                                const Divider(height: 26),
                                _row(
                                  context,
                                  confirmed ? 'Total paid' : 'Total',
                                  formatMoney(booking.totalPrice, cents: true),
                                  bold: true,
                                  highlight: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (confirmed && email != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.indigo.withValues(alpha: isDarkMode(context) ? 0.14 : 0.06),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.mark_email_read_outlined, color: accentColor(context)),
                            const SizedBox(width: 12),
                            Expanded(child: Text('A confirmation email with these details was sent to $email.')),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 26),
                    PrimaryButton(
                      label: 'View my rentals',
                      icon: Icons.car_rental,
                      onPressed: () => _goToTab(context, 2),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => _goToTab(context, 0),
                      child: const Text('Back to home'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, {bool bold = false, bool highlight = false}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: colorScheme.onSurfaceVariant)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.w500,
              fontSize: highlight ? 18 : 14,
              color: highlight ? accentColor(context) : colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
