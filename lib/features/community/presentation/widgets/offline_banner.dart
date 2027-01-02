import 'package:flutter/material.dart';

/// Thin banner shown while the live chat connection is down.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({required this.onRetry, this.text = 'Offline. You can read saved chats, but cannot send until you reconnect.', super.key});

  final VoidCallback onRetry;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        child: Row(
          children: [
            Icon(Icons.cloud_off_rounded, size: 18, color: colors.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: TextStyle(color: colors.onErrorContainer, fontSize: 12))),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
