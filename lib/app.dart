import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/router/app_router.dart';
import 'package:myreader/core/theme/app_theme.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';
import 'package:myreader/features/updates/presentation/update_gate.dart';

/// Root application widget for MyReader.
class MyReaderApp extends ConsumerWidget {
  const MyReaderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final GoRouter router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'MyReader',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.themeMode,
      routerConfig: router,
      builder: (BuildContext context, Widget? child) {
        return AppUpdateGate(child: child ?? const SizedBox.shrink());
      },
      debugShowCheckedModeBanner: false,
    );
  }
}
