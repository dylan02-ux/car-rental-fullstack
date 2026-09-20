import 'package:flutter/material.dart';

import '../models/car.dart';
import '../services/car_data.dart';
import '../services/favorites_database.dart';

import 'category_cars_page.dart';
import 'car_details_page.dart';

class HomePage extends StatefulWidget {
  final VoidCallback onBrowsePressed;

  const HomePage({
    super.key,
    required this.onBrowsePressed,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController searchController =
      TextEditingController();

  String searchText = '';

  Set<int> favoriteIds = {};

  final List<Map<String, dynamic>> categories = const [
    {
      'title': 'Economy',
      'category': 'Economy',
      'icon': Icons.directions_car,
    },
    {
      'title': 'Family',
      'category': 'Family',
      'icon': Icons.family_restroom,
    },
    {
      'title': 'Luxury',
      'category': 'Luxury',
      'icon': Icons.diamond_outlined,
    },
    {
      'title': 'Sports',
      'category': 'Sports',
      'icon': Icons.speed,
    },
    {
      'title': 'SUV',
      'category': 'SUV',
      'icon': Icons.airport_shuttle,
    },
  ];

  @override
  void initState() {
    super.initState();

    loadFavorites();

    FavoritesDatabase.favoritesChanged.addListener(
      loadFavorites,
    );
  }

  @override
  void dispose() {
    FavoritesDatabase.favoritesChanged.removeListener(
      loadFavorites,
    );

    searchController.dispose();

    super.dispose();
  }

  Future<void> loadFavorites() async {
    final favorites =
        await FavoritesDatabase.getFavorites();

    if (!mounted) {
      return;
    }

    setState(() {
      favoriteIds =
          favorites.map((car) => car.id).toSet();
    });
  }

  Future<void> toggleFavorite(
    Car car,
  ) async {
    final bool alreadyFavorite =
        favoriteIds.contains(car.id);

    if (alreadyFavorite) {
      await FavoritesDatabase.removeFavorite(
        car.id,
      );
    } else {
      await FavoritesDatabase.addFavorite(
        car,
      );
    }

    if (!mounted) {
      return;
    }

    setState(() {
      if (alreadyFavorite) {
        favoriteIds.remove(
          car.id,
        );
      } else {
        favoriteIds.add(
          car.id,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(
          seconds: 1,
        ),
        content: Text(
          alreadyFavorite
              ? '${car.brand} ${car.model} removed from favorites'
              : '${car.brand} ${car.model} added to favorites',
        ),
      ),
    );
  }

  List<Car> getCarsByCategory(
    String category,
  ) {
    return localCars
        .where(
          (car) => car.category == category,
        )
        .toList();
  }

  // ------------------------------------------------------------
  // POPULAR CARS
  // ------------------------------------------------------------
  //
  // Home page:
  // 3 available cars from every category.
  //
  // Order:
  //
  // Economy #1
  // Family #1
  // Luxury #1
  // Sports #1
  // SUV #1
  //
  // Then the second from every category.
  // Then the third from every category.
  //
  // Total = up to 15 cars.
  // ------------------------------------------------------------

  List<Car> get popularCars {
    final availableCars = localCars
        .where(
          (car) => car.availability,
        )
        .toList();

    // Search mode.
    if (searchText.trim().isNotEmpty) {
      final query =
          searchText.trim().toLowerCase();

      return availableCars.where(
        (car) {
          final fullName =
              '${car.brand} ${car.model}'
                  .toLowerCase();

          final brand =
              car.brand.toLowerCase();

          final model =
              car.model.toLowerCase();

          final category =
              car.category.toLowerCase();

          final color =
              car.color.toLowerCase();

          final year =
              car.year.toString();

          return fullName.contains(query) ||
              brand.contains(query) ||
              model.contains(query) ||
              category.contains(query) ||
              color.contains(query) ||
              year.contains(query);
        },
      ).toList();
    }

    const categoryOrder = [
      'Economy',
      'Family',
      'Luxury',
      'Sports',
      'SUV',
    ];

    final Map<String, List<Car>>
        carsByCategory = {};

    for (final category in categoryOrder) {
      carsByCategory[category] =
          availableCars
              .where(
                (car) =>
                    car.category == category,
              )
              .take(3)
              .toList();
    }

    final List<Car> mixedCars = [];

    for (
      int position = 0;
      position < 3;
      position++
    ) {
      for (final category in categoryOrder) {
        final categoryCars =
            carsByCategory[category] ?? [];

        if (position < categoryCars.length) {
          mixedCars.add(
            categoryCars[position],
          );
        }
      }
    }

    return mixedCars;
  }

  void openCategory(
    String title,
    String category,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (
          context,
        ) =>
            CategoryCarsPage(
          categoryName: title,
          cars: getCarsByCategory(
            category,
          ),
        ),
      ),
    );
  }

  void openCarDetails(
    Car car,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (
          context,
        ) =>
            CarDetailsPage(
          car: car,
        ),
      ),
    );
  }

  Widget categoryItem(
    Map<String, dynamic> item,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return GestureDetector(
      onTap: () {
        openCategory(
          item['title'],
          item['category'],
        );
      },
      child: Container(
        width: 82,
        margin: const EdgeInsets.only(
          right: 14,
        ),
        child: Column(
          children: [
            Container(
              height: 62,
              width: 62,
              decoration: BoxDecoration(
                color:
                    isDark
                        ? colorScheme
                            .surfaceContainerHighest
                        : Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                item['icon'],
                size: 30,
                color:
                    isDark
                        ? colorScheme.primary
                        : Colors.indigo,
              ),
            ),
            const SizedBox(
              height: 8,
            ),
            Text(
              item['title'],
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color:
                    colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget carImage(
    Car car,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Image.asset(
      car.image,
      width: double.infinity,
      height: 145,
      fit: BoxFit.cover,
      errorBuilder: (
        context,
        error,
        stackTrace,
      ) {
        return Container(
          height: 145,
          color:
              colorScheme
                  .surfaceContainerHighest,
          child: Center(
            child: Icon(
              Icons.directions_car,
              size: 65,
              color:
                  colorScheme.primary,
            ),
          ),
        );
      },
    );
  }

  Widget popularCarCard(
    Car car,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    final bool isFavorite =
        favoriteIds.contains(
      car.id,
    );

    return GestureDetector(
      onTap: () {
        openCarDetails(
          car,
        );
      },
      child: Container(
        width: 285,
        margin: const EdgeInsets.only(
          right: 16,
          bottom: 6,
        ),
        decoration: BoxDecoration(
          color:
              isDark
                  ? colorScheme
                      .surfaceContainer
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
                        : 0.07,
              ),
              blurRadius: 10,
              offset: const Offset(
                0,
                4,
              ),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius:
              BorderRadius.circular(
            20,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  carImage(
                    car,
                  ),

                  // Category badge.
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration:
                          BoxDecoration(
                        color:
                            isDark
                                ? colorScheme
                                    .surface
                                    .withValues(
                                      alpha:
                                          0.92,
                                    )
                                : Colors.white
                                    .withValues(
                                      alpha:
                                          0.92,
                                    ),
                        borderRadius:
                            BorderRadius.circular(
                          12,
                        ),
                      ),
                      child: Text(
                        car.category,
                        style: TextStyle(
                          color:
                              isDark
                                  ? colorScheme
                                      .primary
                                  : Colors.indigo,
                          fontSize: 11,
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  // Favorite button.
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Material(
                      color:
                          isDark
                              ? colorScheme.surface
                              : Colors.white,
                      shape:
                          const CircleBorder(),
                      child: InkWell(
                        customBorder:
                            const CircleBorder(),
                        onTap: () {
                          toggleFavorite(
                            car,
                          );
                        },
                        child: SizedBox(
                          height: 38,
                          width: 38,
                          child: Icon(
                            isFavorite
                                ? Icons.favorite
                                : Icons
                                    .favorite_border,
                            size: 21,
                            color:
                                isFavorite
                                    ? Colors.redAccent
                                    : colorScheme
                                        .onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              Padding(
                padding:
                    const EdgeInsets.fromLTRB(
                  14,
                  12,
                  14,
                  14,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${car.brand} ${car.model}',
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            colorScheme.onSurface,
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
                          size: 16,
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
                          width: 18,
                        ),
                        Icon(
                          Icons.palette_outlined,
                          size: 16,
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
                      height: 12,
                    ),

                    Row(
                      children: [
                        Text(
                          car.price,
                          style: TextStyle(
                            color:
                                isDark
                                    ? colorScheme
                                        .primary
                                    : Colors.indigo,
                            fontSize: 17,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),

                        const Spacer(),

                        Container(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration:
                              BoxDecoration(
                            color:
                                Colors.green
                                    .withValues(
                              alpha:
                                  isDark
                                      ? 0.20
                                      : 0.12,
                            ),
                            borderRadius:
                                BorderRadius.circular(
                              12,
                            ),
                          ),
                          child:
                              const Text(
                            'Available',
                            style: TextStyle(
                              color:
                                  Colors.green,
                              fontSize: 11,
                              fontWeight:
                                  FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 10,
                    ),

                    SizedBox(
                      width:
                          double.infinity,
                      child:
                          OutlinedButton(
                        onPressed: () {
                          openCarDetails(
                            car,
                          );
                        },
                        style:
                            OutlinedButton.styleFrom(
                          foregroundColor:
                              isDark
                                  ? colorScheme
                                      .primary
                                  : Colors.indigo,
                          side: BorderSide(
                            color:
                                isDark
                                    ? colorScheme
                                        .primary
                                        .withValues(
                                          alpha:
                                              0.65,
                                        )
                                    : Colors
                                        .indigo
                                        .withValues(
                                          alpha:
                                              0.55,
                                        ),
                          ),
                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(
                              12,
                            ),
                          ),
                        ),
                        child:
                            const Text(
                          'View Details',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final cars =
        popularCars;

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

      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // --------------------------------------------------
            // HEADER
            // --------------------------------------------------

            SliverToBoxAdapter(
              child: Container(
                margin:
                    const EdgeInsets.all(
                  16,
                ),
                padding:
                    const EdgeInsets.fromLTRB(
                  18,
                  18,
                  18,
                  22,
                ),
                decoration:
                    BoxDecoration(
                  color:
                      Colors.indigo,
                  borderRadius:
                      BorderRadius.circular(
                    28,
                  ),
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Text(
                                'Car Rental',
                                style:
                                    TextStyle(
                                  color:
                                      Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(
                                height: 4,
                              ),
                              Text(
                                'Find your perfect car',
                                style:
                                    TextStyle(
                                  color:
                                      Colors.white,
                                  fontSize: 24,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Container(
                          height: 44,
                          width: 44,
                          decoration:
                              BoxDecoration(
                            color:
                                Colors.white
                                    .withValues(
                              alpha: 0.15,
                            ),
                            shape:
                                BoxShape.circle,
                          ),
                          child:
                              const Icon(
                            Icons
                                .notifications_none,
                            color:
                                Colors.white,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 20,
                    ),

                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration:
                                BoxDecoration(
                              color:
                                  isDark
                                      ? const Color(
                                          0xFF252738,
                                        )
                                      : Colors
                                          .white,
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                14,
                              ),
                            ),
                            child: TextField(
                              controller:
                                  searchController,
                              style: TextStyle(
                                color:
                                    isDark
                                        ? Colors
                                            .white
                                        : Colors
                                            .black87,
                              ),
                              onChanged:
                                  (
                                value,
                              ) {
                                setState(
                                  () {
                                    searchText =
                                        value;
                                  },
                                );
                              },
                              decoration:
                                  InputDecoration(
                                hintText:
                                    'Search cars...',
                                hintStyle:
                                    TextStyle(
                                  color:
                                      isDark
                                          ? Colors
                                              .white54
                                          : Colors
                                              .grey
                                              .shade600,
                                ),
                                prefixIcon:
                                    Icon(
                                  Icons.search,
                                  color:
                                      isDark
                                          ? Colors
                                              .white70
                                          : Colors
                                              .grey
                                              .shade700,
                                ),
                                border:
                                    InputBorder.none,
                                contentPadding:
                                    const EdgeInsets
                                        .symmetric(
                                  vertical: 15,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(
                          width: 10,
                        ),

                        Container(
                          height: 52,
                          width: 52,
                          decoration:
                              BoxDecoration(
                            color:
                                isDark
                                    ? const Color(
                                        0xFF252738,
                                      )
                                    : Colors.white,
                            borderRadius:
                                BorderRadius.circular(
                              14,
                            ),
                          ),
                          child: Icon(
                            Icons.tune,
                            color:
                                isDark
                                    ? colorScheme
                                        .primary
                                    : Colors.indigo,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // --------------------------------------------------
            // CATEGORIES
            // --------------------------------------------------

            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 16,
                ),
                child: Text(
                  'Categories',
                  style: TextStyle(
                    color:
                        colorScheme.onSurface,
                    fontSize: 21,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: SizedBox(
                height: 115,
                child: ListView.builder(
                  padding:
                      const EdgeInsets.only(
                    left: 16,
                    top: 12,
                  ),
                  scrollDirection:
                      Axis.horizontal,
                  itemCount:
                      categories.length,
                  itemBuilder:
                      (
                    context,
                    index,
                  ) {
                    return categoryItem(
                      categories[index],
                    );
                  },
                ),
              ),
            ),

            // --------------------------------------------------
            // POPULAR CARS
            // --------------------------------------------------

            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  12,
                ),
                child: Row(
                  children: [
                    Text(
                      searchText.trim().isEmpty
                          ? 'Popular Cars'
                          : 'Search Results',
                      style: TextStyle(
                        color:
                            colorScheme
                                .onSurface,
                        fontSize: 21,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),

                    const Spacer(),

                    if (searchText
                        .trim()
                        .isEmpty)
                      Text(
                        '${cars.length} cars',
                        style:
                            TextStyle(
                          color:
                              colorScheme
                                  .onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child:
                  cars.isEmpty
                      ? Padding(
                          padding:
                              const EdgeInsets.all(
                            30,
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons
                                      .search_off,
                                  size: 44,
                                  color:
                                      colorScheme
                                          .onSurfaceVariant,
                                ),
                                const SizedBox(
                                  height: 10,
                                ),
                                Text(
                                  'No cars found',
                                  style:
                                      TextStyle(
                                    color:
                                        colorScheme
                                            .onSurfaceVariant,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SizedBox(
                          height: 315,
                          child:
                              ListView.builder(
                            padding:
                                const EdgeInsets.only(
                              left: 16,
                            ),
                            scrollDirection:
                                Axis.horizontal,
                            itemCount:
                                cars.length,
                            itemBuilder:
                                (
                              context,
                              index,
                            ) {
                              return popularCarCard(
                                cars[index],
                              );
                            },
                          ),
                        ),
            ),

            const SliverToBoxAdapter(
              child: SizedBox(
                height: 30,
              ),
            ),
          ],
        ),
      ),
    );
  }
}