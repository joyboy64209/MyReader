import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/auth/data/auth_repository.dart';
import 'package:myreader/features/auth/data/email_otp_service.dart';
import 'package:myreader/features/auth/domain/user_profile.dart';
import 'package:myreader/features/auth/presentation/auth_controller.dart';

import '../../helpers/test_helpers.dart';

ProviderContainer _container(FakePreferencesStore store, FakeEmailOtpService email) {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      preferencesStoreProvider.overrideWithValue(store),
      emailOtpServiceProvider.overrideWithValue(email),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _signUpFlow() async {
  final FakePreferencesStore store = FakePreferencesStore();
  final FakeEmailOtpService email = FakeEmailOtpService();
  final ProviderContainer container = _container(store, email);
  final AuthNotifier auth = container.read(authProvider.notifier);

  expect(
    await auth.startSignUp(username: 'reader', email: 'reader@example.com', photoPath: '/tmp/avatar.png', remember: true),
    isNull,
  );
  final String code = email.sent.single.code;
  expect(email.sent.single.email, 'reader@example.com');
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
  final FakeEmailOtpService email = FakeEmailOtpService();
  final ProviderContainer container = _container(store, email);
  final AuthNotifier auth = container.read(authProvider.notifier);

  expect(await auth.startSignIn(identifier: '@nobody', remember: false), isNotNull);
  expect(email.sent, isEmpty);
  expect(await auth.startSignIn(identifier: 'READER', remember: false), isNull);
  expect(email.sent.single.email, 'reader@example.com');
  expect(await auth.verifyCode(email.sent.single.code), isNull);
  expect(container.read(authProvider).status, AuthStatus.signedIn);
  expect(store.raw(authRememberedKey), false);
}

Future<void> _emailFailureFlow() async {
  final FakeEmailOtpService email = FakeEmailOtpService()..error = 'Could not send the email.';
  final ProviderContainer container = _container(FakePreferencesStore(), email);
  final AuthNotifier auth = container.read(authProvider.notifier);

  final String? error = await auth.startSignUp(
    username: 'reader',
    email: 'reader@example.com',
    photoPath: null,
    remember: true,
  );
  expect(error, 'Could not send the email.');
  expect(container.read(authProvider).status, AuthStatus.signedOut);
  expect(await auth.verifyCode('123456'), isNotNull);
}

Future<void> _resendFlow() async {
  final FakeEmailOtpService email = FakeEmailOtpService();
  final ProviderContainer container = _container(FakePreferencesStore(), email);
  final AuthNotifier auth = container.read(authProvider.notifier);
  await auth.startSignUp(username: 'reader', email: 'reader@example.com', photoPath: null, remember: true);

  final String first = email.sent.single.code;
  expect(await auth.resendCode(), isNull);
  final String latest = email.sent.last.code;
  expect(email.sent.length, 2);
  if (latest != first) expect(await auth.verifyCode(first), isNotNull);
  expect(await auth.verifyCode(latest), isNull);
}

Future<void> _rememberedFlow() async {
  final FakePreferencesStore store = rememberedPrefs();
  final ProviderContainer container = _container(store, FakeEmailOtpService());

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

  final ProviderContainer container = _container(rememberedPrefs(), FakeEmailOtpService());
  await container.read(authProvider.notifier).updateProfile(
    const UserProfile(username: 'new_name', email: 'new@example.com'),
  );
  expect(container.read(authProvider).profile?.username, 'new_name');
}

void main() {
  test('sign up sends a code, saves profile and remembers device', _signUpFlow);
  test('sign in emails the code to the profile address and rejects a wrong identifier', _signInFlow);
  test('email send failure keeps the user signed out', _emailFailureFlow);
  test('resend emails a fresh code and replaces the old one', _resendFlow);
  test('remembered session opens signed in and sign out forgets the device', _rememberedFlow);
  test('profile validation and update work', _profileFlow);
}
