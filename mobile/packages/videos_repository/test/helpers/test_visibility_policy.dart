import 'package:models/models.dart';
import 'package:videos_repository/videos_repository.dart';

/// A [VideoVisibilityPolicy] from the rules a test is about.
///
/// [canUnblock] names the accounts in [blocks] that the viewer blocked.
/// [hides] stands for any viewer setting that hides a video, [hidesSource]
/// for the source settings such as "verified only", [hidesShape] for the one
/// that applies to feeds only, and [warns] for the labels a shown video's
/// overlay names.
VideoVisibilityPolicy testVisibilityPolicy({
  BlockedVideoFilter? blocks,
  BlockedVideoFilter? canUnblock,
  VideoContentFilter? hides,
  VideoContentFilter? hidesSource,
  VideoContentFilter? hidesShape,
  List<String> Function(VideoEvent video)? warns,
}) => VideoVisibilityPolicy(
  isAuthorBlocked: blocks,
  canUnblock: canUnblock,
  isSourceHidden: hidesSource,
  resolveLabels: (video) => (
    hide: hides?.call(video) ?? false,
    warnLabels: warns?.call(video) ?? const [],
  ),
  isShapeHidden: hidesShape,
);
