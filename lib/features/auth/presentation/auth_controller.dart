import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/auth/data/auth_repository.dart';
import 'package:myreader/features/auth/domain/user_profile.dart';

/// Where the user is in the login flow.
enum AuthStatus { signedOut, codeSent, signedIn }

@immutable
class AuthState {
  const AuthState({
    this.status = AuthStatus.signedOut,
    this.profile,
    this.profiles = const <UserProfile>[],
    this.pendingUsername,
    this.pendingEmail,
    this.pendingPhotoPath,
    this.creatingProfile = false,
    this.rememberDevice = false,
  });

  final AuthStatus status;
  final UserProfile? profile;
  final List<UserProfile> profiles;
  final String? pendingUsername;
  final String? pendingEmail;
  final String? pendingPhotoPath;
  final bool creatingProfile;
  final bool rememberDevice;
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final AuthRepository repository = ref.watch(authRepositoryProvider);
    final List<UserProfile> profiles = repository.loadProfiles();
    final bool remembered = repository.isRemembered();
    UserProfile? profile;
    if (remembered && profiles.isNotEmpty) {
      final String? rememberedName = repository.rememberedUsername();
      if (rememberedName != null && rememberedName.isNotEmpty) {
        for (final UserProfile item in profiles) {
          if (item.username.toLowerCase() == rememberedName.toLowerCase()) {
            profile = item;
            break;
          }
        }
      }
      profile ??= profiles.first;
    }
    return AuthState(
      status: profile != null ? AuthStatus.signedIn : AuthStatus.signedOut,
      profile: profile,
      profiles: profiles,
      rememberDevice: remembered,
    );
  }

  Future<String?> signIn({
    String? identifier,
    String? username,
    String? email,
    String? password,
    bool remember = false,
    bool? rememberDevice,
  }) async {
    final String? id = (identifier ?? username ?? email)?.trim();
    if (id == null || id.isEmpty) return 'Enter your username.';
    final AuthRepository repository = ref.read(authRepositoryProvider);
    final UserProfile? profile = repository.findProfile(id);
    if (profile == null) return 'No profile with that username.';
    if (profile.hasPassword && (password == null || password.trim().isEmpty)) {
      return 'Password required.';
    }
    final bool ok = profile.checkPassword(password ?? '');
    if (profile.hasPassword && !ok) return 'Wrong password.';
    final bool rememberValue = rememberDevice ?? remember;
    await repository.setRemembered(rememberValue);
    if (rememberValue) {
      await repository.setRememberedUsername(profile.username);
    } else {
      await repository.setRememberedUsername(null);
    }
    state = AuthState(
      status: AuthStatus.signedIn,
      profile: profile,
      profiles: repository.loadProfiles(),
      rememberDevice: rememberValue,
    );
    return null;
  }

  Future<String?> createProfile({
    String? username,
    String? email,
    String? photoPath,
    String? password,
    bool remember = false,
    bool? rememberDevice,
  }) async {
    final String? usernameError = validateUsername(username ?? '');
    if (usernameError != null) return usernameError;
    final AuthRepository repository = ref.read(authRepositoryProvider);
    final String trimmedUsername = (username ?? '').trim();
    if (repository.findProfile(trimmedUsername) != null) {
      return 'That username is already used.';
    }
    final UserProfile profile = _buildProfile(username, email, photoPath, password);
    await repository.saveProfile(profile);
    await _remember(repository, profile, rememberDevice ?? remember);
    state = AuthState(
      status: AuthStatus.signedIn,
      profile: profile,
      profiles: repository.loadProfiles(),
      rememberDevice: rememberDevice ?? remember,
    );
    return null;
  }

  UserProfile _buildProfile(String? username, String? email, String? photoPath, String? password) {
    final String trimmedUsername = (username ?? '').trim();
    final String trimmedPassword = (password ?? '').trim();
    final String? passwordHash = trimmedPassword.isEmpty
        ? null
        : UserProfile.hashPassword(trimmedPassword, trimmedUsername);
    return UserProfile(
      username: trimmedUsername,
      email: (email ?? '').trim(),
      photoPath: photoPath,
      passwordHash: passwordHash,
    );
  }

  Future<void> _remember(AuthRepository repository, UserProfile profile, bool rememberValue) async {
    await repository.setRemembered(rememberValue);
    if (rememberValue) {
      await repository.setRememberedUsername(profile.username);
    } else {
      await repository.setRememberedUsername(null);
    }
  }

  Future<String?> updateProfile(UserProfile updated, {String? password}) async {
    final AuthRepository repository = ref.read(authRepositoryProvider);
    UserProfile profile = updated;
    final String? trimmedPassword = password?.trim();
    if (trimmedPassword != null && trimmedPassword.isNotEmpty) {
      profile = UserProfile(
        username: updated.username,
        email: updated.email,
        photoPath: updated.photoPath,
        passwordHash: UserProfile.hashPassword(trimmedPassword, updated.username),
      );
    }
    await repository.saveProfile(profile);
    state = AuthState(
      status: state.status,
      profile: profile,
      profiles: repository.loadProfiles(),
      rememberDevice: state.rememberDevice,
    );
    return null;
  }

  Future<void> signOut() async {
    final AuthRepository repository = ref.read(authRepositoryProvider);
    await repository.setRemembered(false);
    await repository.setRememberedUsername(null);
    state = AuthState(profiles: repository.loadProfiles());
  }

  Future<String?> verifyCode(String input) async {
    final UserProfile? profile = state.profile;
    if (profile == null) return 'No profile on this device yet. Create one first.';
    if (!profile.checkPassword(input)) return 'Wrong password.';
    return null;
  }

  Future<String?> resendCode() async => null;

  // Compatibility aliases.
  Future<String?> startSignIn({
    String? identifier,
    String? username,
    String? email,
    String? password,
    bool remember = false,
    bool? rememberDevice,
  }) =>
      signIn(
        identifier: identifier,
        username: username,
        email: email,
        password: password,
        remember: remember,
        rememberDevice: rememberDevice,
      );

  Future<String?> startSignUp({
    String? username,
    String? email,
    String? photoPath,
    String? password,
    bool remember = false,
    bool? rememberDevice,
  }) =>
      createProfile(
        username: username,
        email: email,
        photoPath: photoPath,
        password: password,
        remember: remember,
        rememberDevice: rememberDevice,
      );

  Future<String?> signUp({
    String? username,
    String? email,
    String? photoPath,
    String? password,
    bool remember = false,
    bool? rememberDevice,
  }) =>
      createProfile(
        username: username,
        email: email,
        photoPath: photoPath,
        password: password,
        remember: remember,
        rememberDevice: rememberDevice,
      );

  Future<String?> createAccount({
    String? username,
    String? email,
    String? photoPath,
    String? password,
    bool remember = false,
    bool? rememberDevice,
  }) =>
      createProfile(
        username: username,
        email: email,
        photoPath: photoPath,
        password: password,
        remember: remember,
        rememberDevice: rememberDevice,
      );

  Future<String?> register({
    String? username,
    String? email,
    String? photoPath,
    String? password,
    bool remember = false,
    bool? rememberDevice,
  }) =>
      createProfile(
        username: username,
        email: email,
        photoPath: photoPath,
        password: password,
        remember: remember,
        rememberDevice: rememberDevice,
      );

  Future<String?> login({
    String? identifier,
    String? username,
    String? email,
    String? password,
    bool remember = false,
    bool? rememberDevice,
  }) =>
      signIn(
        identifier: identifier,
        username: username,
        email: email,
        password: password,
        remember: remember,
        rememberDevice: rememberDevice,
      );

  Future<String?> authenticate({
    String? identifier,
    String? username,
    String? email,
    String? password,
    bool remember = false,
    bool? rememberDevice,
  }) =>
      signIn(
        identifier: identifier,
        username: username,
        email: email,
        password: password,
        remember: remember,
        rememberDevice: rememberDevice,
      );

  Future<String?> verifyPassword(String password) => verifyCode(password);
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
  final String trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) return 'Enter a valid email address.';
  return null;
}

String? validatePassword(String value) {
  final String trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.length < 4) return 'Password must be at least 4 characters.';
  return null;
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);