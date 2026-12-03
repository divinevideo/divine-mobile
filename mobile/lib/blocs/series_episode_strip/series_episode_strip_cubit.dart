// ABOUTME: Lays out a series' episode strip: one slot per episode in the
// ABOUTME: creator's order, which ones were watched, which plays and which are new.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/utils/list_video_order.dart';

part 'series_episode_strip_state.dart';

/// Looks up when a video was last watched, or null when it never was.
typedef LastSeenLookup = DateTime? Function(String videoId);

/// Maps the player's videos onto the episodes of a series.
///
/// Every episode keeps its number, so one that has not loaded leaves a gap.
/// An episode is new when it is not watched and came out after the latest
/// time the viewer watched any episode of the series, as that stood when the
/// series opened. Nothing is new for a viewer who has never watched it.
class SeriesEpisodeStripCubit extends Cubit<SeriesEpisodeStripState> {
  /// Creates a [SeriesEpisodeStripCubit].
  SeriesEpisodeStripCubit({required LastSeenLookup lastSeenAt})
    : _lastSeenAt = lastSeenAt,
      super(const SeriesEpisodeStripState());

  final LastSeenLookup _lastSeenAt;

  /// Updates the strip for the episodes of [series] and the player's
  /// [videos], with the one at [currentIndex] playing.
  void playerChanged({
    required CuratedList series,
    required List<VideoEvent> videos,
    required int currentIndex,
  }) {
    final seenWhenOpened = {
      ...state.seenWhenOpened,
      for (final video in videos)
        if (!state.seenWhenOpened.containsKey(video.id))
          video.id: _lastSeenAt(video.id),
    };
    final lastVisit = _latest(seenWhenOpened.values);

    final slots = <SeriesEpisodeSlot>[];
    for (final (index, address) in series.seriesEpisodes.indexed) {
      final playerIndex = ListVideoOrder.indexOfReference(address, videos);
      if (playerIndex < 0) {
        slots.add(
          SeriesEpisodeSlot(
            number: index + 1,
            progress: SeriesEpisodeProgress.unwatched,
          ),
        );
        continue;
      }
      final video = videos[playerIndex];
      final progress = playerIndex == currentIndex
          ? SeriesEpisodeProgress.playing
          : _lastSeenAt(video.id) != null
          ? SeriesEpisodeProgress.watched
          : SeriesEpisodeProgress.unwatched;
      slots.add(
        SeriesEpisodeSlot(
          number: index + 1,
          video: video,
          playerIndex: playerIndex,
          progress: progress,
          isNew:
              progress == SeriesEpisodeProgress.unwatched &&
              lastVisit != null &&
              _publishedAt(video).isAfter(lastVisit),
        ),
      );
    }

    emit(SeriesEpisodeStripState(slots: slots, seenWhenOpened: seenWhenOpened));
  }

  static DateTime? _latest(Iterable<DateTime?> times) {
    DateTime? latest;
    for (final time in times) {
      if (time != null && (latest == null || time.isAfter(latest))) {
        latest = time;
      }
    }
    return latest;
  }

  /// When [video] first came out: its `published_at`, which an edit keeps,
  /// or else the event's own time.
  static DateTime _publishedAt(VideoEvent video) {
    final seconds = int.tryParse(video.publishedAt ?? '') ?? video.createdAt;
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
  }
}
