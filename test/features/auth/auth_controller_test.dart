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
    overrides: [
      preferencesStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _signUpFlow() async {
  final FakePreferencesStore store = FakePreferencesStore();
  final ProviderContainer container = _container(store);
  final AuthNotifier auth = container.read(authProvider.notifier);

  expect(
    await auth.createProfile(username: 'reader', email: 'reader@example.com', photoPath: '/tmp/avatar.png', password: 'secret', remember: true),
    isNull,
  );

  final AuthState state = container.read(authProvider);
  expect(state.status, AuthStatus.signedIn);
  expect(state.profile?.username, 'reader');
  expect(state.profile?.photoPath, '/tmp/avatar.png');
  expect(store.raw(authRememberedKey), true);
  final Map<String, dynamic> saved = jsonDecode(store.getString(authProfileKey)!) as Map<String, dynamic>;
  expect(saved['email'], 'reader@example.com');
  expect(saved['passwordHash'], isNotNull);
}

Future<void> _signInFlow() async {
  final FakePreferencesStore store = FakePreferencesStore(<String, Object>{
    authProfileKey: jsonEncode(UserProfile(username: 'reader', email: 'reader@example.com', passwordHash: UserProfile.hashPassword('secret', 'reader')).toJson()),
  });
  final ProviderContainer container = _container(store);
  final AuthNotifier auth = container.read(authProvider.notifier);

  expect(await auth.signIn(identifier: '@nobody', password: 'secret', remember: false), isNotNull);
  expect(await auth.signIn(identifier: 'READER', password: 'wrong', remember: false), isNotNull);
  expect(await auth.signIn(identifier: 'READER', password: 'secret', remember: false), isNull);
  expect(container.read(authProvider).status, AuthStatus.signedIn);
  expect(store.raw(authRememberedKey), false);
}

Future<void> _passwordFailureFlow() async {
  final FakePreferencesStore store = FakePreferencesStore();
  final ProviderContainer container = _container(store);
  final AuthNotifier auth = container.read(authProvider.notifier);

  final String? error = await auth.createProfile(
    username: 'reader',
    email: 'reader@example.com',
    photoPath: null,
    password: 'secret',
    remember: true,
  );
  expect(error, isNull);
  expect(container.read(authProvider).status, AuthStatus.signedIn);
  await auth.signOut();
  expect(await auth.signIn(identifier: 'reader', password: 'wrong', remember: true), isNotNull);
  expect(container.read(authProvider).status, AuthStatus.signedOut);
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
  expect(validatePassword('abc'), isNotNull);
  expect(validatePassword('abcd'), isNull);

  final ProviderContainer container = _container(rememberedPrefs());
  await container.read(authProvider.notifier).updateProfile(
    const UserProfile(username: 'new_name', email: 'new@example.com'),
  );
  expect(container.read(authProvider).profile?.username, 'new_name');
}

void main() {
  test('create profile saves profile and remembers device', _signUpFlow);
  test('sign in rejects wrong identifier or password', _signInFlow);
  test('wrong password keeps the user signed out', _passwordFailureFlow);
  test('remembered session opens signed in and sign out forgets the device', _rememberedFlow);
  test('profile validation and update work', _profileFlow);
}