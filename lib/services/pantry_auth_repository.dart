import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Authentication contract used by the onboarding screens.
///
/// The included implementation is a local prototype so the sign-up/sign-in
/// flow can be demonstrated without a backend. Replace it with Firebase,
/// Supabase, or your university's API before using real accounts in production.
class PantryAccount {
  const PantryAccount({required this.name, required this.email});

  final String name;
  final String email;
}

abstract interface class PantryAuthRepository {
  Future<PantryAccount?> loadAccount();
  Future<bool> createAccount({
    required String name,
    required String email,
    required String password,
  });

  Future<bool> signIn({required String email, required String password});
}

class SharedPreferencesPantryAuthRepository implements PantryAuthRepository {
  SharedPreferencesPantryAuthRepository({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();

  static const _nameKey = 'pocket_pantry_account_name_v1';
  static const _emailKey = 'pocket_pantry_account_email_v1';
  static const _saltKey = 'pocket_pantry_account_salt_v1';
  static const _passwordHashKey = 'pocket_pantry_account_password_hash_v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<PantryAccount?> loadAccount() async {
    final name = await _preferences.getString(_nameKey);
    final email = await _preferences.getString(_emailKey);
    if (name == null || email == null) return null;
    return PantryAccount(name: name, email: email);
  }

  @override
  Future<bool> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final savedEmail = await _preferences.getString(_emailKey);
    if (savedEmail != null && savedEmail == normalizedEmail) return false;

    final salt = _makeSalt();
    await _preferences.setString(_nameKey, name.trim());
    await _preferences.setString(_emailKey, normalizedEmail);
    await _preferences.setString(_saltKey, salt);
    await _preferences.setString(
      _passwordHashKey,
      _hashPassword(salt, password),
    );
    return true;
  }

  @override
  Future<bool> signIn({required String email, required String password}) async {
    final savedEmail = await _preferences.getString(_emailKey);
    final salt = await _preferences.getString(_saltKey);
    final savedHash = await _preferences.getString(_passwordHashKey);
    if (savedEmail == null || salt == null || savedHash == null) return false;

    return savedEmail == _normalizeEmail(email) &&
        savedHash == _hashPassword(salt, password);
  }

  String _makeSalt() {
    final random = Random.secure();
    return List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  String _hashPassword(String salt, String password) {
    return sha256.convert(utf8.encode('$salt:$password')).toString();
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();
}

/// In-memory implementation for automated widget tests.
class InMemoryPantryAuthRepository implements PantryAuthRepository {
  String? _email;
  String? _password;
  String? displayName;
  String? email;

  @override
  Future<PantryAccount?> loadAccount() async {
    final savedName = displayName;
    final savedEmail = email;
    if (savedName == null || savedEmail == null) return null;
    return PantryAccount(name: savedName, email: savedEmail);
  }

  @override
  Future<bool> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (_email == normalizedEmail) return false;
    displayName = name.trim();
    this.email = normalizedEmail;
    _email = normalizedEmail;
    _password = password;
    return true;
  }

  @override
  Future<bool> signIn({required String email, required String password}) async {
    return _email == email.trim().toLowerCase() && _password == password;
  }
}
