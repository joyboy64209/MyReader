import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/auth/presentation/auth_controller.dart';

/// Lets the user enter the 6-digit verification code.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final TextEditingController _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final String? error = await ref.read(authProvider.notifier).verifyCode(_code.text);
    if (error != null && mounted) setState(() => _error = error);
  }

  void _resend() {
    ref.read(authProvider.notifier).resendCode();
    setState(() => _error = null);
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
                deviceCode: auth.verificationCode,
                controller: _code,
                error: _error,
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

class _DeviceCodeBox extends StatelessWidget {
  const _DeviceCodeBox({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      key: const Key('otp_device_code'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: colors.secondaryContainer, borderRadius: BorderRadius.circular(12)),
      child: Text(
        'Email delivery is not connected in this local build. Use this code: $code',
        style: TextStyle(color: colors.onSecondaryContainer),
      ),
    );
  }
}

class _OtpForm extends StatelessWidget {
  const _OtpForm({
    required this.email,
    required this.deviceCode,
    required this.controller,
    required this.error,
    required this.onVerify,
    required this.onResend,
    required this.onBack,
  });

  final String email;
  final String? deviceCode;
  final TextEditingController controller;
  final String? error;
  final VoidCallback onVerify;
  final VoidCallback onResend;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.mark_email_read_outlined, size: 56, color: colors.primary),
        const SizedBox(height: 16),
        Text('Enter your code', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text('Enter the 6-digit code for $email.', textAlign: TextAlign.center),
        if (deviceCode != null) ...<Widget>[const SizedBox(height: 16), _DeviceCodeBox(code: deviceCode!)],
        const SizedBox(height: 16),
        TextField(
          key: const Key('otp_code'),
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
          onSubmitted: (_) => onVerify(),
          decoration: InputDecoration(labelText: '6-digit code', errorText: error, counterText: ''),
        ),
        const SizedBox(height: 8),
        FilledButton(key: const Key('otp_verify'), onPressed: onVerify, child: const Text('Verify')),
        const SizedBox(height: 4),
        TextButton(key: const Key('otp_resend'), onPressed: onResend, child: const Text('Send a new code')),
        TextButton(onPressed: onBack, child: const Text('Back to sign in')),
      ],
    );
  }
}
