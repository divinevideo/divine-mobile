// ABOUTME: Wires official starter Classics and tutorials into new-account Home
// ABOUTME: feeds during ClassicsWarmup.

import 'dart:math';

import 'package:models/models.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

/// Official tutorial account maintained as the starter-feed source.
const onboardingTutorialAuthor =
    'c59c3812e450966afe860de81bdff3c84fa853c8eccc21eccec19c63164f7f8c';

/// Divine HQ's public NIP-51 curated list ("The Classics - Divine HQ")
/// played first for new accounts before general Classics and tutorials.
const String starterClassicsListPubkey = kHqPubkeyHex;

/// Addressable `d` tag of Divine HQ's starter Classics curated list.
const String starterClassicsListDTag = 'list_1786035330778';

bool _isTutorial(VideoEvent video) => video.pubkey == onboardingTutorialAuthor;

/// Drops watched tutorials and starter classics from a saved Classics window,
/// or all tutorials when the account has finished warmup.
List<VideoEvent> filterCachedOnboardingTutorials(
  List<VideoEvent> videos, {
  required SharedPreferences? preferences,
  required String? viewerPubkey,
  bool Function(VideoEvent)? isStarterClassic,
}) {
  final watched = ClassicsWarmup.activeViews(preferences, viewerPubkey);
  return videos
      .where(
        (video) => keepsOnboardingVideo(
          video,
          watched,
          isStarterClassic: isStarterClassic,
        ),
      )
      .toList();
}

/// Whether a video can appear in the upcoming Classics queue.
bool keepsOnboardingVideo(
  VideoEvent video,
  List<String>? warmupViews, {
  bool Function(VideoEvent)? isStarterClassic,
}) {
  if (_isTutorial(video)) {
    return warmupViews != null && !warmupViews.contains(video.feedDedupKey);
  }
  if (isStarterClassic?.call(video) == true && warmupViews != null) {
    return !warmupViews.contains(video.feedDedupKey);
  }
  return true;
}

/// Creates an account-scoped tutorial mixer without starting a network request.
TutorialFeedMixer createOnboardingTutorialFeed({
  required VideosRepository Function() videosRepository,
  required SharedPreferences preferences,
  required String? viewerPubkey,
  bool Function(String videoId)? isUnavailable,
  bool Function(VideoEvent)? isStarterClassic,
}) => TutorialFeedMixer(
  isEnabled: () => ClassicsWarmup.startsInClassics(preferences, viewerPubkey),
  isTutorial: _isTutorial,
  isStarterClassic: isStarterClassic,
  filterVideos: (videos) => videosRepository()
      .applyContentPreferences(videos)
      .where((video) => isUnavailable?.call(video.id) != true)
      .toList(),
  loadTutorials: () async {
    final repository = videosRepository();
    final page = await repository.getAuthorFeed(
      authorPubkey: onboardingTutorialAuthor,
    );
    final permitted = await repository.applyHomeFeedPreferences(page.videos);
    final watched = ClassicsWarmup.activeViews(preferences, viewerPubkey);
    if (watched == null) return const [];
    return permitted
        .where((video) => !watched.contains(video.feedDedupKey))
        .toList();
  },
);

/// Creates an account-scoped starter Classics composer that plays Divine HQ's
/// curated Classics list first (shuffled) and then mixes tutorials into the
/// general Classics that follow during [ClassicsWarmup].
StarterClassicsFeedMixer createOnboardingStarterFeed({
  required VideosRepository Function() videosRepository,
  required SharedPreferences preferences,
  required String? viewerPubkey,
  bool Function(String videoId)? isUnavailable,
  Random? random,
}) {
  late final StarterClassicsFeedMixer starter;
  final tutorials = createOnboardingTutorialFeed(
    videosRepository: videosRepository,
    preferences: preferences,
    viewerPubkey: viewerPubkey,
    isUnavailable: isUnavailable,
    isStarterClassic: (video) => starter.isStarterClassic(video),
  );
  return starter = StarterClassicsFeedMixer(
    isEnabled: () => ClassicsWarmup.startsInClassics(preferences, viewerPubkey),
    isWatched: (video) {
      final watched = ClassicsWarmup.activeViews(preferences, viewerPubkey);
      return watched == null || watched.contains(video.feedDedupKey);
    },
    filterVideos: (videos) => videosRepository()
        .applyContentPreferences(videos)
        .where((video) => isUnavailable?.call(video.id) != true)
        .toList(),
    loadStarterClassics: () async {
      final repository = videosRepository();
      final videos = await repository.getCuratedListVideos(
        pubkey: starterClassicsListPubkey,
        dTag: starterClassicsListDTag,
      );
      final permitted = await repository.applyHomeFeedPreferences(videos);
      final watched = ClassicsWarmup.activeViews(preferences, viewerPubkey);
      if (watched == null) return const [];
      return permitted
          .where((video) => !watched.contains(video.feedDedupKey))
          .toList();
    },
    tutorialMixer: tutorials,
    random: random,
  );
}
