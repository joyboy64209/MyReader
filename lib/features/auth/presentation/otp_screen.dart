import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/auth/presentation/auth_controller.dart';

/// Lets the user enter the 6-digit code that was emailed to them.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final TextEditingController _code = TextEditingController();
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final String? error = await ref.read(authProvider.notifier).verifyCode(_code.text);
    if (error != null && mounted) setState(() => _error = error);
  }

  Future<void> _resend() async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final String? error = await ref.read(authProvider.notifier).resendCode();
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = error;
    });
    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A new code was sent to your email.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthState auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Verify email')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _OtpForm(
                email: auth.pendingEmail ?? 'your email',
                controller: _code,
                error: _error,
                sending: _sending,
                onVerify: _verify,
                onResend: _resend,
                onBack: () => context.go('/login'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OtpHeader extends StatelessWidget {
  const _OtpHeader({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Icon(Icons.mark_email_read_outlined, size: 56, color: colors.primary),
        const SizedBox(height: 16),
        Text('Check your email', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text('We sent a 6-digit code to $email. Enter it below. It expires in 5 minutes.', textAlign: TextAlign.center),
      ],
    );
  }
}

class _OtpForm extends StatelessWidget {
  const _OtpForm({
    required this.email,
    required this.controller,
    required this.error,
    required this.sending,
    required this.onVerify,
    required this.onResend,
    required this.onBack,
  });

  final String email;
  final TextEditingController controller;
  final String? error;
  final bool sending;
  final VoidCallback onVerify;
  final VoidCallback onResend;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OtpHeader(email: email),
        const SizedBox(height: 16),
        _OtpCodeField(controller: controller, error: error, onSubmitted: onVerify),
        const SizedBox(height: 8),
        FilledButton(key: const Key('otp_verify'), onPressed: sending ? null : onVerify, child: const Text('Verify')),
        const SizedBox(height: 4),
        TextButton(
          key: const Key('otp_resend'),
          onPressed: sending ? null : onResend,
          child: Text(sending ? 'Sending a new code...' : 'Send a new code'),
        ),
        TextButton(onPressed: sending ? null : onBack, child: const Text('Back to sign in')),
      ],
    );
  }
}

class _OtpCodeField extends StatelessWidget {
  const _OtpCodeField({required this.controller, required this.error, required this.onSubmitted});

  final TextEditingController controller;
  final String? error;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('otp_code'),
      controller: controller,
      keyboardType: TextInputType.number,
      maxLength: 6,
      inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
      onSubmitted: (_) => onSubmitted(),
      decoration: InputDecoration(labelText: '6-digit code', errorText: error, counterText: ''),
    );
  }
}
