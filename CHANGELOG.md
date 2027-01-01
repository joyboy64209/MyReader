# Changelog

## 1.3.0+5

- Added **TXT** reading with automatic chapter splitting.
- Added Android **Open with** handling for supported book files. The existing
  in-app file and folder import stays the same.
- Ebook reader: switch between **paginated** and **continuous** scroll without
  losing the current chapter and position.
- Ebook reader: **full-text search** with jump to the selected match.
- Ebook reader: **text-to-speech** for the current chapter through Android's
  speech service.
- Added **bookmarks, highlights and notes**. An excerpt stays with its note and
  position. A notes sheet lists all items and jumps back to them.
- Selected text can open **Wiktionary**, **Wikipedia** or **DeepL translation**
  (DeepL needs the optional user-hosted proxy; see docs/DEEPL_PROXY.md).
- Added **parallel reading** for two books: split view on wide screens, a
  switch on phones, with independent positions.
- Added reading appearance controls: font family, font size, line height and
  paper/white/sepia/night colors. Light and dark app themes stay available.
- Added optional **WebDAV sync** for library, progress, notes and bookmarks
  between Android devices (see docs/SYNC.md).
- Documentation: PDF is marked **experimental** with its limits.
- Existing `library.json` and preferences stay compatible. New files:
  `annotations.json`.
- DJVU stays viewable on the shelf only. PDF text search, notes and reflow are
  not supported.
