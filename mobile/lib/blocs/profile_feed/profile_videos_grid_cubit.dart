// ABOUTME: Projects a profile feed into the published tiles shown beside uploads.
// ABOUTME: A relay can deliver a video before its upload tile disappears.
// ABOUTME: The owner's hidden videos keep their place among the public ones.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:models/models.dart';

/// Holds the videos to display below the active upload tiles: the published
/// ones and, for their owner, the hidden ones.
/// The full profile feed stays intact for paging and playback.
class ProfileVideosGridCubit extends Cubit<List<VideoEvent>> {
  ProfileVideosGridCubit({DateTime Function() now = DateTime.now})
    : _now = now,
      super(const []);

  // The grid historically matched while the age in whole minutes was <= 5.
  static const _matchWindow = Duration(minutes: 6);

  final DateTime Function() _now;
  Timer? _expiry;

  /// Called when the feed, the active upload list or the [hidden] videos
  /// change, never for progress.
  ///
  /// [pinnedCoordinates] and [hasMoreVideos] describe the feed and only matter
  /// for placing [hidden].
  void update(
    List<VideoEvent> videos,
    Iterable<String?> uploadTitles, {
    List<VideoEvent> hidden = const [],
    List<String> pinnedCoordinates = const [],
    bool hasMoreVideos = false,
  }) {
    _expiry?.cancel();
    void show(List<VideoEvent> published) => emit(
      hidden.isEmpty
          ? published
          : _withHidden(published, hidden, pinnedCoordinates, hasMoreVideos),
    );
    final unmatched = uploadTitles.toSet();
    if (unmatched.isEmpty || videos.isEmpty) {
      show(videos);
      return;
    }

    final now = _now().millisecondsSinceEpoch;
    final visible = <VideoEvent>[];
    int? nextExpiry;
    for (final video in videos) {
      final title = video.title;
      if (unmatched.contains(title)) {
        final expiry =
            video.createdAt * Duration.millisecondsPerSecond +
            _matchWindow.inMilliseconds;
        if (expiry > now) {
          // Keep other published videos with the same title. Untitled
          // drafts have no title to consume, matching the previous grid.
          if (title != null) unmatched.remove(title);
          if (nextExpiry == null || expiry < nextExpiry) nextExpiry = expiry;
          continue;
        }
      }
      visible.add(video);
    }

    // A stalled upload must not keep a matching video hidden indefinitely.
    if (nextExpiry != null) {
      _expiry = Timer(Duration(milliseconds: nextExpiry - now), () {
        if (isClosed) return;
        update(
          videos,
          uploadTitles,
          hidden: hidden,
          pinnedCoordinates: pinnedCoordinates,
          hasMoreVideos: hasMoreVideos,
        );
      });
    }
    show(visible);
  }

  /// Puts each of [hidden] where it stood while it was public: at its pin, or
  /// by date among [published].
  ///
  /// While the feed goes on, a hidden video older than the last loaded one
  /// waits for the page it belongs to, instead of moving once that arrives.
  static List<VideoEvent> _withHidden(
    List<VideoEvent> published,
    List<VideoEvent> hidden,
    List<String> pinnedCoordinates,
    bool hasMoreVideos,
  ) {
    final hiddenKeys = {for (final video in hidden) video.feedDedupKey};
    int pinOf(VideoEvent video) {
      final coordinate = video.divineAddress;
      return coordinate == null ? -1 : pinnedCoordinates.indexOf(coordinate);
    }

    final pinned = <VideoEvent>[];
    final public = <VideoEvent>[];
    for (final video in published) {
      // A feed read before the video was hidden still holds it.
      if (hiddenKeys.contains(video.feedDedupKey)) continue;
      (pinOf(video) >= 0 ? pinned : public).add(video);
    }
    final private = <VideoEvent>[];
    for (final video in hidden) {
      if (pinOf(video) >= 0) {
        pinned.add(video);
      } else if (!hasMoreVideos ||
          public.isEmpty ||
          video.createdAt >= public.last.createdAt) {
        private.add(video);
      }
    }
    pinned.sort((a, b) => pinOf(a).compareTo(pinOf(b)));
    private.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final placed = [...pinned];
    var next = 0;
    for (final video in public) {
      while (next < private.length &&
          private[next].createdAt > video.createdAt) {
        placed.add(private[next++]);
      }
      placed.add(video);
    }
    return placed..addAll(private.skip(next));
  }

  @override
  Future<void> close() {
    _expiry?.cancel();
    return super.close();
  }
}
