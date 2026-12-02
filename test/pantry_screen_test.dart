import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketpantry/models/pantry_item.dart';
import 'package:pocketpantry/screens/pantry_screen.dart';
import 'package:pocketpantry/services/open_food_facts_service.dart';
import 'package:pocketpantry/services/pantry_repository.dart';

class _NoopBarcodeService implements BarcodeLookupService {
  @override
  Future<String> lookupProductName(String barcode) async => 'Test product';
}

void main() {
  testWidgets('shows the required empty pantry message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PantryScreen(
          repository: InMemoryPantryRepository(),
          barcodeService: _NoopBarcodeService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Pantry'), findsOneWidget);
    expect(find.text('Your pantry is empty.'), findsOneWidget);
  });

  testWidgets('validates required name and price before saving', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PantryScreen(
          repository: InMemoryPantryRepository(),
          barcodeService: _NoopBarcodeService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_food_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_food_button')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a food name.'), findsOneWidget);
    expect(find.text('Enter a price.'), findsOneWidget);
  });

  testWidgets('adds an item and shows its status and price', (tester) async {
    final repository = InMemoryPantryRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: PantryScreen(
          repository: repository,
          barcodeService: _NoopBarcodeService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_food_button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('food_name_input')), 'Milk');
    await tester.enterText(find.byKey(const Key('food_price_input')), '3.5');
    await tester.tap(find.byKey(const Key('save_food_button')));
    await tester.pumpAndSettle();

    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Soon'), findsWidgets);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('3.50 USD'), findsOneWidget);
    expect((await repository.loadItems()).length, 1);
  });
}
