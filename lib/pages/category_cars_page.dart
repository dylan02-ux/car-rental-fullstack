import 'package:flutter/material.dart';

import '../models/car.dart';

import 'car_details_page.dart';

class CategoryCarsPage extends StatelessWidget {
  final String categoryName;
  final List<Car> cars;

  const CategoryCarsPage({
    super.key,
    required this.categoryName,
    required this.cars,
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

  Widget carImage(
    BuildContext context,
    Car car,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Image.asset(
      car.image,
      height: 160,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (
        context,
        error,
        stackTrace,
      ) {
        return Container(
          height: 160,
          width: double.infinity,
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

  Widget availabilityBadge(
    Car car,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color:
            car.availability
                ? Colors.green.withValues(
                    alpha: 0.12,
                  )
                : Colors.red.withValues(
                    alpha: 0.12,
                  ),
        borderRadius:
            BorderRadius.circular(
          12,
        ),
      ),
      child: Text(
        car.availability
            ? 'Available'
            : 'Not Available',
        style: TextStyle(
          color:
              car.availability
                  ? Colors.green
                  : Colors.red,
          fontSize: 11,
          fontWeight:
              FontWeight.w600,
        ),
      ),
    );
  }

  Widget carCard(
    BuildContext context,
    Car car,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 16,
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
                      : 0.06,
            ),
            blurRadius: 10,
            offset:
                const Offset(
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
                  context,
                  car,
                ),

                Positioned(
                  top: 10,
                  right: 10,
                  child:
                      availabilityBadge(
                    car,
                  ),
                ),
              ],
            ),

            Padding(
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
                    maxLines: 1,
                    overflow:
                        TextOverflow.ellipsis,
                    style: TextStyle(
                      color:
                          colorScheme.onSurface,
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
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

                  Text(
                    car.price,
                    style: TextStyle(
                      color:
                          isDark
                              ? colorScheme.primary
                              : Colors.indigo,
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(
                    height: 12,
                  ),

                  SizedBox(
                    width:
                        double.infinity,
                    child:
                        ElevatedButton(
                      onPressed: () {
                        openCarDetails(
                          context,
                          car,
                        );
                      },
                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            Colors.indigo,
                        foregroundColor:
                            Colors.white,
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
                ],
              ),
            ),
          ],
        ),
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
        title: Text(
          categoryName,
        ),
        centerTitle: true,
        backgroundColor:
            Colors.indigo,
        foregroundColor:
            Colors.white,
        elevation: 0,
      ),

      body:
          cars.isEmpty
              ? Center(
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
                                Colors.indigo
                                    .withValues(
                              alpha:
                                  isDark
                                      ? 0.16
                                      : 0.08,
                            ),
                            shape:
                                BoxShape.circle,
                          ),
                          child: Icon(
                            Icons
                                .directions_car_outlined,
                            size: 48,
                            color:
                                isDark
                                    ? colorScheme
                                        .primary
                                    : Colors.indigo,
                          ),
                        ),

                        const SizedBox(
                          height: 20,
                        ),

                        Text(
                          'No cars found',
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
                          'There are no cars available in the $categoryName category.',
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
                )
              : ListView.builder(
                  padding:
                      const EdgeInsets.all(
                    16,
                  ),
                  itemCount:
                      cars.length,
                  itemBuilder:
                      (
                    context,
                    index,
                  ) {
                    return carCard(
                      context,
                      cars[index],
                    );
                  },
                ),
    );
  }
}