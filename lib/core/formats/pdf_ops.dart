import 'dart:typed_data';

import 'package:pdfx/pdfx.dart';

/// Thin helpers over pdfx for page counts and cover images.
abstract final class PdfOps {
  static Future<int?> pageCount(String path) async {
    PdfDocument? document;
    try {
      document = await PdfDocument.openFile(path);
      return document.pagesCount;
    } catch (_) {
      return null;
    } finally {
      await _closeQuietly(document);
    }
  }

  static Future<Uint8List?> firstPagePng(String path, {double width = 320}) async {
    PdfDocument? document;
    try {
      document = await PdfDocument.openFile(path);
      if (document.pagesCount == 0) return null;
      final PdfPage page = await document.getPage(1);
      if (page.width <= 0 || page.height <= 0) return null;
      final double height = width * (page.height / page.width);
      final PdfPageImage? image = await page.render(
        width: width,
        height: height,
        format: PdfPageImageFormat.png,
      );
      return image?.bytes;
    } catch (_) {
      return null;
    } finally {
      await _closeQuietly(document);
    }
  }

  static Future<void> _closeQuietly(PdfDocument? document) async {
    try {
      await document?.close();
    } catch (_) {
      // A document that failed to open has nothing to close.
    }
  }
}
