import 'dart:io';

import 'package:flutter/material.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/widgets/category_icons.dart';

/// Cover art for a [BookItem] with a generated fallback and progress bar.
class BookCover extends StatelessWidget {
  const BookCover({
    required this.item,
    this.showProgress = true,
    this.showFormatBadge = true,
    this.formatLabel,
    super.key,
  });

  final BookItem item;
  final bool showProgress;
  final bool showFormatBadge;
  final String? formatLabel;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: DecoratedBox(
        decoration: _frameDecoration(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CoverArtwork(item: item),
              if (showProgress && item.progress.fraction > 0) CoverProgressBar(fraction: item.progress.fraction),
              if (showFormatBadge) Positioned(top: 6, right: 6, child: FormatBadge(label: formatLabel ?? item.format.label)),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _frameDecoration(BuildContext context) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.28),
          blurRadius: 6,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}

/// Cover image from disk, or a generated cover when the file is missing.
class CoverArtwork extends StatelessWidget {
  const CoverArtwork({required this.item, super.key});

  final BookItem item;

  @override
  Widget build(BuildContext context) {
    final String? path = item.coverPath;
    if (path == null || !File(path).existsSync()) {
      return GeneratedCover(item: item);
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) => GeneratedCover(item: item),
    );
  }
}

/// A colored cover drawn from the title, used when no cover art exists.
class GeneratedCover extends StatelessWidget {
  const GeneratedCover({required this.item, super.key});

  final BookItem item;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _palette(item.title),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxHeight < 70) {
            return Center(child: Icon(iconForCategory(item.category), color: Colors.white.withValues(alpha: 0.9), size: 22));
          }
          return Padding(padding: const EdgeInsets.all(10), child: _content(isDark));
        },
      ),
    );
  }

  Widget _content(bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(iconForCategory(item.category), color: Colors.white.withValues(alpha: 0.9), size: 28),
        const SizedBox(height: 8),
        Text(
          item.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 12,
            height: 1.2,
            shadows: isDark ? const <Shadow>[] : null,
          ),
        ),
      ],
    );
  }

  List<Color> _palette(String title) {
    const List<List<Color>> palettes = <List<Color>>[
      <Color>[Color(0xFF8E5A2B), Color(0xFF3E2A1A)],
      <Color>[Color(0xFF2F5D62), Color(0xFF16323A)],
      <Color>[Color(0xFF6A3D5B), Color(0xFF2C1A2A)],
      <Color>[Color(0xFF3F5B8C), Color(0xFF1A2740)],
      <Color>[Color(0xFF4E6B3A), Color(0xFF1F2D18)],
      <Color>[Color(0xFF8A4034), Color(0xFF3A1A16)],
    ];
    var hash = 0;
    for (final int unit in title.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return palettes[hash % palettes.length];
  }
}

/// Small format label in the corner of a cover.
class FormatBadge extends StatelessWidget {
  const FormatBadge({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.3),
      ),
    );
  }
}

/// Thin progress bar across the bottom of a cover.
class CoverProgressBar extends StatelessWidget {
  const CoverProgressBar({required this.fraction, super.key});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: LinearProgressIndicator(
        value: fraction.clamp(0.02, 1.0),
        minHeight: 4,
        backgroundColor: Colors.black.withValues(alpha: 0.35),
      ),
    );
  }
}
