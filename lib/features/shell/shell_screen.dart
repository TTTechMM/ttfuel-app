import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// One bottom tab: where it lives, how it's labelled, and what it shows.
class ShellTab {
  const ShellTab(this.path, this.label, this.icon, [this.screen]);

  final String path;
  final String label;
  final IconData icon;

  /// The tab's screen; `null` until its ticket lands.
  final WidgetBuilder? screen;

  Widget build(BuildContext context) =>
      screen?.call(context) ?? PlaceholderTab(title: label);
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
            NavigationDestination(icon: Icon(tab.icon), label: tab.label),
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
