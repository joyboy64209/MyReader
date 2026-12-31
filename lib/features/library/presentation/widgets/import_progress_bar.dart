import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/presentation/import_progress_provider.dart';

/// Banner shown while books are being added to the library.
class ImportProgressBar extends ConsumerWidget {
  const ImportProgressBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ImportProgress? progress = ref.watch(importProgressProvider);
    if (progress == null) return const SizedBox.shrink();
    final ThemeData theme = Theme.of(context);
    final int total = progress.total <= 0 ? 1 : progress.total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: progress.done / total, minHeight: 6),
          ),
          const SizedBox(height: 6),
          Text(
            'Adding ${progress.done.clamp(0, total)} of ${progress.total} · ${progress.currentName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
