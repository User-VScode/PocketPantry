# PocketPantry

**Student name:** [Write your full name here]  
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

- **Flutter / Dart:** chosen because the assignment explicitly permits Flutter and it supports Android and iOS from one codebase.
- **shared_preferences:** stores the pantry as JSON on the phone so items remain after closing and reopening the app, and stores the local demo account.
- **crypto:** creates a salted password hash for the local demonstration account; no plain-text password is saved.
- **http:** calls the Open Food Facts product lookup endpoint.
- **flutter_test** and **http/testing.dart:** automated rule, screen, and barcode-service tests.

## Welcome, sign-up and login flow

1. The app opens on a full-screen PocketPantry welcome page with the produce image, headline, benefits and a **Get started — it's free** button.
2. **Get started** opens **Create your pantry**. The **Sign up** tab is selected in black by default, with name, email and password fields.
3. The **Create free account** button validates the fields and saves a local demo account. After account creation, the app switches to **Welcome Back** and keeps the email filled in.
4. On **Welcome Back**, the user enters their email and password and taps **Sign in**. Correct credentials open the existing pantry tracker. An incorrect email/password pair displays an inline error.
5. The auth page also has a **Log in** tab and the welcome page has an existing-account button for returning users.

**Authentication note:** this is a local, single-account prototype to demonstrate the requested screens and navigation. The account is stored on the device and is not connected to a real server or shared across devices. For a public/production app, replace `SharedPreferencesPantryAuthRepository` with Firebase Authentication, Supabase Auth, or another trusted authentication backend. The local salted SHA-256 hash is a demo implementation, not a substitute for a production password-authentication service.

## Features

1. **Status rule:** `daysLeft` is calculated in calendar days. A value below 0 is Expired; 0 through 5 inclusive is Soon; above 5 is OK.
2. **Pantry list:** the dashboard title is `My Pantry` with the total item count shown beside it. Status totals and filter pills show counts, while each food card displays the name, status, days text, expiry date and price. Status colors are red (Expired), orange/amber (Soon), and green (OK). Items are sorted by the student-ID rule. An empty pantry shows `Your pantry is empty.`
3. **Add and edit:** name is required and limited to 40 characters; expiry date is selected with a date picker; new items cannot be given a past expiry date; price must be numeric and at least zero. Validation messages appear beside invalid fields and an invalid form is not saved.
4. **Barcode lookup:** optional barcode field and Look up button use `https://world.openfoodfacts.org/api/v2/product/<barcode>.json?fields=product_name`. While the request is running, a progress indicator is displayed and the button is disabled. Missing products show `Product not found`; network/request errors show `No connection, try again`.
5. **Details and delete:** details show the saved fields. Edit opens the same form. Delete asks `Delete <name>?` and only removes the item after Delete is selected.
6. **Dashboard:** after sign-in, the dashboard greets the saved account name and shows the My Pantry title with total item count, Expired, Soon and OK totals, status filters, a three-day reminder banner, and food cards with expiry date, price and status.
7. **Profile and settings:** tap the settings/profile icon on the dashboard to open the Settings page. It shows the account name and email, a saved expiry-reminder preference, the number of pantry items, and a red Log out button. Log out asks for confirmation and returns to the Welcome Back sign-in screen. Pantry items remain saved after logout.
8. **Persistence:** `SharedPreferencesAsync` stores the items, local demo account and reminder preference on the phone.
9. **Account flow:** sign-up form, transition to Welcome Back, sign-in form, profile details and logout navigation are covered by `test/pantry_auth_screen_test.dart` and `test/pantry_profile_settings_test.dart`.
10. **Automated tests:** status boundary cases, calendar-day calculation, sort order and tie-break, price display, empty state, pantry form validation, adding an item, barcode lookup outcomes, profile settings and logout are covered.

## How to run

1. Install Flutter **3.29 or later** and the Android toolchain (Android Studio / Android SDK). To run on iOS, use macOS with Xcode.
2. Extract this project and open a terminal in the `pocketpantry_flutter` folder.
3. If platform runner folders are not present yet, generate them once:

   ```bash
   flutter create --platforms=android,ios .
   ```

   Keep the existing `lib/`, `test/`, `pubspec.yaml`, and `README.md` files. For Android barcode requests, confirm the following permission is present directly under the root `<manifest>` element in `android/app/src/main/AndroidManifest.xml`:

   ```xml
   <uses-permission android:name="android.permission.INTERNET" />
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
flutter test test/open_food_facts_service_test.dart
```

## Screenshots to add before submission

The assignment asks for a screenshot of each app screen. Add your real emulator/device screenshots in `docs/screenshots/` after running the app:

- [ ] `welcome.png` — PocketPantry welcome screen.
- [ ] `sign-up.png` — Create your pantry with Sign up selected.
- [ ] `login.png` — Welcome Back sign-in screen.
- [ ] `pantry-list.png` — pantry list, including examples of Expired, Soon and OK statuses.
- [ ] `add-item.png` — add form and validation messages.
- [ ] `item-details.png` — item detail screen.
- [ ] `edit-item.png` — edit form.
- [ ] `delete-dialog.png` — delete confirmation dialog.
- [ ] `settings.png` — account profile, reminder setting, item count and Log out button.

## Submission checklist from the assignment

- [ ] Add your full name above.
- [ ] Create a public GitHub, GitLab or Bitbucket repository.
- [ ] Make at least 5 meaningful commits spread over at least 24 hours. Do not squash these into one commit. Suggested messages: `Create Flutter app structure`, `Implement ID-based pantry rules`, `Add pantry form and barcode lookup`, `Add local persistence and detail actions`, `Add automated tests and documentation`.
- [ ] Add the real screenshots listed above.
- [ ] Record a screen demonstration no longer than 3 minutes covering validation errors, barcode lookup found and not found, all three statuses, sorting, edit, delete confirmation, and persistence after restarting the app. Upload it to Drive, OneDrive or unlisted YouTube with link access enabled.
- [ ] Build and upload an Android APK (the assignment asks for an APK when the chosen framework supports it):

  ```bash
  flutter build apk --release
  ```

  The APK is created at `build/app/outputs/flutter-apk/app-release.apk`.

## Reminder implementation note

The current reminder switch is persisted as a user preference and the dashboard offers a three-day reminder setting. It does not yet schedule operating-system notifications. Connecting a notification plugin and requesting Android/iOS notification permissions is a next implementation step.

## One thing I would improve

I would connect account sign-up/sign-in to a secure backend and add scheduled Android/iOS expiry notifications, so accounts can sync across devices and reminders can appear while PocketPantry is closed.
