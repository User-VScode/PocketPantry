import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketpantry/models/pantry_item.dart';
import 'package:pocketpantry/screens/item_form_screen.dart';
import 'package:pocketpantry/services/open_food_facts_service.dart';

class _FakeBarcodeService implements BarcodeLookupService {
  _FakeBarcodeService({this.productName = 'Nutella', this.notFound = false});

  final String productName;
  final bool notFound;
  String? lastBarcode;

  @override
  Future<String> lookupProductName(String barcode) async {
    lastBarcode = barcode;
    if (notFound) throw const ProductNotFoundException();
    return productName;
  }
}

void main() {
  testWidgets('shows the add food form controls and the date shortcuts', (tester) async {
    await tester.view.setPhysicalSize(const Size(430, 980));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: ItemFormScreen(barcodeService: _FakeBarcodeService()),
      ),
    );

    expect(find.text('Add food'), findsOneWidget);
    expect(find.text('Barcode lookup'), findsOneWidget);
    expect(find.text('Scan with camera'), findsOneWidget);
    expect(find.text('Or type the barcode'), findsOneWidget);
    expect(find.text('Food name *'), findsOneWidget);
    expect(find.text('Expiry date *'), findsOneWidget);
    expect(find.text('Price (USD) *'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('+3 days'), findsOneWidget);
    expect(find.text('+1 week'), findsOneWidget);
    expect(find.text('+2 weeks'), findsOneWidget);
    expect(find.text('Add to pantry'), findsOneWidget);
  });

  testWidgets('barcode lookup fills the name and displays a success message', (tester) async {
    final service = _FakeBarcodeService();
    await tester.view.setPhysicalSize(const Size(430, 980));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: ItemFormScreen(barcodeService: service)),
    );
    await tester.enterText(find.byKey(const Key('barcode_input')), '3017624010701');
    await tester.tap(find.byKey(const Key('barcode_lookup_button')));
    await tester.pumpAndSettle();

    expect(service.lastBarcode, '3017624010701');
    expect(find.text('Found “Nutella” — name filled in.'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byKey(const Key('food_name_input'))).controller!.text,
      'Nutella',
    );
  });

  testWidgets('not-found barcode result displays the required message', (tester) async {
    final service = _FakeBarcodeService(notFound: true);
    await tester.view.setPhysicalSize(const Size(430, 980));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: ItemFormScreen(barcodeService: service)),
    );
    await tester.enterText(find.byKey(const Key('barcode_input')), '0000000000000');
    await tester.tap(find.byKey(const Key('barcode_lookup_button')));
    await tester.pumpAndSettle();

    expect(find.text('Product not found'), findsOneWidget);
  });

  testWidgets('date shortcut updates the date and add validates required fields', (tester) async {
    await tester.view.setPhysicalSize(const Size(430, 980));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: ItemFormScreen(barcodeService: _FakeBarcodeService())),
    );
    await tester.tap(find.text('+1 week'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_food_button')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a food name.'), findsOneWidget);
    expect(find.text('Enter a price.'), findsOneWidget);
  });

  testWidgets('valid form returns the new pantry item', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    PantryItem? savedItem;
    await tester.view.setPhysicalSize(const Size(430, 980));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  savedItem = await Navigator.of(context).push<PantryItem>(
                    MaterialPageRoute<PantryItem>(
                      builder: (_) => ItemFormScreen(
                        barcodeService: _FakeBarcodeService(),
                      ),
                    ),
                  );
                },
                child: const Text('Open form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('food_name_input')), 'Greek yogurt');
    await tester.enterText(find.byKey(const Key('food_price_input')), '3.50');
    await tester.tap(find.byKey(const Key('save_food_button')));
    await tester.pumpAndSettle();

    expect(savedItem?.name, 'Greek yogurt');
    expect(savedItem?.price, 3.5);
  });
  testWidgets('barcode section uses a barcode glyph and no Optional wording', (tester) async {
    await tester.view.setPhysicalSize(const Size(430, 980));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: ItemFormScreen(barcodeService: _FakeBarcodeService())),
    );

    expect(find.byKey(const Key('barcode_lookup_glyph')), findsOneWidget);
    expect(find.text('Scan or enter a product barcode'), findsOneWidget);
    expect(find.textContaining('Optional'), findsNothing);
  });

  testWidgets('expiry date selection shows a green date and days-left summary', (tester) async {
    await tester.view.setPhysicalSize(const Size(430, 980));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: ItemFormScreen(barcodeService: _FakeBarcodeService())),
    );
    await tester.tap(find.text('+1 week'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('expiry_summary_banner')), findsOneWidget);
    expect(find.textContaining('7 days left'), findsOneWidget);
  });

}
