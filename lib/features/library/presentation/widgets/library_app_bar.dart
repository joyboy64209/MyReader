import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/library/presentation/import_actions.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

enum _MoreAction { files, folder, parallel }

/// App bar with the MyReader mark, a light/dark toggle and import actions.
class LibraryAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const LibraryAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppBar(
      title: const _AppTitle(),
      actions: const <Widget>[_ThemeToggle(), _MoreMenu()],
    );
  }
}

class _AppTitle extends StatelessWidget {
  const _AppTitle();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Image.asset(
            'assets/icon/app_icon.png',
            width: 30,
            height: 30,
            fit: BoxFit.cover,
            errorBuilder: (BuildContext context, Object error, StackTrace? stack) => const Icon(Icons.auto_stories_rounded),
          ),
        ),
        const SizedBox(width: 10),
        const Text('MyReader'),
      ],
    );
  }
}

class _ThemeToggle extends ConsumerWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      key: const Key('theme_toggle'),
      tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () => ref.read(settingsProvider.notifier).toggleTheme(Theme.of(context).brightness),
    );
  }
}

class _MoreMenu extends ConsumerWidget {
  const _MoreMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<_MoreAction>(
      key: const Key('library_more_menu'),
      tooltip: 'More',
      onSelected: (action) => _onSelected(context, ref, action),
      itemBuilder: (BuildContext context) => const <PopupMenuEntry<_MoreAction>>[
        PopupMenuItem<_MoreAction>(value: _MoreAction.files, child: ListTile(leading: Icon(Icons.add_rounded), title: Text('Add files'))),
        PopupMenuItem<_MoreAction>(value: _MoreAction.folder, child: ListTile(leading: Icon(Icons.create_new_folder_outlined), title: Text('Add folder'))),
        PopupMenuItem<_MoreAction>(value: _MoreAction.parallel, child: ListTile(leading: Icon(Icons.vertical_split_outlined), title: Text('Read two books'))),
      ],
    );
  }

  void _onSelected(BuildContext context, WidgetRef ref, _MoreAction action) {
    if (action == _MoreAction.parallel) {
      context.push('/parallel');
      return;
    }
    unawaited(runImport(context, ref, folder: action == _MoreAction.folder));
  }
}
