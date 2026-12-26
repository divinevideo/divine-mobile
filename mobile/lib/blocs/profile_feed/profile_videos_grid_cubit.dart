// ABOUTME: Projects a profile feed into the published tiles shown beside uploads.
// ABOUTME: A relay can deliver a video before its upload tile disappears.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:models/models.dart';

/// Holds the published videos to display below the active upload tiles.
/// The full profile feed stays intact for paging and playback.
class ProfileVideosGridCubit extends Cubit<List<VideoEvent>> {
  ProfileVideosGridCubit({DateTime Function() now = DateTime.now})
    : _now = now,
      super(const []);

  // The grid historically matched while the age in whole minutes was <= 5.
  static const _matchWindow = Duration(minutes: 6);

  final DateTime Function() _now;
  Timer? _expiry;

  /// Called when the feed or active upload list changes, never for progress.
  void update(List<VideoEvent> videos, Iterable<String?> uploadTitles) {
    _expiry?.cancel();
    final unmatched = uploadTitles.toSet();
    if (unmatched.isEmpty || videos.isEmpty) {
      emit(videos);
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
        if (!isClosed) update(videos, uploadTitles);
      });
    }
    emit(visible);
  }

  @override
  Future<void> close() {
    _expiry?.cancel();
    return super.close();
  }
}
