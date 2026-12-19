// ABOUTME: Decides whether a series can play as one video, and from which URL
// ABOUTME: each of its episodes streams when it does.

import 'package:models/models.dart';
import 'package:openvine/extensions/video_event_extensions.dart';

/// The URL an episode is streamed from when it is not on disk, or null when
/// it has none.
String? continuousEpisodeUrl(VideoEvent episode) =>
    episode.getOptimalVideoUrlForPlatform() ?? episode.videoUrl;

/// Whether [episodes] can play as one video: there is one to play, each has
/// somewhere to stream from, all have the same known shape, and none must be
/// warned about first.
///
/// One player runs straight through its clips, so an episode behind a content
/// warning would play before the viewer could choose to see it. It also shows
/// every clip at the first one's size, so a square episode in a vertical
/// series would be stretched. Such a series plays one episode at a time
/// instead, and so does one whose shapes are not all known.
bool canPlaySeriesContinuously(
  List<VideoEvent> episodes, {
  required bool Function(VideoEvent episode) isWarned,
}) {
  if (episodes.isEmpty) return false;
  final shape = _shapeOf(episodes.first);
  if (shape == null) return false;
  return episodes.every((episode) {
    final episodeShape = _shapeOf(episode);
    return episodeShape != null &&
        (episodeShape - shape).abs() <= _shapeTolerance &&
        continuousEpisodeUrl(episode) != null &&
        !isWarned(episode);
  });
}

/// How far two width-to-height ratios may differ and still be one shape, so
/// 720x1280 and 1080x1920 are, and an encoder's rounding does not count.
const _shapeTolerance = 0.02;

/// [episode]'s width over its height, or null when it does not say.
double? _shapeOf(VideoEvent episode) {
  final width = episode.width;
  final height = episode.height;
  if (width == null || height == null || width <= 0 || height <= 0) {
    return null;
  }
  return width / height;
}
