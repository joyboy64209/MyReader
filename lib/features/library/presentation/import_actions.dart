import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/presentation/library_providers.dart';

/// Runs a library import and shows a short result message.
Future<void> runImport(BuildContext context, WidgetRef ref, {required bool folder}) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final ImportSummary summary = await ref.read(libraryControllerProvider.notifier).importBooks(folder: folder);
  if (summary.isEmpty) return;
  final String message = summary.errors.isEmpty
      ? 'Library updated: ${summary.message}.'
      : '${summary.message}. ${summary.errors.first}';
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
