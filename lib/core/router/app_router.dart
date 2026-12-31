import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/widgets/app_shell.dart';
import 'package:myreader/features/library/presentation/book_details_screen.dart';
import 'package:myreader/features/library/presentation/library_screen.dart';
import 'package:myreader/features/reader/presentation/reader_screen.dart';
import 'package:myreader/features/settings/presentation/settings_screen.dart';

/// Central GoRouter configuration: shelf, settings, details and reader.
final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: <RouteBase>[
    StatefulShellRoute.indexedStack(
      builder: (BuildContext context, GoRouterState state, StatefulNavigationShell navigationShell) {
        return AppShell(navigationShell: navigationShell);
      },
      branches: <StatefulShellBranch>[
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/',
              builder: (BuildContext context, GoRouterState state) => const LibraryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/settings',
              builder: (BuildContext context, GoRouterState state) => const SettingsScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/book/:id',
      builder: (BuildContext context, GoRouterState state) {
        return BookDetailsScreen(bookId: state.pathParameters['id']!);
      },
    ),
    GoRoute(
      path: '/read/:id',
      builder: (BuildContext context, GoRouterState state) {
        return ReaderScreen(bookId: state.pathParameters['id']!);
      },
    ),
  ],
);
