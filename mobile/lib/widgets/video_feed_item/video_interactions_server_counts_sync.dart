// ABOUTME: Pushes hydrated server interaction counts into VideoInteractionsBloc.
// ABOUTME: Keeps an already-mounted bloc in sync when VideoEvent updates later.

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';

/// Bridges updated [VideoEvent] count seeds into the mounted
/// [VideoInteractionsBloc] without recreating the bloc or dropping in-flight
/// toggles.
class VideoInteractionsServerCountsSync extends StatefulWidget {
  /// Creates a sync wrapper around [child] for [video].
  const VideoInteractionsServerCountsSync({
    required this.video,
    required this.child,
    super.key,
  });

  /// The latest [VideoEvent] snapshot for this player item.
  final VideoEvent video;

  /// Descendant subtree inside the [VideoInteractionsBloc] provider.
  final Widget child;

  @override
  State<VideoInteractionsServerCountsSync> createState() =>
      _VideoInteractionsServerCountsSyncState();
}

class _VideoInteractionsServerCountsSyncState
    extends State<VideoInteractionsServerCountsSync> {
  @override
  void didUpdateWidget(covariant VideoInteractionsServerCountsSync oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.video.id != widget.video.id ||
        identical(oldWidget.video, widget.video)) {
      return;
    }

    // Only a count that changed is sent. The bloc keeps the higher value, so
    // repeating an old one would undo a comment deleted in the sheet.
    int? changed(int? Function(VideoEvent) seedOf) {
      final next = seedOf(widget.video);
      return next == seedOf(oldWidget.video) ? null : next;
    }

    final likes = changed(liveLikeCountSeed);
    final comments = changed(liveCommentCountSeed);
    final reposts = changed(liveRepostCountSeed);
    if (likes == null && comments == null && reposts == null) return;

    context.read<VideoInteractionsBloc>().add(
      VideoInteractionsServerCountsSynced(
        likeCount: likes,
        commentCount: comments,
        repostCount: reposts,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
