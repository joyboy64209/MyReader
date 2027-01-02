import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/auth/domain/user_profile.dart';

const String authProfilesKey = 'auth_profiles';
const String authProfileKey = 'auth_profile';
const String authRememberedKey = 'auth_remember_device';
const String authRememberedProfileKey = 'auth_remembered_profile';

/// Stores the local profile registry and the "remember this device" flag.
class AuthRepository {
  const AuthRepository(this._store);

  final PreferencesStore _store;

  List<UserProfile> loadProfiles() {
    final List<UserProfile> result = <UserProfile>[];
    _appendProfiles(result, _store.getString(authProfilesKey), many: true);
    _appendSingle(result, _store.getString(authProfileKey));
    return result;
  }

  void _appendProfiles(List<UserProfile> result, String? raw, {bool many = false}) {
    if (raw == null || raw.isEmpty) return;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        for (final Object? item in decoded) {
          _addProfile(result, item);
        }
      }
    } catch (_) {}
  }

  void _addProfile(List<UserProfile> result, Object? item) {
    if (item is! Map<String, dynamic>) return;
    final UserProfile profile = UserProfile.fromJson(item);
    if (profile.username.isEmpty) return;
    if (result.any((UserProfile p) => p.username.toLowerCase() == profile.username.toLowerCase())) return;
    result.add(profile);
  }

  void _appendSingle(List<UserProfile> result, String? raw) {
    if (raw == null || raw.isEmpty) return;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) _addProfile(result, decoded);
    } catch (_) {}
  }

  UserProfile? loadProfile() {
    final List<UserProfile> profiles = loadProfiles();
    if (profiles.isEmpty) return null;
    final String? remembered = rememberedUsername();
    if (remembered != null) {
      for (final UserProfile profile in profiles) {
        if (profile.username.toLowerCase() == remembered.toLowerCase()) return profile;
      }
    }
    return profiles.first;
  }

  Future<void> saveProfile(UserProfile profile) async {
    final List<UserProfile> profiles = loadProfiles();
    final int index = profiles.indexWhere(
      (UserProfile item) => item.username.toLowerCase() == profile.username.toLowerCase(),
    );
    if (index >= 0) {
      profiles[index] = profile;
    } else {
      profiles.add(profile);
    }
    await _store.setString(authProfilesKey, jsonEncode(profiles.map((UserProfile p) => p.toJson()).toList()));
    await _store.setString(authProfileKey, jsonEncode(profile.toJson()));
  }

  Future<void> deleteProfile(String username) async {
    final List<UserProfile> profiles = loadProfiles()
      ..removeWhere((UserProfile item) => item.username.toLowerCase() == username.toLowerCase());
    await _store.setString(authProfilesKey, jsonEncode(profiles.map((UserProfile p) => p.toJson()).toList()));
  }

  UserProfile? findProfile(String identifier) {
    final String value = identifier.trim().toLowerCase();
    for (final UserProfile profile in loadProfiles()) {
      if (profile.matches(identifier)) return profile;
    }
    if (value.isEmpty) return null;
    return null;
  }

  bool isRemembered() => _store.getBool(authRememberedKey) ?? false;

  Future<void> setRemembered(bool value) async {
    await _store.setBool(authRememberedKey, value);
  }

  String? rememberedUsername() => _store.getString(authRememberedProfileKey);

  Future<void> setRememberedUsername(String? username) async {
    if (username == null || username.isEmpty) {
      await _store.setString(authRememberedProfileKey, '');
    } else {
      await _store.setString(authRememberedProfileKey, username);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(preferencesStoreProvider));
});