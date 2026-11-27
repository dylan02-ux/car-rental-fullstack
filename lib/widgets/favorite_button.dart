import 'package:flutter/material.dart';

import '../models/car.dart';
import '../services/api_client.dart';
import '../services/favorites_service.dart';
import 'common.dart';

/// Heart button. Works for everyone; guests' favorites are kept in the browser.
class FavoriteButton extends StatelessWidget {
  final Car car;

  /// Round white button on top of a photo, or a plain icon (app bar).
  final bool overlay;

  const FavoriteButton({super.key, required this.car, this.overlay = true});

  Future<void> _toggle(BuildContext context) async {
    // No account needed: guests' favorites are saved in this browser.
    try {
      final nowFavorite = await FavoritesService.toggle(car);
      if (!context.mounted) return;
      showMessage(
        context,
        nowFavorite ? '${car.name} added to favorites' : '${car.name} removed from favorites',
      );
    } on ApiException catch (error) {
      if (context.mounted) showMessage(context, error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ValueListenableBuilder<Set<int>>(
      valueListenable: FavoritesService.favoriteIds,
      builder: (context, ids, _) {
        final isFavorite = ids.contains(car.id);
        final icon = Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          size: overlay ? 21 : 24,
          color: isFavorite
              ? Colors.redAccent
              : (overlay ? colorScheme.onSurfaceVariant : colorScheme.onSurface),
        );

        if (!overlay) {
          return IconButton(
            tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
            onPressed: () => _toggle(context),
            icon: icon,
          );
        }

        return Material(
          color: isDarkMode(context) ? colorScheme.surface : Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _toggle(context),
            child: SizedBox(height: 38, width: 38, child: icon),
          ),
        );
      },
    );
  }
}
