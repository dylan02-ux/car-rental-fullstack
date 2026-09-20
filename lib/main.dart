import 'package:flutter/material.dart';

import 'home_screen.dart';
import 'services/local_database.dart';
import 'services/theme_database.dart';

Future<void> main() async {
  // Required before using SharedPreferences
  // before runApp().
  WidgetsFlutterBinding.ensureInitialized();

  // Load saved rentals before the UI starts.
  await LocalDatabase.initialize();

  // Load the saved app theme before the UI starts.
  await ThemeDatabase.initialize();

  runApp(
    const MyApp(),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeDatabase.themeNotifier,
      builder: (
        context,
        themeMode,
        child,
      ) {
        return MaterialApp(
          title: 'Car Rental App',

          debugShowCheckedModeBanner: false,

          themeMode: themeMode,

          theme: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),

          darkTheme: ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),

          home: const HomeScreen(),
        );
      },
    );
  }
}