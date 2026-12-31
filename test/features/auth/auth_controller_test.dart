import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/auth/data/auth_repository.dart';
import 'package:myreader/features/auth/domain/user_profile.dart';
import 'package:myreader/features/auth/presentation/auth_controller.dart';

import '../../helpers/test_helpers.dart';

ProviderContainer _container(FakePreferencesStore store) {
  final ProviderContainer container = ProviderContainer(
    overrides: [preferencesStoreProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _signUpFlow() async {
  final FakePreferencesStore store = FakePreferencesStore();
  final ProviderContainer container = _container(store);
  final AuthNotifier auth = container.read(authProvider.notifier);

  expect(
    auth.startSignUp(username: 'reader', email: 'reader@example.com', photoPath: '/tmp/avatar.png', remember: true),
    isNull,
  );
  final String code = container.read(authProvider).verificationCode!;
  expect(await auth.verifyCode('000000'), isNotNull);
  expect(await auth.verifyCode(code), isNull);

  final AuthState state = container.read(authProvider);
  expect(state.status, AuthStatus.signedIn);
  expect(state.profile?.username, 'reader');
  expect(state.profile?.photoPath, '/tmp/avatar.png');
  expect(store.raw(authRememberedKey), true);
  final Map<String, dynamic> saved = jsonDecode(store.getString(authProfileKey)!) as Map<String, dynamic>;
  expect(saved['email'], 'reader@example.com');
}

Future<void> _signInFlow() async {
  final FakePreferencesStore store = FakePreferencesStore({
    authProfileKey: jsonEncode(const UserProfile(username: 'reader', email: 'reader@example.com').toJson()),
  });
  final ProviderContainer container = _container(store);
  final AuthNotifier auth = container.read(authProvider.notifier);

  expect(auth.startSignIn(identifier: '@nobody', remember: false), isNotNull);
  expect(auth.startSignIn(identifier: 'READER', remember: false), isNull);
  final String code = container.read(authProvider).verificationCode!;
  expect(await auth.verifyCode(code), isNull);
  expect(container.read(authProvider).status, AuthStatus.signedIn);
  expect(store.raw(authRememberedKey), false);
}

Future<void> _rememberedFlow() async {
  final FakePreferencesStore store = rememberedPrefs();
  final ProviderContainer container = _container(store);

  expect(container.read(authProvider).status, AuthStatus.signedIn);
  await container.read(authProvider.notifier).signOut();
  expect(container.read(authProvider).status, AuthStatus.signedOut);
  expect(store.raw(authRememberedKey), false);
}

Future<void> _profileFlow() async {
  expect(validateUsername('ab'), isNotNull);
  expect(validateUsername('reader_1'), isNull);
  expect(validateEmail('not-an-email'), isNotNull);
  expect(validateEmail('reader@example.com'), isNull);

  final ProviderContainer container = _container(rememberedPrefs());
  await container.read(authProvider.notifier).updateProfile(
    const UserProfile(username: 'new_name', email: 'new@example.com'),
  );
  expect(container.read(authProvider).profile?.username, 'new_name');
}

void main() {
  test('sign up saves profile, checks code and remembers device', _signUpFlow);
  test('sign in accepts username or email and rejects a wrong identifier', _signInFlow);
  test('remembered session opens signed in and sign out forgets the device', _rememberedFlow);
  test('profile validation and update work', _profileFlow);
}
