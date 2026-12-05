import 'package:flutter/material.dart';
import '../theme.dart';
import 'categories.dart';
import 'dashboard.dart';
import 'memes.dart';
import 'more.dart';
import 'packs.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tab = 0;
  void go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardTab(onTab: go),
      const MemesTab(),
      const CategoriesTab(),
      const PacksTab(),
      const MoreTab(),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: C.card,
        indicatorColor: C.lime,
        selectedIndex: _tab,
        onDestinationSelected: go,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard_rounded, color: C.night), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.smart_display_outlined), selectedIcon: Icon(Icons.smart_display_rounded, color: C.night), label: 'Memes'),
          NavigationDestination(icon: Icon(Icons.category_outlined), selectedIcon: Icon(Icons.category_rounded, color: C.night), label: 'Categories'),
          NavigationDestination(icon: Icon(Icons.emoji_emotions_outlined), selectedIcon: Icon(Icons.emoji_emotions_rounded, color: C.night), label: 'Stickers'),
          NavigationDestination(icon: Icon(Icons.more_horiz_rounded), selectedIcon: Icon(Icons.more_horiz_rounded, color: C.night), label: 'More'),
        ],
      ),
    );
  }
}
