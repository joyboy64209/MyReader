import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/auth/domain/user_profile.dart';

const String authProfileKey = 'auth_profile';
const String authRememberedKey = 'auth_remember_device';

/// Stores the local profile and the "remember this device" flag.
class AuthRepository {
  const AuthRepository(this._store);

  final PreferencesStore _store;

  UserProfile? loadProfile() {
    final String? raw = _store.getString(authProfileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final UserProfile profile = UserProfile.fromJson(decoded);
      return profile.username.isEmpty || profile.email.isEmpty ? null : profile;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _store.setString(authProfileKey, jsonEncode(profile.toJson()));
  }

  bool isRemembered() => _store.getBool(authRememberedKey) ?? false;

  Future<void> setRemembered(bool value) async {
    await _store.setBool(authRememberedKey, value);
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(preferencesStoreProvider));
});
