import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.currentPath, required this.child, super.key});

  final String currentPath;
  final Widget child;

  static const _destinations = <_AppDestination>[
    _AppDestination('/single-file', 'Einzeldatei', Icons.healing_outlined),
    _AppDestination('/batch', 'Stapel', Icons.dynamic_feed_outlined),
    _AppDestination('/profiles', 'Profile', Icons.tune_outlined),
    _AppDestination('/settings', 'Einstellungen', Icons.settings_outlined),
    _AppDestination('/about', 'Über', Icons.info_outline),
  ];

  int get _selectedIndex {
    final index = _destinations.indexWhere(
      (destination) => currentPath.startsWith(destination.path),
    );
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _selectedIndex;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 760) {
          return Scaffold(
            body: Row(
              children: [
                SafeArea(
                  right: false,
                  child: NavigationRail(
                    key: const Key('desktopNavigationRail'),
                    extended: constraints.maxWidth >= 1240,
                    selectedIndex: selectedIndex,
                    onDestinationSelected: (index) =>
                        context.go(_destinations[index].path),
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        child: Icon(
                          Icons.healing,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    destinations: [
                      for (final destination in _destinations)
                        NavigationRailDestination(
                          icon: Icon(destination.icon),
                          selectedIcon: Icon(
                            destination.icon,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          label: Text(destination.label),
                        ),
                    ],
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                Expanded(child: child),
              ],
            ),
          );
        }
        return Scaffold(
          body: child,
          bottomNavigationBar: NavigationBar(
            key: const Key('compactNavigationBar'),
            selectedIndex: selectedIndex,
            labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
            onDestinationSelected: (index) =>
                context.go(_destinations[index].path),
            destinations: [
              for (final destination in _destinations)
                NavigationDestination(
                  icon: Icon(destination.icon),
                  label: destination.label,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AppDestination {
  const _AppDestination(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}
