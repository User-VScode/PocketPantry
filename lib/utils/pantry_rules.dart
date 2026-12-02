import '../models/pantry_item.dart';

/// Rules calculated from student ID 202302348.
const int soonThresholdDays = 5;
const String priceCurrency = 'USD';

enum PantryStatus { expired, soon, ok }

DateTime calendarDate(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _utcCalendarDate(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

/// Calendar-day difference. UTC date parts avoid daylight-saving 23/25-hour days.
int daysLeft(DateTime expiryDate, DateTime today) {
  return _utcCalendarDate(expiryDate)
      .difference(_utcCalendarDate(today))
      .inDays;
}

PantryStatus statusForDaysLeft(int remainingDays) {
  if (remainingDays < 0) return PantryStatus.expired;
  if (remainingDays <= soonThresholdDays) return PantryStatus.soon;
  return PantryStatus.ok;
}

PantryStatus statusFor(PantryItem item, DateTime today) =>
    statusForDaysLeft(daysLeft(item.expiryDate, today));

/// Student ID rule B: expiry date ascending, then name A-Z.
List<PantryItem> sortPantryItems(Iterable<PantryItem> items) {
  final sorted = items.toList();
  sorted.sort((a, b) {
    final byExpiry = _utcCalendarDate(a.expiryDate)
        .compareTo(_utcCalendarDate(b.expiryDate));
    if (byExpiry != 0) return byExpiry;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return sorted;
}

String daysDescription(int remainingDays) {
  if (remainingDays < 0) {
    final count = remainingDays.abs();
    return count == 1 ? '1 day ago' : '$count days ago';
  }
  if (remainingDays == 0) return 'today';
  return 'in $remainingDays days';
}

String formatPrice(double price) => '${price.toStringAsFixed(2)} $priceCurrency';
