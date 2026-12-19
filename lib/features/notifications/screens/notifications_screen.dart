import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format/formatters.dart';
import '../../../core/theme/ileny_theme.dart';
import '../../../core/widgets/paginated_list_view.dart';
import '../data/notification_models.dart';
import '../data/notification_repository.dart';
import '../state/notifications_state.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.embedded = false});

  /// True inside the Inbox tab, which brings its own app bar.
  final bool embedded;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _listKey = GlobalKey<PaginatedListViewState<NotificationResponse>>();

  Future<void> _markRead(NotificationResponse notification) async {
    if (notification.isRead) return;
    final repository = context.read<NotificationRepository>();
    try {
      await repository.markRead(notification.id);
      _listKey.currentState?.refresh();
      if (mounted) context.read<NotificationsState>().refreshNow();
    } catch (_) {
      // Marking read is a low-stakes action — a failed tap just leaves the
      // item unread, no need to surface an error dialog for it.
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.read<NotificationRepository>();

    final c = context.il;
    final list = PaginatedListView<NotificationResponse>(
        key: _listKey,
        emptyMessage: 'No notifications yet.',
        fetchPage: (page, size) => repository.list(page: page, size: size),
        itemBuilder: (context, notification) {
          // Design "Inbox": a copper dot for unread (with the word, for screen readers), a line
          // between rows, the time on the right.
          return InkWell(
            onTap: () => _markRead(notification),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7, right: 12),
                    child: StatusDot(notification.isRead ? IlenyStatus.waiting : IlenyStatus.attention),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notification.title,
                          semanticsLabel: notification.isRead ? notification.title : 'Unread: ${notification.title}',
                          style: TextStyle(
                            fontSize: 15,
                            color: c.ink,
                            fontWeight: notification.isRead ? FontWeight.w400 : FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(notification.message, style: TextStyle(fontSize: 14, color: c.inkMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(formatMoment(notification.createdAt), style: tabular.copyWith(fontSize: 13, color: c.inkMuted)),
                ],
              ),
            ),
          );
        },
      );

    if (widget.embedded) return list;
    return Scaffold(appBar: AppBar(title: const Text('Notifications')), body: list);
  }
}
