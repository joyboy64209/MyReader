import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/auth/domain/user_profile.dart';
import 'package:myreader/features/auth/presentation/auth_controller.dart';
import 'package:myreader/features/auth/presentation/widgets/profile_avatar.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// Settings: theme, reading defaults and library privacy notes.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
    final int bookCount = ref.watch(libraryControllerProvider).value?.length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const _SectionLabel('Profile'),
          const _ProfileTile(),
          _AppearanceSection(mode: settings.themeMode, onChanged: notifier.setThemeMode),
          const _SectionLabel('Reading'),
          _ComicModePicker(mode: settings.comicReadingMode, onChanged: notifier.setComicReadingMode),
          SwitchListTile(
            key: const Key('page_counter_switch'),
            secondary: const Icon(Icons.pin_rounded),
            title: const Text('Show page counter'),
            subtitle: const Text('Faded page number at the bottom while the reader menu is hidden.'),
            value: settings.showPageCounter,
            onChanged: notifier.setShowPageCounter,
          ),
          const _SectionLabel('Library'),
          _LibraryTiles(bookCount: bookCount),
          const _SectionLabel('About'),
          const _AboutTile(),
        ],
      ),
    );
  }
}

class _LibraryTiles extends StatelessWidget {
  const _LibraryTiles({required this.bookCount});

  final int bookCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ListTile(
          leading: Icon(Icons.lock_outline_rounded),
          title: Text('Local and private'),
          subtitle: Text(
            'Books, covers, reading progress and your profile stay in MyReader\'s own folder on this device. '
            'Login codes are emailed through EmailJS. There is no online account, no analytics and no other uploads.',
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

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({required this.mode, required this.onChanged});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _SectionLabel('Appearance'),
        _ThemePicker(mode: mode, onChanged: onChanged),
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
          const SizedBox(height: 4),
          Text(
            'Used for items in Comics. Manga items read right to left unless you change them. '
            'Each book can also be set on its own.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final ReadingMode value in ReadingMode.values)
                ChoiceChip(
                  label: Text(value.label),
                  selected: mode == value,
                  onSelected: (_) => onChanged(value),
                ),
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
        'Version 1.0.0 · A local-first reader for ebooks, manga and comics.\n'
        'Supported formats: EPUB, FB2, MOBI, AZW3, PDF, CBZ, CBR, ZIP and 7Z. '
        'DJVU files can be organized on the shelf but cannot be read yet.',
      ),
      isThreeLine: true,
    );
  }
}
