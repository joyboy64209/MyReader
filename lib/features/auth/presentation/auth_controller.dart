import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/auth/data/auth_repository.dart';
import 'package:myreader/features/auth/domain/user_profile.dart';

/// Where the user is in the login flow.
enum AuthStatus { signedOut, codeSent, signedIn }

const Duration otpLifetime = Duration(minutes: 5);

@immutable
class AuthState {
  const AuthState({
    this.status = AuthStatus.signedOut,
    this.profile,
    this.pendingUsername,
    this.pendingEmail,
    this.pendingPhotoPath,
    this.creatingProfile = false,
    this.rememberDevice = false,
    this.verificationCode,
  });

  final AuthStatus status;
  final UserProfile? profile;
  final String? pendingUsername;
  final String? pendingEmail;
  final String? pendingPhotoPath;
  final bool creatingProfile;
  final bool rememberDevice;
  final String? verificationCode;
}

class AuthNotifier extends Notifier<AuthState> {
  String? _code;
  DateTime? _expiresAt;

  @override
  AuthState build() {
    final AuthRepository repository = ref.watch(authRepositoryProvider);
    final UserProfile? profile = repository.loadProfile();
    final bool remembered = repository.isRemembered();
    return AuthState(
      status: profile != null && remembered ? AuthStatus.signedIn : AuthStatus.signedOut,
      profile: profile,
      rememberDevice: remembered,
    );
  }

  /// Starts sign-in with an email or username. Returns an error text or null.
  String? startSignIn({required String identifier, required bool remember}) {
    final UserProfile? profile = state.profile;
    if (profile == null) return 'No profile on this device yet. Create one first.';
    if (!profile.matches(identifier)) return 'That email or username does not match this profile.';
    state = AuthState(
      status: AuthStatus.codeSent,
      profile: profile,
      pendingUsername: profile.username,
      pendingEmail: profile.email,
      pendingPhotoPath: profile.photoPath,
      rememberDevice: remember,
      verificationCode: _newCode(),
    );
    return null;
  }

  /// Starts creating a profile. Returns an error text or null.
  String? startSignUp({
    required String username,
    required String email,
    required String? photoPath,
    required bool remember,
  }) {
    final String? error = validateUsername(username) ?? validateEmail(email);
    if (error != null) return error;
    state = AuthState(
      status: AuthStatus.codeSent,
      profile: state.profile,
      pendingUsername: username.trim(),
      pendingEmail: email.trim(),
      pendingPhotoPath: photoPath,
      creatingProfile: true,
      rememberDevice: remember,
      verificationCode: _newCode(),
    );
    return null;
  }

  void resendCode() {
    if (state.status != AuthStatus.codeSent) return;
    state = AuthState(
      status: state.status,
      profile: state.profile,
      pendingUsername: state.pendingUsername,
      pendingEmail: state.pendingEmail,
      pendingPhotoPath: state.pendingPhotoPath,
      creatingProfile: state.creatingProfile,
      rememberDevice: state.rememberDevice,
      verificationCode: _newCode(),
    );
  }

  /// Checks the entered code. On success the user is signed in.
  Future<String?> verifyCode(String input) async {
    if (state.status != AuthStatus.codeSent || _code == null) return 'Request a new code first.';
    if (_expiresAt != null && DateTime.now().isAfter(_expiresAt!)) return 'The code expired. Send a new code.';
    if (input.trim() != _code) return 'Wrong code. Check the digits and try again.';
    final AuthRepository repository = ref.read(authRepositoryProvider);
    final bool creating = state.creatingProfile;
    final bool remember = state.rememberDevice;
    final UserProfile profile = creating ? _pendingProfile() : state.profile!;
    if (creating) await repository.saveProfile(profile);
    await repository.setRemembered(remember);
    _code = null;
    _expiresAt = null;
    state = AuthState(status: AuthStatus.signedIn, profile: profile, rememberDevice: remember);
    return null;
  }

  Future<void> updateProfile(UserProfile updated) async {
    await ref.read(authRepositoryProvider).saveProfile(updated);
    state = AuthState(status: state.status, profile: updated, rememberDevice: state.rememberDevice);
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).setRemembered(false);
    state = AuthState(profile: state.profile);
  }

  UserProfile _pendingProfile() {
    return UserProfile(
      username: state.pendingUsername ?? '',
      email: state.pendingEmail ?? '',
      photoPath: state.pendingPhotoPath,
    );
  }

  String _newCode() {
    final Random random = Random.secure();
    _code = (100000 + random.nextInt(900000)).toString();
    _expiresAt = DateTime.now().add(otpLifetime);
    return _code!;
  }
}

String? validateUsername(String value) {
  final String trimmed = value.trim();
  if (trimmed.length < 3 || trimmed.length > 24) return 'Username must be 3 to 24 characters.';
  if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(trimmed)) {
    return 'Username can use letters, numbers, dots, dashes and underscores.';
  }
  return null;
}

String? validateEmail(String value) {
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) return 'Enter a valid email address.';
  return null;
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
