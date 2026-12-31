import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';

/// User preferences: theme, comic page flow and reader overlays.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.comicReadingMode = ReadingMode.leftToRight,
    this.showPageCounter = true,
  });

  final ThemeMode themeMode;
  final ReadingMode comicReadingMode;
  final bool showPageCounter;

  AppSettings copyWith({
    ThemeMode? themeMode,
    ReadingMode? comicReadingMode,
    bool? showPageCounter,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      comicReadingMode: comicReadingMode ?? this.comicReadingMode,
      showPageCounter: showPageCounter ?? this.showPageCounter,
    );
  }
}

const String settingsThemeKey = 'settings_theme_mode';
const String settingsComicModeKey = 'settings_comic_mode';
const String settingsPageCounterKey = 'settings_show_page_counter';

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final PreferencesStore store = ref.watch(preferencesStoreProvider);
    final ReadingMode comicMode =
        ReadingMode.fromName(store.getString(settingsComicModeKey)) ?? ReadingMode.leftToRight;
    return AppSettings(
      themeMode: _themeFromName(store.getString(settingsThemeKey)),
      comicReadingMode: comicMode,
      showPageCounter: store.getBool(settingsPageCounterKey) ?? true,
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

  ThemeMode _themeFromName(String? name) {
    for (final ThemeMode mode in ThemeMode.values) {
      if (mode.name == name) return mode;
    }
    return ThemeMode.system;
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
