// ABOUTME: Hands the player of a series that plays as one video the clip each
// ABOUTME: episode plays from: the copy the feed saved, or its URL.

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/utils/continuous_series_playback.dart';

/// The clip [episode] plays from in a series playing as one video, or null
/// when it has nowhere to play from.
typedef ContinuousEpisodeClip = VideoClip? Function(VideoEvent episode);

/// Each episode's clip in a series playing as one video.
///
/// An episode the feed already saved plays from disk, any other from its URL.
/// Every clip ends where both its picture and its sound end, so the next
/// episode starts right after it with no gap in the sound, and no later than
/// the feed would cut the episode off.
final continuousEpisodeClipProvider = Provider<ContinuousEpisodeClip>((ref) {
  final cache = ref.watch(mediaCacheProvider);
  return (episode) {
    final cached = cache.getCachedFileSync(episode.id);
    if (cached != null) {
      return VideoClip.file(
        cached.path,
        end: AppConstants.maxFeedPlaybackDuration,
        trimToCommonTrackEnd: true,
      );
    }
    final url = continuousEpisodeUrl(episode);
    if (url == null) return null;
    return VideoClip.network(
      url,
      end: AppConstants.maxFeedPlaybackDuration,
      trimToCommonTrackEnd: true,
    );
  };
});
