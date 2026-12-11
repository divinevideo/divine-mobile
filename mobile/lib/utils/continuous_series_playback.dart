// ABOUTME: Decides whether a series can play as one video, and from which URL
// ABOUTME: each of its episodes streams when it does.

import 'package:models/models.dart';
import 'package:openvine/extensions/video_event_extensions.dart';

/// The URL an episode is streamed from when it is not on disk, or null when
/// it has none.
String? continuousEpisodeUrl(VideoEvent episode) =>
    episode.getOptimalVideoUrlForPlatform() ?? episode.videoUrl;

/// Whether [episodes] can play as one video: there is one to play, each has
/// somewhere to stream from, and none must be warned about first.
///
/// One player runs straight through its clips, so an episode behind a content
/// warning would play before the viewer could choose to see it. Such a series
/// plays one episode at a time instead.
bool canPlaySeriesContinuously(
  List<VideoEvent> episodes, {
  required bool Function(VideoEvent episode) isWarned,
}) =>
    episodes.isNotEmpty &&
    episodes.every(
      (episode) => continuousEpisodeUrl(episode) != null && !isWarned(episode),
    );
