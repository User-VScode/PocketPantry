import 'package:shared_preferences/shared_preferences.dart';

/// Stores whether the user has enabled the in-app expiry reminder preference.
/// Actual operating-system notifications can be connected to this preference
/// when a notification plugin/backend is added.
abstract interface class ReminderPreferencesRepository {
  Future<bool> loadExpiryRemindersEnabled();
  Future<void> saveExpiryRemindersEnabled(bool enabled);
}

class SharedPreferencesReminderPreferencesRepository
    implements ReminderPreferencesRepository {
  SharedPreferencesReminderPreferencesRepository({
    SharedPreferencesAsync? preferences,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  static const _key = 'pocket_pantry_expiry_reminders_enabled_v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> loadExpiryRemindersEnabled() async =>
      await _preferences.getBool(_key) ?? false;

  @override
  Future<void> saveExpiryRemindersEnabled(bool enabled) =>
      _preferences.setBool(_key, enabled);
}

class InMemoryReminderPreferencesRepository
    implements ReminderPreferencesRepository {
  InMemoryReminderPreferencesRepository({bool initiallyEnabled = false})
      : _enabled = initiallyEnabled;

  bool _enabled;

  @override
  Future<bool> loadExpiryRemindersEnabled() async => _enabled;

  @override
  Future<void> saveExpiryRemindersEnabled(bool enabled) async {
    _enabled = enabled;
  }
}
