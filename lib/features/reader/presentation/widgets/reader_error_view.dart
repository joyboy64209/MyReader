import 'package:flutter/material.dart';

import 'package:myreader/core/widgets/status_views.dart';

/// Full-screen reader error with retry and back actions.
class ReaderErrorView extends StatelessWidget {
  const ReaderErrorView({
    required this.message,
    required this.onRetry,
    required this.onBack,
    this.title = 'This book could not be opened',
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: onBack,
        ),
        title: const Text('MyReader'),
      ),
      body: ErrorStateView(title: title, message: message, onRetry: onRetry),
    );
  }
}
