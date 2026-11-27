import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/booking.dart';
import '../models/car.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'booking_confirmation_page.dart';
import 'booking_page.dart';

/// Step 2 of renting: pay.
///
/// DEMO MODE: this looks like a real card form, but it's for showcasing. The card
/// details are only checked here on the device and are never sent anywhere; the
/// app just tells the backend "this booking was paid".
class PaymentPage extends StatefulWidget {
  final Booking booking;
  final Car car;

  const PaymentPage({super.key, required this.booking, required this.car});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final _formKey = GlobalKey<FormState>();

  // Pre-filled with the standard test card so the demo is one tap.
  late final _nameController = TextEditingController(text: AuthService.currentUser.value?.name ?? '');
  final _numberController = TextEditingController(text: '4242 4242 4242 4242');
  final _expiryController = TextEditingController(text: '12/${(DateTime.now().year + 3) % 100}');
  final _cvcController = TextEditingController(text: '123');

  bool _paying = false;
  bool _paid = false;

  Timer? _timer;
  Duration _timeLeft = Duration.zero;

  Booking get booking => widget.booking;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _nameController.dispose();
    _numberController.dispose();
    _expiryController.dispose();
    _cvcController.dispose();
    super.dispose();
  }

  void _tick() {
    final expiresAt = booking.expiresAt;
    if (expiresAt == null) return;
    final left = expiresAt.difference(DateTime.now());
    setState(() => _timeLeft = left.isNegative ? Duration.zero : left);
  }

  Future<void> _pay() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _paying = true);

    try {
      // A short pause so it feels like a card is being processed.
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      final confirmed = await BookingService.payDemo(booking.id);

      if (!mounted) return;
      _paid = true;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => BookingConfirmationPage(booking: confirmed)),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _paying = false);
      showMessage(context, error.message, error: true);
    }
  }

  /// Leaving without paying releases the dates for other customers.
  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave payment?'),
        content: const Text('Your booking is not paid yet. If you leave, the dates will be released.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Stay')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (leave != true || !mounted) return;

    try {
      await BookingService.cancel(booking.id);
    } catch (_) {
      // The hold expires by itself anyway.
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final minutes = _timeLeft.inMinutes.toString().padLeft(2, '0');
    final seconds = (_timeLeft.inSeconds % 60).toString().padLeft(2, '0');

    return PopScope(
      canPop: _paid,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_paying) _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: pageBackground(context),
        appBar: AppBar(
          title: const Text('Payment'),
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
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const StepIndicator(current: 1),
                            const SizedBox(height: 18),
                            CarSummaryCard(car: widget.car),
                            const SizedBox(height: 12),
                            _datesRow(),
                            const SizedBox(height: 12),
                            PriceSummary(
                              days: booking.days,
                              dailyPrice: booking.dailyPrice,
                              total: booking.totalPrice,
                              totalLabel: 'Total to pay',
                            ),
                            if (booking.expiresAt != null) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(Icons.timer_outlined, size: 18, color: colorScheme.onSurfaceVariant),
                                  const SizedBox(width: 6),
                                  Text(
                                    _timeLeft == Duration.zero
                                        ? 'Your hold has expired. Pay now if the dates are still free.'
                                        : 'Dates held for you for $minutes:$seconds',
                                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 24),
                            Text(
                              'Card details',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                            ),
                            const SizedBox(height: 12),
                            _demoBanner(),
                            const SizedBox(height: 14),
                            _cardForm(),
                          ],
                        ),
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
                      label: 'Pay ${formatMoney(booking.totalPrice, cents: true)}',
                      icon: Icons.lock_outline,
                      loading: _paying,
                      onPressed: _pay,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _datesRow() {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(context, radius: 18),
      child: Row(
        children: [
          Icon(Icons.date_range, color: accentColor(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${formatDate(booking.startDate)}  →  ${formatDate(booking.endDate)}',
              style: TextStyle(fontWeight: FontWeight.w600, color: colorScheme.onSurface),
            ),
          ),
          Text(booking.reference, style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _demoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: isDarkMode(context) ? 0.16 : 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.science_outlined, color: Colors.amber),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Demo payment. No real money is charged, and card details never leave this device. '
              'The test card 4242 4242 4242 4242 is filled in for you.',
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: accentColor(context)),
      filled: true,
      fillColor: cardColor(context),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  Widget _cardForm() {
    return Column(
      children: [
        TextFormField(
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          decoration: _decoration('Name on card', Icons.person_outline),
          validator: (value) => (value ?? '').trim().isEmpty ? 'Enter the name on the card.' : null,
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _numberController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, CardNumberFormatter()],
          decoration: _decoration('Card number', Icons.credit_card, hint: '1234 5678 9012 3456'),
          validator: (value) => isValidCardNumber(value ?? '') ? null : 'Enter a valid card number.',
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _expiryController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, ExpiryFormatter()],
                decoration: _decoration('Expiry', Icons.event, hint: 'MM/YY'),
                validator: (value) => isValidExpiry(value ?? '') ? null : 'Invalid date.',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _cvcController,
                keyboardType: TextInputType.number,
                obscureText: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                decoration: _decoration('CVC', Icons.password),
                validator: (value) => RegExp(r'^\d{3,4}$').hasMatch(value ?? '') ? null : '3–4 digits.',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Luhn check, like a real payment form.
bool isValidCardNumber(String input) {
  final digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 13 || digits.length > 19) return false;

  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    var digit = int.parse(digits[digits.length - 1 - i]);
    if (i.isOdd) {
      digit *= 2;
      if (digit > 9) digit -= 9;
    }
    sum += digit;
  }
  return sum % 10 == 0;
}

bool isValidExpiry(String input, [DateTime? now]) {
  final match = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(input);
  if (match == null) return false;

  final month = int.parse(match[1]!);
  final year = 2000 + int.parse(match[2]!);
  if (month < 1 || month > 12) return false;

  final today = now ?? DateTime.now();
  final endOfExpiryMonth = DateTime(year, month + 1);
  return endOfExpiryMonth.isAfter(today);
}

/// 4242424242424242 → 4242 4242 4242 4242
class CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(' ', '');
    final limited = digits.length > 19 ? digits.substring(0, 19) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < limited.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(limited[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// 1228 → 12/28
class ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll('/', '');
    final limited = digits.length > 4 ? digits.substring(0, 4) : digits;
    final text = limited.length > 2 ? '${limited.substring(0, 2)}/${limited.substring(2)}' : limited;
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
