import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/features/catalog/domain/catalog_entry.dart';
import 'package:myreader/features/catalog/domain/catalog_source.dart';
import 'package:myreader/features/catalog/presentation/catalog_providers.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';

/// Opens the entry page where the user can review and start a download.
Future<void> showCatalogEntrySheet(BuildContext context, CatalogEntry entry, CatalogSource source) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => CatalogEntrySheet(entry: entry, source: source),
  );
}

class CatalogEntrySheet extends ConsumerStatefulWidget {
  const CatalogEntrySheet({required this.entry, required this.source, super.key});

  final CatalogEntry entry;
  final CatalogSource source;

  @override
  ConsumerState<CatalogEntrySheet> createState() => _CatalogEntrySheetState();
}

class _CatalogEntrySheetState extends ConsumerState<CatalogEntrySheet> {
  bool _busy = false;
  String? _message;
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final CatalogEntry entry = widget.entry;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _entryChildren(context, entry),
        ),
      ),
    );
  }

  List<Widget> _entryChildren(BuildContext context, CatalogEntry entry) {
    return <Widget>[
      _EntryHeader(entry: entry),
      const SizedBox(height: 12),
      if (entry.summary.isNotEmpty) ...<Widget>[
        Text('About', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(entry.summary, maxLines: 8, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 10),
      ],
      _SourceLine(entry: entry, source: widget.source),
      if (_message != null) _MessageBox(text: _message!),
      const SizedBox(height: 12),
      _downloadButton(entry),
    ];
  }

  Widget _downloadButton(CatalogEntry entry) {
    return FilledButton.icon(
      key: const Key('download_catalog_book'),
      onPressed: _busy || _done || entry.downloadUrl == null ? null : _download,
      icon: _busy
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.download_rounded),
      label: Text(_busy ? 'Downloading…' : (_done ? 'Added to library' : 'Download and add to library')),
    );
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final ImportSummary summary = await downloadCatalogEntry(ref, widget.source, widget.entry);
      if (!mounted) return;
      setState(() {
        _done = summary.added > 0;
        _message = summary.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = error is AppException ? error.message : 'The download failed. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _EntryHeader extends StatelessWidget {
  const _EntryHeader({required this.entry});

  final CatalogEntry entry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Cover(url: entry.coverUrl),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(entry.authorLabel, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Chip(label: Text(entry.format.label), visualDensity: VisualDensity.compact),
            ],
          ),
        ),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final Widget fallback = Container(
      width: 84,
      height: 126,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.menu_book_rounded),
    );
    if (url == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url!,
        width: 84,
        height: 126,
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) => fallback,
      ),
    );
  }
}

class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.entry, required this.source});

  final CatalogEntry entry;
  final CatalogSource source;

  @override
  Widget build(BuildContext context) {
    final String link = entry.entryUrl ?? source.url;
    return Row(
      children: [
        Icon(Icons.public_rounded, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(child: Text('Source: ${source.name}', maxLines: 2, overflow: TextOverflow.ellipsis)),
        TextButton(
          onPressed: () => launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication),
          child: const Text('Open page'),
        ),
      ],
    );
  }
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}
