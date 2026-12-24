import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../announcements/screens/announcements_screen.dart';
import '../notifications/screens/notifications_screen.dart';
import '../notifications/state/notifications_state.dart';

/// The design's Inbox tab: notifications and announcements in one place, as two tabs under one
/// title. Each list is the screen it always was, shown without its own app bar.
class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationsState>().unreadCount;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Inbox'),
          bottom: TabBar(
            tabs: [
              Tab(text: unread > 0 ? 'Notifications ($unread)' : 'Notifications'),
              const Tab(text: 'Announcements'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            NotificationsScreen(embedded: true),
            AnnouncementsScreen(embedded: true),
          ],
        ),
      ),
    );
  }
}
