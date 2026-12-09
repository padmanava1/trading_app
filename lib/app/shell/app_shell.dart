import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_strings.dart';

/// Bottom-navigation scaffold hosting the four tabs.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.bookmarks_outlined),
      selectedIcon: Icon(Icons.bookmarks_rounded),
      label: AppStrings.navWatchlist,
    ),
    NavigationDestination(
      icon: Icon(Icons.show_chart_rounded),
      label: AppStrings.navMarket,
    ),
    NavigationDestination(
      icon: Icon(Icons.pie_chart_outline_rounded),
      selectedIcon: Icon(Icons.pie_chart_rounded),
      label: AppStrings.navHoldings,
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: AppStrings.navOrders,
    ),
  ];

  // A branch switch made while the shell is hidden under a full-screen
  // route (e.g. "View holdings" on the order confirmation) lands in the
  // frame the shell reappears. On Android the indicator animates correctly
  // but its old pill stays painted, so in that case the bar is rebuilt
  // fresh, already showing the new tab. Taps keep the usual animation.
  int _barGeneration = 0;
  late int _index = widget.shell.currentIndex;
  bool _wasHidden = false;

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    if (shell.currentIndex != _index) {
      if (_wasHidden) _barGeneration++;
      _index = shell.currentIndex;
    }
    _wasHidden = !TickerMode.of(context);

    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: NavigationBar(
          key: ValueKey(_barGeneration),
          selectedIndex: shell.currentIndex,
          destinations: _destinations,
          // Re-tapping the active tab resets it to its root.
          onDestinationSelected: (index) => shell.goBranch(
            index,
            initialLocation: index == shell.currentIndex,
          ),
        ),
      ),
    );
  }
}
