import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/ileny_theme.dart';
import '../../inbox/inbox_screen.dart';
import '../../leave/screens/leave_screen.dart';
import '../../me/me_screen.dart';
import '../../notifications/state/notifications_state.dart';
import '../../payslips/screens/payslips_screen.dart';
import 'home_screen.dart';

/// App shell for the signed-in session: the design's five tabs (Home, Leave, Pay, Inbox, Me).
///
/// The six tabs this replaced are all still here: Time is the clock on Home and "My attendance"
/// under Me; News and Alerts are the two halves of Inbox. Five fit a narrow phone with every
/// label in full, which six did not.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _destinations = [
    HomeScreen(),
    LeaveScreen(),
    PayslipsScreen(),
    InboxScreen(),
    MeScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final unreadCount = context.watch<NotificationsState>().unreadCount;
    final c = context.il;

    // The design's unread mark is a small copper dot, not a count in a red pill.
    Widget inboxIcon(IconData icon) => Badge(
          isLabelVisible: unreadCount > 0,
          smallSize: 8,
          backgroundColor: c.attention,
          child: Icon(icon),
        );

    return Scaffold(
      body: IndexedStack(index: _index, children: _destinations),
      // A hairline above the bar instead of a shadow (lines, not boxes).
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: [
            const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
            const NavigationDestination(
              icon: Icon(Icons.event_available_outlined),
              selectedIcon: Icon(Icons.event_available_rounded),
              label: 'Leave',
            ),
            const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Pay',
            ),
            NavigationDestination(
              icon: inboxIcon(Icons.inbox_outlined),
              selectedIcon: inboxIcon(Icons.inbox_rounded),
              label: 'Inbox',
              tooltip: unreadCount > 0 ? 'Inbox, $unreadCount unread' : 'Inbox',
            ),
            const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person_rounded), label: 'Me'),
          ],
        ),
      ),
    );
  }
}
