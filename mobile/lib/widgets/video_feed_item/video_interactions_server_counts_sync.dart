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

    final nextLikes = liveLikeCountSeed(widget.video);
    final nextComments = liveCommentCountSeed(widget.video);
    final nextReposts = liveRepostCountSeed(widget.video);

    if (nextLikes == liveLikeCountSeed(oldWidget.video) &&
        nextComments == liveCommentCountSeed(oldWidget.video) &&
        nextReposts == liveRepostCountSeed(oldWidget.video)) {
      return;
    }

    if (nextLikes == null && nextComments == null && nextReposts == null) {
      return;
    }

    context.read<VideoInteractionsBloc>().add(
      VideoInteractionsServerCountsSynced(
        likeCount: nextLikes,
        commentCount: nextComments,
        repostCount: nextReposts,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
