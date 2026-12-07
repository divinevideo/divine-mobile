// ABOUTME: Wires the official tutorial source into new-account Home feeds.

import 'package:openvine/services/classics_warmup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

/// Official tutorial account maintained as the starter-feed source.
const onboardingTutorialAuthor =
    'c59c3812e450966afe860de81bdff3c84fa853c8eccc21eccec19c63164f7f8c';

/// Creates an account-scoped mixer without starting a network request.
TutorialFeedMixer createOnboardingTutorialFeed({
  required VideosRepository Function() videosRepository,
  required SharedPreferences preferences,
  required String? viewerPubkey,
}) => TutorialFeedMixer(
  isEnabled: () => ClassicsWarmup.startsInClassics(preferences, viewerPubkey),
  isTutorial: (video) => video.pubkey == onboardingTutorialAuthor,
  filterVideos: (videos) => videosRepository().applyContentPreferences(videos),
  loadTutorials: () async {
    final page = await videosRepository().getAuthorFeed(
      authorPubkey: onboardingTutorialAuthor,
    );
    final permitted = await videosRepository().applyHomeFeedPreferences(
      page.videos,
    );
    final watched = viewerPubkey == null
        ? const <String>[]
        : preferences.getStringList(ClassicsWarmup.storageKey(viewerPubkey)) ??
              const <String>[];
    return permitted
        .where((video) => !watched.contains(video.feedDedupKey))
        .toList();
  },
);
