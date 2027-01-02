import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/auth/domain/user_profile.dart';
import 'package:myreader/features/auth/presentation/auth_controller.dart';
import 'package:myreader/features/auth/presentation/widgets/profile_avatar.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_settings_sheet.dart';
import 'package:myreader/features/settings/presentation/settings_dialogs.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';
import 'package:myreader/features/sync/data/sync_service.dart';
import 'package:myreader/features/sync/presentation/sync_providers.dart';

/// Settings: profile, appearance, reading, online tools and sync.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: const <Widget>[
          _SectionLabel('Profile'),
          _ProfileTile(),
          _AppearanceSection(),
          _ReadingSection(),
          _OnlineSection(),
          _LibrarySection(),
          _SectionLabel('About'),
          _AboutTile(),
        ],
      ),
    );
  }
}

class _AppearanceSection extends ConsumerWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode mode = ref.watch(settingsProvider).themeMode;
    return Column(
      children: [
        const _SectionLabel('Appearance'),
        _ThemePicker(mode: mode, onChanged: ref.read(settingsProvider.notifier).setThemeMode),
      ],
    );
  }
}

class _ReadingSection extends ConsumerWidget {
  const _ReadingSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
    return Column(
      children: _readingChildren(settings, notifier, context),
    );
  }

  List<Widget> _readingChildren(AppSettings settings, SettingsNotifier notifier, BuildContext context) {
    return <Widget>[
      const _SectionLabel('Reading'),
      ListTile(
        key: const Key('reading_appearance_tile'),
        leading: const Icon(Icons.text_fields_rounded),
        title: const Text('Reading appearance'),
        subtitle: Text('${settings.readerFont.label} · ${settings.fontSize.round()} pt · ${settings.readerPalette.label}'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => showReaderSettingsSheet(context),
      ),
      _FlowPicker(flow: settings.ebookFlow, onChanged: notifier.setEbookFlow),
      _ComicModePicker(mode: settings.comicReadingMode, onChanged: notifier.setComicReadingMode),
      _PreferredFormatPicker(
        format: settings.preferredFormat,
        onChanged: notifier.setPreferredFormat,
      ),
      SwitchListTile(
        key: const Key('page_counter_switch'),
        secondary: const Icon(Icons.pin_rounded),
        title: const Text('Show page counter'),
        subtitle: const Text('Faded page number at the bottom while the reader menu is hidden.'),
        value: settings.showPageCounter,
        onChanged: notifier.setShowPageCounter,
      ),
    ];
  }
}

class _OnlineSection extends ConsumerStatefulWidget {
  const _OnlineSection();

  @override
  ConsumerState<_OnlineSection> createState() => _OnlineSectionState();
}

class _OnlineSectionState extends ConsumerState<_OnlineSection> {
  bool _busy = false;

  Future<void> _editDeepl(String current) async {
    final String? value = await showTextSettingDialog(
      context,
      title: 'DeepL proxy URL',
      label: 'Proxy URL',
      initial: current,
    );
    if (value == null) return;
    ref.read(settingsProvider.notifier).setDeeplProxyUrl(value);
  }

  Future<void> _editWebdav(AppSettings settings) async {
    final WebdavConfig? config = await showWebdavDialog(
      context,
      url: settings.webdavUrl,
      user: settings.webdavUser,
      password: settings.webdavPassword,
    );
    if (config == null) return;
    ref.read(settingsProvider.notifier).setWebdav(url: config.url, user: config.user, password: config.password);
  }

  Future<void> _syncNow(AppSettings settings) async {
    if (settings.webdavUrl.isEmpty) {
      _snack('Add a WebDAV server first.');
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final SyncResult result = await ref
          .read(syncServiceProvider)
          .sync(url: settings.webdavUrl, user: settings.webdavUser, password: settings.webdavPassword);
      messenger.showSnackBar(SnackBar(content: Text(result.message)));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Sync failed: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = ref.watch(settingsProvider);
    return Column(
      children: [
        const _SectionLabel('Online tools and sync'),
        _deeplTile(settings),
        _webdavTile(settings),
        _syncTile(settings),
      ],
    );
  }

  Widget _deeplTile(AppSettings settings) {
    final String subtitle = settings.deeplProxyUrl.isEmpty ? 'Not configured (optional)' : settings.deeplProxyUrl;
    return ListTile(
      key: const Key('deepl_proxy_tile'),
      leading: const Icon(Icons.translate_rounded),
      title: const Text('DeepL translation proxy'),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _editDeepl(settings.deeplProxyUrl),
    );
  }

  Widget _webdavTile(AppSettings settings) {
    final String subtitle = settings.webdavUrl.isEmpty ? 'Not configured (optional)' : settings.webdavUrl;
    return ListTile(
      key: const Key('webdav_server_tile'),
      leading: const Icon(Icons.cloud_outlined),
      title: const Text('WebDAV sync server'),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _editWebdav(settings),
    );
  }

  Widget _syncTile(AppSettings settings) {
    return ListTile(
      key: const Key('sync_now_tile'),
      leading: const Icon(Icons.sync_rounded),
      title: const Text('Sync now'),
      subtitle: const Text('Sync books, progress, notes and bookmarks with the WebDAV folder.'),
      trailing: _busy
          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.chevron_right_rounded),
      onTap: _busy ? null : () => _syncNow(settings),
    );
  }
}

class _PreferredFormatPicker extends StatelessWidget {
  const _PreferredFormatPicker({required this.format, required this.onChanged});

  final BookFormat? format;
  final ValueChanged<BookFormat?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Preferred format for grouped books', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          const Text('Used when a book has more than one file format. Other formats stay available.'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(label: const Text('Auto'), selected: format == null, onSelected: (_) => onChanged(null)),
              for (final BookFormat value in BookFormat.values)
                if (value != BookFormat.unknown)
                  ChoiceChip(label: Text(value.label), selected: format == value, onSelected: (_) => onChanged(value)),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlowPicker extends StatelessWidget {
  const _FlowPicker({required this.flow, required this.onChanged});

  final EbookFlow flow;
  final ValueChanged<EbookFlow> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ebook reading mode', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final EbookFlow value in EbookFlow.values)
                ChoiceChip(label: Text(value.label), selected: flow == value, onSelected: (_) => onChanged(value)),
            ],
          ),
        ],
      ),
    );
  }
}

class _LibrarySection extends ConsumerWidget {
  const _LibrarySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int bookCount = ref.watch(libraryControllerProvider).value?.length ?? 0;
    return Column(
      children: [
        const _SectionLabel('Library'),
        const ListTile(
          leading: Icon(Icons.lock_outline_rounded),
          title: Text('Local and private'),
          subtitle: Text(
            'Books, covers, reading progress, notes and your profile stay in MyReader\'s own folder on this device. '
            'Login codes use EmailJS. Online lookup, translation and sync only run when you use them or configure them.',
          ),
        ),
        ListTile(
          leading: const Icon(Icons.collections_bookmark_outlined),
          title: const Text('Books on your shelf'),
          subtitle: Text(bookCount == 1 ? '1 book' : '$bookCount books'),
        ),
      ],
    );
  }
}

class _ProfileTile extends ConsumerWidget {
  const _ProfileTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UserProfile? profile = ref.watch(authProvider).profile;
    if (profile == null) return const SizedBox.shrink();
    return ListTile(
      key: const Key('settings_profile'),
      leading: ProfileAvatar(photoPath: profile.photoPath, radius: 22),
      title: Text(profile.username),
      subtitle: Text(profile.email),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.push('/profile'),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _ThemePicker extends StatelessWidget {
  const _ThemePicker({required this.mode, required this.onChanged});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Theme', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            key: const Key('theme_mode_selector'),
            segments: const <ButtonSegment<ThemeMode>>[
              ButtonSegment<ThemeMode>(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_rounded)),
              ButtonSegment<ThemeMode>(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
              ButtonSegment<ThemeMode>(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
            ],
            selected: <ThemeMode>{mode},
            onSelectionChanged: (Set<ThemeMode> selection) => onChanged(selection.first),
          ),
        ],
      ),
    );
  }
}

class _ComicModePicker extends StatelessWidget {
  const _ComicModePicker({required this.mode, required this.onChanged});

  final ReadingMode mode;
  final ValueChanged<ReadingMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Default comic reading direction', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final ReadingMode value in ReadingMode.values)
                ChoiceChip(label: Text(value.label), selected: mode == value, onSelected: (_) => onChanged(value)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutTile extends StatelessWidget {
  const _AboutTile();

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          'assets/icon/app_icon.png',
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (BuildContext context, Object error, StackTrace? stack) => const Icon(Icons.auto_stories_rounded, size: 40),
        ),
      ),
      title: const Text('MyReader'),
      subtitle: const Text(
        'Version 1.4.0 · A local-first reader for ebooks, manga and comics.\n'
        'Supported formats: EPUB, TXT, FB2, MOBI, AZW3, PDF (experimental), CBZ, CBR, ZIP and 7Z. '
        'DJVU files can be organized on the shelf but cannot be read yet.',
      ),
      isThreeLine: true,
    );
  }
}
