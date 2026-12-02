import 'package:flutter/material.dart';

import 'screens/pantry_screen.dart';
import 'services/open_food_facts_service.dart';
import 'services/pantry_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PocketPantryApp());
}

class PocketPantryApp extends StatelessWidget {
  const PocketPantryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PocketPantry',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF397A55)),
        scaffoldBackgroundColor: const Color(0xFFF8FAF7),
        appBarTheme: const AppBarTheme(centerTitle: false),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      home: PantryScreen(
        repository: SharedPreferencesPantryRepository(),
        barcodeService: OpenFoodFactsService(),
      ),
    );
  }
}
