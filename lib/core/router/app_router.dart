import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/widgets/app_shell.dart';
import 'package:myreader/features/auth/presentation/auth_controller.dart';
import 'package:myreader/features/catalog/presentation/browse_screen.dart';
import 'package:myreader/features/auth/presentation/login_screen.dart';
import 'package:myreader/features/auth/presentation/otp_screen.dart';
import 'package:myreader/features/auth/presentation/profile_form_screen.dart';
import 'package:myreader/features/auth/presentation/profile_screen.dart';
import 'package:myreader/features/library/presentation/book_details_screen.dart';
import 'package:myreader/features/community/presentation/chat_screen.dart';
import 'package:myreader/features/community/presentation/community_screen.dart';
import 'package:myreader/features/library/presentation/library_screen.dart';
import 'package:myreader/features/reader/presentation/parallel_reading_screen.dart';
import 'package:myreader/features/reader/presentation/reader_screen.dart';
import 'package:myreader/features/settings/presentation/settings_screen.dart';

const Set<String> _publicRoutes = <String>{'/login', '/login/otp', '/login/profile'};

/// Navigator key so app-level dialogs, like the update prompt, can open over any screen.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Central GoRouter configuration: login, shelf, settings, profile and reader.
final appRouterProvider = Provider<GoRouter>((ref) {
  final GoRouter router = GoRouter(
    navigatorKey: appNavigatorKey,
    initialLocation: '/',
    redirect: (BuildContext context, GoRouterState state) => _redirect(ref.read(authProvider), state),
    routes: _routes(),
  );
  ref.listen<AuthState>(authProvider, (AuthState? previous, AuthState next) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});

String? _redirect(AuthState auth, GoRouterState state) {
  final String location = state.matchedLocation;
  final bool isPublic = _publicRoutes.contains(location);
  if (auth.status == AuthStatus.signedIn) return isPublic ? '/' : null;
  if (!isPublic) return '/login';
  if (location == '/login/otp') return '/login';
  return null;
}

List<RouteBase> _routes() {
  return <RouteBase>[
    _shellRoute(),
    ..._detailRoutes(),
    ..._authRoutes(),
  ];
}

RouteBase _shellRoute() {
  return StatefulShellRoute.indexedStack(
    builder: (BuildContext context, GoRouterState state, StatefulNavigationShell shell) {
      return AppShell(navigationShell: shell);
    },
    branches: _shellBranches(),
  );
}

List<StatefulShellBranch> _shellBranches() {
  return <StatefulShellBranch>[
    StatefulShellBranch(routes: <RouteBase>[
      GoRoute(path: '/', builder: (BuildContext context, GoRouterState state) => const LibraryScreen()),
    ]),
    StatefulShellBranch(routes: <RouteBase>[
      GoRoute(path: '/browse', builder: (BuildContext context, GoRouterState state) => const BrowseScreen()),
    ]),
    StatefulShellBranch(routes: <RouteBase>[
      GoRoute(path: '/community', builder: (BuildContext context, GoRouterState state) => const CommunityScreen()),
    ]),
    StatefulShellBranch(routes: <RouteBase>[
      GoRoute(path: '/settings', builder: (BuildContext context, GoRouterState state) => const SettingsScreen()),
    ]),
  ];
}

List<RouteBase> _detailRoutes() {
  return <RouteBase>[
    GoRoute(
      path: '/community/chat/:id',
      builder: (BuildContext context, GoRouterState state) => ChatScreen(channelId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/book/:id',
      builder: (BuildContext context, GoRouterState state) => BookDetailsScreen(bookId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/read/:id',
      builder: (BuildContext context, GoRouterState state) => ReaderScreen(bookId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/parallel',
      builder: (BuildContext context, GoRouterState state) => const ParallelReadingScreen(),
    ),
  ];
}

List<RouteBase> _authRoutes() {
  return <RouteBase>[
    GoRoute(path: '/login', builder: (BuildContext context, GoRouterState state) => const LoginScreen()),
    GoRoute(path: '/login/otp', builder: (BuildContext context, GoRouterState state) => const OtpScreen()),
    GoRoute(
      path: '/login/profile',
      builder: (BuildContext context, GoRouterState state) => const ProfileFormScreen(editing: false),
    ),
    GoRoute(path: '/profile', builder: (BuildContext context, GoRouterState state) => const ProfileScreen()),
    GoRoute(
      path: '/profile/edit',
      builder: (BuildContext context, GoRouterState state) => const ProfileFormScreen(editing: true),
    ),
  ];
}
