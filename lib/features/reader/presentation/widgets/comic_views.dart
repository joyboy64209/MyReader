import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:myreader/features/reader/data/comic_book.dart';

/// Loads one comic page from the archive and shows it as an image.
class ComicPageImage extends StatelessWidget {
  const ComicPageImage({required this.book, required this.index, required this.fit, super.key});

  final ComicBook book;
  final int index;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: book.page(index),
      builder: (BuildContext context, AsyncSnapshot<Uint8List> snapshot) {
        if (snapshot.hasError) {
          return _PagePlaceholder(message: 'Could not read page ${index + 1}.', icon: Icons.broken_image_outlined);
        }
        final Uint8List? bytes = snapshot.data;
        if (bytes == null) {
          return const Center(child: CircularProgressIndicator(color: Colors.white70));
        }
        return Image.memory(
          bytes,
          fit: fit,
          width: double.infinity,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
            return _PagePlaceholder(message: 'Page ${index + 1} is not a valid image.', icon: Icons.broken_image_outlined);
          },
        );
      },
    );
  }
}

class _PagePlaceholder extends StatelessWidget {
  const _PagePlaceholder({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white54, size: 40),
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
