// ABOUTME: Prepends a curated starter Classics list (ordered by archived loops
// ABOUTME: descending) to a new viewer's Home Classics feed before tutorials.

import 'dart:async';

import 'package:models/models.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/src/home_feed_result.dart';
import 'package:videos_repository/src/tutorial_feed_mixer.dart';

/// Composes a new account's curated starter Classics ahead of general Classics,
/// then delegates tutorial spacing for the non-starter classics that follow.
///
/// A successful list read is reused for the mixer's lifetime. A failed or slow
/// read falls back to general Classics and can be retried at a fresh opening.
/// Starter classics are ordered by archived loop count descending (preserving
/// curated list order on ties) without altering upstream pagination metadata.
class StarterClassicsFeedMixer {
  /// Creates a Home-scoped starter Classics composer.
  StarterClassicsFeedMixer({
    required bool Function() isEnabled,
    required Future<List<VideoEvent>> Function() loadStarterClassics,
    required bool Function(VideoEvent) isWatched,
    List<VideoEvent> Function(List<VideoEvent>)? filterVideos,
    TutorialFeedMixer? tutorialMixer,
  }) : _isEnabled = isEnabled,
       _loadStarterClassics = loadStarterClassics,
       _isWatched = isWatched,
       _filterVideos = filterVideos ?? _identity,
       _tutorialMixer = tutorialMixer;

  static List<VideoEvent> _identity(List<VideoEvent> videos) => videos;

  static final _validLoopString = RegExp(r'^(?:\d+|\d{1,3}(?:,\d{3})+)$');

  static int _archivedLoops(VideoEvent video) {
    final loops = video.originalLoops;
    if (loops != null && loops > 0) return loops;
    final tagLoops = video.rawTags['loops']?.trim();
    if (tagLoops != null && _validLoopString.hasMatch(tagLoops)) {
      final parsed = int.tryParse(tagLoops.replaceAll(',', ''));
      if (parsed != null && parsed > 0) return parsed;
    }
    return 0;
  }

  static List<VideoEvent> _orderByLoopsDescending(List<VideoEvent> videos) {
    final indexed =
        [
          for (var index = 0; index < videos.length; index++)
            (index: index, video: videos[index]),
        ]..sort((a, b) {
          final loopCompare = _archivedLoops(
            b.video,
          ).compareTo(_archivedLoops(a.video));
          if (loopCompare != 0) return loopCompare;
          return a.index.compareTo(b.index);
        });
    return [for (final entry in indexed) entry.video];
  }

  // Bound the extra wait for the optional curated list read so a stalled
  // request falls straight back to regular Classics.
  static const _starterReadBudget = Duration(seconds: 3);

  final bool Function() _isEnabled;
  final Future<List<VideoEvent>> Function() _loadStarterClassics;
  final bool Function(VideoEvent) _isWatched;
  final List<VideoEvent> Function(List<VideoEvent>) _filterVideos;
  final TutorialFeedMixer? _tutorialMixer;

  List<VideoEvent>? _loadedStarters;
  final Set<String> _starterKeys = {};
  Future<List<VideoEvent>>? _inFlightLoad;
  bool _starterReadFailed = false;

  /// Whether [video] belongs to the loaded curated starter Classics list.
  bool isStarterClassic(VideoEvent video) =>
      _starterKeys.contains(video.feedDedupKey);

  /// Prepends unwatched starter Classics and mixes tutorials into the tail.
  Future<HomeFeedResult> decorate(
    HomeFeedResult page, [
    List<VideoEvent> precedingVideos = const [],
  ]) async {
    final mix = await prepare(page, precedingVideos);
    return mix(precedingVideos);
  }

  /// Prepares starter Classics and optional tutorials once, composing against
  /// the caller's up-to-date playback prefix when the reads settle.
  Future<ClassicFeedPageMix> prepare(
    HomeFeedResult page,
    List<VideoEvent> precedingVideos,
  ) async {
    if (!_isEnabled()) return (_) => page;

    bool keepVideo(VideoEvent video) =>
        !isStarterClassic(video) || !_isWatched(video);

    final List<VideoEvent> starters;
    final ClassicFeedPageMix? tutorialMix;

    if (_loadedStarters == null && precedingVideos.isNotEmpty) {
      // Populate [_starterKeys] before tutorial spacing inspects a resumed
      // prefix that may already contain starter classics.
      starters = await _ensureStartersLoaded(retryFailed: false);
      tutorialMix = _tutorialMixer == null
          ? null
          : await _tutorialMixer.prepare(
              page,
              precedingVideos,
              keepVideo: keepVideo,
            );
    } else {
      final starterFuture = _ensureStartersLoaded(
        retryFailed: precedingVideos.isEmpty,
      );
      final tutorialFuture = _tutorialMixer?.prepare(
        page,
        precedingVideos,
        keepVideo: keepVideo,
      );
      starters = await starterFuture;
      tutorialMix = tutorialFuture != null ? await tutorialFuture : null;
    }

    HomeFeedResult mix(List<VideoEvent> latestPreceding) {
      if (!_isEnabled()) return page;

      final seen = <String>{
        for (final video in latestPreceding) video.feedDedupKey,
      };
      // A resumed general queue has already moved past the starter run.
      final freshStarters = latestPreceding.every(isStarterClassic)
          ? _filterVideos(starters)
                .where(
                  (video) =>
                      video.videoUrl != null &&
                      !_isWatched(video) &&
                      seen.add(video.feedDedupKey),
                )
                .toList()
          : const <VideoEvent>[];

      final precedingForTutorials = freshStarters.isEmpty
          ? latestPreceding
          : [...latestPreceding, ...freshStarters];

      final mixedTail = tutorialMix != null
          ? tutorialMix(precedingForTutorials)
          : page.withVideos(page.videos.where(keepVideo).toList());

      if (freshStarters.isEmpty) return mixedTail;

      final tail = [
        for (final video in mixedTail.videos)
          if (seen.add(video.feedDedupKey)) video,
      ];
      return mixedTail.withVideos([...freshStarters, ...tail]);
    }

    return mix;
  }

  Future<List<VideoEvent>> _ensureStartersLoaded({required bool retryFailed}) {
    final cached = _loadedStarters;
    if (cached != null) return Future.value(cached);

    final inFlight = _inFlightLoad;
    if (inFlight != null) return inFlight;

    if (_starterReadFailed && !retryFailed) return Future.value(const []);

    final load = _fetchAndCacheStarters();
    _inFlightLoad = load;
    return load.whenComplete(() {
      if (identical(_inFlightLoad, load)) _inFlightLoad = null;
    });
  }

  Future<List<VideoEvent>> _fetchAndCacheStarters() async {
    try {
      final loaded = await _loadStarterClassics().timeout(_starterReadBudget);
      final seenKeys = <String>{};
      final deduped = <VideoEvent>[
        for (final video in loaded)
          if (seenKeys.add(video.feedDedupKey)) video,
      ];
      final ordered = List<VideoEvent>.unmodifiable(
        _orderByLoopsDescending(deduped),
      );
      _loadedStarters = ordered;
      _starterReadFailed = false;
      _starterKeys
        ..clear()
        ..addAll(seenKeys);
      return ordered;
    } on Object catch (error, stackTrace) {
      _starterReadFailed = true;
      Log.warning(
        'Could not load starter Classics; keeping Classics',
        name: 'StarterClassicsFeedMixer',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }
}
