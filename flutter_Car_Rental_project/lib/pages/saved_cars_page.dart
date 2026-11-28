import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/booking.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/require_auth.dart';
import 'car_details_page.dart';
import 'payment_page.dart';

/// "My Rentals": the signed-in user's bookings from MySQL.
class SavedCarsPage extends StatelessWidget {
  const SavedCarsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground(context),
      appBar: AppBar(
        title: const Text('My Rentals'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ValueListenableBuilder<AppUser?>(
        valueListenable: AuthService.currentUser,
        builder: (context, user, _) {
          if (user == null) {
            return const SignInPrompt(
              icon: Icons.car_rental_outlined,
              title: 'Your rentals live here',
              message: 'Sign in to see your bookings, or rent a car to get started.',
            );
          }
          return const _RentalsList();
        },
      ),
    );
  }
}

class _RentalsList extends StatefulWidget {
  const _RentalsList();

  @override
  State<_RentalsList> createState() => _RentalsListState();
}

class _RentalsListState extends State<_RentalsList> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      await BookingService.refresh();
      if (mounted) setState(() => _error = null);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel(Booking booking) async {
    final car = booking.car;
    final refundNote = booking.isPaid
        ? '\n\nYou will get a full refund of ${formatMoney(booking.totalPrice, cents: true)}.'
        : '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Rental?'),
        content: Text(
          'Are you sure you want to cancel your ${car?.name ?? 'car'} rental '
          'from ${formatDate(booking.startDate)} to ${formatDate(booking.endDate)}?$refundNote',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep Rental')),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Cancel Rental'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final cancelled = await BookingService.cancel(booking.id);
      if (!mounted) return;
      showMessage(
        context,
        cancelled.isRefunded
            ? 'Rental cancelled. Your refund is on its way.'
            : 'Rental cancelled.',
      );
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, error: true);
    }
  }

  Future<void> _resumePayment(Booking booking) async {
    if (booking.car == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PaymentPage(booking: booking, car: booking.car!)),
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Booking>>(
      valueListenable: BookingService.bookings,
      builder: (context, bookings, _) {
        if (_loading && bookings.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (_error != null && bookings.isEmpty) {
          return ErrorState(message: _error!, onRetry: _refresh);
        }

        if (bookings.isEmpty) {
          return const EmptyState(
            icon: Icons.car_rental_outlined,
            title: 'No rentals yet',
            message: 'Your confirmed rentals will appear here.',
          );
        }

        // Unpaid first, then newest trips first; cancelled ones at the bottom.
        int rank(Booking b) => switch (b.status) {
              BookingStatus.pendingPayment => 0,
              BookingStatus.confirmed => 1,
              _ => 2,
            };
        final sorted = List<Booking>.from(bookings)
          ..sort((a, b) {
            final byRank = rank(a).compareTo(rank(b));
            return byRank != 0 ? byRank : b.startDate.compareTo(a.startDate);
          });

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            padding: listPadding(context),
            itemCount: sorted.length,
            itemBuilder: (context, index) => _bookingCard(sorted[index]),
          ),
        );
      },
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Upcoming':
        return Colors.blue;
      case 'Active':
        return Colors.green;
      case 'Awaiting payment':
        return Colors.orange;
      case 'Cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _bookingCard(Booking booking) {
    final car = booking.car;
    final status = booking.displayStatus();
    final statusColor = _statusColor(status);
    final colorScheme = Theme.of(context).colorScheme;
    final accent = accentColor(context);
    final dark = isDarkMode(context);
    final inactive = booking.status == BookingStatus.cancelled;

    return Opacity(
      opacity: inactive ? 0.75 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: cardDecoration(context),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(20)),
                  child: CarImage(url: car?.imageUrl, height: 135, width: 145, iconSize: 55),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                car?.name ?? 'Car',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                status,
                                style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${car?.category ?? ''} · Ref ${booking.reference}',
                          style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${formatDate(booking.startDate)} → ${formatDate(booking.endDate)}',
                          style: TextStyle(color: colorScheme.onSurface, fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.schedule, size: 15, color: colorScheme.onSurfaceVariant),
                            const SizedBox(width: 5),
                            Text(
                              pluralDays(booking.days),
                              style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          booking.isRefunded
                              ? '${formatMoney(booking.totalPrice)} refunded'
                              : '${formatMoney(booking.totalPrice)} total',
                          style: TextStyle(color: accent, fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: car == null
                          ? null
                          : () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => CarDetailsPage(car: car)),
                              ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: accent,
                        side: BorderSide(color: accent),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: const Text('View Car'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _actionButton(booking, status, dark)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(Booking booking, String status, bool dark) {
    final colorScheme = Theme.of(context).colorScheme;

    if (booking.status == BookingStatus.pendingPayment) {
      return ElevatedButton.icon(
        onPressed: () => _resumePayment(booking),
        icon: const Icon(Icons.payment, size: 18),
        label: const Text('Pay now'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 13),
        ),
      );
    }

    if (booking.canCancel) {
      return ElevatedButton.icon(
        onPressed: () => _cancel(booking),
        icon: const Icon(Icons.close, size: 18),
        label: const Text('Cancel'),
        style: ElevatedButton.styleFrom(
          backgroundColor: dark ? Colors.red.withValues(alpha: 0.16) : Colors.red.shade50,
          foregroundColor: Colors.red,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 13),
        ),
      );
    }

    // Active (already started), completed or cancelled: nothing to do.
    return Container(
      height: 47,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dark ? colorScheme.surfaceContainerHighest : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        booking.isRefunded ? 'Refunded' : status,
        style: TextStyle(color: colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
      ),
    );
  }
}
