import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';

/// How ebook chapters are laid out: one chapter per page or one scroll list.
enum EbookFlow {
  paginated('Paginated'),
  continuous('Continuous');

  const EbookFlow(this.label);

  final String label;

  static EbookFlow fromName(String? name) => name == continuous.name ? continuous : paginated;
}

/// Font family choice for ebook text.
enum ReaderFont {
  system('System', null),
  serif('Serif', 'serif'),
  mono('Mono', 'monospace');

  const ReaderFont(this.label, this.family);

  final String label;
  final String? family;

  static ReaderFont fromName(String? name) {
    for (final ReaderFont value in values) {
      if (value.name == name) return value;
    }
    return ReaderFont.system;
  }
}

/// Reading color presets for ebook text and background.
enum ReaderPalette {
  paper('Paper', Color(0xFFFBF6E9), Color(0xFF2A2118)),
  white('White', Color(0xFFFFFFFF), Color(0xFF1A1A1A)),
  sepia('Sepia', Color(0xFFF4ECD8), Color(0xFF3B2F1E)),
  night('Night', Color(0xFF121212), Color(0xFFE0E0E0));

  const ReaderPalette(this.label, this.background, this.foreground);

  final String label;
  final Color background;
  final Color foreground;

  static ReaderPalette fromName(String? name) {
    for (final ReaderPalette value in values) {
      if (value.name == name) return value;
    }
    return ReaderPalette.paper;
  }
}

/// User preferences: theme, reading style, online helpers and sync login.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.comicReadingMode = ReadingMode.leftToRight,
    this.showPageCounter = true,
    this.ebookFlow = EbookFlow.paginated,
    this.fontSize = 18,
    this.lineHeight = 1.55,
    this.readerFont = ReaderFont.system,
    this.readerPalette = ReaderPalette.paper,
    this.deeplProxyUrl = '',
    this.webdavUrl = '',
    this.webdavUser = '',
    this.webdavPassword = '',
    this.preferredFormat,
  });

  final ThemeMode themeMode;
  final ReadingMode comicReadingMode;
  final bool showPageCounter;
  final EbookFlow ebookFlow;
  final double fontSize;
  final double lineHeight;
  final ReaderFont readerFont;
  final ReaderPalette readerPalette;
  final String deeplProxyUrl;
  final String webdavUrl;
  final String webdavUser;
  final String webdavPassword;
  final BookFormat? preferredFormat;

  AppSettings copyWith({
    ThemeMode? themeMode,
    ReadingMode? comicReadingMode,
    bool? showPageCounter,
    EbookFlow? ebookFlow,
    double? fontSize,
    double? lineHeight,
    ReaderFont? readerFont,
    ReaderPalette? readerPalette,
    String? deeplProxyUrl,
    String? webdavUrl,
    String? webdavUser,
    String? webdavPassword,
    Object? preferredFormat = _unset,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      comicReadingMode: comicReadingMode ?? this.comicReadingMode,
      showPageCounter: showPageCounter ?? this.showPageCounter,
      ebookFlow: ebookFlow ?? this.ebookFlow,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      readerFont: readerFont ?? this.readerFont,
      readerPalette: readerPalette ?? this.readerPalette,
      deeplProxyUrl: deeplProxyUrl ?? this.deeplProxyUrl,
      webdavUrl: webdavUrl ?? this.webdavUrl,
      webdavUser: webdavUser ?? this.webdavUser,
      webdavPassword: webdavPassword ?? this.webdavPassword,
      preferredFormat: identical(preferredFormat, _unset)
          ? this.preferredFormat
          : preferredFormat as BookFormat?,
    );
  }
}

const String settingsThemeKey = 'settings_theme_mode';
const String settingsComicModeKey = 'settings_comic_mode';
const String settingsPageCounterKey = 'settings_show_page_counter';
const String settingsEbookFlowKey = 'settings_ebook_flow';
const String settingsFontSizeKey = 'settings_font_size';
const String settingsLineHeightKey = 'settings_line_height';
const String settingsReaderFontKey = 'settings_reader_font';
const String settingsReaderPaletteKey = 'settings_reader_palette';
const String settingsDeeplProxyKey = 'settings_deepl_proxy_url';
const String settingsWebdavUrlKey = 'settings_webdav_url';
const String settingsWebdavUserKey = 'settings_webdav_user';
const String settingsWebdavPasswordKey = 'settings_webdav_password';
const String settingsPreferredFormatKey = 'settings_preferred_format';
const Object _unset = Object();

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final PreferencesStore store = ref.watch(preferencesStoreProvider);
    return AppSettings(
      themeMode: _themeFromName(store.getString(settingsThemeKey)),
      comicReadingMode: ReadingMode.fromName(store.getString(settingsComicModeKey)) ?? ReadingMode.leftToRight,
      showPageCounter: store.getBool(settingsPageCounterKey) ?? true,
      ebookFlow: EbookFlow.fromName(store.getString(settingsEbookFlowKey)),
      fontSize: _doubleOf(store.getString(settingsFontSizeKey), 18).clamp(12, 32),
      lineHeight: _doubleOf(store.getString(settingsLineHeightKey), 1.55).clamp(1.2, 2.2),
      readerFont: ReaderFont.fromName(store.getString(settingsReaderFontKey)),
      readerPalette: ReaderPalette.fromName(store.getString(settingsReaderPaletteKey)),
      deeplProxyUrl: (store.getString(settingsDeeplProxyKey) ?? '').trim(),
      webdavUrl: (store.getString(settingsWebdavUrlKey) ?? '').trim(),
      webdavUser: (store.getString(settingsWebdavUserKey) ?? '').trim(),
      webdavPassword: store.getString(settingsWebdavPasswordKey) ?? '',
      preferredFormat: _formatFromName(store.getString(settingsPreferredFormatKey)),
    );
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    unawaited(_saveString(settingsThemeKey, mode.name));
  }

  /// Switches between light and dark based on what is on screen right now.
  void toggleTheme(Brightness currentBrightness) {
    setThemeMode(currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
  }

  void setComicReadingMode(ReadingMode mode) {
    state = state.copyWith(comicReadingMode: mode);
    unawaited(_saveString(settingsComicModeKey, mode.name));
  }

  void setShowPageCounter(bool value) {
    state = state.copyWith(showPageCounter: value);
    unawaited(_saveBool(settingsPageCounterKey, value));
  }

  void setEbookFlow(EbookFlow flow) {
    state = state.copyWith(ebookFlow: flow);
    unawaited(_saveString(settingsEbookFlowKey, flow.name));
  }

  void setFontSize(double value) {
    state = state.copyWith(fontSize: value);
    unawaited(_saveString(settingsFontSizeKey, value.toStringAsFixed(1)));
  }

  void setLineHeight(double value) {
    state = state.copyWith(lineHeight: value);
    unawaited(_saveString(settingsLineHeightKey, value.toStringAsFixed(2)));
  }

  void setReaderFont(ReaderFont font) {
    state = state.copyWith(readerFont: font);
    unawaited(_saveString(settingsReaderFontKey, font.name));
  }

  void setReaderPalette(ReaderPalette palette) {
    state = state.copyWith(readerPalette: palette);
    unawaited(_saveString(settingsReaderPaletteKey, palette.name));
  }

  void setDeeplProxyUrl(String value) {
    state = state.copyWith(deeplProxyUrl: value.trim());
    unawaited(_saveString(settingsDeeplProxyKey, value.trim()));
  }

  void setWebdav({required String url, required String user, required String password}) {
    state = state.copyWith(webdavUrl: url.trim(), webdavUser: user.trim(), webdavPassword: password);
    unawaited(_saveString(settingsWebdavUrlKey, url.trim()));
    unawaited(_saveString(settingsWebdavUserKey, user.trim()));
    unawaited(_saveString(settingsWebdavPasswordKey, password));
  }

  void setPreferredFormat(BookFormat? format) {
    state = state.copyWith(preferredFormat: format);
    unawaited(_saveString(settingsPreferredFormatKey, format?.name ?? ''));
  }

  BookFormat? _formatFromName(String? name) {
    for (final BookFormat format in BookFormat.values) {
      if (format.name == name) return format;
    }
    return null;
  }

  ThemeMode _themeFromName(String? name) {
    for (final ThemeMode mode in ThemeMode.values) {
      if (mode.name == name) return mode;
    }
    return ThemeMode.system;
  }

  double _doubleOf(String? raw, double fallback) {
    return double.tryParse(raw ?? '') ?? fallback;
  }

  Future<void> _saveString(String key, String value) async {
    try {
      await ref.read(preferencesStoreProvider).setString(key, value);
    } catch (_) {
      // The setting still works in memory when saving fails.
    }
  }

  Future<void> _saveBool(String key, bool value) async {
    try {
      await ref.read(preferencesStoreProvider).setBool(key, value);
    } catch (_) {
      // The setting still works in memory when saving fails.
    }
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
