import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/booking.dart';
import '../models/car.dart';
import '../services/api_client.dart';
import '../services/booking_service.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'payment_page.dart';

/// Step 1 of renting: pick dates and see the total price.
class BookingPage extends StatefulWidget {
  final Car car;

  const BookingPage({super.key, required this.car});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  DateTime? _start;
  DateTime? _end;

  BookingQuote? _quote;
  bool _loadingQuote = false;
  String? _quoteError;
  bool _startingCheckout = false;

  Car get car => widget.car;

  /// A range is only allowed if it doesn't run into a day that's already booked.
  bool _rangeIsFree(DateTime start, DateTime end) {
    for (var day = dateOnly(start); !day.isAfter(end); day = day.add(const Duration(days: 1))) {
      if (car.isBookedOn(day)) return false;
    }
    return true;
  }

  Future<void> _pickDates() async {
    final today = dateOnly(DateTime.now());

    final result = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
      initialDateRange: _start != null && _end != null ? DateTimeRange(start: _start!, end: _end!) : null,
      helpText: 'Select rental dates',
      saveText: 'Confirm dates',
      // Booked days are greyed out, and so is anything past the next booked day
      // once a pick-up date is chosen.
      selectableDayPredicate: (day, selectedStart, selectedEnd) {
        if (car.isBookedOn(day)) return false;
        if (selectedStart != null && selectedEnd == null && day.isAfter(selectedStart)) {
          return _rangeIsFree(selectedStart, day);
        }
        return true;
      },
    );

    if (result == null) return;

    setState(() {
      _start = dateOnly(result.start);
      _end = dateOnly(result.end);
    });

    await _loadQuote();
  }

  Future<void> _loadQuote() async {
    if (_start == null || _end == null) return;

    setState(() {
      _loadingQuote = true;
      _quoteError = null;
    });

    try {
      final quote = await BookingService.quote(carId: car.id, start: _start!, end: _end!);
      if (!mounted) return;
      setState(() {
        _quote = quote;
        _quoteError = quote.available ? null : 'This car is already booked for some of those dates.';
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _quoteError = error.message);
    } finally {
      if (mounted) setState(() => _loadingQuote = false);
    }
  }

  Future<void> _continueToPayment() async {
    setState(() => _startingCheckout = true);

    try {
      final checkout = await BookingService.startCheckout(carId: car.id, start: _start!, end: _end!);
      if (!mounted) return;

      if (checkout.usesStripe) {
        // Stripe mode: card details are entered on Stripe's own page. We come back
        // to the app afterwards (see main.dart).
        await launchUrl(Uri.parse(checkout.checkoutUrl!), webOnlyWindowName: '_self');
        return;
      }

      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PaymentPage(booking: checkout.booking, car: car)),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      showMessage(context, error.message, error: true);
      if (error.statusCode == 409) await _loadQuote();
    } finally {
      if (mounted) setState(() => _startingCheckout = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canContinue = _quote != null && _quote!.available && !_loadingQuote && _quoteError == null;

    return Scaffold(
      backgroundColor: pageBackground(context),
      appBar: AppBar(
        title: const Text('Book your car'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const StepIndicator(current: 0),
                        const SizedBox(height: 18),
                        CarSummaryCard(car: car),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Rental dates',
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _pickDates,
                              icon: const Icon(Icons.edit_calendar, size: 18),
                              label: Text(_start == null ? 'Select' : 'Change'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: _pickDates,
                          borderRadius: BorderRadius.circular(18),
                          child: Row(
                            children: [
                              _dateBox(Icons.flight_takeoff_outlined, 'Pick-up', _start),
                              const SizedBox(width: 10),
                              _dateBox(Icons.flight_land_outlined, 'Return', _end),
                            ],
                          ),
                        ),
                        if (car.bookedRanges.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Greyed-out days in the calendar are already booked.',
                            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
                          ),
                        ],
                        const SizedBox(height: 18),
                        if (_loadingQuote)
                          const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
                        else if (_quoteError != null)
                          _errorBox(_quoteError!)
                        else if (_quote != null)
                          PriceSummary(
                            days: _quote!.days,
                            dailyPrice: _quote!.dailyPrice,
                            total: _quote!.totalPrice,
                          )
                        else
                          _hint(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              color: cardColor(context),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: PrimaryButton(
                    label: _quote == null
                        ? 'Select your dates'
                        : 'Continue to payment · ${formatMoney(_quote!.totalPrice)}',
                    icon: Icons.lock_outline,
                    loading: _startingCheckout,
                    onPressed: canContinue ? _continueToPayment : (_start == null ? _pickDates : null),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateBox(IconData icon, String title, DateTime? date) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardColor(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDarkMode(context) ? colorScheme.outline.withValues(alpha: 0.18) : Colors.grey.shade200,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor(context), size: 20),
                const SizedBox(width: 7),
                Text(title, style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              formatDate(date),
              style: TextStyle(color: colorScheme.onSurface, fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hint() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.indigo.withValues(alpha: isDarkMode(context) ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: accentColor(context)),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Choose your pick-up and return dates. Both days are included in the price.'),
          ),
        ],
      ),
    );
  }

  Widget _errorBox(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: isDarkMode(context) ? 0.16 : 0.07),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_busy, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

/// "Dates → Payment → Done" progress bar used on the booking screens.
class StepIndicator extends StatelessWidget {
  final int current;

  const StepIndicator({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    const steps = ['Dates', 'Payment', 'Done'];
    final colorScheme = Theme.of(context).colorScheme;
    final accent = accentColor(context);

    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          CircleAvatar(
            radius: 13,
            backgroundColor: i <= current ? accent : colorScheme.surfaceContainerHighest,
            child: i < current
                ? const Icon(Icons.check, size: 15, color: Colors.white)
                : Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: i <= current ? Colors.white : colorScheme.onSurfaceVariant,
                    ),
                  ),
          ),
          const SizedBox(width: 6),
          Text(
            steps[i],
            style: TextStyle(
              fontWeight: i == current ? FontWeight.bold : FontWeight.w500,
              color: i <= current ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
            ),
          ),
          if (i < steps.length - 1)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: i < current ? accent : colorScheme.outlineVariant,
              ),
            ),
        ],
      ],
    );
  }
}

class CarSummaryCard extends StatelessWidget {
  final Car car;

  const CarSummaryCard({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          CarImage(url: car.imageUrl, height: 92, width: 130, iconSize: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  car.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                ),
                const SizedBox(height: 4),
                Text(
                  '${car.year} · ${car.category} · ${car.seats} seats',
                  style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  car.priceLabel,
                  style: TextStyle(color: accentColor(context), fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
    );
  }
}

class PriceSummary extends StatelessWidget {
  final int days;
  final double dailyPrice;
  final double total;
  final String totalLabel;

  const PriceSummary({
    super.key,
    required this.days,
    required this.dailyPrice,
    required this.total,
    this.totalLabel = 'Total',
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.indigo.withValues(alpha: isDarkMode(context) ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text('Rental period', style: TextStyle(color: colorScheme.onSurface)),
              const Spacer(),
              Text(pluralDays(days), style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '${formatMoney(dailyPrice)} × $days',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              const Spacer(),
              Text(formatMoney(total, cents: true), style: TextStyle(color: colorScheme.onSurfaceVariant)),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Text(totalLabel, style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              Text(
                formatMoney(total, cents: true),
                style: TextStyle(color: accentColor(context), fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
