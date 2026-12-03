# PocketPantry
**Student Name:** Peter Succar  
**Student ID:** `202302348`

PocketPantry helps a student living alone record food at home, see what is nearing its expiry date, and avoid throwing food away. The app opens with a welcome screen, followed by account creation and sign-in, then a pantry dashboard and profile/settings page.

## Personal rules calculated from student ID 202302348

| Rule | Calculation | Value used in the app |
|---|---|---|
| A. Soon threshold | Last digit is `8`; the assignment table maps `3 or 8` to 5 days. | `5 days` |
| B. List sort order | Second-to-last digit is `4`, which is even. | Expiry date ascending (fewest days left first); ties are sorted by item name A–Z. |
| C. Extra field | Digit sum is `2+0+2+3+0+2+3+4+8 = 24`; `24 ÷ 3` has remainder `0`. | Price, a number greater than or equal to zero, displayed with two decimals and `USD`. |

These constants and rules are centralized in `lib/utils/pantry_rules.dart` and are used by the screens and tests.

## Framework and libraries

- **Flutter / Dart:** it supports Android and iOS from one codebase.
- **shared_preferences:** stores the pantry as JSON on the phone so items remain after closing and reopening the app, and stores the local demo account.
- **crypto:** creates a salted password hash for the local demonstration account; no plain-text password is saved.
- **http:** calls the Open Food Facts product lookup endpoint.
- **mobile_scanner:** opens the phone camera and scans common food barcodes before looking up the product name.
- **flutter_test** and **http/testing.dart:** automated rule, screen, and barcode-service tests.

## Welcome, sign-up and login flow

1. The app opens on a full-screen PocketPantry welcome a **Get started — it's free** button.
2. **Get started** opens **Create your pantry**. The **Sign up** tab is selected by default, with name, email and password fields.
3. The **Create free account** button validates the fields and saves a local demo account.
4. The user enters their email and password and taps **Sign in**. Correct credentials open the existing pantry tracker. An incorrect email/password pair displays an inline error.
5. The auth page also has a **Log in** tab.

**Authentication note:** this is a local, single-account prototype to demonstratation. The account is stored on the device and is not connected to a real server or shared across devices. 

## How to run

1. Install Flutter **3.29 or later** and the Android toolchain (Android Studio / Android SDK). To run on iOS, use macOS with Xcode.
2. Extract this project and open a terminal in the `pocketpantry_flutter` folder.
3. If platform runner folders are not present yet, generate them once:

   ```bash
   flutter create --platforms=android,ios .
   ```

   Keep the existing `lib/`, `test/`, `pubspec.yaml`, and `README.md` files. For Android network and camera access, confirm these permissions are present directly under the root `<manifest>` element in `android/app/src/main/AndroidManifest.xml`:

   ```xml
   <uses-permission android:name="android.permission.INTERNET" />
   <uses-permission android:name="android.permission.CAMERA" />
   ```

   The `mobile_scanner` plugin requires Android `minSdk` 23 or later. In `android/app/build.gradle` or `build.gradle.kts`, set the app minimum SDK to 23 if the generated project uses a lower value.

   For iOS, add a camera usage description inside the top-level `<dict>` in `ios/Runner/Info.plist`:

   ```xml
   <key>NSCameraUsageDescription</key>
   <string>PocketPantry uses your camera to scan food barcodes.</string>
   ```

4. Fetch dependencies and run the app:

   ```bash
   flutter pub get
   flutter run
   ```

## How to run the tests

From the project root:

```bash
flutter test
```

To run an individual test file:

```bash
flutter test test/pantry_auth_screen_test.dart
flutter test test/pantry_profile_settings_test.dart
flutter test test/pantry_rules_test.dart
flutter test test/pantry_screen_test.dart
flutter test test/item_form_screen_test.dart
flutter test test/open_food_facts_service_test.dart
```

## Reminder implementation note

The current reminder switch is persisted as a user preference and the dashboard offers a three-day reminder setting. It does not yet schedule operating-system notifications. Connecting a notification plugin and requesting Android/iOS notification permissions is a next implementation step.

## One thing I would improve

I would connect account sign-up/sign-in to a secure backend and add scheduled Android/iOS expiry notifications, so accounts can sync across devices and reminders can appear while PocketPantry is closed.



## Application Screenshots

### Welcome Screen
![Welcome Screen](docs/screenshots/welcome.png)

### Sign Up Screen
![Sign Up Screen](docs/screenshots/signup.png)

### Login Screen
![Login Screen](docs/screenshots/login.png)

### Pantry Dashboard
![Pantry Dashboard](docs/screenshots/pantry.png)

### Add Food
![Add Food](docs/screenshots/add_food.png)

### Barcode Lookup
![Barcode Lookup](docs/screenshots/barcode_lookup.png)

### Item Details
![Item Details](docs/screenshots/item_details.png)

### Settings
![Settings](docs/screenshots/settings.png)