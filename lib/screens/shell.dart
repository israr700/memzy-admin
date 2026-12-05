import 'package:flutter/material.dart';
import '../theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/models.dart';
import 'dashboard.dart';
import 'inbox.dart';
import 'memes.dart';
import 'more.dart';
import 'users.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tab = 0;
  final _unread = chatsRef.where('unreadAdmin', isGreaterThan: 0).snapshots();
  void go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardTab(onTab: go),
      const MemesTab(),
      const InboxTab(),
      const UsersTab(),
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
        destinations: [
          const NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard_rounded, color: C.night), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.smart_display_outlined), selectedIcon: Icon(Icons.smart_display_rounded, color: C.night), label: 'Memes'),
          NavigationDestination(
            icon: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _unread,
              builder: (_, s) {
                final n = s.data?.docs.length ?? 0;
                return Badge(isLabelVisible: n > 0, label: Text('$n'), child: const Icon(Icons.forum_outlined));
              },
            ),
            selectedIcon: const Icon(Icons.forum_rounded, color: C.night),
            label: 'Inbox',
          ),
          const NavigationDestination(icon: Icon(Icons.people_outline_rounded), selectedIcon: Icon(Icons.people_rounded, color: C.night), label: 'Users'),
          const NavigationDestination(icon: Icon(Icons.more_horiz_rounded), selectedIcon: Icon(Icons.more_horiz_rounded, color: C.night), label: 'More'),
        ],
      ),
    );
  }
}
