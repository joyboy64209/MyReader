import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/presentation/import_actions.dart';

/// Lets the user choose between picking files and picking a folder.
Future<void> showImportOptionsSheet(BuildContext context, WidgetRef ref) async {
  final bool? folder = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (BuildContext context) => const _ImportOptionsSheet(),
  );
  if (folder == null || !context.mounted) return;
  await runImport(context, ref, folder: folder);
}

class _ImportOptionsSheet extends StatelessWidget {
  const _ImportOptionsSheet();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text('Add books to your shelf', style: theme.textTheme.titleMedium),
            ),
            ..._options(context),
            _note(theme),
          ],
        ),
      ),
    );
  }

  List<Widget> _options(BuildContext context) {
    return <Widget>[
      ListTile(
        leading: const Icon(Icons.library_add_outlined),
        title: const Text('Add files'),
        subtitle: const Text('Pick one or more books with the system file picker'),
        onTap: () => Navigator.of(context).pop(false),
      ),
      ListTile(
        leading: const Icon(Icons.create_new_folder_outlined),
        title: const Text('Add folder'),
        subtitle: const Text('Add every supported book in a folder and its subfolders'),
        onTap: () => Navigator.of(context).pop(true),
      ),
    ];
  }

  Widget _note(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Text(
        'Files are copied into MyReader and stay on this device. Nothing is uploaded.',
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}
