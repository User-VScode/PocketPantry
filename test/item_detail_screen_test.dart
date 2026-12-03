import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketpantry/models/pantry_item.dart';
import 'package:pocketpantry/screens/item_detail_screen.dart';
import 'package:pocketpantry/services/open_food_facts_service.dart';

class _FakeBarcodeService implements BarcodeLookupService {
  @override
  Future<String> lookupProductName(String barcode) async => 'Nutella';
}

void main() {
  testWidgets('detail view shows status, expiry, price and barcode details', (tester) async {
    await tester.view.setPhysicalSize(const Size(430, 980));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final item = PantryItem(
      id: 'test-item',
      name: 'Nutella',
      expiryDate: DateTime.now().add(const Duration(days: 7)),
      price: 3.5,
      barcode: '3017624010701',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ItemDetailScreen(
          item: item,
          barcodeService: _FakeBarcodeService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('detail_item_name')), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('days left'), findsOneWidget);
    expect(find.text('Expiry date'), findsOneWidget);
    expect(find.text('Price'), findsOneWidget);
    expect(find.text(r'$3.50 USD'), findsOneWidget);
    expect(find.text('Barcode'), findsOneWidget);
    expect(find.text('3017624010701'), findsOneWidget);
    expect(find.byKey(const Key('edit_item_button')), findsOneWidget);
    expect(find.byKey(const Key('delete_item_button')), findsOneWidget);
  });

  testWidgets('delete dialog matches destructive confirmation and Cancel keeps item', (tester) async {
    await tester.view.setPhysicalSize(const Size(430, 980));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final item = PantryItem(
      id: 'test-item',
      name: 'Nutella',
      expiryDate: DateTime.now().add(const Duration(days: 7)),
      price: 3.5,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ItemDetailScreen(
          item: item,
          barcodeService: _FakeBarcodeService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete_item_button')));
    await tester.pumpAndSettle();

    expect(find.text('Delete Nutella?'), findsOneWidget);
    expect(
      find.text("This removes the item from your pantry and cancels its reminders. This can't be undone."),
      findsOneWidget,
    );
    expect(find.byKey(const Key('cancel_delete_button')), findsOneWidget);
    expect(find.byKey(const Key('confirm_delete_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('cancel_delete_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail_item_name')), findsOneWidget);
  });
}
