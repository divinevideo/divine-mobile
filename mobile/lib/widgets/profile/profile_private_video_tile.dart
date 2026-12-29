// ABOUTME: Tile of a video only its owner sees, among their other videos.
// ABOUTME: Carries a lock and opens the video, where it can be made public.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/owner_media_thumbnail.dart';
import 'package:openvine/widgets/profile/profile_tile_badges.dart';
import 'package:unified_logger/unified_logger.dart';

class ProfilePrivateVideoTile extends StatelessWidget {
  const ProfilePrivateVideoTile({
    required this.entry,
    required this.index,
    this.isPinned = false,
    super.key,
  });

  final PrivateVideo entry;

  /// Zero-based position in the grid, for the label and the identifier.
  final int index;

  /// The creator pinned this video before hiding it.
  final bool isPinned;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Everything a hidden video offers is on its page, so a long press, which
    // opens the options of the other tiles, leads there too.
    void open() => runDetached(
      PrivateVideoRouteData(
        dTag: entry.video.stableId,
        $extra: entry,
      ).push<void>(context),
      'open private video',
      logName: 'ProfilePrivateVideoTile',
      category: LogCategory.ui,
    );
    return Semantics(
      identifier: SemanticIds.videoThumbnail(index),
      label: l10n.profileVideoThumbnailLabel(index + 1),
      value: [
        if (isPinned) l10n.profileVideoPinnedValue,
        l10n.profilePrivateLabel,
      ].join(', '),
      button: true,
      onTap: open,
      child: GestureDetector(
        excludeFromSemantics: true,
        onTap: open,
        onLongPress: open,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            fit: StackFit.expand,
            children: [
              OwnerMediaThumbnail(video: entry.video),
              ProfileTileBadges(
                hasScrim: true,
                icons: [
                  if (isPinned) DivineIconName.pushPin,
                  DivineIconName.lockSimple,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
