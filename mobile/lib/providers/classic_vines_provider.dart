// ABOUTME: ClassicVines feed provider showing pre-2017 Vine archive videos
// ABOUTME: Uses REST API when available, falls back to Nostr videos with embedded stats

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:models/models.dart';
import 'package:openvine/config/adaptive_classics.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/feed_refresh_helpers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/state/video_feed_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:text_sanitizer/text_sanitizer.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'classic_vines_provider.g.dart';

/// ClassicVines grid provider, ranked by the repository's recommendation path.
///
/// Uses opaque cursor pagination, with archive fallback owned by the repository.
/// Each page is 50 videos.
///
/// Pull-to-refresh starts a new Classics selection while retrying
/// transient failures and empty pages.
@Riverpod(keepAlive: true)
class ClassicVinesFeed extends _$ClassicVinesFeed {
  static const int _pageSize = 50;
  static const int _initialRequestAttempts = 2;

  /// Repository cursor for the next page of the current loaded classics window.
  String? _paginationCursor;
  int _feedGeneration = 0;

  /// The account gate and other inputs the previous build ran with.
  bool? _builtAdaptive;
  Object? _builtInputs;

  @override
  Future<VideoFeedState> build() async {
    final adaptive = ref.watch(adaptiveClassicsEnabledProvider);
    if (adaptive) {
      final analytics = ref.watch(analyticsServiceProvider);
      final privacy = analytics.privacyChanges.listen((_) {
        _feedGeneration++;
        _paginationCursor = null;
        ref.invalidateSelf();
      });
      ref.onDispose(() => unawaited(privacy.cancel()));
    }
    // Watch content filter version — rebuilds when preferences change.
    // Watch blocklist version — rebuilds when block/unblock actions occur.
    // Watch appReady gate.
    final isAppReady = ref.watch(appReadyProvider);
    // A personalized grid must not carry another account's cursor forward.
    final authState = isAppReady ? ref.watch(currentAuthStateProvider) : null;
    final funnelcakeAvailable =
        isAppReady &&
        ref.watch(
          funnelcakeAvailableProvider.select(
            (availability) => availability.value ?? false,
          ),
        );
    final inputs = (
      ref.watch(contentFilterVersionProvider),
      ref.watch(divineHostFilterVersionProvider),
      ref.watch(videoProvenanceFilterVersionProvider),
      ref.watch(blocklistVersionProvider),
      isAppReady,
      authState,
      funnelcakeAvailable,
    );
    final gateChangedAlone =
        _builtAdaptive != null &&
        _builtAdaptive != adaptive &&
        inputs == _builtInputs;
    _builtAdaptive = adaptive;
    _builtInputs = inputs;
    final current = state.value;
    // Eligibility changing on its own keeps a loaded archive window and its
    // cursor, so an open archive-mode player is not reloaded under the viewer;
    // the next refresh picks up the new mode. Only a ranked window is replaced
    // when eligibility ends.
    if (gateChangedAlone &&
        current != null &&
        current.videos.isNotEmpty &&
        !current.containsRecommendations) {
      return current;
    }
    _feedGeneration++;
    _paginationCursor = null;

    Log.info(
      '🎬 ClassicVinesFeed: Building feed (appReady: $isAppReady)',
      name: 'ClassicVinesFeedProvider',
      category: LogCategory.video,
    );

    if (!isAppReady) {
      // Preserve existing data during background — don't wipe the feed
      if (state.hasValue && state.value != null) {
        final existing = state.value!;
        if (existing.videos.isNotEmpty &&
            (adaptive || !existing.containsRecommendations)) {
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
      return const VideoFeedState(videos: [], hasMoreContent: false);
    }

    return _loadFirstPage(funnelcakeAvailable: funnelcakeAvailable);
  }

  Future<VideoFeedState> _loadFirstPage({
    required bool funnelcakeAvailable,
    bool preserveCurrentOnEmptyFallback = false,
    bool skipCache = false,
  }) async {
    final generation = _feedGeneration;
    bool isCurrent() => ref.mounted && generation == _feedGeneration;
    final reasons = <FeedHiddenReason>{};
    Object? restError;
    StackTrace? restStackTrace;

    Future<HomeFeedResult> fetchRestPage({
      required bool retryOnError,
      String? cursor,
      bool skipCache = false,
    }) async {
      final attempts = retryOnError ? _initialRequestAttempts : 1;
      for (var attempt = 1; attempt <= attempts; attempt++) {
        try {
          // Read per attempt: a retry must not reuse a replaced repository.
          final repository = ref.read(videosRepositoryProvider);
          final result = await repository.getClassicVideos(
            limit: _pageSize,
            cursor: cursor,
            skipCache: skipCache,
          );
          if (!isCurrent()) {
            return const HomeFeedResult(videos: [], hasMore: false);
          }
          final filteredResult = _filterRepositoryResult(result);
          reasons.addAll(filteredResult.hiddenReasons);

          if (filteredResult.videos.isNotEmpty ||
              (filteredResult.hasMore ?? false)) {
            return filteredResult;
          }

          if (attempt < attempts) {
            Log.warning(
              '🎬 ClassicVinesFeed: REST API returned no videos, retrying',
              name: 'ClassicVinesFeedProvider',
              category: LogCategory.video,
            );
            continue;
          }

          return filteredResult;
        } catch (e) {
          if (!isCurrent()) {
            return const HomeFeedResult(videos: [], hasMore: false);
          }
          if (attempt < attempts) {
            Log.warning(
              '🎬 ClassicVinesFeed: REST API error, retrying: $e',
              name: 'ClassicVinesFeedProvider',
              category: LogCategory.video,
            );
            continue;
          }
          rethrow;
        }
      }

      throw StateError('Classics API retry loop exhausted');
    }

    VideoFeedState restFeedState({required HomeFeedResult result}) {
      _paginationCursor = result.paginationCursor;

      Log.info(
        '🎬 ClassicVinesFeed: Loaded ${result.videos.length} videos '
        '(next cursor: ${result.paginationCursor})',
        name: 'ClassicVinesFeedProvider',
        category: LogCategory.video,
      );

      return VideoFeedState(
        videos: result.videos,
        containsRecommendations: result.recommendationPageCount > 0,
        hasMoreContent: result.hasMore ?? false,
        lastUpdated: DateTime.now(),
      );
    }

    // Try REST API first (Funnelcake has comprehensive classic Vine data)
    if (funnelcakeAvailable) {
      try {
        final firstPage = await fetchRestPage(
          retryOnError: true,
          skipCache: skipCache,
        );

        if (!isCurrent()) {
          return const VideoFeedState(videos: [], hasMoreContent: false);
        }
        if (firstPage.videos.isNotEmpty) {
          return restFeedState(result: firstPage);
        }

        restError = StateError('Classics API returned no videos');
        Log.warning(
          '🎬 ClassicVinesFeed: REST API returned no videos, trying next page',
          name: 'ClassicVinesFeedProvider',
          category: LogCategory.video,
        );

        final recoveryPage = await fetchRestPage(
          cursor: firstPage.paginationCursor,
          retryOnError: false,
          skipCache: true,
        );

        if (!isCurrent()) {
          return const VideoFeedState(videos: [], hasMoreContent: false);
        }
        if (recoveryPage.videos.isEmpty) {
          restError = StateError(
            'Classics API recovery page returned no videos',
          );
          Log.warning(
            '🎬 ClassicVinesFeed: REST API recovery page returned no videos, falling back to Nostr',
            name: 'ClassicVinesFeedProvider',
            category: LogCategory.video,
          );
          // Fall through to Nostr fallback.
        } else {
          return restFeedState(result: recoveryPage);
        }
      } catch (e, stackTrace) {
        restError = e;
        restStackTrace = stackTrace;
        Log.warning(
          '🎬 ClassicVinesFeed: REST API error, falling back to Nostr: $e',
          name: 'ClassicVinesFeedProvider',
          category: LogCategory.video,
        );
        // Fall through to Nostr fallback
      }
    }

    if (!isCurrent()) {
      return const VideoFeedState(videos: [], hasMoreContent: false);
    }
    // Fallback: Get videos from Nostr that have embedded loop stats
    Log.info(
      '🎬 ClassicVinesFeed: Using Nostr fallback',
      name: 'ClassicVinesFeedProvider',
      category: LogCategory.video,
    );

    final allVideos = ref.read(videoEventServiceProvider).discoveryVideos;
    final window = filterFeedWindow(
      ref.read(videosRepositoryProvider),
      allVideos.where((v) => v.isOriginalVine).toList(),
      previous: reasons,
    );
    final classicVideos = dedupeByFeedKey(window.videos)
      ..sort((a, b) => (b.originalLoops ?? 0).compareTo(a.originalLoops ?? 0));

    // Take top entries then shuffle for variety
    final topClassics = classicVideos.take(_pageSize).toList()..shuffle();

    // The viewer's filters explain an empty grid only when no request failed.
    final hiddenReasons = restStackTrace == null
        ? window.reasons
        : const <FeedHiddenReason>{};

    if (topClassics.isEmpty &&
        (hiddenReasons.isEmpty || restError == null) &&
        preserveCurrentOnEmptyFallback) {
      final failure = restError;
      if (failure == null) {
        throw StateError('Classics API unavailable');
      }
      Error.throwWithStackTrace(failure, restStackTrace ?? StackTrace.current);
    }

    return VideoFeedState(
      videos: topClassics,
      hiddenReasons: hiddenReasons,
      hasMoreContent: classicVideos.length > _pageSize,
      error: hiddenReasons.isEmpty ? restError?.toString() : null,
      lastUpdated: DateTime.now(),
    );
  }

  /// Refreshes with a new Classics selection.
  Future<void> refresh() async {
    final generation = ++_feedGeneration;
    final funnelcakeAvailable =
        ref.read(funnelcakeAvailableProvider).value ?? false;

    _paginationCursor = null;

    Log.info(
      '🎬 ClassicVinesFeed: Refreshing',
      name: 'ClassicVinesFeedProvider',
      category: LogCategory.video,
    );

    await staleWhileRevalidate(
      // A refresh supersedes any page load in flight, whose result is then
      // discarded; restoring its flag after a failed refresh would block
      // every later load.
      getCurrentState: () {
        if (_hideRankedWindow(
          state,
          isAdaptive: () => ref.read(adaptiveClassicsEnabledProvider),
        )) {
          return const AsyncLoading();
        }
        return state.whenData(
          (current) => current.copyWith(isLoadingMore: false),
        );
      },
      isMounted: () => ref.mounted && generation == _feedGeneration,
      setState: (s) {
        if (ref.mounted && generation == _feedGeneration) {
          state = s;
        }
      },
      fetchFresh: () => _loadFirstPage(
        funnelcakeAvailable: funnelcakeAvailable,
        preserveCurrentOnEmptyFallback: true,
        skipCache: true,
      ),
    );
  }

  /// Appends the next page from the repository's pagination cursor.
  Future<void> loadMore() async {
    final generation = _feedGeneration;
    if (!state.hasValue || state.value == null) {
      return;
    }
    final currentState = state.value!;
    if (currentState.isLoadingMore ||
        _hideRankedWindow(
          state,
          isAdaptive: () => ref.read(adaptiveClassicsEnabledProvider),
        )) {
      return;
    }

    final repository = ref.read(videosRepositoryProvider);
    final funnelcakeAvailable =
        ref.read(funnelcakeAvailableProvider).value ?? false;

    if (!funnelcakeAvailable || !currentState.hasMoreContent) {
      return;
    }

    state = AsyncData(currentState.copyWith(isLoadingMore: true));

    try {
      final requestCursor = _paginationCursor;
      final page = await repository.getClassicVideos(
        limit: _pageSize,
        cursor: requestCursor,
        skipCache: true,
        // The archive window keeps its source through eligibility changes.
        archiveOnly: !currentState.containsRecommendations,
      );
      if (!ref.mounted || generation != _feedGeneration) {
        return;
      }
      final filteredVideos = dedupeByFeedKey(
        filterFeedWindow(
          ref.read(videosRepositoryProvider),
          page.videos,
        ).videos,
        alreadySeen: currentState.videos.map((v) => v.feedDedupKey),
      );

      final allVideos = [...currentState.videos, ...filteredVideos];
      _paginationCursor = page.paginationCursor;

      Log.info(
        '🎬 ClassicVinesFeed: Loaded ${filteredVideos.length} more '
        '(cursor: $requestCursor, total: ${allVideos.length})',
        name: 'ClassicVinesFeedProvider',
        category: LogCategory.video,
      );

      state = AsyncData(
        VideoFeedState(
          videos: allVideos,
          containsRecommendations:
              currentState.containsRecommendations ||
              (filteredVideos.isNotEmpty && page.recommendationPageCount > 0),
          hasMoreContent: page.hasMore ?? false,
          lastUpdated: DateTime.now(),
        ),
      );
    } catch (e) {
      if (!ref.mounted || generation != _feedGeneration) {
        return;
      }
      Log.error(
        '🎬 ClassicVinesFeed: Error loading more: $e',
        name: 'ClassicVinesFeedProvider',
        category: LogCategory.video,
      );
      state = AsyncData(
        currentState.copyWith(isLoadingMore: false, error: e.toString()),
      );
    }
  }

  HomeFeedResult _filterRepositoryResult(HomeFeedResult result) {
    final window = filterFeedWindow(
      ref.read(videosRepositoryProvider),
      result.videos,
      previous: result.hiddenReasons,
    );
    return result.withVideos(window.videos, hiddenReasons: window.reasons);
  }
}

bool _hideRankedWindow(
  AsyncValue<VideoFeedState> feed, {
  required bool Function() isAdaptive,
}) =>
    feed.value?.containsRecommendations == true &&
    (feed.isReloading || !isAdaptive());

/// The same view is used by the grid and its fullscreen feed bridge. Riverpod
/// can retain the previous window while replacing it after a dependency
/// change. Publish an empty loading window so the bridge also drops its replay.
@riverpod
AsyncValue<VideoFeedState> visibleClassicVinesFeed(Ref ref) {
  final feed = ref.watch(classicVinesFeedProvider);
  if (_hideRankedWindow(
    feed,
    isAdaptive: () => ref.watch(adaptiveClassicsEnabledProvider),
  )) {
    return const AsyncData(
      VideoFeedState(videos: [], hasMoreContent: false, isInitialLoad: true),
    );
  }
  return feed;
}

/// Provider to check if classic vines feed is loading
@riverpod
bool classicVinesFeedLoading(Ref ref) {
  final asyncState = ref.watch(visibleClassicVinesFeedProvider);
  if (asyncState.isLoading) return true;

  final state = asyncState.hasValue ? asyncState.value : null;
  if (state == null) return false;

  return state.isInitialLoad || state.isLoadingMore;
}

/// Provider to get current classic vines feed video count
@riverpod
int classicVinesFeedCount(Ref ref) {
  final asyncState = ref.watch(visibleClassicVinesFeedProvider);
  return asyncState.hasValue ? (asyncState.value?.videos.length ?? 0) : 0;
}

/// Provider to check if classic vines are available
///
/// Delegates to the centralized funnelcakeAvailableProvider.
/// Classic vines require Funnelcake REST API to be available.
@riverpod
Future<bool> classicVinesAvailable(Ref ref) async {
  return ref.watch(funnelcakeAvailableProvider.future);
}

/// Data model for a top classic Viner
class ClassicViner {
  const ClassicViner({
    required this.pubkey,
    required this.totalLoops,
    required this.videoCount,
    this.authorName,
    this.authorAvatar,
  });

  final String pubkey;
  final int totalLoops;
  final int videoCount;

  /// Display name carried over from the classic Vine archive.
  ///
  /// Already well-formed UTF-16: [topClassicViners] copies this either from
  /// [VideoEvent.authorName] or through [sanitizeUtf16OrNull] when mapping
  /// `/api/users/top` rows. The viner slider renders this straight into a
  /// `Text`, and a lone surrogate throws out of Flutter's paragraph builder.
  final String? authorName;

  final String? authorAvatar; // Profile picture URL from API
}

/// Keep the archive request independent of feed updates, including when the
/// endpoint is unavailable and the carousel is using the feed as a fallback.
@riverpod
Future<List<ClassicViner>> rankedClassicViners(Ref ref) async {
  final isAppReady = ref.watch(appReadyProvider);
  final funnelcakeAvailable =
      isAppReady &&
      ref.watch(
        funnelcakeAvailableProvider.select(
          (availability) => availability.value ?? false,
        ),
      );
  ref.watch(blocklistVersionProvider);
  final blocklist = ref.watch(contentBlocklistRepositoryProvider);

  if (funnelcakeAvailable) {
    final client = ref.watch(funnelcakeApiClientProvider);
    if (client.isAvailable) {
      try {
        final creators = await client.getTopCreators(
          platform: 'vine',
        );
        if (!ref.mounted) return const [];

        final topViners = creators
            .where(
              (c) =>
                  c.totalLoops > 0 &&
                  !blocklist.shouldFilterFromFeeds(c.pubkey),
            )
            .map(
              (c) => ClassicViner(
                pubkey: c.pubkey,
                totalLoops: c.totalLoops,
                videoCount: c.videoCount,
                authorName: sanitizeUtf16OrNull(c.name),
                authorAvatar: c.picture,
              ),
            )
            .take(20)
            .toList();

        if (topViners.isNotEmpty) {
          Log.info(
            '🎬 TopClassicViners: Loaded ${topViners.length} Viners from /api/users/top',
            name: 'ClassicVinesProvider',
            category: LogCategory.video,
          );
        }
        return topViners;
      } on Object catch (e) {
        if (!ref.mounted) return const [];
        Log.warning(
          '🎬 TopClassicViners: /api/users/top failed, falling back to feed aggregation: $e',
          name: 'ClassicVinesProvider',
          category: LogCategory.video,
        );
      }
    }
  }

  return const [];
}

/// Prefer the archive-wide ranking and aggregate the visible feed on fallback.
@riverpod
Future<List<ClassicViner>> topClassicViners(Ref ref) async {
  final ranked = await ref.watch(rankedClassicVinersProvider.future);
  if (!ref.mounted) return const [];
  if (ranked.isNotEmpty) {
    _prefetchMissingVinerProfiles(ref, ranked);
    return ranked;
  }

  final classicVinesAsync = ref.watch(visibleClassicVinesFeedProvider);

  // Wait for classic vines to load - check if has value
  if (!classicVinesAsync.hasValue || classicVinesAsync.value == null) {
    return const [];
  }

  final feedState = classicVinesAsync.value!;
  if (feedState.videos.isEmpty) {
    return const [];
  }

  // Aggregate by pubkey
  final vinerMap = <String, _VinerAggregator>{};

  for (final video in feedState.videos) {
    final aggregator = vinerMap.putIfAbsent(video.pubkey, _VinerAggregator.new);
    final loops = video.originalLoops ?? 0;
    aggregator.totalLoops = aggregator.totalLoops + loops;
    aggregator.videoCount += 1;
    // Capture author name from first video that has one
    if (aggregator.authorName == null && video.authorName != null) {
      aggregator.authorName = video.authorName;
    }
    // Capture author avatar from first video that has one
    if (aggregator.authorAvatar == null && video.authorAvatar != null) {
      aggregator.authorAvatar = video.authorAvatar;
    }
  }

  // Convert to ClassicViner list and sort by total loops
  final viners =
      vinerMap.entries
          .map(
            (e) => ClassicViner(
              pubkey: e.key,
              totalLoops: e.value.totalLoops,
              videoCount: e.value.videoCount,
              authorName: e.value.authorName,
              authorAvatar: e.value.authorAvatar,
            ),
          )
          .where((v) => v.totalLoops > 0)
          .toList()
        ..sort((a, b) => b.totalLoops.compareTo(a.totalLoops));

  Log.info(
    '🎬 TopClassicViners: Found ${viners.length} unique Viners',
    name: 'ClassicVinesProvider',
    category: LogCategory.video,
  );

  // Get top 20 Viners
  final topViners = viners.take(20).toList();
  _prefetchMissingVinerProfiles(ref, topViners);

  return topViners;
}

void _prefetchMissingVinerProfiles(Ref ref, List<ClassicViner> topViners) {
  // Prefetch profiles for Viners without avatars from REST API
  // This ensures avatar images are available when the slider renders
  final vinersNeedingProfiles = topViners
      .where((v) => v.authorAvatar == null || v.authorAvatar!.isEmpty)
      .map((v) => v.pubkey)
      .toList();

  if (vinersNeedingProfiles.isNotEmpty) {
    Log.info(
      '🎬 TopClassicViners: Prefetching ${vinersNeedingProfiles.length} profiles for Viners without avatars',
      name: 'ClassicVinesProvider',
      category: LogCategory.video,
    );
    // Fire-and-forget profile prefetch - don't await
    final profileRepository = ref.read(profileRepositoryProvider);
    // TODO(any): Consider making profile repository not nullable
    if (profileRepository != null) {
      unawaited(
        profileRepository.fetchBatchProfiles(pubkeys: vinersNeedingProfiles),
      );
    }
  }
}

/// Helper class for aggregating Viner stats
class _VinerAggregator {
  int totalLoops = 0;
  int videoCount = 0;
  String? authorName; // Capture from first video with a name
  String? authorAvatar; // Capture from first video with an avatar
}
