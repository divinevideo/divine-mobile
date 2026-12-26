// ABOUTME: Mobile-first channel list inside Messages, grouped by community.
// ABOUTME: Shows public-room context and clear full-row conversation targets.

import 'package:concord_repository/concord_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/chat/chat_cubit.dart';
import 'package:openvine/features/chat/public_room_notice.dart';
import 'package:openvine/features/chat/room_activity_tile.dart';
import 'package:openvine/l10n/l10n.dart';

class RoomsView extends StatelessWidget {
  const RoomsView({
    required this.communities,
    required this.onRoomSelected,
    this.activity = const {},
    this.channelIdFor,
    this.onRetry,
    this.isTest = true,
    this.onNoticeDismissed,
    super.key,
  });

  final bool isTest;

  /// Closes the public-room notice. Null once it was closed, which hides it.
  final VoidCallback? onNoticeDismissed;
  final List<ChatCommunity> communities;
  final Map<String, RoomActivitySummary> activity;
  final String Function(String communityId, String channelId)? channelIdFor;
  final VoidCallback? onRetry;
  final void Function(String communityId, String channelId) onRoomSelected;

  @override
  Widget build(BuildContext context) => Material(
    // The inbox paints a colored box above its ancestor Material. Keep the
    // channel rows on their own Material so their ink remains visible.
    type: MaterialType.transparency,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: const PageStorageKey('messages-rooms'),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (onNoticeDismissed case final onDismissed?)
              PublicRoomNotice(isTest: isTest, onDismissed: onDismissed),
            for (final community in communities) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                child: Semantics(
                  header: true,
                  child: Text(
                    community.name,
                    style: VineTheme.titleLargeFont(
                      color: context.vineColors.primaryText,
                    ),
                  ),
                ),
              ),
              if (isTest)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    context.l10n.messagesPublicTestRooms,
                    style: VineTheme.bodySmallFont(
                      color: context.vineColors.onSurfaceMuted,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              for (final channel in community.channels)
                RoomActivityTile(
                  title: community.channelName(channel),
                  activity:
                      activity[channelIdFor?.call(community.id, channel) ??
                          channel],
                  onRetry: onRetry,
                  onTap: () => onRoomSelected(community.id, channel),
                ),
            ],
            if (communities.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(context.l10n.messagesNoRooms),
              ),
          ],
        ),
      ),
    ),
  );
}
