import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/roles.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/paginated_list_view.dart';
import '../../auth/state/auth_state.dart';
import '../data/announcement_models.dart';
import '../data/announcement_repository.dart';
import 'announcement_detail_screen.dart';
import 'create_announcement_screen.dart';

/// Read-only for everyone; authoring (create/publish) is Tier B, role-gated
/// to HR Manager/Org Admin, as of Phase 4.
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key, this.embedded = false});

  /// True inside the Inbox tab, which brings its own app bar; "New announcement" then sits
  /// in a button at the foot of the list instead of the app bar.
  final bool embedded;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  final _listKey = GlobalKey<PaginatedListViewState<AnnouncementResponse>>();

  Future<void> _openCreate() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreateAnnouncementScreen()),
    );
    if (created == true) _listKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.read<AnnouncementRepository>();
    final isManager = context.watch<AuthState>().hasAnyPermission(kAnnouncementAuthorPermissions);

    return Scaffold(
      floatingActionButton: widget.embedded && isManager
          ? FloatingActionButton.extended(
              onPressed: _openCreate,
              icon: const Icon(Icons.add),
              label: const Text('New announcement'),
            )
          : null,
      appBar: widget.embedded ? null : AppBar(
        title: const Text('Announcements'),
        actions: [
          if (isManager)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'New announcement',
              onPressed: _openCreate,
            ),
        ],
      ),
      body: PaginatedListView<AnnouncementResponse>(
        key: _listKey,
        emptyMessage: 'No announcements yet.',
        fetchPage: (page, size) => repository.listPublished(page: page, size: size),
        itemBuilder: (context, announcement) {
          final poll = announcement.poll;
          return ListTile(
            leading: Icon(
              poll == null ? Icons.campaign_outlined : Icons.bar_chart_rounded,
              color: context.palette.textMuted,
            ),
            title: Text(
              announcement.title,
              style: TextStyle(color: context.palette.textHeading, fontWeight: FontWeight.w500),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  announcement.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                // Polls are answered on the detail screen, not from the row — a
                // ballot inside a tappable row would swallow the tap. This just
                // says there is something waiting, and whether it still is.
                if (poll != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      poll.closed
                          ? 'Poll · closed'
                          : poll.hasVoted
                          ? "Poll · you've voted"
                          : poll.canVote
                          ? 'Poll · awaiting your vote'
                          : 'Poll · not open to you',
                      style: TextStyle(
                        color: context.palette.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AnnouncementDetailScreen(announcement: announcement),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
