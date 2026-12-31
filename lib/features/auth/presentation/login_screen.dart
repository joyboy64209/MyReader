import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/auth/presentation/auth_controller.dart';

/// First screen when the app opens for a signed-out user.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _identifier = TextEditingController();
  bool _remember = true;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  void _submit() {
    final String value = _identifier.text.trim();
    if (value.isEmpty) {
      setState(() => _error = 'Enter your email or username.');
      return;
    }
    final String? error = ref.read(authProvider.notifier).startSignIn(identifier: value, remember: _remember);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    context.go('/login/otp');
  }

  @override
  Widget build(BuildContext context) {
    final bool hasProfile = ref.watch(authProvider).profile != null;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _LoginForm(
                controller: _identifier,
                remember: _remember,
                error: _error,
                hasProfile: hasProfile,
                onRemember: (bool value) => setState(() => _remember = value),
                onSubmit: _submit,
                onCreateProfile: () => context.go('/login/profile'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.asset(
            'assets/icon/app_icon.png',
            width: 88,
            height: 88,
            fit: BoxFit.cover,
            errorBuilder: (BuildContext context, Object error, StackTrace? stack) => const Icon(Icons.auto_stories_rounded, size: 80),
          ),
        ),
        const SizedBox(height: 16),
        Text('MyReader', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          'Sign in with your email or username.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm({
    required this.controller,
    required this.remember,
    required this.error,
    required this.hasProfile,
    required this.onRemember,
    required this.onSubmit,
    required this.onCreateProfile,
  });

  final TextEditingController controller;
  final bool remember;
  final String? error;
  final bool hasProfile;
  final ValueChanged<bool> onRemember;
  final VoidCallback onSubmit;
  final VoidCallback onCreateProfile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _LoginHeader(),
        const SizedBox(height: 28),
        _IdentifierField(controller: controller, error: error, onSubmit: onSubmit),
        const SizedBox(height: 8),
        _RememberTile(remember: remember, onChanged: onRemember),
        const SizedBox(height: 12),
        FilledButton(key: const Key('login_continue'), onPressed: onSubmit, child: const Text('Continue')),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('login_create_profile'),
          onPressed: onCreateProfile,
          child: Text(hasProfile ? 'Create another profile' : 'Create a profile'),
        ),
      ],
    );
  }
}

class _IdentifierField extends StatelessWidget {
  const _IdentifierField({required this.controller, required this.error, required this.onSubmit});

  final TextEditingController controller;
  final String? error;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('login_identifier'),
      controller: controller,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => onSubmit(),
      decoration: InputDecoration(
        labelText: 'Email or username',
        prefixIcon: const Icon(Icons.alternate_email_rounded),
        errorText: error,
      ),
    );
  }
}

class _RememberTile extends StatelessWidget {
  const _RememberTile({required this.remember, required this.onChanged});

  final bool remember;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      key: const Key('remember_device'),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: remember,
      onChanged: (bool? value) => onChanged(value ?? false),
      title: const Text('Remember this device'),
      subtitle: const Text('Skip the code the next time you open MyReader.'),
    );
  }
}
