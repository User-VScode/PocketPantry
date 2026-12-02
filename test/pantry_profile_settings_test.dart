import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketpantry/models/pantry_item.dart';
import 'package:pocketpantry/screens/pantry_screen.dart';
import 'package:pocketpantry/services/open_food_facts_service.dart';
import 'package:pocketpantry/services/pantry_auth_repository.dart';
import 'package:pocketpantry/services/pantry_repository.dart';
import 'package:pocketpantry/services/reminder_preferences_repository.dart';

class _FakeBarcodeService implements BarcodeLookupService {
  @override
  Future<String> lookupProductName(String barcode) async => 'Test product';
}

void main() {
  testWidgets('profile opens settings with account and item count, and logout works',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepository = InMemoryPantryAuthRepository();
    await authRepository.createAccount(
      name: 'Alex',
      email: 'alex@example.com',
      password: 'pantry123',
    );
    final reminderPreferences = InMemoryReminderPreferencesRepository();
    var didLogout = false;
    final today = DateTime.now();
    final pantryRepository = InMemoryPantryRepository(<PantryItem>[
      PantryItem(
        id: 'yogurt-1',
        name: 'Greek yogurt',
        expiryDate: DateTime(today.year, today.month, today.day + 7),
        price: 3.5,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: PantryScreen(
          repository: pantryRepository,
          barcodeService: _FakeBarcodeService(),
          authRepository: authRepository,
          reminderPreferences: reminderPreferences,
          onLogout: () => didLogout = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hi Alex 👋'), findsOneWidget);
    expect(find.text('My Pantry'), findsOneWidget);
    expect(find.text('Greek yogurt'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pantry_profile_button')));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('alex@example.com'), findsOneWidget);
    expect(find.text('Items tracked'), findsOneWidget);
    expect(find.text('1'), findsWidgets);

    await tester.tap(find.byKey(const Key('expiry_reminders_switch')));
    await tester.pumpAndSettle();
    expect(await reminderPreferences.loadExpiryRemindersEnabled(), isTrue);

    await tester.tap(find.byKey(const Key('settings_logout_button')));
    await tester.pumpAndSettle();
    expect(find.text('Log out of PocketPantry?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(didLogout, isTrue);
  });
}
