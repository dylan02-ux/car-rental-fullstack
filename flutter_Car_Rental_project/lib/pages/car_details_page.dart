import 'package:flutter/material.dart';

import '../models/car.dart';
import '../services/api_client.dart';
import '../services/car_service.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/favorite_button.dart';
import '../widgets/require_auth.dart';
import 'booking_page.dart';

class CarDetailsPage extends StatefulWidget {
  final Car car;

  const CarDetailsPage({super.key, required this.car});

  @override
  State<CarDetailsPage> createState() => _CarDetailsPageState();
}

class _CarDetailsPageState extends State<CarDetailsPage> {
  /// Starts with the car from the list, then gets replaced by the full details
  /// (description, booked dates) from the API.
  late Car _car = widget.car;
  bool _loadingDetails = true;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    try {
      final car = await CarService.fetchCar(widget.car.id);
      if (mounted) setState(() => _car = car);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _loadingDetails = false);
    }
  }

  Future<void> _rent() async {
    final signedIn = await requireAuth(
      context,
      reason: 'Sign in or create an account to rent the ${_car.name}.',
    );

    // After signing in we're still on this car's page, so go straight on to booking.
    if (!signedIn || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BookingPage(car: _car)),
    );

    // Dates may have been booked meanwhile.
    if (mounted) _loadDetails();
  }

  @override
  Widget build(BuildContext context) {
    final car = _car;
    final colorScheme = Theme.of(context).colorScheme;
    final dark = isDarkMode(context);
    final accent = accentColor(context);
    final upcoming = car.bookedRanges;

    return Scaffold(
      backgroundColor: pageBackground(context),
      appBar: AppBar(
        title: const Text('Car Details'),
        centerTitle: true,
        backgroundColor: dark ? colorScheme.surface : Colors.white,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        actions: [
          FavoriteButton(car: car, overlay: false),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: CarImage(url: car.imageUrl, height: 260, iconSize: 90),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                car.name,
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            _availabilityChip(car.isAvailable),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          '${car.category} · ${car.year}',
                          style: TextStyle(fontSize: 15, color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 24),
                        _title('Car Information'),
                        const SizedBox(height: 14),
                        GridView.count(
                          crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 3 : 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: MediaQuery.sizeOf(context).width > 600 ? 2.4 : 1.9,
                          children: [
                            _infoBox(Icons.calendar_today_outlined, 'Year', '${car.year}'),
                            _infoBox(Icons.palette_outlined, 'Color', car.color),
                            _infoBox(Icons.event_seat_outlined, 'Seats', '${car.seats}'),
                            _infoBox(Icons.settings_outlined, 'Transmission', car.transmissionLabel),
                            _infoBox(Icons.local_gas_station_outlined, 'Fuel', car.fuelLabel),
                            _infoBox(Icons.attach_money, 'Price / Day', car.priceLabel),
                          ],
                        ),
                        const SizedBox(height: 26),
                        _title('About this car'),
                        const SizedBox(height: 10),
                        Text(
                          car.description ??
                              'The ${car.name} is a great choice for your next trip. '
                                  'It belongs to the ${car.category} category and comes in ${car.color}.',
                          style: TextStyle(fontSize: 15, height: 1.6, color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 26),
                        Row(
                          children: [
                            _title('Already booked'),
                            const SizedBox(width: 10),
                            if (_loadingDetails)
                              const SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (!_loadingDetails && upcoming.isEmpty)
                          Text(
                            'No upcoming bookings. Pick any dates you like.',
                            style: TextStyle(color: colorScheme.onSurfaceVariant),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final range in upcoming)
                                Chip(
                                  avatar: Icon(Icons.event_busy, size: 18, color: Colors.red.shade400),
                                  label: Text('${formatShortDate(range.start)} – ${formatShortDate(range.end)}'),
                                ),
                            ],
                          ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _bottomBar(car, accent),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar(Car car, Color accent) {
    final colorScheme = Theme.of(context).colorScheme;
    final dark = isDarkMode(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: cardColor(context),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.20 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Price per day', style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13)),
                const SizedBox(height: 3),
                Text(
                  formatMoney(car.dailyPrice),
                  style: TextStyle(color: accent, fontSize: 21, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Expanded(
            child: PrimaryButton(
              label: car.isAvailable ? 'Rent this car' : 'Not available',
              icon: car.isAvailable ? Icons.key_outlined : null,
              onPressed: car.isAvailable ? _rent : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _title(String text) {
    return Text(
      text,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _availabilityChip(bool available) {
    final color = available ? Colors.green : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDarkMode(context) ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        available ? 'Available' : 'Not Available',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _infoBox(IconData icon, String title, String value) {
    final colorScheme = Theme.of(context).colorScheme;
    final dark = isDarkMode(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(18),
        border: dark ? Border.all(color: colorScheme.outline.withValues(alpha: 0.14)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: accentColor(context), size: 22),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colorScheme.onSurface, fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
