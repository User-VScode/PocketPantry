import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketpantry/screens/pantry_auth_screen.dart';
import 'package:pocketpantry/screens/welcome_screen.dart';
import 'package:pocketpantry/services/open_food_facts_service.dart';
import 'package:pocketpantry/services/pantry_auth_repository.dart';
import 'package:pocketpantry/services/pantry_repository.dart';

class _FakeBarcodeService implements BarcodeLookupService {
  @override
  Future<String> lookupProductName(String barcode) async => 'Test product';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Get started opens the sign-up form', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: WelcomeScreen(
          repository: InMemoryPantryRepository(),
          barcodeService: _FakeBarcodeService(),
          authRepository: InMemoryPantryAuthRepository(),
        ),
      ),
    );

    await tester.tap(find.text("Get started — it's free"));
    await tester.pumpAndSettle();

    expect(find.text('Create your pantry'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Create free account'), findsOneWidget);
  });

  testWidgets('creating an account takes the user to Welcome Back and sign-in',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepository = InMemoryPantryAuthRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: PantryAuthScreen(
          repository: InMemoryPantryRepository(),
          barcodeService: _FakeBarcodeService(),
          authRepository: authRepository,
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('auth_name_field')), 'Alex');
    await tester.enterText(
      find.byKey(const Key('auth_email_field')),
      'alex@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth_password_field')),
      'pantry123',
    );
    await tester.ensureVisible(find.byKey(const Key('auth_submit_button')));
    await tester.tap(find.byKey(const Key('auth_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Account created! Sign in with your email and password.'),
        findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('auth_password_field')),
      'pantry123',
    );
    await tester.ensureVisible(find.byKey(const Key('auth_submit_button')));
    await tester.tap(find.byKey(const Key('auth_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('PocketPantry (0)'), findsOneWidget);
    expect(find.text('Your pantry is empty.'), findsOneWidget);
  });

  testWidgets('Log in tab displays Welcome Back and email/password inputs',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: PantryAuthScreen(
          repository: InMemoryPantryRepository(),
          barcodeService: _FakeBarcodeService(),
          authRepository: InMemoryPantryAuthRepository(),
        ),
      ),
    );

    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.byKey(const Key('auth_email_field')), findsOneWidget);
    expect(find.byKey(const Key('auth_password_field')), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
