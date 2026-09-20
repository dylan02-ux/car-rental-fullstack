import 'package:flutter/material.dart';

import '../models/car.dart';
import '../services/favorites_database.dart';

import 'car_details_page.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({
    super.key,
  });

  void openCarDetails(
    BuildContext context,
    Car car,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CarDetailsPage(
          car: car,
        ),
      ),
    );
  }

  Future<void> removeFavorite(
    BuildContext context,
    Car car,
  ) async {
    await FavoritesDatabase.removeFavorite(
      car.id,
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(
          seconds: 1,
        ),
        content: Text(
          '${car.brand} ${car.model} removed from favorites',
        ),
      ),
    );
  }

  Widget carImage(
    BuildContext context,
    Car car,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Image.asset(
      car.image,
      height: 120,
      width: 140,
      fit: BoxFit.cover,
      errorBuilder: (
        context,
        error,
        stackTrace,
      ) {
        return Container(
          height: 120,
          width: 140,
          color:
              colorScheme
                  .surfaceContainerHighest,
          child: Center(
            child: Icon(
              Icons.directions_car,
              size: 55,
              color:
                  colorScheme.primary,
            ),
          ),
        );
      },
    );
  }

  Widget favoriteCard(
    BuildContext context,
    Car car,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(
        bottom: 14,
      ),
      decoration: BoxDecoration(
        color:
            isDark
                ? colorScheme.surfaceContainer
                : Colors.white,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
        border:
            isDark
                ? Border.all(
                    color:
                        colorScheme.outline
                            .withValues(
                      alpha: 0.15,
                    ),
                  )
                : null,
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(
              alpha:
                  isDark
                      ? 0.20
                      : 0.06,
            ),
            blurRadius: 10,
            offset: const Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.only(
                  topLeft:
                      Radius.circular(
                    20,
                  ),
                ),
                child: carImage(
                  context,
                  car,
                ),
              ),

              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.all(
                    14,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${car.brand} ${car.model}',
                        maxLines: 2,
                        overflow:
                            TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                              colorScheme.onSurface,
                          fontSize: 17,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),

                      const SizedBox(
                        height: 6,
                      ),

                      Text(
                        car.category,
                        style: TextStyle(
                          color:
                              colorScheme
                                  .onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      Row(
                        children: [
                          Icon(
                            Icons
                                .calendar_today_outlined,
                            size: 15,
                            color:
                                colorScheme
                                    .onSurfaceVariant,
                          ),

                          const SizedBox(
                            width: 5,
                          ),

                          Text(
                            '${car.year}',
                            style: TextStyle(
                              color:
                                  colorScheme
                                      .onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),

                          const SizedBox(
                            width: 14,
                          ),

                          Icon(
                            Icons.palette_outlined,
                            size: 15,
                            color:
                                colorScheme
                                    .onSurfaceVariant,
                          ),

                          const SizedBox(
                            width: 5,
                          ),

                          Expanded(
                            child: Text(
                              car.color,
                              overflow:
                                  TextOverflow
                                      .ellipsis,
                              style: TextStyle(
                                color:
                                    colorScheme
                                        .onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 10,
                      ),

                      Text(
                        car.price,
                        style: TextStyle(
                          color:
                              isDark
                                  ? colorScheme.primary
                                  : Colors.indigo,
                          fontSize: 17,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          Padding(
            padding:
                const EdgeInsets.fromLTRB(
              12,
              0,
              12,
              12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      openCarDetails(
                        context,
                        car,
                      );
                    },
                    style:
                        OutlinedButton.styleFrom(
                      foregroundColor:
                          isDark
                              ? colorScheme.primary
                              : Colors.indigo,
                      side: BorderSide(
                        color:
                            isDark
                                ? colorScheme.primary
                                : Colors.indigo,
                      ),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          14,
                        ),
                      ),
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 13,
                      ),
                    ),
                    child:
                        const Text(
                      'View Details',
                    ),
                  ),
                ),

                const SizedBox(
                  width: 10,
                ),

                Expanded(
                  child:
                      ElevatedButton.icon(
                    onPressed: () {
                      removeFavorite(
                        context,
                        car,
                      );
                    },
                    icon:
                        const Icon(
                      Icons.favorite,
                      size: 17,
                    ),
                    label:
                        const Text(
                      'Remove',
                    ),
                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          isDark
                              ? Colors.redAccent
                                  .withValues(
                                    alpha:
                                        0.14,
                                  )
                              : Colors.red.shade50,
                      foregroundColor:
                          Colors.redAccent,
                      elevation: 0,
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          14,
                        ),
                      ),
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 13,
                      ),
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

  @override
  Widget build(
    BuildContext context,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark
              ? colorScheme.surface
              : const Color(
                  0xFFF7F7F9,
                ),

      appBar: AppBar(
        title:
            const Text(
          'Favorites',
        ),
        centerTitle: true,
        backgroundColor:
            Colors.indigo,
        foregroundColor:
            Colors.white,
        elevation: 0,
      ),

      body:
          ValueListenableBuilder<int>(
        valueListenable:
            FavoritesDatabase
                .favoritesChanged,
        builder: (
          context,
          value,
          child,
        ) {
          return FutureBuilder<List<Car>>(
            future:
                FavoritesDatabase
                    .getFavorites(),
            builder: (
              context,
              snapshot,
            ) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child:
                      CircularProgressIndicator(),
                );
              }

              final favorites =
                  snapshot.data ?? [];

              if (favorites.isEmpty) {
                return Center(
                  child: Padding(
                    padding:
                        const EdgeInsets.all(
                      30,
                    ),
                    child: Column(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Container(
                          height: 90,
                          width: 90,
                          decoration:
                              BoxDecoration(
                            color:
                                Colors.redAccent
                                    .withValues(
                              alpha:
                                  isDark
                                      ? 0.15
                                      : 0.08,
                            ),
                            shape:
                                BoxShape.circle,
                          ),
                          child:
                              const Icon(
                            Icons.favorite_border,
                            size: 48,
                            color:
                                Colors.redAccent,
                          ),
                        ),

                        const SizedBox(
                          height: 20,
                        ),

                        Text(
                          'No favorite cars yet',
                          style: TextStyle(
                            color:
                                colorScheme
                                    .onSurface,
                            fontSize: 21,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),

                        const SizedBox(
                          height: 8,
                        ),

                        Text(
                          'Tap the heart button on a car to save it here.',
                          textAlign:
                              TextAlign.center,
                          style: TextStyle(
                            color:
                                colorScheme
                                    .onSurfaceVariant,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding:
                    const EdgeInsets.all(
                  16,
                ),
                itemCount:
                    favorites.length,
                itemBuilder:
                    (
                  context,
                  index,
                ) {
                  return favoriteCard(
                    context,
                    favorites[index],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}