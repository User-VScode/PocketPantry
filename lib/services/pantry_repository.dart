import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pantry_item.dart';

abstract interface class PantryRepository {
  Future<List<PantryItem>> loadItems();
  Future<void> saveItems(List<PantryItem> items);
}

class SharedPreferencesPantryRepository implements PantryRepository {
  SharedPreferencesPantryRepository({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();

  static const String _storageKey = 'pocket_pantry_items_v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<List<PantryItem>> loadItems() async {
    final encoded = await _preferences.getString(_storageKey);
    if (encoded == null || encoded.isEmpty) return <PantryItem>[];

    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! List) return <PantryItem>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(PantryItem.fromJson)
          .toList();
    } on FormatException {
      // A malformed local value should not prevent the app from opening.
      return <PantryItem>[];
    } on TypeError {
      return <PantryItem>[];
    }
  }

  @override
  Future<void> saveItems(List<PantryItem> items) async {
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    await _preferences.setString(_storageKey, encoded);
  }
}

/// Lightweight fake used by widget tests and examples.
class InMemoryPantryRepository implements PantryRepository {
  InMemoryPantryRepository([List<PantryItem> initialItems = const []])
      : _items = List<PantryItem>.of(initialItems);

  List<PantryItem> _items;

  @override
  Future<List<PantryItem>> loadItems() async => List<PantryItem>.of(_items);

  @override
  Future<void> saveItems(List<PantryItem> items) async {
    _items = List<PantryItem>.of(items);
  }
}
