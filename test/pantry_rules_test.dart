import 'package:flutter_test/flutter_test.dart';
import 'package:pocketpantry/models/pantry_item.dart';
import 'package:pocketpantry/utils/pantry_rules.dart';

void main() {
  group('PocketPantry rules for student ID 202302348', () {
    test('daysLeft is calculated in calendar days, not hours', () {
      final today = DateTime(2026, 12, 2, 23, 45);
      final expiry = DateTime(2026, 12, 3, 0, 5);
      expect(daysLeft(expiry, today), 1);
    });

    test('one day before expiry is Expired', () {
      expect(statusForDaysLeft(-1), PantryStatus.expired);
    });

    test('expiry today is Soon', () {
      expect(statusForDaysLeft(0), PantryStatus.soon);
    });

    test('the five-day threshold is inclusive', () {
      expect(statusForDaysLeft(soonThresholdDays), PantryStatus.soon);
    });

    test('one day beyond the five-day threshold is OK', () {
      expect(statusForDaysLeft(soonThresholdDays + 1), PantryStatus.ok);
    });

    test('sorts by earliest expiry, then item name A-Z', () {
      final sameDate = DateTime(2026, 12, 10);
      final laterDate = DateTime(2026, 12, 11);
      final items = <PantryItem>[
        PantryItem(id: '1', name: 'Zucchini', expiryDate: sameDate, price: 1),
        PantryItem(id: '2', name: 'Apple', expiryDate: sameDate, price: 2),
        PantryItem(id: '3', name: 'Banana', expiryDate: laterDate, price: 3),
      ];

      final sorted = sortPantryItems(items);
      expect(sorted.map((item) => item.name).toList(), <String>[
        'Apple',
        'Zucchini',
        'Banana',
      ]);
    });

    test('price is displayed with two decimals and the currency', () {
      expect(formatPrice(3.5), '3.50 USD');
      expect(formatPrice(0), '0.00 USD');
    });
  });
}
