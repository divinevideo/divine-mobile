// ABOUTME: Typed repository and diagnostics for creator analytics data loading.
// ABOUTME: Normalizes Funnelcake responses and tracks metric provenance.

import 'dart:async';
import 'dart:math' as math;

import 'package:async/async.dart' show Result;
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:models/models.dart';
import 'package:openvine/utils/expected_network_error.dart';
import 'package:pool/pool.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

/// Provenance source for analytics values.
enum AnalyticsDataSource {
  videoStats,
  authorVideos,
  bulkVideoStats,
  videoViewsEndpoint,
  socialCounts,
}

/// User-facing failure class for the required analytics load.
enum CreatorAnalyticsFailureKind {
  serverUnavailable,
  connectionIssue,
  unableToLoad,
}

/// Exception thrown when the required creator analytics load cannot continue.
class CreatorAnalyticsLoadException implements Exception {
  const CreatorAnalyticsLoadException(this.kind, {this.cause});

  final CreatorAnalyticsFailureKind kind;
  final Object? cause;

  @override
  String toString() => 'CreatorAnalyticsLoadException: ${kind.name}';
}

/// Diagnostics to explain data quality and endpoint contribution.
class CreatorAnalyticsDiagnostics {
  const CreatorAnalyticsDiagnostics({
    required this.totalVideos,
    required this.videosWithAnyViews,
    required this.videosMissingViews,
    required this.videosHydratedByBulkStats,
    required this.videosHydratedByViewsEndpoint,
    required this.sourcesUsed,
    required this.fetchedAt,
    this.failedSources = const {},
    this.videoCatalogTruncated = false,
  });

  final int totalVideos;
  final int videosWithAnyViews;
  final int videosMissingViews;
  final int videosHydratedByBulkStats;
  final int videosHydratedByViewsEndpoint;
  final Set<AnalyticsDataSource> sourcesUsed;
  final Set<AnalyticsDataSource> failedSources;
  final DateTime fetchedAt;
  final bool videoCatalogTruncated;

  bool get hasAnyViewData => videosWithAnyViews > 0;
}

/// Final creator analytics payload returned to UI.
class CreatorAnalyticsSnapshot {
  const CreatorAnalyticsSnapshot({
    required this.videos,
    required this.socialCounts,
    required this.diagnostics,
  });

  final List<VideoEvent> videos;
  final SocialCounts? socialCounts;
  final CreatorAnalyticsDiagnostics diagnostics;
}

/// One of the creator's sounds with the number of videos that use it.
class CreatorSound extends Equatable {
  const CreatorSound({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.videoCount,
  });

  /// The audio event id.
  final String id;

  /// The sound's title; empty when the event carries none.
  final String title;

  /// When the audio event was created.
  final DateTime createdAt;

  /// The videos using the sound, counted the way the sound page counts them,
  /// so the two screens always agree.
  final int videoCount;

  @override
  List<Object?> get props => [id, title, createdAt, videoCount];
}

/// Counts the videos that use the sound with [soundId], or returns `null`
/// when no count is available.
typedef SoundVideoCounter = Future<int?> Function(String soundId);

/// Reads the newest revision of the post at a `kind:pubkey:d-tag` address.
typedef LatestPostRevisionReader = Future<LatestVideoRevision> Function(
  String coordinate,
);

/// Repository used by creator analytics screens.
abstract class CreatorAnalyticsRepository {
  Future<CreatorAnalyticsSnapshot> fetchCreatorAnalytics(String pubkey);

  /// The sounds [pubkey] has published, most used first.
  ///
  /// Throws [CreatorAnalyticsLoadException] when the sounds cannot be loaded.
  Future<List<CreatorSound>> fetchCreatorSounds(String pubkey);

  /// The event id the post at [coordinate] has now, or null when there is no
  /// post there.
  ///
  /// The compact stats catalog names a video only by its newest event id, so
  /// an edited post is found in a snapshot through this.
  ///
  /// Throws [CreatorAnalyticsLoadException] when nothing could answer.
  Future<String?> fetchLatestEventId(String coordinate);
}

/// Funnelcake-backed implementation with layered fallbacks.
///
/// Social counts are cached per-pubkey for [socialCountsCacheDuration]
/// (default 5 min) to avoid redundant requests when the analytics screen
/// is reopened within a short period.
class FunnelcakeCreatorAnalyticsRepository
    implements CreatorAnalyticsRepository {
  FunnelcakeCreatorAnalyticsRepository(
    this._client, {
    Duration socialCountsCacheDuration = const Duration(minutes: 5),
    Set<String> Function()? locallyDeletedEventIds,
    SoundVideoCounter? countVideosUsingSound,
    LatestPostRevisionReader? readLatestRevision,
  }) : _socialCountsCacheDuration = socialCountsCacheDuration,
       _locallyDeletedEventIds = locallyDeletedEventIds ?? _noDeletedEventIds,
       _countVideosUsingSound = countVideosUsingSound ?? _noVideoCount,
       _readLatestRevision = readLatestRevision;

  /// Sounds requested per page by [fetchCreatorSounds].
  static const creatorSoundsPageSize = 100;

  /// Pages [fetchCreatorSounds] reads at most, so a creator with a long
  /// history still costs a bounded number of requests.
  static const creatorSoundsMaxPages = 4;

  /// Sounds whose videos [fetchCreatorSounds] counts, and so the most it
  /// returns.
  static const creatorSoundsRecountLimit = 10;

  /// Videos requested per page by [fetchCreatorAnalytics].
  static const authorVideosPageSize = 100;

  /// Pages [fetchCreatorAnalytics] reads at most. No active creator is near
  /// it; it only bounds the load for the largest imported Vine archives.
  static const authorVideosMaxPages = 50;

  /// The day after Vine shut down. Only videos first published before it can
  /// have archived engagement.
  static final int _vineEndSeconds =
      DateTime.utc(2017, 1, 18).millisecondsSinceEpoch ~/ 1000;

  // A speculative page can outlive the catalog load. Share its budget
  // with bulk requests so the next phase cannot exceed four active reads.
  final _catalogRequests = Pool(4);

  Future<void> _runRequests<T>(
    Iterable<T> requests,
    Future<void> Function(T) send,
  ) async {
    await Future.wait([
      for (final item in requests)
        _catalogRequests.withResource(() => send(item)),
    ]);
  }

  /// Videos whose views are requested one by one when bulk stats fail: as many
  /// as one failed bulk request leaves open. More would run into the API's
  /// rate limit during an outage.
  static const videoViewsFallbackLimit = 100;

  final FunnelcakeApiClient _client;
  final Duration _socialCountsCacheDuration;

  /// Event ids this device has deleted, read at call time.
  ///
  /// The sounds endpoint still lists a sound after its NIP-09 deletion, so
  /// without this a creator would keep seeing a sound they just removed.
  final Set<String> Function() _locallyDeletedEventIds;

  /// Counts a sound's videos the way the sound page does.
  ///
  /// Without one, [fetchCreatorSounds] can count nothing and fails with a
  /// connection issue for any creator who has sounds.
  final SoundVideoCounter _countVideosUsingSound;

  /// Without one, [fetchLatestEventId] finds no post.
  final LatestPostRevisionReader? _readLatestRevision;

  static Set<String> _noDeletedEventIds() => const {};

  static Future<int?> _noVideoCount(String soundId) async => null;

  final _socialCountsCache = <String, SocialCounts?>{};
  final _socialCountsCachedAt = <String, DateTime>{};

  bool _isSocialCountsCacheValid(String pubkey) {
    final cachedAt = _socialCountsCachedAt[pubkey];
    return cachedAt != null &&
        DateTime.now().difference(cachedAt) < _socialCountsCacheDuration;
  }

  Future<SocialCounts?> _getSocialCounts(String pubkey) async {
    if (_isSocialCountsCacheValid(pubkey)) {
      return _socialCountsCache[pubkey];
    }
    final result = await _client.getSocialCounts(pubkey);
    _socialCountsCache[pubkey] = result;
    _socialCountsCachedAt[pubkey] = DateTime.now();
    return result;
  }

  @override
  Future<CreatorAnalyticsSnapshot> fetchCreatorAnalytics(String pubkey) async {
    if (!_client.isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }
    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final sourcesUsed = <AnalyticsDataSource>{};
    final failedSources = <AnalyticsDataSource>{};

    final socialFuture = _getSocialCountsTolerant(
      pubkey,
      failedSources,
      sourcesUsed,
    );
    final _AuthorVideosResult authorResult;
    final bool haveStats;
    try {
      final counted = await _fetchVideosWithStats(
        pubkey,
        sourcesUsed,
        failedSources,
      );
      haveStats = counted != null;
      authorResult = counted ?? await _fetchAuthorVideos(pubkey, failedSources);
    } on Exception catch (e) {
      // The concurrent social-counts fetch can still complete with an Error
      // (the tolerant wrapper only catches Exceptions, so invariants keep
      // propagating on the success path). Nobody awaits it anymore once this
      // load aborts, so absorb it here rather than leaking an unhandled
      // async error.
      socialFuture.ignore();
      throw CreatorAnalyticsLoadException(
        _classifyRequiredLoadFailure(e),
        cause: e,
      );
    }
    if (haveStats) {
      sourcesUsed.add(AnalyticsDataSource.videoStats);
      return CreatorAnalyticsSnapshot(
        videos: authorResult.videos,
        socialCounts: await socialFuture,
        diagnostics: CreatorAnalyticsDiagnostics(
          totalVideos: authorResult.videos.length,
          videosWithAnyViews: authorResult.videos.length,
          videosMissingViews: 0,
          videosHydratedByBulkStats: 0,
          videosHydratedByViewsEndpoint: 0,
          sourcesUsed: sourcesUsed,
          failedSources: failedSources,
          fetchedAt: DateTime.now(),
          videoCatalogTruncated: authorResult.truncated,
        ),
      );
    }
    if (authorResult.videos.isNotEmpty) {
      sourcesUsed.add(AnalyticsDataSource.authorVideos);
    }

    final bulkResult = await _enrichVideosWithBulkStatsTolerant(
      authorResult.videos,
      failedSources,
    );
    var hydratedVideos = bulkResult.videos;
    if (bulkResult.hydratedCount > 0) {
      sourcesUsed.add(AnalyticsDataSource.bulkVideoStats);
    }

    final endpointResult = await _hydrateVideoViewStatsTolerant(
      hydratedVideos,
      failedSources,
    );
    hydratedVideos = endpointResult.videos;
    if (endpointResult.hydratedCount > 0) {
      sourcesUsed.add(AnalyticsDataSource.videoViewsEndpoint);
    }

    // Match the stats endpoint's exact (kind, author, d-tag) identity.
    // The profile feed's case-insensitive key can combine distinct posts.
    // Merge only after hydration so earlier edits keep their higher counts.
    final byAddress = <String, VideoEvent>{};
    for (final video in hydratedVideos) {
      byAddress.update(
        video.addressableId ?? video.id,
        (previous) => mergeProfileFeedVideos(previous, video),
        ifAbsent: () => video,
      );
    }
    final videos = byAddress.values.toList()..sort(compareProfileFeedVideos);

    final social = await socialFuture;
    final withViewData = videos
        .where((video) => extractVideoViews(video) != null)
        .length;

    return CreatorAnalyticsSnapshot(
      videos: videos,
      socialCounts: social,
      diagnostics: CreatorAnalyticsDiagnostics(
        totalVideos: videos.length,
        videosWithAnyViews: withViewData,
        videosMissingViews: videos.length - withViewData,
        videosHydratedByBulkStats: bulkResult.hydratedCount,
        videosHydratedByViewsEndpoint: endpointResult.hydratedCount,
        sourcesUsed: sourcesUsed,
        failedSources: failedSources,
        fetchedAt: DateTime.now(),
        videoCatalogTruncated: authorResult.truncated,
      ),
    );
  }

  /// Funnelcake's `usage_count` adds one for every video event version it
  /// stores and never subtracts, so a republished or deleted video keeps
  /// counting and the figure runs ahead of the sound page. It is still an
  /// upper bound, so it picks the [creatorSoundsRecountLimit] likeliest
  /// sounds; those are then counted the way the sound page counts them and
  /// ranked by that count.
  ///
  /// A sound whose count is unavailable is left out rather than shown with
  /// Funnelcake's figure.
  @override
  Future<List<CreatorSound>> fetchCreatorSounds(String pubkey) async {
    final List<SoundStats> sounds;
    try {
      sounds = await _fetchAllCreatorSounds(pubkey);
    } on Exception catch (e) {
      throw CreatorAnalyticsLoadException(
        _classifyRequiredLoadFailure(e),
        cause: e,
      );
    }

    final deleted = _locallyDeletedEventIds();
    final candidates =
        sounds.where((sound) => !deleted.contains(sound.id)).toList()
          ..sort((a, b) {
            final byUsage = b.usageCount.compareTo(a.usageCount);
            return byUsage != 0 ? byUsage : b.createdAt.compareTo(a.createdAt);
          });

    // TODO(funnelcake#1314): Show usage_count and drop this recount once it
    // counts only live videos.
    final counted = await Future.wait(
      candidates.take(creatorSoundsRecountLimit).map(_countCreatorSound),
    );
    // Stable, so sounds that tie on both keep Funnelcake's order.
    final ranked = counted.nonNulls.toList();
    mergeSort(
      ranked,
      compare: (a, b) {
        final byCount = b.videoCount.compareTo(a.videoCount);
        return byCount != 0 ? byCount : b.createdAt.compareTo(a.createdAt);
      },
    );
    if (ranked.isEmpty && candidates.isNotEmpty) {
      throw const CreatorAnalyticsLoadException(
        CreatorAnalyticsFailureKind.connectionIssue,
      );
    }
    return ranked;
  }

  @override
  Future<String?> fetchLatestEventId(String coordinate) async {
    final LatestVideoRevision? revision;
    try {
      revision = await _readLatestRevision?.call(coordinate);
    } on Exception catch (e) {
      throw CreatorAnalyticsLoadException(
        _classifyRequiredLoadFailure(e),
        cause: e,
      );
    }
    return switch (revision) {
      LatestVideoRevisionFound(:final event) => event.id,
      LatestVideoRevisionAbsent() || null => null,
      LatestVideoRevisionUnknown() => throw const CreatorAnalyticsLoadException(
        CreatorAnalyticsFailureKind.connectionIssue,
      ),
    };
  }

  Future<CreatorSound?> _countCreatorSound(SoundStats sound) async {
    final int? videoCount;
    try {
      videoCount = await _countVideosUsingSound(sound.id);
    } on Exception catch (e) {
      Log.warning(
        'Failed to count videos using sound ${sound.id}: $e',
        name: 'CreatorAnalyticsRepository',
        category: LogCategory.api,
      );
      return null;
    }
    if (videoCount == null) return null;
    return CreatorSound(
      id: sound.id,
      title: sound.title,
      createdAt: sound.createdAt,
      videoCount: videoCount,
    );
  }

  /// Reads the creator's sounds newest first, stopping at a short page or
  /// after [creatorSoundsMaxPages], so the most used sounds are ranked across
  /// the whole bounded window rather than just the newest page.
  ///
  /// The endpoint pages by creation time, so a sound published between two
  /// requests shifts every row and a page can repeat one. A repeated sound is
  /// kept once, with its highest count, so it never takes two rank slots.
  ///
  /// An entry without an id cannot be opened, so it is skipped. The page
  /// length is read before that, so a skipped entry never ends paging early.
  Future<List<SoundStats>> _fetchAllCreatorSounds(String pubkey) async {
    final byId = <String, SoundStats>{};
    for (var page = 0; page < creatorSoundsMaxPages; page++) {
      final batch = await _client.getUserSounds(
        pubkey: pubkey,
        limit: creatorSoundsPageSize,
        offset: page * creatorSoundsPageSize,
      );
      for (final sound in batch) {
        if (sound.id.isEmpty) continue;
        final seen = byId[sound.id];
        if (seen == null || sound.usageCount > seen.usageCount) {
          byId[sound.id] = sound;
        }
      }
      if (batch.length < creatorSoundsPageSize) break;
    }
    return byId.values.toList();
  }

  /// Reads the compact catalog, or returns null when paging is required.
  Future<_AuthorVideosResult?> _fetchVideosWithStats(
    String pubkey,
    Set<AnalyticsDataSource> sourcesUsed,
    Set<AnalyticsDataSource> failedSources,
  ) async {
    try {
      final result = await _client.getUserVideoStats(pubkey: pubkey);
      final videos = [
        for (final stats in result.videos) _videoFromStats(stats, pubkey),
      ];
      // Live counters alone cannot tell us which posts also have archived
      // engagement. Fetch only missing baselines, keeping the compact
      // catalog, publication dates and live counters even on partial failure.
      // Each lookup returns whole videos, up to 4 MB per 100, so ask only for
      // those that can be Vines.
      final missing = <String, int>{
        for (final (index, stats) in result.videos.indexed)
          if (!stats.hasArchiveCounts && stats.publishedAt < _vineEndSeconds)
            stats.id: index,
      };
      Future<void> loadArchiveCounts(List<String> ids) async {
        try {
          final rows = await _client.getVideosByIds(ids);
          for (final row in rows) {
            if (row.pubkey != pubkey) continue;
            final index = missing.remove(row.id);
            if (index == null) continue;
            final original = row.toVideoEvent();
            final video = videos[index];
            videos[index] = video.copyWith(
              originalLikes: video.originalLikes ?? original.originalLikes,
              originalComments:
                  video.originalComments ?? original.originalComments,
              originalReposts:
                  video.originalReposts ?? original.originalReposts,
            );
            sourcesUsed.add(AnalyticsDataSource.bulkVideoStats);
          }
        } on Exception catch (e, stackTrace) {
          Log.error(
            'Failed to load archived creator engagement',
            name: 'CreatorAnalyticsRepository',
            category: LogCategory.video,
            error: e,
            stackTrace: stackTrace,
          );
        }
      }

      final chunks = missing.keys.toList().slices(
        FunnelcakeApiClient.maxVideosPerBulkRequest,
      );
      await _runRequests(chunks, loadArchiveCounts);
      // The screen suppresses incomplete engagement totals for this source.
      if (missing.isNotEmpty) {
        failedSources.add(AnalyticsDataSource.bulkVideoStats);
      }
      return _AuthorVideosResult(videos: videos, truncated: result.hasMore);
    } on FunnelcakeNotFoundException {
      return null;
    } on FunnelcakeApiException catch (e, stackTrace) {
      Log.error(
        'Failed to fetch creator analytics video stats, paging instead',
        name: 'CreatorAnalyticsRepository',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  VideoEvent _videoFromStats(UserVideoStats stats, String pubkey) => VideoEvent(
    id: stats.id,
    pubkey: pubkey,
    createdAt: stats.publishedAt,
    content: '',
    timestamp: DateTime.fromMillisecondsSinceEpoch(
      stats.publishedAt * 1000,
      isUtc: true,
    ),
    title: stats.title,
    rawTags: {
      'views': '${stats.views}',
      'unique_viewers': '${stats.uniqueViewers}',
    },
    originalLikes: stats.embeddedLikes,
    originalComments: stats.embeddedComments,
    originalReposts: stats.embeddedReposts,
    nostrLikeCount: stats.reactions,
    nostrCommentCount: stats.comments,
    nostrRepostCount: stats.reposts,
  );

  /// Reads the creator's videos newest first, up to [authorVideosMaxPages].
  ///
  /// The first page goes alone, so most creators cost a single request. The
  /// rest load side by side, which is why they page by offset: a timestamp
  /// cursor is only known once the page before it has arrived. A video
  /// published in between shifts every row, so a page can repeat one; the
  /// caller's merge keeps it once.
  ///
  /// Throws when the first page fails. When a later one does, the videos
  /// before it are kept and the result is marked as truncated.
  Future<_AuthorVideosResult> _fetchAuthorVideos(
    String pubkey,
    Set<AnalyticsDataSource> failedSources,
  ) async {
    final first = await _catalogRequests.withResource(
      () => _fetchAuthorVideosPage(pubkey, 0),
    );
    final collected = [...first.videos];
    if (!first.hasMore) {
      return _AuthorVideosResult(videos: collected, truncated: false);
    }

    var stopped = false;
    Future<_AuthorVideosPage?> readPage(int index) async {
      if (stopped) return null;
      final page = await _fetchAuthorVideosPageTolerant(pubkey, index);
      if (page == null || !page.hasMore) stopped = true;
      return page;
    }

    // Consume in offset order and return at the first gap or end. Capture
    // errors immediately since later requests can finish first, including
    // speculative pages we never need to await.
    final pages = [
      for (var i = 1; i < authorVideosMaxPages; i++)
        Result.capture(_catalogRequests.withResource(() => readPage(i))),
    ];
    for (final pending in pages) {
      final page = await Result.release(pending);
      if (page == null) {
        failedSources.add(AnalyticsDataSource.authorVideos);
        return _AuthorVideosResult(videos: collected, truncated: true);
      }
      collected.addAll(page.videos);
      if (!page.hasMore) {
        return _AuthorVideosResult(videos: collected, truncated: false);
      }
    }

    return _AuthorVideosResult(videos: collected, truncated: true);
  }

  Future<_AuthorVideosPage?> _fetchAuthorVideosPageTolerant(
    String pubkey,
    int page,
  ) async {
    try {
      return await _fetchAuthorVideosPage(pubkey, page);
    } on Exception catch (e, stackTrace) {
      Log.error(
        'Failed to fetch creator analytics videos page $page',
        name: 'CreatorAnalyticsRepository',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<_AuthorVideosPage> _fetchAuthorVideosPage(
    String pubkey,
    int page,
  ) async {
    // The v2 feed breaks publication-time ties by revision and event ID,
    // and reports has_more even on a full final page. The single-author
    // route can return tied rows in different orders across offsets.
    final result = await _client.getVideosByAuthors(
      requireValidPage: true,
      authors: [pubkey],
      limit: authorVideosPageSize,
      offset: page * authorVideosPageSize,
      sort: 'published',
    );
    // As in the profile feed, count only authored posts. Collapse edit
    // siblings after hydration so the merge can preserve their counts.
    return _AuthorVideosPage(
      videos: result.videos
          .toVideoEvents()
          .where((video) => !video.isRepost && video.pubkey == pubkey)
          .toList(),
      hasMore: result.hasMore ?? result.serverItemCount >= authorVideosPageSize,
    );
  }

  Future<SocialCounts?> _getSocialCountsTolerant(
    String pubkey,
    Set<AnalyticsDataSource> failedSources,
    Set<AnalyticsDataSource> sourcesUsed,
  ) async {
    try {
      final result = await _getSocialCounts(pubkey);
      sourcesUsed.add(AnalyticsDataSource.socialCounts);
      return result;
    } on Exception catch (e, stackTrace) {
      failedSources.add(AnalyticsDataSource.socialCounts);
      Log.error(
        'Failed to fetch creator analytics social counts',
        name: 'CreatorAnalyticsRepository',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<_HydrationResult> _enrichVideosWithBulkStatsTolerant(
    List<VideoEvent> videos,
    Set<AnalyticsDataSource> failedSources,
  ) async {
    try {
      final result = await _enrichVideosWithBulkStats(videos);
      if (result.hadFailures) {
        failedSources.add(AnalyticsDataSource.bulkVideoStats);
      }
      return result;
    } on Exception catch (e, stackTrace) {
      failedSources.add(AnalyticsDataSource.bulkVideoStats);
      Log.error(
        'Failed to hydrate creator analytics videos with bulk stats',
        name: 'CreatorAnalyticsRepository',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return _HydrationResult(videos: videos, hydratedCount: 0);
    }
  }

  Future<_HydrationResult> _enrichVideosWithBulkStats(
    List<VideoEvent> videos,
  ) async {
    if (videos.isEmpty) {
      return const _HydrationResult(videos: [], hydratedCount: 0);
    }

    final ids = videos.map((video) => video.id).where((id) => id.isNotEmpty);
    final statsById = <String, BulkVideoStatsEntry>{};
    var hadFailures = false;

    // Tolerance is per chunk: one chunk failing must not discard the stats
    // the others fetched.
    Future<void> fetchChunk(List<String> chunk) async {
      try {
        final chunkResponse = await _client.getBulkVideoStats(chunk);
        statsById.addAll(chunkResponse.stats);
      } on Exception catch (e, stackTrace) {
        hadFailures = true;
        Log.error(
          'Failed to hydrate creator analytics videos with bulk stats',
          name: 'CreatorAnalyticsRepository',
          category: LogCategory.video,
          error: e,
          stackTrace: stackTrace,
        );
      }
    }

    await _runRequests(ids.slices(100), fetchChunk);

    if (statsById.isEmpty) {
      return _HydrationResult(
        videos: videos,
        hydratedCount: 0,
        hadFailures: hadFailures,
      );
    }

    var hydratedCount = 0;
    final hydrated = videos.map((video) {
      final stats = statsById[video.id];
      if (stats == null) return video;

      final mergedTags = <String, String>{...video.rawTags};
      var updated = false;
      // rawTags['loops'] / originalLoops mean "archival Vine loop count";
      // only embedded_loops qualifies — bulk `loops` is a live computed
      // value that would clobber the Vine-era count.
      if (stats.embeddedLoops != null) {
        mergedTags['loops'] = stats.embeddedLoops!.toString();
        updated = true;
      }
      // The author feed reads live totals. A positive bulk count can
      // come from an older snapshot, so only fill missing views here.
      if (stats.views != null && extractVideoViews(video) == null) {
        mergedTags['views'] = stats.views!.toString();
        updated = true;
      }
      if (stats.uniqueViewers != null) {
        mergedTags['unique_viewers'] = stats.uniqueViewers!.toString();
        updated = true;
      }
      // Without views the answer means nobody has watched the video yet. The
      // per-video endpoint reads the same data and reports it as zero, so
      // asking it again would cost one request per unwatched video.
      if (stats.views == null && stats.uniqueViewers == null) {
        if (extractVideoViews(video) == null) mergedTags['views'] = '0';
        if (extractUniqueViewers(video) == null) {
          mergedTags['unique_viewers'] = '0';
        }
        updated = true;
      }
      if (video.nostrLikeCount != stats.reactions ||
          video.nostrCommentCount != stats.comments ||
          video.nostrRepostCount != stats.reposts) {
        updated = true;
      }
      if (updated) hydratedCount++;

      return video.copyWith(
        rawTags: mergedTags,
        originalLoops: stats.embeddedLoops ?? video.originalLoops,
        originalLikes: video.originalLikes,
        originalComments: video.originalComments,
        originalReposts: video.originalReposts,
        nostrLikeCount: stats.reactions,
        nostrCommentCount: stats.comments,
        nostrRepostCount: stats.reposts,
      );
    }).toList();

    return _HydrationResult(
      videos: hydrated,
      hydratedCount: hydratedCount,
      hadFailures: hadFailures,
    );
  }

  Future<_HydrationResult> _hydrateVideoViewStatsTolerant(
    List<VideoEvent> videos,
    Set<AnalyticsDataSource> failedSources,
  ) async {
    try {
      final result = await _hydrateVideoViewStats(videos);
      if (result.hadFailures) {
        failedSources.add(AnalyticsDataSource.videoViewsEndpoint);
      }
      return result;
    } on Exception catch (e, stackTrace) {
      failedSources.add(AnalyticsDataSource.videoViewsEndpoint);
      Log.error(
        'Failed to hydrate creator analytics videos with view counts',
        name: 'CreatorAnalyticsRepository',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return _HydrationResult(videos: videos, hydratedCount: 0);
    }
  }

  Future<_HydrationResult> _hydrateVideoViewStats(
    List<VideoEvent> videos,
  ) async {
    if (videos.isEmpty) {
      return const _HydrationResult(videos: [], hydratedCount: 0);
    }

    final videosMissingStats = videos.where((video) {
      final hasViews = extractVideoViews(video) != null;
      final hasUniqueViewers = extractUniqueViewers(video) != null;
      return (!hasViews || !hasUniqueViewers) && video.id.isNotEmpty;
    }).toList();

    if (videosMissingStats.isEmpty) {
      return _HydrationResult(videos: videos, hydratedCount: 0);
    }

    final fetchedStats = <String, VideoViewStats>{};
    var hadFailures = videosMissingStats.length > videoViewsFallbackLimit;

    for (final chunk
        in videosMissingStats.take(videoViewsFallbackLimit).slices(12)) {
      final counts = await Future.wait(
        chunk.map((video) async {
          try {
            return await _client.getVideoViewStats(video.id);
          } on Exception catch (e, stackTrace) {
            hadFailures = true;
            Log.error(
              'Failed to hydrate creator analytics video view count',
              name: 'CreatorAnalyticsRepository',
              category: LogCategory.video,
              error: e,
              stackTrace: stackTrace,
            );
            return null;
          }
        }),
      );
      for (var i = 0; i < chunk.length; i++) {
        final stats = counts[i];
        if (stats != null) {
          fetchedStats[chunk[i].id] = stats;
        }
      }
    }

    if (fetchedStats.isEmpty) {
      return _HydrationResult(
        videos: videos,
        hydratedCount: 0,
        hadFailures: hadFailures,
      );
    }

    var hydratedCount = 0;
    final hydrated = videos.map((video) {
      final stats = fetchedStats[video.id];
      if (stats == null) return video;
      hydratedCount++;
      final mergedTags = <String, String>{...video.rawTags};
      if (extractVideoViews(video) == null && stats.views != null) {
        mergedTags['views'] = '${stats.views}';
      }
      if (extractUniqueViewers(video) == null && stats.uniqueViewers != null) {
        mergedTags['unique_viewers'] = '${stats.uniqueViewers}';
      }
      return video.copyWith(rawTags: mergedTags);
    }).toList();

    return _HydrationResult(
      videos: hydrated,
      hydratedCount: hydratedCount,
      hadFailures: hadFailures,
    );
  }
}

CreatorAnalyticsFailureKind _classifyRequiredLoadFailure(Exception error) {
  if (error is FunnelcakeApiException && error.statusCode >= 500) {
    return CreatorAnalyticsFailureKind.serverUnavailable;
  }
  // The client wraps every transport failure before it reaches here: a
  // timeout becomes FunnelcakeTimeoutException, and a raw SocketException is
  // carried as the `cause` of a FunnelcakeException. So we match the wrapped
  // timeout type and unwrap the cause; a bare TimeoutException or an
  // unwrapped network error never arrives on this path.
  if (error is FunnelcakeTimeoutException ||
      _isExpectedNetworkException(_funnelcakeCause(error))) {
    return CreatorAnalyticsFailureKind.connectionIssue;
  }
  return CreatorAnalyticsFailureKind.unableToLoad;
}

Object? _funnelcakeCause(Exception error) {
  if (error is FunnelcakeException) return error.cause;
  return null;
}

bool _isExpectedNetworkException(Object? error) =>
    error != null && isExpectedNetworkFailure(error);

class _HydrationResult {
  const _HydrationResult({
    required this.videos,
    required this.hydratedCount,
    this.hadFailures = false,
  });

  final List<VideoEvent> videos;
  final int hydratedCount;
  final bool hadFailures;
}

class _AuthorVideosPage {
  const _AuthorVideosPage({required this.videos, required this.hasMore});

  final List<VideoEvent> videos;
  final bool hasMore;
}

class _AuthorVideosResult {
  const _AuthorVideosResult({required this.videos, required this.truncated});

  final List<VideoEvent> videos;
  final bool truncated;
}

/// Extracts total views from supported tags.
int? extractVideoViews(VideoEvent video) {
  int? parse(String? value) {
    if (value == null) return null;
    final normalized = value.replaceAll(',', '').trim();
    if (normalized.isEmpty) return null;
    final asInt = int.tryParse(normalized);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(normalized);
    return asDouble?.toInt();
  }

  const keys = ['views', 'view_count', 'total_views'];

  for (final key in keys) {
    final parsed = parse(video.rawTags[key]);
    if (parsed != null) return parsed;
  }
  return null;
}

/// Extracts a distinct viewer count when available.
///
/// `unique_viewers` and `unique_views` are aliases for the same count. When
/// both are present, the higher non-negative value wins so an older alias
/// cannot be hidden by a smaller canonical tag.
int? extractUniqueViewers(VideoEvent video) {
  int? highest;
  for (final key in const ['unique_viewers', 'unique_views']) {
    final value = video.rawTags[key];
    if (value == null) continue;
    final normalized = value.replaceAll(',', '').trim();
    final parsed =
        int.tryParse(normalized) ?? double.tryParse(normalized)?.toInt();
    if (parsed == null || parsed < 0) continue;
    highest = highest == null ? parsed : math.max(highest, parsed);
  }
  return highest;
}
