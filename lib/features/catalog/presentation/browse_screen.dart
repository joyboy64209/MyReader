import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/catalog/domain/catalog_entry.dart';
import 'package:myreader/features/catalog/domain/catalog_source.dart';
import 'package:myreader/features/catalog/presentation/catalog_providers.dart';
import 'package:myreader/features/catalog/presentation/widgets/catalog_entry_sheet.dart';
import 'package:myreader/features/catalog/presentation/widgets/catalog_sources_sheet.dart';

/// Browse tab: public-domain OPDS catalogs and downloads.
class BrowseScreen extends ConsumerWidget {
  const BrowseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Browse'),
        actions: [
          IconButton(
            key: const Key('browse_sources_button'),
            tooltip: 'Catalog sources',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => showCatalogSourcesSheet(context),
          ),
        ],
      ),
      body: const _BrowseBody(),
    );
  }
}

class _BrowseBody extends ConsumerWidget {
  const _BrowseBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CatalogSourcesState state = ref.watch(catalogSourcesProvider);
    final CatalogSource? source = state.selected;
    if (source == null) {
      return EmptyStateView(
        icon: Icons.travel_explore_rounded,
        title: 'No catalog sources',
        message: 'Add an OPDS catalog of public-domain books, or restore the default sources.',
        actions: [
          FilledButton.icon(
            onPressed: () => showCatalogSourcesSheet(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Manage sources'),
          ),
        ],
      );
    }
    return CatalogFeedView(key: ValueKey<String>(source.id), source: source);
  }
}

/// One OPDS feed with search, sections and a download entry list.
class CatalogFeedView extends ConsumerStatefulWidget {
  const CatalogFeedView({required this.source, this.url, this.title, this.showHeader = true, super.key});

  final CatalogSource source;
  final String? url;
  final String? title;
  final bool showHeader;

  @override
  ConsumerState<CatalogFeedView> createState() => _CatalogFeedViewState();
}

class _CatalogFeedViewState extends ConsumerState<CatalogFeedView> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String url = widget.url ?? widget.source.url;
    final AsyncValue<OpdsFeed> feed = ref.watch(catalogFeedProvider(url));
    return Column(
      children: [
        if (widget.showHeader) _SourceHeader(source: widget.source),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            key: const Key('catalog_search_field'),
            controller: _query,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Filter this page by title or author',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
        ),
        Expanded(child: _body(feed, url)),
      ],
    );
  }

  Widget _body(AsyncValue<OpdsFeed> feed, String url) {
    return feed.when(
      loading: () => const LoadingStateView(message: 'Loading catalog…'),
      error: (Object error, StackTrace stack) => ErrorStateView(
        title: 'Catalog could not load',
        message: error is AppException ? error.message : 'Check your connection and try again.',
        onRetry: () => ref.invalidate(catalogFeedProvider(url)),
      ),
      data: _list,
    );
  }

  Widget _list(OpdsFeed feed) {
    final String query = _query.text.trim().toLowerCase();
    final List<CatalogEntry> entries = <CatalogEntry>[
      for (final CatalogEntry entry in feed.entries)
        if (query.isEmpty || _matches(entry, query)) entry,
    ];
    if (entries.isEmpty && query.isEmpty && feed.navigation.isEmpty && feed.nextUrl == null) {
      return const EmptyStateView(
        icon: Icons.menu_book_outlined,
        title: 'This catalog is empty',
        message: 'No books are listed on this page. Try another source or section.',
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.refresh(catalogFeedProvider(widget.url ?? widget.source.url).future),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (feed.navigation.isNotEmpty) _Sections(links: feed.navigation, onTap: _openLink),
          if (entries.isEmpty) const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No books match that filter.')),
          ),
          for (final CatalogEntry entry in entries) _EntryTile(entry: entry, onTap: () => _open(entry)),
          if (feed.nextUrl != null) _NextButton(url: feed.nextUrl!, onTap: _openNext),
        ],
      ),
    );
  }

  bool _matches(CatalogEntry entry, String query) {
    return '${entry.title} ${entry.author}'.toLowerCase().contains(query);
  }

  void _open(CatalogEntry entry) => showCatalogEntrySheet(context, entry, widget.source);

  void _openLink(CatalogLink link) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (BuildContext context) => _SectionPage(source: widget.source, url: link.href, title: link.title),
    ));
  }

  void _openNext(String url) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (BuildContext context) => _SectionPage(source: widget.source, url: url, title: 'Next page'),
    ));
  }
}

class _SectionPage extends StatelessWidget {
  const _SectionPage({required this.source, required this.url, required this.title});

  final CatalogSource source;
  final String url;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title.isEmpty ? source.name : title)),
      body: CatalogFeedView(source: source, url: url, showHeader: false),
    );
  }
}

class _SourceHeader extends StatelessWidget {
  const _SourceHeader({required this.source});

  final CatalogSource source;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Icon(Icons.public_rounded, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              source.description.isEmpty ? source.name : '${source.name} · ${source.description}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({required this.links, required this.onTap});

  final List<CatalogLink> links;
  final ValueChanged<CatalogLink> onTap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          for (final CatalogLink link in links)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                label: Text(link.title.isEmpty ? 'Section' : link.title),
                onPressed: () => onTap(link),
              ),
            ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.onTap});

  final CatalogEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListTile(
      key: ValueKey<String>('catalog_${entry.id}'),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: _EntryCover(url: entry.coverUrl),
      title: Text(entry.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(entry.authorLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(entry.format.label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary)),
        ],
      ),
    );
  }
}

class _EntryCover extends StatelessWidget {
  const _EntryCover({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final Widget fallback = Container(
      width: 44,
      height: 66,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.menu_book_rounded, size: 20),
    );
    if (url == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        url!,
        width: 44,
        height: 66,
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) => fallback,
      ),
    );
  }
}

class _NextButton extends StatelessWidget {
  const _NextButton({required this.url, required this.onTap});

  final String url;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: OutlinedButton.icon(
        onPressed: () => onTap(url),
        icon: const Icon(Icons.chevron_right_rounded),
        label: const Text('Next page'),
      ),
    );
  }
}
