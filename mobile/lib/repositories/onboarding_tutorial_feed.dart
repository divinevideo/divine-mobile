// ABOUTME: Wires the official tutorial source into new-account Home feeds.

import 'package:models/models.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

/// Official tutorial account maintained as the starter-feed source.
const onboardingTutorialAuthor =
    'c59c3812e450966afe860de81bdff3c84fa853c8eccc21eccec19c63164f7f8c';

bool _isTutorial(VideoEvent video) => video.pubkey == onboardingTutorialAuthor;

/// Drops watched tutorials from a saved Classics window, or all tutorials
/// when the account has finished warmup.
List<VideoEvent> filterCachedOnboardingTutorials(
  List<VideoEvent> videos, {
  required SharedPreferences? preferences,
  required String? viewerPubkey,
}) {
  final watched = ClassicsWarmup.activeViews(preferences, viewerPubkey);
  return videos.where((video) => keepsOnboardingVideo(video, watched)).toList();
}

/// Whether a video can appear in the upcoming Classics queue.
bool keepsOnboardingVideo(VideoEvent video, List<String>? warmupViews) =>
    !_isTutorial(video) ||
    (warmupViews != null && !warmupViews.contains(video.feedDedupKey));

/// Creates an account-scoped mixer without starting a network request.
TutorialFeedMixer createOnboardingTutorialFeed({
  required VideosRepository Function() videosRepository,
  required SharedPreferences preferences,
  required String? viewerPubkey,
  bool Function(String videoId)? isUnavailable,
}) => TutorialFeedMixer(
  isEnabled: () => ClassicsWarmup.startsInClassics(preferences, viewerPubkey),
  isTutorial: _isTutorial,
  filterVideos: (videos) => videosRepository()
      .applyContentPreferences(videos)
      .where((video) => isUnavailable?.call(video.id) != true)
      .toList(),
  loadTutorials: () async {
    final page = await videosRepository().getAuthorFeed(
      authorPubkey: onboardingTutorialAuthor,
    );
    final permitted = await videosRepository().applyHomeFeedPreferences(
      page.videos,
    );
    final watched = ClassicsWarmup.activeViews(preferences, viewerPubkey);
    if (watched == null) return const [];
    return permitted
        .where((video) => !watched.contains(video.feedDedupKey))
        .toList();
  },
);
