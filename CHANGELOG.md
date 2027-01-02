# Changelog

## 1.4.1+7

- Removed leftover email login-code screens, routes, services and tests after the
  move to local profiles.
- Added focused tests for catalog browse, community chat, metadata suggestions,
  alternate-format grouping and sharing.

## 1.4.0+6

- **Login:** removed email login codes. Profiles now live in a simple local
  registry on the device. Each profile can have an optional password. "Remember
  this device" skips the password on the next launch.
- Added **Community chat** with a self-hosted server: 1:1 chats, public
  channels, private groups, book cards, blocking and reporting. The app shows
  loading, offline and error states. The server is in `server/chat/`; see
  [docs/COMMUNITY.md](docs/COMMUNITY.md).
- Added **Browse** for OPDS catalogs. Built-in public-domain sources are Project
  Gutenberg and Standard Ebooks. You can add your own OPDS source. Downloads
  start only when you tap the download button, and the book keeps its source
  name and link.
- Added **metadata suggestions**. Suggestions come from the file name, related
  books in your library and other local signals. You review and choose each
  suggestion before it changes a field. Edited fields are never overwritten
  silently.
- Added **alternate-format grouping**. Books with the same title, author,
  category and compatible years group under one shelf entry. The details screen
  shows available formats, lets you pick a preferred format with fallback, and
  lets you merge or separate entries by hand. Progress and notes stay per file.
- Added **sharing** through Android apps. The share sheet includes title,
  author, cover and source link. The ebook file is not attached unless you
  choose it.
- Settings now include a preferred-format option.
- Documentation: added community server setup, catalog notes and updated
  profile/login notes. Secrets and server settings use placeholders in
  `server/chat/.env.example`.
- Existing `library.json` and preferences stay compatible. New files and
  settings are additive.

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
