import 'package:flutter/material.dart';

import '../models/car.dart';
import '../models/booking.dart';

import '../services/local_database.dart';
import '../services/favorites_database.dart';

class CarDetailsPage extends StatefulWidget {
  final Car car;

  const CarDetailsPage({
    super.key,
    required this.car,
  });

  @override
  State<CarDetailsPage> createState() =>
      _CarDetailsPageState();
}

class _CarDetailsPageState
    extends State<CarDetailsPage> {
  DateTime? startDate;
  DateTime? endDate;

  bool isFavorite = false;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    loadFavoriteStatus();
  }

  Future<void> loadFavoriteStatus() async {
    final result =
        await FavoritesDatabase.isFavorite(
      widget.car.id,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      isFavorite = result;
    });
  }

  Future<void> toggleFavorite() async {
    if (isFavorite) {
      await FavoritesDatabase.removeFavorite(
        widget.car.id,
      );
    } else {
      await FavoritesDatabase.addFavorite(
        widget.car,
      );
    }

    if (!mounted) {
      return;
    }

    setState(() {
      isFavorite = !isFavorite;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(
          seconds: 1,
        ),
        content: Text(
          isFavorite
              ? '${widget.car.brand} ${widget.car.model} added to favorites'
              : '${widget.car.brand} ${widget.car.model} removed from favorites',
        ),
      ),
    );
  }

  double get dailyPrice {
    final match = RegExp(
      r'[\d.]+',
    ).firstMatch(
      widget.car.price,
    );

    if (match == null) {
      return 0;
    }

    return double.tryParse(
          match.group(0)!,
        ) ??
        0;
  }

  int get numberOfDays {
    if (startDate == null ||
        endDate == null) {
      return 0;
    }

    final difference =
        endDate!
            .difference(
              startDate!,
            )
            .inDays;

    // Count both pickup day and return day.
    return difference + 1;
  }

  double get totalPrice {
    return dailyPrice * numberOfDays;
  }

  String formatDate(
    DateTime? date,
  ) {
    if (date == null) {
      return 'Select date';
    }

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}';
  }

  Future<void> selectRentalDates() async {
    final today =
        DateTime.now();

    final firstDate =
        DateTime(
      today.year,
      today.month,
      today.day,
    );

    final lastDate =
        DateTime(
      today.year + 2,
      today.month,
      today.day,
    );

    final result =
        await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange:
          startDate != null &&
                  endDate != null
              ? DateTimeRange(
                  start: startDate!,
                  end: endDate!,
                )
              : null,
      helpText:
          'Select Rental Dates',
      saveText:
          'Confirm Dates',
    );

    if (result == null) {
      return;
    }

    setState(() {
      startDate = result.start;
      endDate = result.end;
    });
  }

  Future<void> confirmRental() async {
    if (startDate == null ||
        endDate == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select your rental dates first.',
          ),
        ),
      );

      return;
    }

    if (isSaving) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    final hasOverlap =
        await LocalDatabase
            .hasOverlappingBooking(
      carId: widget.car.id,
      startDate: startDate!,
      endDate: endDate!,
    );

    if (!mounted) {
      return;
    }

    if (hasOverlap) {
      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          backgroundColor:
              Colors.red,
          content: Text(
            'This car is already rented during the selected dates. Please choose different dates.',
          ),
        ),
      );

      return;
    }

    final booking =
        Booking(
      car: widget.car,
      startDate: startDate!,
      endDate: endDate!,
      numberOfDays:
          numberOfDays,
      totalPrice:
          totalPrice,
    );

    await LocalDatabase.saveBooking(
      booking,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      isSaving = false;
    });

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(
          '${widget.car.brand} ${widget.car.model} rented for '
          '${booking.numberOfDays} day${booking.numberOfDays == 1 ? '' : 's'} '
          '— Total: \$${booking.totalPrice.toStringAsFixed(0)}',
        ),
      ),
    );
  }

  Widget informationBox({
    required IconData icon,
    required String title,
    required String value,
  }) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return Container(
      padding:
          const EdgeInsets.all(
        16,
      ),
      decoration:
          BoxDecoration(
        color:
            isDark
                ? colorScheme
                    .surfaceContainer
                : Colors.white,
        borderRadius:
            BorderRadius.circular(
          18,
        ),
        border:
            isDark
                ? Border.all(
                    color:
                        colorScheme.outline
                            .withValues(
                      alpha: 0.14,
                    ),
                  )
                : null,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color:
                isDark
                    ? colorScheme.primary
                    : Colors.indigo,
            size: 24,
          ),

          const SizedBox(
            height: 10,
          ),

          Text(
            title,
            style:
                TextStyle(
              color:
                  colorScheme
                      .onSurfaceVariant,
              fontSize: 13,
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          Text(
            value,
            style:
                TextStyle(
              color:
                  colorScheme.onSurface,
              fontSize: 15,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget rentalDateBox({
    required IconData icon,
    required String title,
    required String value,
  }) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.all(
          14,
        ),
        decoration:
            BoxDecoration(
          color:
              isDark
                  ? colorScheme
                      .surfaceContainer
                  : Colors.white,
          borderRadius:
              BorderRadius.circular(
            18,
          ),
          border: Border.all(
            color:
                isDark
                    ? colorScheme.outline
                        .withValues(
                          alpha: 0.18,
                        )
                    : Colors
                        .grey
                        .shade200,
          ),
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color:
                      isDark
                          ? colorScheme.primary
                          : Colors.indigo,
                  size: 20,
                ),

                const SizedBox(
                  width: 7,
                ),

                Text(
                  title,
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

            const SizedBox(
              height: 10,
            ),

            Text(
              value,
              style:
                  TextStyle(
                color:
                    colorScheme.onSurface,
                fontSize: 14,
                fontWeight:
                    FontWeight.w600,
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
    final car =
        widget.car;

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
          'Car Details',
        ),
        centerTitle: true,
        backgroundColor:
            isDark
                ? colorScheme.surface
                : Colors.white,
        foregroundColor:
            colorScheme.onSurface,
        elevation: 0,

        actions: [
          IconButton(
            tooltip:
                isFavorite
                    ? 'Remove from favorites'
                    : 'Add to favorites',
            onPressed:
                toggleFavorite,
            icon: Icon(
              isFavorite
                  ? Icons.favorite
                  : Icons.favorite_border,
              color:
                  isFavorite
                      ? Colors.redAccent
                      : colorScheme
                          .onSurface,
            ),
          ),

          const SizedBox(
            width: 8,
          ),
        ],
      ),

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child:
                  SingleChildScrollView(
                padding:
                    const EdgeInsets.all(
                  16,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    // ------------------------------------------------
                    // CAR IMAGE
                    // ------------------------------------------------

                    Container(
                      width:
                          double.infinity,
                      height: 250,
                      decoration:
                          BoxDecoration(
                        color:
                            isDark
                                ? colorScheme
                                    .surfaceContainer
                                : Colors.white,
                        borderRadius:
                            BorderRadius.circular(
                          24,
                        ),
                      ),
                      child:
                          ClipRRect(
                        borderRadius:
                            BorderRadius.circular(
                          24,
                        ),
                        child:
                            Image.asset(
                          car.image,
                          fit:
                              BoxFit.cover,
                          errorBuilder:
                              (
                            context,
                            error,
                            stackTrace,
                          ) {
                            return Container(
                              color:
                                  colorScheme
                                      .surfaceContainerHighest,
                              child:
                                  Center(
                                child:
                                    Icon(
                                  Icons
                                      .directions_car,
                                  size: 90,
                                  color:
                                      colorScheme
                                          .primary,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 20,
                    ),

                    // ------------------------------------------------
                    // CAR TITLE
                    // ------------------------------------------------

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${car.brand} ${car.model}',
                            style:
                                TextStyle(
                              color:
                                  colorScheme
                                      .onSurface,
                              fontSize: 26,
                              fontWeight:
                                  FontWeight
                                      .bold,
                            ),
                          ),
                        ),

                        Container(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration:
                              BoxDecoration(
                            color:
                                car.availability
                                    ? Colors.green
                                        .withValues(
                                          alpha:
                                              isDark
                                                  ? 0.18
                                                  : 0.12,
                                        )
                                    : Colors.red
                                        .withValues(
                                          alpha:
                                              isDark
                                                  ? 0.18
                                                  : 0.12,
                                        ),
                            borderRadius:
                                BorderRadius.circular(
                              14,
                            ),
                          ),
                          child: Text(
                            car.availability
                                ? 'Available'
                                : 'Not Available',
                            style:
                                TextStyle(
                              color:
                                  car.availability
                                      ? Colors.green
                                      : Colors.red,
                              fontWeight:
                                  FontWeight
                                      .w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 7,
                    ),

                    Text(
                      car.category,
                      style:
                          TextStyle(
                        fontSize: 15,
                        color:
                            colorScheme
                                .onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(
                      height: 24,
                    ),

                    // ------------------------------------------------
                    // CAR INFORMATION
                    // ------------------------------------------------

                    Text(
                      'Car Information',
                      style:
                          TextStyle(
                        color:
                            colorScheme
                                .onSurface,
                        fontSize: 20,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),

                    const SizedBox(
                      height: 14,
                    ),

                    Row(
                      children: [
                        Expanded(
                          child:
                              informationBox(
                            icon: Icons
                                .calendar_today_outlined,
                            title:
                                'Year',
                            value:
                                '${car.year}',
                          ),
                        ),

                        const SizedBox(
                          width: 12,
                        ),

                        Expanded(
                          child:
                              informationBox(
                            icon: Icons
                                .palette_outlined,
                            title:
                                'Color',
                            value:
                                car.color,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 12,
                    ),

                    Row(
                      children: [
                        Expanded(
                          child:
                              informationBox(
                            icon: Icons
                                .category_outlined,
                            title:
                                'Category',
                            value:
                                car.category,
                          ),
                        ),

                        const SizedBox(
                          width: 12,
                        ),

                        Expanded(
                          child:
                              informationBox(
                            icon:
                                Icons.attach_money,
                            title:
                                'Price / Day',
                            value:
                                car.price,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 26,
                    ),

                    // ------------------------------------------------
                    // RENTAL DATES
                    // ------------------------------------------------

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Rental Dates',
                            style:
                                TextStyle(
                              color:
                                  colorScheme
                                      .onSurface,
                              fontSize: 20,
                              fontWeight:
                                  FontWeight
                                      .bold,
                            ),
                          ),
                        ),

                        TextButton.icon(
                          onPressed:
                              selectRentalDates,
                          icon:
                              const Icon(
                            Icons
                                .edit_calendar,
                            size: 18,
                          ),
                          label: Text(
                            startDate == null
                                ? 'Select'
                                : 'Change',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 10,
                    ),

                    GestureDetector(
                      onTap:
                          selectRentalDates,
                      child: Row(
                        children: [
                          rentalDateBox(
                            icon: Icons
                                .flight_takeoff_outlined,
                            title:
                                'Pick-up',
                            value:
                                formatDate(
                              startDate,
                            ),
                          ),

                          const SizedBox(
                            width: 10,
                          ),

                          rentalDateBox(
                            icon: Icons
                                .flight_land_outlined,
                            title:
                                'Return',
                            value:
                                formatDate(
                              endDate,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ------------------------------------------------
                    // RENTAL SUMMARY
                    // ------------------------------------------------

                    if (startDate != null &&
                        endDate != null) ...[
                      const SizedBox(
                        height: 14,
                      ),

                      Container(
                        padding:
                            const EdgeInsets.all(
                          16,
                        ),
                        decoration:
                            BoxDecoration(
                          color:
                              Colors.indigo
                                  .withValues(
                            alpha:
                                isDark
                                    ? 0.14
                                    : 0.06,
                          ),
                          borderRadius:
                              BorderRadius.circular(
                            18,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Rental period',
                                  style:
                                      TextStyle(
                                    color:
                                        colorScheme
                                            .onSurface,
                                  ),
                                ),

                                const Spacer(),

                                Text(
                                  '$numberOfDays day${numberOfDays == 1 ? '' : 's'}',
                                  style:
                                      TextStyle(
                                    color:
                                        colorScheme
                                            .onSurface,
                                    fontWeight:
                                        FontWeight
                                            .w600,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(
                              height: 10,
                            ),

                            Row(
                              children: [
                                Text(
                                  '\$${dailyPrice.toStringAsFixed(0)} × $numberOfDays',
                                  style:
                                      TextStyle(
                                    color:
                                        colorScheme
                                            .onSurfaceVariant,
                                  ),
                                ),

                                const Spacer(),

                                Text(
                                  '\$${totalPrice.toStringAsFixed(0)}',
                                  style:
                                      TextStyle(
                                    color:
                                        isDark
                                            ? colorScheme
                                                .primary
                                            : Colors
                                                .indigo,
                                    fontSize:
                                        18,
                                    fontWeight:
                                        FontWeight
                                            .bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(
                      height: 26,
                    ),

                    // ------------------------------------------------
                    // ABOUT
                    // ------------------------------------------------

                    Text(
                      'About this car',
                      style:
                          TextStyle(
                        color:
                            colorScheme
                                .onSurface,
                        fontSize: 20,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),

                    const SizedBox(
                      height: 10,
                    ),

                    Text(
                      'The ${car.brand} ${car.model} is available for rental and is a great choice for your next trip. '
                      'It belongs to the ${car.category} category and comes in ${car.color}.',
                      style:
                          TextStyle(
                        fontSize: 15,
                        height: 1.6,
                        color:
                            colorScheme
                                .onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(
                      height: 20,
                    ),
                  ],
                ),
              ),
            ),

            // --------------------------------------------------
            // BOTTOM RENTAL BAR
            // --------------------------------------------------

            Container(
              padding:
                  const EdgeInsets.fromLTRB(
                16,
                12,
                16,
                16,
              ),
              decoration:
                  BoxDecoration(
                color:
                    isDark
                        ? colorScheme
                            .surfaceContainer
                        : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color:
                        Colors.black.withValues(
                      alpha:
                          isDark
                              ? 0.20
                              : 0.06,
                    ),
                    blurRadius: 12,
                    offset:
                        const Offset(
                      0,
                      -3,
                    ),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      mainAxisSize:
                          MainAxisSize.min,
                      children: [
                        Text(
                          startDate == null
                              ? 'Price per day'
                              : 'Total price',
                          style:
                              TextStyle(
                            color:
                                colorScheme
                                    .onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),

                        const SizedBox(
                          height: 3,
                        ),

                        Text(
                          startDate == null
                              ? car.price
                              : '\$${totalPrice.toStringAsFixed(0)}',
                          style:
                              TextStyle(
                            color:
                                isDark
                                    ? colorScheme
                                        .primary
                                    : Colors.indigo,
                            fontSize: 21,
                            fontWeight:
                                FontWeight
                                    .bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child:
                          ElevatedButton(
                        onPressed:
                            car.availability &&
                                    !isSaving
                                ? confirmRental
                                : null,
                        style:
                            ElevatedButton.styleFrom(
                          backgroundColor:
                              Colors.indigo,
                          foregroundColor:
                              Colors.white,
                          disabledBackgroundColor:
                              isDark
                                  ? colorScheme
                                      .surfaceContainerHighest
                                  : Colors
                                      .grey
                                      .shade300,
                          disabledForegroundColor:
                              colorScheme
                                  .onSurfaceVariant,
                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(
                              16,
                            ),
                          ),
                        ),
                        child:
                            isSaving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child:
                                        CircularProgressIndicator(
                                      strokeWidth:
                                          2.5,
                                      color:
                                          Colors.white,
                                    ),
                                  )
                                : Text(
                                    startDate == null
                                        ? 'Select Dates'
                                        : 'Confirm Rental',
                                    style:
                                        const TextStyle(
                                      fontSize:
                                          15,
                                      fontWeight:
                                          FontWeight
                                              .w600,
                                    ),
                                  ),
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
}