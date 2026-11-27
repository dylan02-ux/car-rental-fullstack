import 'package:flutter/material.dart';

import '../models/car.dart';
import '../services/api_client.dart';
import '../services/car_service.dart';
import '../widgets/common.dart';
import '../widgets/favorite_button.dart';
import 'car_details_page.dart';
import 'home_page.dart' show AvailabilityBadge;

class CategoryCarsPage extends StatefulWidget {
  final String categoryName;

  const CategoryCarsPage({super.key, required this.categoryName});

  @override
  State<CategoryCarsPage> createState() => _CategoryCarsPageState();
}

class _CategoryCarsPageState extends State<CategoryCarsPage> {
  late Future<List<Car>> _cars = _load();

  Future<List<Car>> _load() {
    return CarService.fetchCars(filters: CarFilters(category: widget.categoryName));
  }

  void _reload() => setState(() => _cars = _load());

  void _openCarDetails(Car car) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => CarDetailsPage(car: car)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground(context),
      appBar: AppBar(
        title: Text(widget.categoryName),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: FutureBuilder<List<Car>>(
        future: _cars,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            final error = snapshot.error;
            return ErrorState(
              message: error is ApiException ? error.message : 'Could not load cars.',
              onRetry: _reload,
            );
          }

          final cars = snapshot.data!;

          if (cars.isEmpty) {
            return EmptyState(
              icon: Icons.directions_car_outlined,
              title: 'No cars found',
              message: 'There are no cars in the ${widget.categoryName} category yet.',
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              padding: listPadding(context, maxWidth: 640),
              itemCount: cars.length,
              itemBuilder: (context, index) => _carCard(cars[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _carCard(Car car) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: cardDecoration(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                InkWell(
                  onTap: () => _openCarDetails(car),
                  child: CarImage(url: car.imageUrl, height: 180, iconSize: 65),
                ),
                Positioned(top: 10, left: 10, child: AvailabilityBadge(available: car.isAvailable)),
                Positioned(top: 10, right: 10, child: FavoriteButton(car: car)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    car.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _spec(Icons.calendar_today_outlined, '${car.year}'),
                      _spec(Icons.palette_outlined, car.color),
                      _spec(Icons.event_seat_outlined, '${car.seats} seats'),
                      _spec(Icons.settings_outlined, car.transmissionLabel),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    car.priceLabel,
                    style: TextStyle(color: accentColor(context), fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _openCarDetails(car),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: const Text('View Details'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _spec(IconData icon, String text) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: color, fontSize: 13)),
      ],
    );
  }
}
