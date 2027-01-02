import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/catalog/domain/catalog_source.dart';
import 'package:myreader/features/catalog/presentation/catalog_providers.dart';

/// Opens the sheet that selects, adds or removes catalog sources.
Future<void> showCatalogSourcesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => const CatalogSourcesSheet(),
  );
}

class CatalogSourcesSheet extends ConsumerWidget {
  const CatalogSourcesSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CatalogSourcesState state = ref.watch(catalogSourcesProvider);
    final CatalogSourcesNotifier notifier = ref.read(catalogSourcesProvider.notifier);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _sourceChildren(context, ref, state, notifier),
        ),
      ),
    );
  }

  List<Widget> _sourceChildren(
    BuildContext context,
    WidgetRef ref,
    CatalogSourcesState state,
    CatalogSourcesNotifier notifier,
  ) {
    return <Widget>[
      Text('Catalog sources', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      const Text('Choose a source to browse. Only public-domain or authorized OPDS catalogs should be added.'),
      const SizedBox(height: 10),
      if (state.sources.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('No sources yet. Add an OPDS catalog or restore the default sources.'),
        ),
      for (final CatalogSource source in state.sources) _SourceTile(source: source, state: state),
      const SizedBox(height: 10),
      _sourceButtons(context, ref, notifier),
    ];
  }

  Widget _sourceButtons(BuildContext context, WidgetRef ref, CatalogSourcesNotifier notifier) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        FilledButton.icon(
          key: const Key('add_catalog_source'),
          onPressed: () => _add(context, ref),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add OPDS source'),
        ),
        OutlinedButton.icon(
          onPressed: notifier.restoreDefaults,
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('Restore defaults'),
        ),
      ],
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final CatalogSource? created = await showDialog<CatalogSource>(
      context: context,
      builder: (BuildContext context) => const _AddSourceDialog(),
    );
    if (created == null) return;
    ref.read(catalogSourcesProvider.notifier).add(created.name, created.url, created.description);
  }
}

class _SourceTile extends ConsumerWidget {
  const _SourceTile({required this.source, required this.state});

  final CatalogSource source;
  final CatalogSourcesState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool selected = state.selected?.id == source.id;
    final CatalogSourcesNotifier notifier = ref.read(catalogSourcesProvider.notifier);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked),
      title: Text(source.name),
      subtitle: Text(source.description.isEmpty ? source.url : '${source.description}\n${source.url}'),
      isThreeLine: source.description.isNotEmpty,
      onTap: () {
        notifier.select(source.id);
        Navigator.of(context).pop();
      },
      trailing: IconButton(
        tooltip: 'Remove source',
        icon: const Icon(Icons.delete_outline_rounded),
        onPressed: () => notifier.remove(source.id),
      ),
    );
  }
}

class _AddSourceDialog extends StatefulWidget {
  const _AddSourceDialog();

  @override
  State<_AddSourceDialog> createState() => _AddSourceDialogState();
}

class _AddSourceDialogState extends State<_AddSourceDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _url = TextEditingController();
  final TextEditingController _description = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add OPDS source'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: _url, decoration: const InputDecoration(labelText: 'OPDS URL', hintText: 'https://example.org/opds')),
            TextField(controller: _description, decoration: const InputDecoration(labelText: 'Description (optional)')),
            if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(key: const Key('save_catalog_source'), onPressed: _submit, child: const Text('Add')),
      ],
    );
  }

  void _submit() {
    final String name = _name.text.trim();
    final String url = _url.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a name.');
      return;
    }
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      setState(() => _error = 'Enter an https:// OPDS address.');
      return;
    }
    Navigator.of(context).pop(CatalogSource(id: '', name: name, url: url, description: _description.text.trim()));
  }
}
