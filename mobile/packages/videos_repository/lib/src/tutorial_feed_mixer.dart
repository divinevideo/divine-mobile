// ABOUTME: Adds filtered tutorials to a new viewer's Classics feed pages.

import 'package:models/models.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/src/home_feed_result.dart';

/// Composes a prepared page after the owner has read the live playback prefix.
typedef ClassicFeedPageMix =
    HomeFeedResult Function(List<VideoEvent> preceding);

/// Prepares a Classics page once, without freezing its playback prefix.
typedef ClassicFeedPageDecorator =
    Future<ClassicFeedPageMix> Function(
      HomeFeedResult page,
      List<VideoEvent> precedingVideos,
    );

/// Mixes tutorials without changing the Classics source or its pagination.
///
/// The owner supplies current enrollment and filtered, unwatched tutorials.
/// Retained videos are used for spacing and logical deduplication, including
/// when an adaptive session replaces only its unplayed tail.
class TutorialFeedMixer {
  /// Creates a Home-scoped mixer using the current account's policy.
  const TutorialFeedMixer({
    required bool Function() isEnabled,
    required bool Function(VideoEvent) isTutorial,
    required Future<List<VideoEvent>> Function() loadTutorials,
    bool Function(VideoEvent)? isStarterClassic,
    List<VideoEvent> Function(List<VideoEvent>)? filterVideos,
  }) : _isEnabled = isEnabled,
       _isTutorial = isTutorial,
       _isStarterClassic = isStarterClassic ?? _never,
       _loadTutorials = loadTutorials,
       _filterVideos = filterVideos ?? _identity;

  static List<VideoEvent> _identity(List<VideoEvent> videos) => videos;
  static bool _never(VideoEvent _) => false;

  static const _classicsPerTutorial = 5;

  // Classics is ready by this point. Bound the extra wait for the optional
  // author read, which may itself make several requests to hydrate stats.
  static const _tutorialReadBudget = Duration(seconds: 3);
  final List<VideoEvent> Function(List<VideoEvent>) _filterVideos;
  final bool Function() _isEnabled;
  final bool Function(VideoEvent) _isTutorial;
  final bool Function(VideoEvent) _isStarterClassic;
  final Future<List<VideoEvent>> Function() _loadTutorials;

  /// Inserts one tutorial after every five classics, preserving page metadata.
  Future<HomeFeedResult> decorate(
    HomeFeedResult page, [
    List<VideoEvent> precedingVideos = const [],
  ]) async {
    final mix = await prepare(page, precedingVideos);
    return mix(precedingVideos);
  }

  /// Loads optional tutorials once. The caller supplies the up-to-date prefix
  /// when composing the page, which may have changed while the read ran.
  /// [keepVideo] is evaluated at composition time before spacing tutorials.
  Future<ClassicFeedPageMix> prepare(
    HomeFeedResult page,
    List<VideoEvent> precedingVideos, {
    bool Function(VideoEvent)? keepVideo,
  }) async {
    HomeFeedResult currentPage() => keepVideo == null
        ? page
        : page.withVideos(page.videos.where(keepVideo).toList());

    if (!_isEnabled() ||
        page.videos.isEmpty ||
        _classicsSinceTutorial(precedingVideos) + page.videos.length <
            _classicsPerTutorial) {
      return (_) => currentPage();
    }

    final List<VideoEvent> tutorials;
    try {
      tutorials = await _loadTutorials().timeout(_tutorialReadBudget);
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Could not load starter tutorials; keeping Classics',
        name: 'TutorialFeedMixer',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return (_) => currentPage();
    }
    HomeFeedResult mix(List<VideoEvent> preceding) =>
        _mix(currentPage(), preceding, tutorials);
    return mix;
  }

  int _classicsSinceTutorial(List<VideoEvent> preceding) =>
      preceding.reversed
          .takeWhile(
            (video) => !_isTutorial(video) && !_isStarterClassic(video),
          )
          .length %
      _classicsPerTutorial;

  HomeFeedResult _mix(
    HomeFeedResult page,
    List<VideoEvent> precedingVideos,
    List<VideoEvent> tutorials,
  ) {
    if (!_isEnabled()) return page;
    var classics = _classicsSinceTutorial(precedingVideos);
    final keys = {for (final video in precedingVideos) video.feedDedupKey};
    final fresh = _filterVideos(
      page.videos,
    ).where((video) => keys.add(video.feedDedupKey)).toList();
    final candidates = _filterVideos(tutorials)
        .where(
          (video) => video.videoUrl != null && keys.add(video.feedDedupKey),
        )
        .iterator;
    final mixed = <VideoEvent>[];
    for (final video in fresh) {
      mixed.add(video);
      if (_isTutorial(video) || _isStarterClassic(video)) {
        classics = 0;
      } else if (++classics == _classicsPerTutorial) {
        classics = 0;
        if (candidates.moveNext()) mixed.add(candidates.current);
      }
    }
    return page.withVideos(mixed);
  }
}
