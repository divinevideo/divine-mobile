// ABOUTME: Lays out a series' episode strip: one slot per episode in the
// ABOUTME: creator's order, which ones were watched, which plays and which are new.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/list_video_order.dart';

part 'series_episode_strip_state.dart';

/// Looks up when a video was last watched, or null when it never was.
typedef LastSeenLookup = DateTime? Function(String videoId);

/// Remembers which series already offered to start from the first episode:
/// whether one with a given id did, and recording that it now has.
typedef SeriesStartNudges = ({
  bool Function(String seriesId) wasShown,
  Future<void> Function(String seriesId) markShown,
});

/// Maps the player's videos onto the episodes of a series.
///
/// Every episode keeps its number, so one that has not loaded leaves a gap.
/// An episode is new when it is not watched and came out after the latest
/// time the viewer watched any episode of the series, as that stood when the
/// series opened. Nothing is new for a viewer who has never watched it.
///
/// Given [startNudges], it offers once per series to start from the first
/// episode, when the series opens on a later one and no earlier episode was
/// watched. The offer stays up for [startNudgeDuration], until the viewer
/// leaves that episode, or until [dismissStartNudge].
class SeriesEpisodeStripCubit extends Cubit<SeriesEpisodeStripState>
    with CloseGuardedEmit<SeriesEpisodeStripState> {
  /// Creates a [SeriesEpisodeStripCubit].
  SeriesEpisodeStripCubit({
    required LastSeenLookup lastSeenAt,
    SeriesStartNudges? startNudges,
    this.startNudgeDuration = defaultStartNudgeDuration,
  }) : _lastSeenAt = lastSeenAt,
       _startNudges = startNudges,
       super(const SeriesEpisodeStripState());

  /// How long the offer to start from the first episode stays up.
  static const defaultStartNudgeDuration = Duration(seconds: 8);

  final LastSeenLookup _lastSeenAt;
  final SeriesStartNudges? _startNudges;

  /// How long the offer to start from the first episode stays up.
  final Duration startNudgeDuration;

  Timer? _startNudgeTimer;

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

    var startNudgeEpisode = state.startNudgeEpisode;
    var startNudgeDecided = state.startNudgeDecided;
    var landingEpisode = state.landingEpisode;
    final current = slots.indexWhere(
      (slot) => slot.progress == SeriesEpisodeProgress.playing,
    );
    if (!startNudgeDecided && current >= 0) {
      final currentNumber = slots[current].number;
      landingEpisode ??= currentNumber;
      if (currentNumber != landingEpisode) {
        // Viewer left the landing episode before episode 1 arrived.
        startNudgeDecided = true;
      } else if (!_canOfferStart(series, slots, current, seenWhenOpened)) {
        startNudgeDecided = true;
      } else if (slots.first.playerIndex != null) {
        startNudgeDecided = true;
        startNudgeEpisode = currentNumber;
        _rememberStartNudge(series);
      }
    } else if (startNudgeEpisode != null &&
        (current < 0 || slots[current].number != startNudgeEpisode)) {
      startNudgeEpisode = null;
      _startNudgeTimer?.cancel();
    }

    emit(
      SeriesEpisodeStripState(
        slots: slots,
        seenWhenOpened: seenWhenOpened,
        startNudgeEpisode: startNudgeEpisode,
        startNudgeDecided: startNudgeDecided,
        landingEpisode: landingEpisode,
      ),
    );
  }

  /// Takes down the offer to start from the first episode, or gives it up
  /// when it is not up yet, as when the viewer opens the episodes sheet
  /// before the first episode has loaded: an offer made under the sheet
  /// would be used up unseen.
  void dismissStartNudge() {
    _startNudgeTimer?.cancel();
    if (state.startNudgeDecided && state.startNudgeEpisode == null) return;
    emitIfOpen(
      SeriesEpisodeStripState(
        slots: state.slots,
        seenWhenOpened: state.seenWhenOpened,
        startNudgeDecided: true,
        landingEpisode: state.landingEpisode,
      ),
    );
  }

  @override
  Future<void> close() {
    _startNudgeTimer?.cancel();
    return super.close();
  }

  /// Whether the viewer at [current] is eligible for the start nudge: past the
  /// first episode, no earlier episode watched, and no offer made for [series]
  /// before. Does not check whether episode 1 has loaded yet.
  bool _canOfferStart(
    CuratedList series,
    List<SeriesEpisodeSlot> slots,
    int current,
    Map<String, DateTime?> seenWhenOpened,
  ) {
    final startNudges = _startNudges;
    if (startNudges == null || current == 0) return false;
    for (final slot in slots.take(current)) {
      final video = slot.video;
      if (video != null && seenWhenOpened[video.id] != null) return false;
    }
    return !startNudges.wasShown(series.authorScopedId);
  }

  void _rememberStartNudge(CuratedList series) {
    _startNudgeTimer = Timer(startNudgeDuration, dismissStartNudge);
    runDetached(
      _startNudges!.markShown(series.authorScopedId),
      'remember the series start nudge',
      logName: 'SeriesEpisodeStripCubit',
      category: LogCategory.ui,
    );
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
