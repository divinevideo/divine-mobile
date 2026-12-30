// ABOUTME: For You recommendations provider - ML-powered personalized video feed
// ABOUTME: Uses Funnelcake REST API for Gorse-based recommendations (staging only)

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/feed_refresh_helpers.dart';
import 'package:openvine/providers/feed_viewer_preference_hints.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';
import 'package:openvine/state/video_feed_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'for_you_provider.g.dart';

/// For You recommendations feed provider - ML-powered personalized videos
///
/// Uses Gorse-based recommendations from Funnelcake REST API.
/// Falls back to popular videos when personalization isn't available.
/// Currently only enabled on staging environment for testing.
@Riverpod(keepAlive: true)
class ForYouFeed extends _$ForYouFeed {
  static const int _pageSize = 50;

  String? _nextCursor;
  int _feedGeneration = 0;

  @override
  Future<VideoFeedState> build() async {
    // A rebuild supersedes any fetch or page load still in flight, including
    // on the early returns below, so a late page cannot overwrite this state.
    _feedGeneration++;
    _nextCursor = null;

    // Watch content filter version — rebuilds when preferences change.
    ref.watch(contentFilterVersionProvider);
    ref.watch(divineHostFilterVersionProvider);
    ref.watch(videoProvenanceFilterVersionProvider);
    ref.watch(languagePreferenceVersionProvider);

    // Watch blocklist version — rebuilds when block/unblock actions occur.
    ref.watch(blocklistVersionProvider);

    // Watch appReady gate
    final isAppReady = ref.watch(appReadyProvider);

    Log.info(
      '🎯 ForYouFeed: Building feed (appReady: $isAppReady)',
      name: 'ForYouFeedProvider',
      category: LogCategory.video,
    );

    if (!isAppReady) {
      // Preserve existing data during background — don't wipe the feed
      if (state.hasValue && state.value != null) {
        final existing = state.value!;
        if (existing.videos.isNotEmpty) {
          Log.info(
            '🎯 ForYouFeed: App not ready, preserving ${existing.videos.length} cached videos',
            name: 'ForYouFeedProvider',
            category: LogCategory.video,
          );
          final window = filterFeedWindow(
            ref.read(videosRepositoryProvider),
            existing.videos,
          );
          return existing.copyWith(
            videos: window.videos,
            hiddenReasons: window.reasons,
          );
        }
      }
      Log.info(
        '🎯 ForYouFeed: App not ready, no cached data yet',
        name: 'ForYouFeedProvider',
        category: LogCategory.video,
      );
      return const VideoFeedState(videos: [], hasMoreContent: false);
    }

    // The feed is personalized: rebuild whenever the signed-in account changes
    // so it is recomputed for the new account.
    ref.watch(nostrSessionProvider.select((session) => session.pubkey));
    final authService = ref.read(authServiceProvider);
    final currentUserPubkey = authService.currentPublicKeyHex;

    if (currentUserPubkey == null) {
      Log.warning(
        '🎯 ForYouFeed: No user logged in, returning empty state',
        name: 'ForYouFeedProvider',
        category: LogCategory.video,
      );
      return const VideoFeedState(videos: [], hasMoreContent: false);
    }

    final funnelcakeAvailable =
        ref.watch(funnelcakeAvailableProvider).asData?.value ?? false;

    Log.info(
      '🎯 ForYouFeed: Funnelcake available: $funnelcakeAvailable',
      name: 'ForYouFeedProvider',
      category: LogCategory.video,
    );

    if (!funnelcakeAvailable) {
      Log.warning(
        '🎯 ForYouFeed: Funnelcake not available, returning empty state',
        name: 'ForYouFeedProvider',
        category: LogCategory.video,
      );
      return const VideoFeedState(videos: [], hasMoreContent: false);
    }

    return _fetchRecommendations(generation: _feedGeneration);
  }

  Future<VideoFeedState> _fetchRecommendations({
    required int generation,
    bool preserveExistingOnError = false,
    bool skipCache = false,
  }) async {
    try {
      final authService = ref.read(authServiceProvider);
      final currentUserPubkey = authService.currentPublicKeyHex;
      if (currentUserPubkey == null) {
        return const VideoFeedState(videos: [], hasMoreContent: false);
      }

      final hints = await readFeedViewerPreferenceHints(ref.read);
      final result = await ref
          .read(videosRepositoryProvider)
          .getRecommendedVideos(
            userPubkey: currentUserPubkey,
            limit: _pageSize,
            skipCache: skipCache,
            preferredLanguages: hints.preferredLanguages,
            viewerCountry: hints.viewerCountry,
            // The For You grid loads more only on scroll, so a short first
            // page would stay short.
            readFirstPageRestInBackground: false,
          );

      Log.info(
        '✅ ForYouFeed: Got ${result.videos.length} recommendations',
        name: 'ForYouFeedProvider',
        category: LogCategory.video,
      );

      if (!ref.mounted) {
        return const VideoFeedState(videos: [], hasMoreContent: false);
      }
      if (_feedGeneration != generation) {
        return state.asData?.value ??
            const VideoFeedState(videos: [], hasMoreContent: false);
      }

      return _stateFromResult(result, currentUserPubkey);
    } catch (e) {
      Log.error(
        '🎯 ForYouFeed: Error fetching recommendations: $e',
        name: 'ForYouFeedProvider',
        category: LogCategory.video,
      );
      if (preserveExistingOnError) rethrow;
      return VideoFeedState(
        videos: const [],
        hasMoreContent: false,
        error: e.toString(),
      );
    }
  }

  /// Load more recommendations
  Future<void> loadMore() async {
    final generation = _feedGeneration;
    await future;
    if (!ref.mounted || generation != _feedGeneration) return;

    // Two scrolls can await the same snapshot. Claim the page against the
    // current state so a late duplicate cannot roll back an appended page.
    final currentState = state.asData?.value;
    if (currentState == null ||
        !currentState.hasMoreContent ||
        currentState.isLoadingMore ||
        currentState.isRefreshing) {
      return;
    }

    state = AsyncData(currentState.copyWith(isLoadingMore: true));

    try {
      final funnelcakeAvailable =
          ref.read(funnelcakeAvailableProvider).asData?.value ?? false;
      if (!funnelcakeAvailable) {
        state = AsyncData(currentState.copyWith(isLoadingMore: false));
        return;
      }

      final authService = ref.read(authServiceProvider);
      final currentUserPubkey = authService.currentPublicKeyHex;
      if (currentUserPubkey == null) {
        state = AsyncData(currentState.copyWith(isLoadingMore: false));
        return;
      }

      final cursor = _nextCursor;
      if (cursor == null) {
        state = AsyncData(
          currentState.copyWith(isLoadingMore: false, hasMoreContent: false),
        );
        return;
      }
      final hints = await readFeedViewerPreferenceHints(ref.read);
      if (!ref.mounted || generation != _feedGeneration) return;
      final result = await ref
          .read(videosRepositoryProvider)
          .getRecommendedVideos(
            userPubkey: currentUserPubkey,
            limit: _pageSize,
            cursor: cursor,
            preferredLanguages: hints.preferredLanguages,
            viewerCountry: hints.viewerCountry,
          );

      if (!ref.mounted) return;
      if (_feedGeneration != generation || _nextCursor != cursor) {
        return;
      }

      final window = filterFeedWindow(
        ref.read(videosRepositoryProvider),
        result.videos,
        previous: result.hiddenReasons,
      );
      final newVideos = ForYouCreatorPreferences.applyToPage(
        dedupeByFeedKey(
          window.videos,
          alreadySeen: currentState.videos.map((video) => video.feedDedupKey),
        ),
        ref.read(sharedPreferencesProvider),
        currentUserPubkey,
      );
      final mergedVideos = [...currentState.videos, ...newVideos];
      final newEventsLoaded = newVideos.length;

      Log.info(
        '🎯 ForYouFeed: Loaded $newEventsLoaded more recommendations (total: ${mergedVideos.length})',
        name: 'ForYouFeedProvider',
        category: LogCategory.video,
      );

      _nextCursor = result.paginationCursor;

      state = AsyncData(
        VideoFeedState(
          videos: mergedVideos,
          hiddenReasons: mergedVideos.isEmpty
              ? {...currentState.hiddenReasons, ...window.reasons}
              : const {},
          hasMoreContent: result.hasMore == true && _nextCursor != null,
          lastUpdated: DateTime.now(),
        ),
      );
    } catch (e) {
      Log.error(
        '🎯 ForYouFeed: Error loading more: $e',
        name: 'ForYouFeedProvider',
        category: LogCategory.video,
      );

      if (!ref.mounted || _feedGeneration != generation) return;
      state = AsyncData(
        currentState.copyWith(isLoadingMore: false, error: e.toString()),
      );
    }
  }

  /// Refresh the For You feed
  Future<void> refresh() async {
    Log.info(
      '🎯 ForYouFeed: Refreshing feed - fetching fresh recommendations',
      name: 'ForYouFeedProvider',
      category: LogCategory.video,
    );

    // A refresh that settles after the account changed would otherwise restore
    // the previous account's feed, which staleWhileRevalidate captured upfront.
    final viewer = ref.read(authServiceProvider).currentPublicKeyHex;
    final generation = ++_feedGeneration;
    await staleWhileRevalidate(
      // The new generation discards the pending page. Do not restore its
      // loading flag if the refresh fails.
      getCurrentState: () =>
          state.whenData((feed) => feed.copyWith(isLoadingMore: false)),
      isMounted: () =>
          ref.mounted &&
          generation == _feedGeneration &&
          ref.read(authServiceProvider).currentPublicKeyHex == viewer,
      setState: (s) => state = s,
      fetchFresh: () => _fetchRecommendations(
        generation: generation,
        preserveExistingOnError: true,
        skipCache: true,
      ),
    );
  }

  VideoFeedState _stateFromResult(HomeFeedResult result, String viewer) {
    _nextCursor = result.paginationCursor;
    final window = filterFeedWindow(
      ref.read(videosRepositoryProvider),
      result.videos,
      previous: result.hiddenReasons,
    );
    return VideoFeedState(
      hiddenReasons: window.reasons,
      videos: ForYouCreatorPreferences.applyToPage(
        dedupeByFeedKey(window.videos),
        ref.read(sharedPreferencesProvider),
        viewer,
      ),
      hasMoreContent: result.hasMore == true && _nextCursor != null,
      lastUpdated: DateTime.now(),
    );
  }
}

/// Provider to check if For You tab should be visible
///
/// Available when Funnelcake REST API is available (has recommendations endpoint).
@riverpod
bool forYouAvailable(Ref ref) {
  final funnelcakeAvailable =
      ref.watch(funnelcakeAvailableProvider).asData?.value ?? false;

  // Show when Funnelcake is available (production, staging, or dev with Funnelcake)
  return funnelcakeAvailable;
}

/// Provider to check if For You feed is loading
@riverpod
bool forYouFeedLoading(Ref ref) {
  final asyncState = ref.watch(forYouFeedProvider);
  if (asyncState.isLoading) return true;

  final state = asyncState.hasValue ? asyncState.value : null;
  if (state == null) return false;

  return state.isLoadingMore;
}

/// Provider to get current For You feed video count
@riverpod
int forYouFeedCount(Ref ref) {
  final asyncState = ref.watch(forYouFeedProvider);
  return asyncState.hasValue ? (asyncState.value?.videos.length ?? 0) : 0;
}
