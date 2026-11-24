import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';

/// One bottom tab: where it lives, how it's labelled, and what it shows.
class ShellTab {
  const ShellTab(
    this.path,
    this.label,
    this.icon, {
    this.screen,
    this.routes = const [],
  });

  final String path;

  /// The tab's name in the current language.
  final String Function(L10n) label;
  final IconData icon;

  /// The tab's screen; `null` until its ticket lands.
  final WidgetBuilder? screen;

  /// Screens pushed on top of this tab, kept inside it.
  final List<RouteBase> routes;

  Widget build(BuildContext context) =>
      screen?.call(context) ?? PlaceholderTab(title: label(context.l10n));
}

/// The bottom tab bar around the four main areas.
class ShellScreen extends StatelessWidget {
  const ShellScreen({super.key, required this.shell, required this.tabs});

  final StatefulNavigationShell shell;
  final List<ShellTab> tabs;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: shell.goBranch,
        destinations: [
          for (final tab in tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              label: tab.label(context.l10n),
            ),
        ],
      ),
    );
  }
}

/// A tab whose content arrives in a later ticket.
class PlaceholderTab extends StatelessWidget {
  const PlaceholderTab({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(title)));
}
