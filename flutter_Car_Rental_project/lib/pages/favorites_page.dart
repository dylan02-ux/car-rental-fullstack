import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/car.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/favorites_service.dart';
import '../widgets/common.dart';
import '../widgets/require_auth.dart';
import 'car_details_page.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground(context),
      appBar: AppBar(
        title: const Text('Favorites'),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ValueListenableBuilder<AppUser?>(
        valueListenable: AuthService.currentUser,
        builder: (context, user, _) {
          // Rebuilt when someone signs in or out, so the right list is loaded.
          return _FavoritesList(key: ValueKey(user?.id), isGuest: user == null);
        },
      ),
    );
  }
}

class _FavoritesList extends StatefulWidget {
  final bool isGuest;

  const _FavoritesList({super.key, required this.isGuest});

  @override
  State<_FavoritesList> createState() => _FavoritesListState();
}

class _FavoritesListState extends State<_FavoritesList> {
  List<Car>? _cars;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    FavoritesService.favoriteIds.addListener(_onFavoritesChanged);
  }

  @override
  void dispose() {
    FavoritesService.favoriteIds.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  /// Hearts toggled elsewhere: drop removed cars right away, reload if one was added.
  void _onFavoritesChanged() {
    final ids = FavoritesService.favoriteIds.value;
    final cars = _cars;
    if (cars == null) return;

    if (ids.length > cars.length || ids.any((id) => cars.every((car) => car.id != id))) {
      _load();
    } else {
      setState(() => _cars = cars.where((car) => ids.contains(car.id)).toList());
    }
  }

  Future<void> _load() async {
    try {
      final cars = await FavoritesService.fetchFavorites();
      if (!mounted) return;
      setState(() {
        _cars = cars;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _remove(Car car) async {
    try {
      await FavoritesService.toggle(car);
      if (mounted) showMessage(context, '${car.name} removed from favorites');
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null && _cars == null) {
      return ErrorState(message: _error!, onRetry: _load);
    }

    final cars = _cars;
    if (cars == null) return const Center(child: CircularProgressIndicator());

    if (cars.isEmpty) {
      return const EmptyState(
        icon: Icons.favorite_border,
        color: Colors.redAccent,
        title: 'No favorite cars yet',
        message: 'Tap the heart button on a car to save it here.',
      );
    }

    final showGuestNote = widget.isGuest;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: listPadding(context),
        itemCount: cars.length + (showGuestNote ? 1 : 0),
        itemBuilder: (context, index) {
          if (showGuestNote) {
            if (index == 0) return _guestNote();
            index--;
          }
          return _favoriteCard(cars[index]);
        },
      ),
    );
  }

  Widget _guestNote() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.indigo.withValues(alpha: isDarkMode(context) ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.devices_outlined, color: accentColor(context)),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Saved on this device. Sign in and they\'ll be added to your account.'),
          ),
          TextButton(
            onPressed: () => requireAuth(context),
            child: const Text('Sign in'),
          ),
        ],
      ),
    );
  }

  Widget _favoriteCard(Car car) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = accentColor(context);
    final dark = isDarkMode(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: cardDecoration(context),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(20)),
                child: CarImage(url: car.imageUrl, height: 120, width: 145, iconSize: 50),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        car.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colorScheme.onSurface, fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(car.category, style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13)),
                      const SizedBox(height: 8),
                      Text(
                        '${car.year} · ${car.color}',
                        style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        car.priceLabel,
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
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => CarDetailsPage(car: car)),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accent,
                      side: BorderSide(color: accent),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('View Details'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _remove(car),
                    icon: const Icon(Icons.favorite, size: 17),
                    label: const Text('Remove'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: dark ? Colors.redAccent.withValues(alpha: 0.14) : Colors.red.shade50,
                      foregroundColor: Colors.redAccent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
