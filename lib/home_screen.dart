import 'package:flutter/material.dart';

import 'pages/home_page.dart';
import 'pages/favorites_page.dart';
import 'pages/saved_cars_page.dart';
import 'pages/profile_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
  });

  @override
  State<HomeScreen> createState() =>
      _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  void changePage(
    int index,
  ) {
    setState(() {
      selectedIndex = index;
    });
  }

  Widget getCurrentPage() {
    switch (selectedIndex) {
      case 0:
        return HomePage(
          onBrowsePressed: () {},
        );

      case 1:
        return const FavoritesPage();

      case 2:
        return const SavedCarsPage();

      case 3:
        return const ProfilePage();

      default:
        return HomePage(
          onBrowsePressed: () {},
        );
    }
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
          colorScheme.surface,

      body:
          getCurrentPage(),

      bottomNavigationBar:
          NavigationBarTheme(
        data:
            NavigationBarThemeData(
          backgroundColor:
              isDark
                  ? colorScheme
                      .surfaceContainer
                  : Colors.white,

          indicatorColor:
              isDark
                  ? colorScheme.primary
                      .withValues(
                        alpha: 0.22,
                      )
                  : Colors.indigo
                      .withValues(
                        alpha: 0.12,
                      ),

          iconTheme:
              WidgetStateProperty.resolveWith<
                  IconThemeData>(
            (
              states,
            ) {
              if (states.contains(
                WidgetState.selected,
              )) {
                return IconThemeData(
                  color:
                      isDark
                          ? colorScheme.primary
                          : Colors.indigo,
                  size: 25,
                );
              }

              return IconThemeData(
                color:
                    colorScheme
                        .onSurfaceVariant,
                size: 24,
              );
            },
          ),

          labelTextStyle:
              WidgetStateProperty.resolveWith<
                  TextStyle>(
            (
              states,
            ) {
              if (states.contains(
                WidgetState.selected,
              )) {
                return TextStyle(
                  color:
                      isDark
                          ? colorScheme.primary
                          : Colors.indigo,
                  fontSize: 12,
                  fontWeight:
                      FontWeight.w600,
                );
              }

              return TextStyle(
                color:
                    colorScheme
                        .onSurfaceVariant,
                fontSize: 12,
                fontWeight:
                    FontWeight.w500,
              );
            },
          ),
        ),

        child:
            NavigationBar(
          selectedIndex:
              selectedIndex,

          onDestinationSelected:
              changePage,

          height:
              72,

          destinations:
              const [
            NavigationDestination(
              icon:
                  Icon(
                Icons.home_outlined,
              ),
              selectedIcon:
                  Icon(
                Icons.home,
              ),
              label:
                  'Home',
            ),

            NavigationDestination(
              icon:
                  Icon(
                Icons.favorite_border,
              ),
              selectedIcon:
                  Icon(
                Icons.favorite,
              ),
              label:
                  'Favorites',
            ),

            NavigationDestination(
              icon:
                  Icon(
                Icons
                    .car_rental_outlined,
              ),
              selectedIcon:
                  Icon(
                Icons.car_rental,
              ),
              label:
                  'Rentals',
            ),

            NavigationDestination(
              icon:
                  Icon(
                Icons.person_outline,
              ),
              selectedIcon:
                  Icon(
                Icons.person,
              ),
              label:
                  'Profile',
            ),
          ],
        ),
      ),
    );
  }
}