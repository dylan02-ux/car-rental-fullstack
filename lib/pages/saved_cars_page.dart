import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../services/local_database.dart';

import 'car_details_page.dart';

class SavedCarsPage extends StatelessWidget {
  const SavedCarsPage({
    super.key,
  });

  String formatDate(
    DateTime date,
  ) {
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

  // ------------------------------------------------------------
  // GET CURRENT RENTAL STATUS
  // ------------------------------------------------------------

  String getBookingStatus(
    Booking booking,
  ) {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final start = DateTime(
      booking.startDate.year,
      booking.startDate.month,
      booking.startDate.day,
    );

    final end = DateTime(
      booking.endDate.year,
      booking.endDate.month,
      booking.endDate.day,
    );

    if (today.isBefore(start)) {
      return 'Upcoming';
    }

    if (today.isAfter(end)) {
      return 'Completed';
    }

    return 'Active';
  }

  // ------------------------------------------------------------
  // STATUS COLOR
  // ------------------------------------------------------------

  Color getStatusColor(
    String status,
  ) {
    switch (status) {
      case 'Upcoming':
        return Colors.blue;

      case 'Completed':
        return Colors.grey;

      case 'Active':
      default:
        return Colors.green;
    }
  }

  // ------------------------------------------------------------
  // OPEN CAR DETAILS
  // ------------------------------------------------------------

  void openCarDetails(
    BuildContext context,
    Booking booking,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (
          context,
        ) =>
            CarDetailsPage(
          car: booking.car,
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // CANCEL BOOKING
  // ------------------------------------------------------------

  Future<void> cancelBooking(
    BuildContext context,
    Booking booking,
  ) async {
    final bool? shouldCancel =
        await showDialog<bool>(
      context: context,
      builder: (
        dialogContext,
      ) {
        return AlertDialog(
          title:
              const Text(
            'Cancel Rental?',
          ),
          content: Text(
            'Are you sure you want to cancel your '
            '${booking.car.brand} ${booking.car.model} rental '
            'from ${formatDate(booking.startDate)} '
            'to ${formatDate(booking.endDate)}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child:
                  const Text(
                'Keep Rental',
              ),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    Colors.red,
                foregroundColor:
                    Colors.white,
              ),
              child:
                  const Text(
                'Cancel Rental',
              ),
            ),
          ],
        );
      },
    );

    if (shouldCancel != true) {
      return;
    }

    await LocalDatabase.deleteBooking(
      booking,
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(
          '${booking.car.brand} '
          '${booking.car.model} '
          'rental cancelled.',
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // CAR IMAGE
  // ------------------------------------------------------------

  Widget carImage(
    BuildContext context,
    Booking booking,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Image.asset(
      booking.car.image,
      height: 135,
      width: 145,
      fit: BoxFit.cover,
      errorBuilder: (
        context,
        error,
        stackTrace,
      ) {
        return Container(
          height: 135,
          width: 145,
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

  // ------------------------------------------------------------
  // STATUS BADGE
  // ------------------------------------------------------------

  Widget statusBadge(
    Booking booking,
  ) {
    final status =
        getBookingStatus(
      booking,
    );

    final statusColor =
        getStatusColor(
      status,
    );

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration:
          BoxDecoration(
        color:
            statusColor.withValues(
          alpha: 0.12,
        ),
        borderRadius:
            BorderRadius.circular(
          12,
        ),
      ),
      child: Text(
        status,
        style: TextStyle(
          color:
              statusColor,
          fontSize: 11,
          fontWeight:
              FontWeight.w600,
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // BOOKING CARD
  // ------------------------------------------------------------

  Widget bookingCard(
    BuildContext context,
    Booking booking,
  ) {
    final car =
        booking.car;

    final status =
        getBookingStatus(
      booking,
    );

    final isCompleted =
        status == 'Completed';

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
      decoration:
          BoxDecoration(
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
            offset:
                const Offset(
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
                child:
                    carImage(
                  context,
                  booking,
                ),
              ),

              Expanded(
                child:
                    Padding(
                  padding:
                      const EdgeInsets.all(
                    14,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${car.brand} ${car.model}',
                              maxLines: 2,
                              overflow:
                                  TextOverflow
                                      .ellipsis,
                              style:
                                  TextStyle(
                                color:
                                    colorScheme
                                        .onSurface,
                                fontSize:
                                    17,
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                          ),

                          statusBadge(
                            booking,
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 6,
                      ),

                      Text(
                        car.category,
                        style:
                            TextStyle(
                          color:
                              colorScheme
                                  .onSurfaceVariant,
                          fontSize:
                              13,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      Text(
                        '${formatDate(booking.startDate)} → '
                        '${formatDate(booking.endDate)}',
                        style:
                            TextStyle(
                          color:
                              colorScheme
                                  .onSurface,
                          fontSize:
                              13,
                          fontWeight:
                              FontWeight.w500,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      Row(
                        children: [
                          Icon(
                            Icons.schedule,
                            size: 15,
                            color:
                                colorScheme
                                    .onSurfaceVariant,
                          ),

                          const SizedBox(
                            width: 5,
                          ),

                          Text(
                            '${booking.numberOfDays} '
                            'day${booking.numberOfDays == 1 ? '' : 's'}',
                            style:
                                TextStyle(
                              color:
                                  colorScheme
                                      .onSurfaceVariant,
                              fontSize:
                                  13,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 10,
                      ),

                      Text(
                        '\$${booking.totalPrice.toStringAsFixed(0)} total',
                        style:
                            TextStyle(
                          color:
                              isDark
                                  ? colorScheme
                                      .primary
                                  : Colors.indigo,
                          fontSize:
                              17,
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
                  child:
                      OutlinedButton(
                    onPressed: () {
                      openCarDetails(
                        context,
                        booking,
                      );
                    },
                    style:
                        OutlinedButton.styleFrom(
                      foregroundColor:
                          isDark
                              ? colorScheme.primary
                              : Colors.indigo,
                      side:
                          BorderSide(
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
                        vertical:
                            13,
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
                      isCompleted
                          ? Container(
                              height: 47,
                              decoration:
                                  BoxDecoration(
                                color:
                                    isDark
                                        ? colorScheme
                                            .surfaceContainerHighest
                                        : Colors
                                            .grey
                                            .shade100,
                                borderRadius:
                                    BorderRadius.circular(
                                  14,
                                ),
                              ),
                              alignment:
                                  Alignment.center,
                              child:
                                  Text(
                                'Completed',
                                style:
                                    TextStyle(
                                  color:
                                      colorScheme
                                          .onSurfaceVariant,
                                  fontWeight:
                                      FontWeight.w500,
                                ),
                              ),
                            )
                          : ElevatedButton.icon(
                              onPressed:
                                  () {
                                cancelBooking(
                                  context,
                                  booking,
                                );
                              },
                              icon:
                                  const Icon(
                                Icons.close,
                                size:
                                    18,
                              ),
                              label:
                                  const Text(
                                'Cancel',
                              ),
                              style:
                                  ElevatedButton.styleFrom(
                                backgroundColor:
                                    isDark
                                        ? Colors.red
                                            .withValues(
                                              alpha:
                                                  0.16,
                                            )
                                        : Colors
                                            .red
                                            .shade50,
                                foregroundColor:
                                    Colors.red,
                                elevation:
                                    0,
                                shape:
                                    RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(
                                    14,
                                  ),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(
                                  vertical:
                                      13,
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

  // ------------------------------------------------------------
  // EMPTY STATE
  // ------------------------------------------------------------

  Widget emptyState(
    BuildContext context,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    final bool isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return Center(
      child:
          Padding(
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
              child:
                  Icon(
                Icons
                    .car_rental_outlined,
                size: 48,
                color:
                    isDark
                        ? colorScheme.primary
                        : Colors.indigo,
              ),
            ),

            const SizedBox(
              height: 20,
            ),

            Text(
              'No rentals yet',
              style:
                  TextStyle(
                color:
                    colorScheme.onSurface,
                fontSize:
                    21,
                fontWeight:
                    FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 8,
            ),

            Text(
              'Your confirmed rentals will appear here.',
              textAlign:
                  TextAlign.center,
              style:
                  TextStyle(
                color:
                    colorScheme
                        .onSurfaceVariant,
                fontSize:
                    14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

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
          'My Rentals',
        ),
        centerTitle:
            true,
        backgroundColor:
            Colors.indigo,
        foregroundColor:
            Colors.white,
        elevation:
            0,
      ),

      body:
          ValueListenableBuilder<
              List<Booking>>(
        valueListenable:
            LocalDatabase
                .bookingsNotifier,
        builder: (
          context,
          bookings,
          child,
        ) {
          if (bookings.isEmpty) {
            return emptyState(
              context,
            );
          }

          final sortedBookings =
              List<Booking>.from(
            bookings,
          );

          sortedBookings.sort(
            (
              first,
              second,
            ) {
              return second.startDate
                  .compareTo(
                first.startDate,
              );
            },
          );

          return ListView.builder(
            padding:
                const EdgeInsets.all(
              16,
            ),
            itemCount:
                sortedBookings.length,
            itemBuilder: (
              context,
              index,
            ) {
              return bookingCard(
                context,
                sortedBookings[index],
              );
            },
          );
        },
      ),
    );
  }
}