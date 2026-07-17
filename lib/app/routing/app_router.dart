import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/batch/presentation/batch_screen.dart';
import '../../features/healer/presentation/csv_healer_screen.dart';
import '../../features/profiles/presentation/profiles_screen.dart';
import '../shell/app_shell.dart';
import '../static/about_screen.dart';
import '../static/settings_screen.dart';

GoRouter createAppRouter() => GoRouter(
  initialLocation: '/single-file',
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          AppShell(currentPath: state.uri.path, child: child),
      routes: [
        GoRoute(
          path: '/single-file',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: CsvHealerScreen()),
        ),
        GoRoute(
          path: '/batch',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: BatchScreen()),
        ),
        GoRoute(
          path: '/profiles',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: ProfilesScreen()),
        ),
        GoRoute(
          path: '/settings',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: SettingsScreen()),
        ),
        GoRoute(
          path: '/about',
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: AboutScreen()),
        ),
      ],
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    body: Center(
      child: FilledButton(
        onPressed: () => context.go('/single-file'),
        child: const Text('Zum CSV Healer'),
      ),
    ),
  ),
);
