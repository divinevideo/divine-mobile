// ABOUTME: Finds the videos someone posted since the viewer's last visit to
// ABOUTME: their profile that the viewer has not watched yet.

import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/repositories/profile_visits_repository.dart';
import 'package:videos_repository/videos_repository.dart';

part 'new_profile_videos_state.dart';

/// When the viewer last watched a video, or null when they never did.
typedef VideoLastSeenAt = DateTime? Function(String videoId);

/// Cubit behind the profile card's "new videos" row.
class NewProfileVideosCubit extends Cubit<NewProfileVideosState>
    with CloseGuardedEmit<NewProfileVideosState> {
  /// Creates the cubit for the videos of [profilePubkey].
  ///
  /// [playingVideoId] is the video under the card, which the viewer is
  /// already watching and is never counted as new.
  NewProfileVideosCubit({
    required ProfileVisitsRepository visitsRepository,
    required VideosRepository videosRepository,
    required Future<void> Function() loadWatchHistory,
    required VideoLastSeenAt lastSeenAt,
    required this.profilePubkey,
    this.playingVideoId,
  }) : _visitsRepository = visitsRepository,
       _videosRepository = videosRepository,
       _loadWatchHistory = loadWatchHistory,
       _lastSeenAt = lastSeenAt,
       super(const NewProfileVideosState());

  /// Most recent videos looked at, and so the most the row can count.
  static const int maxVideos = 50;

  final ProfileVisitsRepository _visitsRepository;
  final VideosRepository _videosRepository;
  final Future<void> Function() _loadWatchHistory;
  final VideoLastSeenAt _lastSeenAt;

  /// Hex pubkey of the person whose videos are looked for.
  final String profilePubkey;

  /// Which [load] is the latest. Not state: it only lets a later load
  /// silence an earlier one still running, which nothing renders.
  var _latestLoad = 0;

  /// Event id of the video under the card.
  final String? playingVideoId;

  /// Looks for new videos.
  ///
  /// Finds nothing for someone never visited: there is no visit to count
  /// from. A failed read leaves the row as it was, since the card works
  /// without it.
  ///
  /// A later call takes over: an earlier one still running stops, so its
  /// answer, read before the relays connected, cannot replace a fuller one.
  Future<void> load() async {
    final thisLoad = ++_latestLoad;
    bool superseded() => isClosed || thisLoad != _latestLoad;
    try {
      final lastVisit = await _visitsRepository.lastVisit(profilePubkey);
      if (lastVisit == null || superseded()) return;
      await _loadWatchHistory();
      if (superseded()) return;

      DateTime? caughtUpAt;
      await for (final videos in _videosRepository.watchVideosByAuthors(
        authorPubkeys: [profilePubkey],
        limit: maxVideos,
      )) {
        if (superseded()) return;
        caughtUpAt = _caughtUpAt(lastVisit, videos);
        emitIfOpen(_newSince(caughtUpAt ?? lastVisit, videos));
      }
      if (caughtUpAt == null || superseded()) return;
      await _visitsRepository.recordVisit(profilePubkey, at: caughtUpAt);
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
    }
  }

  NewProfileVideosState _newSince(DateTime since, List<VideoEvent> videos) =>
      NewProfileVideosState(
        since: since,
        videos: [
          for (final video in _postedAfter(since, videos))
            if (_lastSeenAt(video.id) == null) video,
        ],
      );

  /// The last moment the viewer had watched everything posted since
  /// [lastVisit], or null when there was none.
  ///
  /// Watching all the new videos counts as a visit, wherever they were
  /// watched. Watching some does not, so the rest stay new.
  DateTime? _caughtUpAt(DateTime lastVisit, List<VideoEvent> videos) {
    DateTime? latestWatch;
    final unwatched = <VideoEvent>[];
    for (final video in _postedAfter(lastVisit, videos)) {
      final seenAt = _lastSeenAt(video.id);
      if (seenAt == null) {
        unwatched.add(video);
      } else if (latestWatch == null || seenAt.isAfter(latestWatch)) {
        latestWatch = seenAt;
      }
    }
    if (latestWatch == null) return null;
    final leftSomeUnwatched = unwatched.any(
      (video) => !_postedAt(video).isAfter(latestWatch!),
    );
    return leftSomeUnwatched ? null : latestWatch;
  }

  Iterable<VideoEvent> _postedAfter(DateTime since, List<VideoEvent> videos) =>
      videos.where(
        (video) =>
            video.id != playingVideoId && _postedAt(video).isAfter(since),
      );

  /// When [video] was first published: an edit keeps that date, so editing an
  /// old video does not make it new.
  static DateTime _postedAt(VideoEvent video) =>
      DateTime.fromMillisecondsSinceEpoch(video.createdAt * 1000);
}
