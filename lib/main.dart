import 'package:flutter/material.dart';

import 'screens/welcome_screen.dart';
import 'services/open_food_facts_service.dart';
import 'services/pantry_auth_repository.dart';
import 'services/pantry_repository.dart';
import 'services/reminder_preferences_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PocketPantryApp());
}

class PocketPantryApp extends StatelessWidget {
  const PocketPantryApp({super.key});

  @override
  Widget build(BuildContext context) {
    final pantryRepository = SharedPreferencesPantryRepository();
    final barcodeService = OpenFoodFactsService();
    final authRepository = SharedPreferencesPantryAuthRepository();
    final reminderPreferences = SharedPreferencesReminderPreferencesRepository();

    return MaterialApp(
      title: 'PocketPantry',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF12B88A)),
        scaffoldBackgroundColor: const Color(0xFFF8FAF7),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(centerTitle: false),
        inputDecorationTheme: const InputDecorationTheme(filled: true),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      home: WelcomeScreen(
        repository: pantryRepository,
        barcodeService: barcodeService,
        authRepository: authRepository,
        reminderPreferences: reminderPreferences,
      ),
    );
  }
}
