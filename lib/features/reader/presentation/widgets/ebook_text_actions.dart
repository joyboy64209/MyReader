import 'package:flutter/material.dart';

import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// Actions offered when the reader selects text in an ebook.
enum EbookTextAction { highlight, note, dictionary, wikipedia, translate }

typedef EbookTextHandler = void Function(EbookTextAction action, String quote, int blockIndex);

/// Text style built from the user's reading appearance settings.
TextStyle readerTextStyle(AppSettings settings, {FontWeight? weight}) {
  return TextStyle(
    color: settings.readerPalette.foreground,
    fontSize: settings.fontSize,
    height: settings.lineHeight,
    fontFamily: settings.readerFont.family,
    fontWeight: weight,
  );
}

/// Builds the selection toolbar with note, lookup and translate actions.
Widget buildEbookSelectionMenu(
  BuildContext context,
  EditableTextState editableTextState,
  int blockIndex,
  EbookTextHandler onAction,
) {
  final TextSelection selection = editableTextState.textEditingValue.selection;
  final String all = editableTextState.widget.controller.text;
  final String quote = _selectedText(all, selection);
  return AdaptiveTextSelectionToolbar.buttonItems(
    anchors: editableTextState.contextMenuAnchors,
    buttonItems: _items(editableTextState, quote, blockIndex, onAction),
  );
}

String _selectedText(String all, TextSelection selection) {
  if (!selection.isValid) return '';
  final int start = selection.start.clamp(0, all.length);
  final int end = selection.end.clamp(0, all.length);
  return start >= end ? '' : all.substring(start, end).trim();
}

List<ContextMenuButtonItem> _items(
  EditableTextState state,
  String quote,
  int blockIndex,
  EbookTextHandler onAction,
) {
  ContextMenuButtonItem make(String label, EbookTextAction action) {
    return ContextMenuButtonItem(label: label, onPressed: () {
      state.hideToolbar();
      if (quote.isNotEmpty) onAction(action, quote, blockIndex);
    });
  }

  return <ContextMenuButtonItem>[
    ContextMenuButtonItem(
      label: 'Copy',
      onPressed: () {
        state.copySelection(SelectionChangedCause.toolbar);
        state.hideToolbar();
      },
    ),
    make('Highlight', EbookTextAction.highlight),
    make('Note', EbookTextAction.note),
    make('Dictionary', EbookTextAction.dictionary),
    make('Wikipedia', EbookTextAction.wikipedia),
    make('Translate', EbookTextAction.translate),
    if (quote.isEmpty) const ContextMenuButtonItem(label: 'Select text', onPressed: null),
  ];
}
