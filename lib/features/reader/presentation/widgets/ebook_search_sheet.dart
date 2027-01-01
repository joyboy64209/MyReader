import 'package:flutter/material.dart';

import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/features/reader/domain/book_search.dart';

/// Opens full-text search and returns the chosen match, if any.
Future<SearchHit?> showEbookSearchSheet(BuildContext context, List<BookChapter> chapters) {
  return showModalBottomSheet<SearchHit>(
    context: context,
    isScrollControlled: true,
    builder: (BuildContext context) => EbookSearchSheet(chapters: chapters),
  );
}

/// Search field with a live list of matches in the opened book.
class EbookSearchSheet extends StatefulWidget {
  const EbookSearchSheet({required this.chapters, super.key});

  final List<BookChapter> chapters;

  @override
  State<EbookSearchSheet> createState() => _EbookSearchSheetState();
}

class _EbookSearchSheetState extends State<EbookSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  List<SearchHit> _hits = const <SearchHit>[];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String query) {
    setState(() => _hits = searchChapters(widget.chapters, query));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                key: const Key('ebook_search_field'),
                controller: _controller,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search in book',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onChanged: _search,
              ),
            ),
            Expanded(child: _results()),
          ],
        ),
      ),
    );
  }

  Widget _results() {
    if (_controller.text.trim().isEmpty) {
      return const Center(child: Text('Type a word or phrase to search the whole book.'));
    }
    if (_hits.isEmpty) return const Center(child: Text('No matches found.'));
    return ListView.builder(
      itemCount: _hits.length,
      itemBuilder: (BuildContext context, int index) {
        final SearchHit hit = _hits[index];
        return ListTile(
          title: Text(hit.snippet, maxLines: 3, overflow: TextOverflow.ellipsis),
          subtitle: Text(hit.chapterTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => Navigator.of(context).pop(hit),
        );
      },
    );
  }
}
