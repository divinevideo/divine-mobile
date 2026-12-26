import 'package:models/models.dart';
import 'package:videos_repository/videos_repository.dart';

/// A [VideoVisibilityPolicy] from the rules a test is about.
///
/// [hides] stands for any viewer setting that hides a video, [hidesShape] for
/// the one that applies to feeds only, and [warns] for the labels a shown
/// video's overlay names.
VideoVisibilityPolicy testVisibilityPolicy({
  BlockedVideoFilter? blocks,
  VideoContentFilter? hides,
  VideoContentFilter? hidesShape,
  List<String> Function(VideoEvent video)? warns,
}) => VideoVisibilityPolicy(
  isAuthorBlocked: blocks,
  resolveLabels: (video) => (
    hide: hides?.call(video) ?? false,
    warnLabels: warns?.call(video) ?? const [],
  ),
  isShapeHidden: hidesShape,
);
