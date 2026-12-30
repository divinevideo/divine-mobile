// ABOUTME: Tests for ProfileFeedCubit — cold load, pagination (REST + Nostr),
// ABOUTME: realtime/optimistic add, filtering-on-every-emit, the spinner
// ABOUTME: machine, error channels, and the C5 Nostr-loadMore count-preserve fix.

import 'dart:async';
import 'dart:math' as math;

import 'package:analytics/analytics.dart';
import 'package:cache_sync/cache_sync.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show EventKind, ReadScope;
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_shared/profile_video_snapshot.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:openvine/repositories/profile_pins_repository.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/screen_load_recorder.dart';
import '../../helpers/stub_video_visibility.dart';
import '../../helpers/test_pubkeys.dart';
import '../../helpers/test_video_visibility_policy.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockProfilePinsRepository extends Mock
    implements ProfilePinsRepository {}

class _ExpiringPinnedVideo extends VideoEvent {
  _ExpiringPinnedVideo(this._hasExpired)
    : super(
        id: 'expiring',
        pubkey: _author,
        createdAt: 2000,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(2000000),
        videoUrl: 'https://example.com/expiring.mp4',
        addressableDTag: 'expiring',
      );

  final bool Function() _hasExpired;

  @override
  int? get expirationTimestamp => _hasExpired() ? 0 : null;
}

/// In-memory [CacheDao] so the cubit's [CacheSync] reads/writes are isolated
/// per test without touching disk.
class _InMemoryCacheDao implements CacheDao {
  final Map<String, String> _store = {};

  /// Keys whose entries read as expired, as a past-TTL row would.
  final Set<String> staleKeys = {};

  @override
  Future<CacheEntry?> readEntry(String key) async {
    final payload = _store[key];
    return payload == null
        ? null
        : CacheEntry(payload: payload, isStale: staleKeys.contains(key));
  }

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {
    _store[key] = payload;
  }

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<void> deletePrefix(String prefix) async =>
      _store.removeWhere((key, _) => key.startsWith(prefix));

  @override
  Future<int> totalPayloadBytes() async =>
      _store.values.fold<int>(0, (sum, v) => sum + v.length);

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

const _author =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

VideoEvent _video(
  String id, {
  String pubkey = _author,
  int createdAt = 1000,
  int? originalLikes,
  String? vineId,
  String? dTag,
  String? dimensions,
  int? eventKind,
  int? signedAt,
}) {
  return VideoEvent(
    id: id,
    pubkey: pubkey,
    createdAt: createdAt,
    content: '',
    timestamp: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
    videoUrl: 'https://example.com/$id.mp4',
    originalLikes: originalLikes,
    vineId: vineId,
    addressableDTag: dTag,
    dimensions: dimensions,
    eventKind: eventKind,
    eventCreatedAt: signedAt,
  );
}

/// The kind-34236 coordinate a pin list stores for a video with [dTag].
String _coordinate(String dTag, {String pubkey = _author}) =>
    '34236:$pubkey:$dTag';

AuthorFeedResult _result(
  List<VideoEvent> videos, {
  int? totalCount,
  int? nextBefore,
  bool? hasMore,
  bool isFromCache = false,
}) {
  return AuthorFeedResult(
    authorPubkey: _author,
    videos: videos,
    totalCount: totalCount,
    nextBefore: nextBefore,
    // Null: the relays alone answered.
    newestListed: hasMore == null || videos.isEmpty
        ? null
        : videos.map((v) => v.nostrCreatedAt).reduce(math.max),
    hasMore: hasMore,
    isFromCache: isFromCache,
  );
}

/// Holds the mocks + captured VES listener callbacks so realtime paths can be
/// driven from tests.
class _Harness {
  _Harness() {
    when(() => ves.authorVideos(any())).thenReturn(const <VideoEvent>[]);
    policy = testVideoVisibilityPolicy(blocklistRepository: blocklist);
    when(() => ves.isVideoEventKnownDeleted(any())).thenReturn(false);
    when(() => ves.subscribeToUserVideos(any())).thenAnswer((_) async {});
    when(
      () => ves.queryHistoricalUserVideos(any(), until: any(named: 'until')),
    ).thenAnswer((_) async => true);
    when(() => ves.addListener(any())).thenAnswer((i) {
      onChanged = i.positionalArguments[0] as void Function();
    });
    when(() => ves.removeListener(any())).thenReturn(null);
    when(() => ves.addVideoUpdateListener(any())).thenAnswer((i) {
      onUpdate = i.positionalArguments[0] as void Function(VideoEvent);
      return () {};
    });
    when(() => blocklist.shouldFilterFromFeeds(any())).thenReturn(false);
    when(() => blocklist.canUnblock(any())).thenReturn(true);
    when(() => pins.readCached(any())).thenAnswer((_) async => null);
    when(() => pins.fetch(any())).thenAnswer((_) async => const []);
    when(() => pins.releaseDeleted(any())).thenAnswer((_) async => null);
    when(
      () => repo.resolveVideosByAddressableIds(
        any(),
        cacheResults: any(named: 'cacheResults'),
        includeFeedShape: false,
      ),
    ).thenAnswer((_) async => (videos: const <VideoEvent>[], complete: true));
    when(() => repo.getPinnedVideos(any())).thenAnswer((_) async => null);
  }

  final repo = _MockVideosRepository();
  final ves = _MockVideoEventService();
  final blocklist = _MockContentBlocklistRepository();
  final pins = _MockProfilePinsRepository();
  final retryTriggers = StreamController<void>.broadcast();

  /// The real rules [repo] filters by. A test turns a setting on by replacing
  /// them.
  VideoVisibilityPolicy get policy => _policy;
  late VideoVisibilityPolicy _policy;
  set policy(VideoVisibilityPolicy policy) {
    _policy = policy;
    stubVideoVisibility(
      repo,
      visibilityPolicy: policy,
      deletedFilter: ves.isVideoEventKnownDeleted,
    );
  }

  void Function()? onChanged;
  void Function(VideoEvent)? onUpdate;

  List<VideoEvent> enrichInput = const [];
  Future<List<VideoEvent>> Function(List<VideoEvent>)? enrichOverride;

  /// Has [repo] let through only the videos [shows] accepts.
  void showOnly(bool Function(VideoEvent) shows) {
    when(
      () => repo.applyContentPreferences(
        any(),
        includeFeedShape: any(named: 'includeFeedShape'),
        includeReplyOnly: any(named: 'includeReplyOnly'),
        onHidden: any(named: 'onHidden'),
      ),
    ).thenAnswer(
      (i) =>
          (i.positionalArguments[0] as List<VideoEvent>).where(shows).toList(),
    );
  }

  Future<List<VideoEvent>> _noopEnrich(List<VideoEvent> videos) async {
    enrichInput = videos;
    return videos; // identical -> no enrichment re-emit
  }

  void stubAuthorFeed(AuthorFeedResult result) {
    when(
      () => repo.getAuthorFeed(
        authorPubkey: any(named: 'authorPubkey'),
        before: any(named: 'before'),
        relaySeed: any(named: 'relaySeed'),
        skipCache: any(named: 'skipCache'),
      ),
    ).thenAnswer((_) async => result);
  }

  void stubAuthorFeedSequence(List<AuthorFeedResult> results) {
    var index = 0;
    when(
      () => repo.getAuthorFeed(
        authorPubkey: any(named: 'authorPubkey'),
        before: any(named: 'before'),
        relaySeed: any(named: 'relaySeed'),
        skipCache: any(named: 'skipCache'),
      ),
    ).thenAnswer((_) async => results[index++]);
  }

  void stubAuthorFeedThrows(Object error) {
    when(
      () => repo.getAuthorFeed(
        authorPubkey: any(named: 'authorPubkey'),
        before: any(named: 'before'),
        relaySeed: any(named: 'relaySeed'),
        skipCache: any(named: 'skipCache'),
      ),
    ).thenThrow(error);
  }

  ProfileFeedCubit build({ScreenLoadTelemetry? loadTelemetry}) =>
      ProfileFeedCubit(
        authorPubkey: _author,
        videosRepository: repo,
        videoEventService: ves,
        profilePinsRepository: pins,
        enrichVideos: enrichOverride ?? _noopEnrich,
        retryTriggers: retryTriggers.stream,
        loadTelemetry: loadTelemetry,
      );
}

void main() {
  setUpAll(() {
    registerFallbackValue(_video('fallback'));
    registerFallbackValue(<VideoEvent>[]);
    registerFallbackValue(() {});
    registerFallbackValue((VideoEvent _) {});
    registerFallbackValue(<String>[]);
  });

  group('ProfileFeedCubit', () {
    late _Harness h;
    late _InMemoryCacheDao cacheDao;
    late Duration originalSnapshotPersistDebounce;

    setUp(() async {
      originalSnapshotPersistDebounce =
          ProfileFeedCubit.snapshotPersistDebounce;
      ProfileFeedCubit.snapshotPersistDebounce = Duration.zero;
      h = _Harness();
      cacheDao = _InMemoryCacheDao();
      await CacheSync.init(dao: cacheDao);
    });

    tearDown(() async {
      ProfileFeedCubit.snapshotPersistDebounce =
          originalSnapshotPersistDebounce;
      await h.retryTriggers.close();
    });

    Future<ProfileFeedCubit> buildReady(AuthorFeedResult result) async {
      h.stubAuthorFeed(result);
      final cubit = h.build();
      await pumpEventQueue();
      return cubit;
    }

    ProfileFeedCubit buildReadyWithClock(
      AuthorFeedResult result,
      FakeAsync clock,
    ) {
      h.stubAuthorFeed(result);
      final cubit = h.build();
      clock.flushMicrotasks();
      clock.elapse(Duration.zero);
      return cubit;
    }

    const cacheKey = '$_author:profile_videos';

    Future<void> seedSnapshot(ProfileVideoSnapshot snapshot) =>
        CacheSync.write<ProfileVideoSnapshot>(
          key: cacheKey,
          value: snapshot,
          toJson: (s) => s.toJson(),
        );

    Future<ProfileVideoSnapshot?> readSnapshot() =>
        CacheSync.read<ProfileVideoSnapshot>(
          key: cacheKey,
          fromJson: ProfileVideoSnapshot.fromJson,
        );

    test('explains the camera filter on own uploads until visible', () async {
      SharedPreferences.setMockInitialValues({
        VideoProvenanceFilterService.showVerifiedOnlyStorageKey: true,
      });
      final provenance = VideoProvenanceFilterService(
        await SharedPreferences.getInstance(),
      );
      addTearDown(provenance.dispose);
      h.policy = testVideoVisibilityPolicy(
        provenanceFilterService: provenance,
        viewerPubkey: () => _author,
      );
      final video = _video('own-upload');
      final cubit = await buildReady(_result([video], hasMore: false));
      addTearDown(cubit.close);

      expect(cubit.state.status, ProfileFeedStatus.ready);
      expect(cubit.state.videos, isEmpty);
      expect(cubit.state.hiddenReasons, {FeedHiddenReason.camera});

      await provenance.setShowVerifiedOnly(false);
      cubit.add(const ProfileFeedFiltersChanged());
      await pumpEventQueue();

      expect(cubit.state.videos, [video]);
      expect(cubit.state.hiddenReasons, isEmpty);
    });

    test('explains an upload hidden before the relay seed is merged', () async {
      final video = _video('relay-only');
      when(() => h.ves.authorVideos(_author)).thenReturn([video]);
      h.policy = VideoVisibilityPolicy(
        isSourceHidden: (_) => true,
        hiddenSourceReason: (_) => FeedHiddenReason.hosting,
      );
      final cubit = await buildReady(_result([]));
      addTearDown(cubit.close);
      expect(cubit.state.videos, isEmpty);
      expect(cubit.state.hiddenReasons, {FeedHiddenReason.hosting});

      h.policy = const VideoVisibilityPolicy();
      cubit.add(const ProfileFeedFiltersChanged());
      await pumpEventQueue();
      expect(cubit.state.videos, [video]);
      expect(cubit.state.hiddenReasons, isEmpty);
    });

    test('a genuinely empty profile has no hidden reasons', () async {
      final cubit = await buildReady(_result([], hasMore: false));
      addTearDown(cubit.close);

      expect(cubit.state.status, ProfileFeedStatus.ready);
      expect(cubit.state.hiddenReasons, isEmpty);
    });

    test('keeps own externally hosted video in the profile feed', () async {
      SharedPreferences.setMockInitialValues({});
      final hosting = DivineHostFilterService(
        await SharedPreferences.getInstance(),
      );
      addTearDown(hosting.dispose);
      h.policy = testVideoVisibilityPolicy(
        divineHostFilterService: hosting,
        viewerPubkey: () => _author,
      );
      final video = _video('own-external');
      h.stubAuthorFeed(_result([video], hasMore: false));
      final cubit = h.build();
      addTearDown(cubit.close);
      await pumpEventQueue();
      expect(cubit.state.videos, [video]);
    });

    test('keeps a reply its creator kept in its thread', () async {
      final reply = _video(
        'reply',
        eventKind: EventKind.videoVertical,
      ).copyWith(rawTags: {'E': 'e' * 64, 'e': 'e' * 64});
      // A feed leaves the reply to its thread.
      expect(h.policy.decide(reply).visible, isNull);

      final cubit = await buildReady(_result([reply], hasMore: false));
      addTearDown(cubit.close);

      expect(cubit.state.videos.map((v) => v.id), ['reply']);
    });

    for (final source in ['REST', 'relay', 'pin']) {
      test('square-only keeps portrait profile videos from $source', () async {
        SharedPreferences.setMockInitialValues({});
        final preference = FeedAspectRatioPreferenceService(
          await SharedPreferences.getInstance(),
        );
        await preference.setPreference(FeedAspectRatioPreference.squareOnly);
        addTearDown(preference.dispose);
        h.policy = testVideoVisibilityPolicy(
          feedAspectRatioPreferenceService: preference,
        );
        final portrait = _video(
          'portrait',
          dTag: 'portrait',
          dimensions: '720x1280',
        );
        // A feed drops the portrait video under this preference.
        expect(h.policy.decide(portrait).visible, isNull);
        h.stubAuthorFeed(
          _result(source == 'REST' ? [portrait] : [], hasMore: false),
        );
        if (source == 'relay') {
          when(() => h.ves.authorVideos(any())).thenReturn([portrait]);
          when(
            () => h.repo.getAuthorFeed(
              authorPubkey: any(named: 'authorPubkey'),
              before: any(named: 'before'),
              relaySeed: any(named: 'relaySeed'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer(
            (i) async => _result(
              i.namedArguments[#relaySeed] as List<VideoEvent>,
              hasMore: false,
            ),
          );
        }
        if (source == 'pin') {
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('portrait')]);
          // The repository applies the same preference unless asked not to.
          when(
            () => h.repo.resolveVideosByAddressableIds(
              any(),
              cacheResults: true,
              includeFeedShape: any(named: 'includeFeedShape'),
            ),
          ).thenAnswer(
            (i) async => (
              videos: i.namedArguments[#includeFeedShape] == false
                  ? [portrait]
                  : const <VideoEvent>[],
              complete: true,
            ),
          );
        }
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();
        expect(cubit.state.videos.map((v) => v.id), ['portrait']);
      });
    }

    test('counts as a viewer of the profile until it closes', () async {
      h.stubAuthorFeed(_result(const []));
      final cubit = h.build();
      verify(() => h.ves.addProfileViewer(_author, cubit)).called(1);
      await pumpEventQueue();
      verifyNever(() => h.ves.removeProfileViewer(any(), any()));

      await cubit.close();

      verify(() => h.ves.removeProfileViewer(_author, cubit)).called(1);
    });

    test('a refresh still queued when it closes asks for nothing', () async {
      h.stubAuthorFeed(_result(const []));
      final cubit = h.build();
      await pumpEventQueue();
      verify(() => h.ves.subscribeToUserVideos(_author)).called(1);

      cubit.add(const ProfileFeedRefreshRequested());
      await cubit.close();

      verifyNever(() => h.ves.subscribeToUserVideos(any()));
    });

    group('CacheSync fills on bad networks', () {
      test('persists the relay seed when the REST load fails', () async {
        // A cache that only fills after a successful round-trip is empty for
        // exactly the users who need it: every cold start on a bad connection
        // re-fails and still persists nothing.
        when(
          () => h.ves.authorVideos(any()),
        ).thenReturn([_video('v1', createdAt: 5000)]);
        h.stubAuthorFeedThrows(const FunnelcakeException('offline'));

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        final persisted = await readSnapshot();
        expect(persisted, isNotNull);
        expect(persisted!.videos.map((v) => v.id), ['v1']);
      });

      test('does not persist a cold open that has nothing to show', () async {
        when(() => h.ves.authorVideos(any())).thenReturn(const <VideoEvent>[]);
        h.stubAuthorFeedThrows(const FunnelcakeException('offline'));

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        // Persisting an empty window would make the next cold start restore
        // nothing and skip straight past the stale-while-revalidate path it
        // exists for.
        expect(await readSnapshot(), isNull);
      });
    });

    group('CacheSync stale-while-revalidate', () {
      test('reopen restores the persisted window + cursor instantly, then '
          'revalidates the head without clobbering the cursor', () async {
        await seedSnapshot(
          ProfileVideoSnapshot(
            videos: [
              _video('v1', createdAt: 5000),
              _video('v2', createdAt: 4000),
              _video('v3', createdAt: 3000),
            ],
            nextBefore: 3001,
            totalVideoCount: 300,
            hasMoreContent: true,
            newestListed: 5000,
          ),
        );
        // Head revalidation returns the freshest first page (no new clips).
        h.stubAuthorFeed(
          _result(
            [_video('v1', createdAt: 5000), _video('v2', createdAt: 4000)],
            totalCount: 300,
            nextBefore: 4001,
            hasMore: true,
          ),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.status, ProfileFeedStatus.ready);
        expect(cubit.state.videos.map((v) => v.id), ['v1', 'v2', 'v3']);
        // Cursor comes from the snapshot, NOT the head refresh (4001).
        expect(cubit.state.nextBefore, 3001);
        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.totalVideoCount, 300);
        expect(cubit.state.isInitialLoad, isFalse);
        expect(cubit.state.isRefreshing, isFalse);
        verify(
          () => h.repo.getAuthorFeed(
            authorPubkey: _author,
            relaySeed: any(named: 'relaySeed'),
            skipCache: true,
          ),
        ).called(1);
      });

      test('reopen keeps an archived Vine when only camera-verified videos '
          'show', () async {
        SharedPreferences.setMockInitialValues({});
        final provenance = VideoProvenanceFilterService(
          await SharedPreferences.getInstance(),
        );
        addTearDown(provenance.dispose);
        h.policy = testVideoVisibilityPolicy(
          provenanceFilterService: provenance,
        );
        // Only the API marks an archived Vine; its relay copy is held first.
        final fromRelay = _video('vine', dTag: 'vine');
        final fromApi = fromRelay.copyWith(isVerifiedArchive: true);
        final upload = _video('upload', dTag: 'upload', createdAt: 900);
        when(() => h.ves.authorVideos(_author)).thenReturn([fromRelay]);
        await seedSnapshot(
          ProfileVideoSnapshot(
            videos: [fromApi, upload],
            nextBefore: null,
            totalVideoCount: 2,
            hasMoreContent: false,
          ),
        );
        h.stubAuthorFeed(
          _result([fromApi, upload], totalCount: 2, hasMore: false),
        );

        final before = h.build();
        await pumpEventQueue();
        expect(before.state.videos.map((v) => v.id), ['vine', 'upload']);
        await before.close();

        await provenance.setShowVerifiedOnly(true);
        final reopened = h.build();
        addTearDown(reopened.close);
        await pumpEventQueue();

        expect(reopened.state.videos.map((v) => v.id), ['vine']);
      });

      test('shows a stale snapshot while revalidating', () async {
        await seedSnapshot(
          ProfileVideoSnapshot(
            videos: [
              _video('v1', createdAt: 5000),
              _video('v2', createdAt: 4000),
              _video('v3', createdAt: 3000),
            ],
            nextBefore: 3001,
            totalVideoCount: 200,
            hasMoreContent: true,
            newestListed: 5000,
          ),
        );
        cacheDao.staleKeys.add(cacheKey);
        h.stubAuthorFeed(
          _result(
            [_video('v1', createdAt: 5000), _video('v2', createdAt: 4000)],
            totalCount: 200,
            nextBefore: 4001,
            hasMore: true,
          ),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.status, ProfileFeedStatus.ready);
        expect(cubit.state.videos.map((v) => v.id), ['v1', 'v2', 'v3']);
        expect(cubit.state.nextBefore, 3001);
        verify(
          () => h.repo.getAuthorFeed(
            authorPubkey: _author,
            relaySeed: any(named: 'relaySeed'),
            skipCache: true,
          ),
        ).called(1);
      });

      test('cold load persists the resolved window', () async {
        h.stubAuthorFeed(
          _result(
            [_video('a', createdAt: 5000), _video('b', createdAt: 4000)],
            totalCount: 2,
            hasMore: false,
          ),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue(times: 3);

        final persisted = await readSnapshot();
        expect(persisted, isNotNull);
        expect(persisted!.videos.map((v) => v.id), ['a', 'b']);
        expect(persisted.totalVideoCount, 2);
        expect(persisted.hasMoreContent, isFalse);
      });

      test('REST load-more grows the persisted window', () async {
        h.stubAuthorFeedSequence([
          _result(
            [_video('a', createdAt: 5000)],
            totalCount: 1,
            nextBefore: 5001,
            hasMore: true,
          ),
          _result(
            [_video('b', createdAt: 4000)],
            totalCount: 2,
            nextBefore: 4001,
            hasMore: true,
          ),
        ]);

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue(times: 3);

        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue(times: 3);

        expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);
        expect(cubit.state.nextBefore, 4001);

        final persisted = await readSnapshot();
        expect(persisted!.videos.map((v) => v.id), ['a', 'b']);
        expect(persisted.nextBefore, 4001);
        expect(persisted.hasMoreContent, isTrue);
      });

      test(
        'revalidation failure keeps the restored window (offline reopen)',
        () async {
          await seedSnapshot(
            ProfileVideoSnapshot(
              videos: [
                _video('v1', createdAt: 5000),
                _video('v2', createdAt: 4000),
              ],
              nextBefore: 4001,
              totalVideoCount: 200,
              hasMoreContent: true,
            ),
          );
          // Head revalidation fails (e.g. offline); the restored window must
          // survive and the cursor must not be reset.
          h.stubAuthorFeedThrows(Exception('offline'));

          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();

          expect(cubit.state.status, ProfileFeedStatus.ready);
          expect(cubit.state.videos.map((v) => v.id), ['v1', 'v2']);
          expect(cubit.state.nextBefore, 4001);
          expect(cubit.state.hasMoreContent, isTrue);
          expect(cubit.state.isRefreshing, isFalse);
        },
      );

      test('Nostr-fallback loadMore persists the grown window', () async {
        // No snapshot seeded -> cold load into Nostr-fallback mode (no REST
        // position), then a relay-backed load-more.
        h.stubAuthorFeed(
          _result(
            [_video('a', createdAt: 3000)],
            totalCount: 50,
            hasMore: true,
          ),
        );
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue(times: 3);
        expect(cubit.state.nextBefore, isNull);

        when(() => h.ves.authorVideos(_author)).thenReturn([
          _video('a', createdAt: 3000),
          _video('b', createdAt: 2000),
        ]);
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue(times: 3);

        expect(cubit.state.videos.map((v) => v.id), containsAll(['a', 'b']));

        final persisted = await readSnapshot();
        expect(persisted, isNotNull);
        expect(persisted!.videos.map((v) => v.id), containsAll(['a', 'b']));
        expect(persisted.nextBefore, isNull);
      });

      test('Nostr-fallback loadMore adds to a restored window instead of '
          'replacing it', () async {
        // Saved before the API answered: relay copies and no REST cursor.
        final fromRelay = _video('vine', createdAt: 3000, dTag: 'vine');
        await seedSnapshot(
          ProfileVideoSnapshot(
            videos: [
              fromRelay,
              _video('upload', createdAt: 2000, dTag: 'upload'),
            ],
            nextBefore: null,
            totalVideoCount: null,
            hasMoreContent: true,
          ),
        );
        h.stubAuthorFeed(
          _result([fromRelay.copyWith(isVerifiedArchive: true)], hasMore: true),
        );
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();
        expect(cubit.state.nextBefore, isNull);
        expect(cubit.state.videos.first.isVerifiedArchive, isTrue);

        when(() => h.ves.authorVideos(_author)).thenReturn([
          fromRelay,
          _video('older', dTag: 'older'),
        ]);
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), [
          'vine',
          'upload',
          'older',
        ]);
        expect(cubit.state.videos.first.isVerifiedArchive, isTrue);
      });
    });

    test('cold load: REST success -> ready with total and position', () async {
      final cubit = await buildReady(
        _result([_video('a')], totalCount: 42, nextBefore: 1001, hasMore: true),
      );
      addTearDown(cubit.close);

      expect(cubit.state.status, ProfileFeedStatus.ready);
      expect(cubit.state.videos.single.id, 'a');
      expect(cubit.state.totalVideoCount, 42);
      expect(cubit.state.nextBefore, 1001);
      expect(cubit.state.hasMoreContent, isTrue);
      expect(cubit.state.isFetchingTotalCount, isFalse);
      expect(cubit.state.isInitialLoad, isFalse);
      verify(() => h.ves.subscribeToUserVideos(_author)).called(1);
    });

    test(
      'cold load: cached reseed is followed by skip-cache refresh',
      () async {
        h.stubAuthorFeedSequence([
          _result([_video('cached')], hasMore: true, isFromCache: true),
          _result(const [], hasMore: false),
        ]);

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();
        await pumpEventQueue();

        expect(cubit.state.status, ProfileFeedStatus.ready);
        expect(cubit.state.videos, isEmpty);
        expect(cubit.state.hasMoreContent, isFalse);
        verifyInOrder([
          () => h.repo.getAuthorFeed(
            authorPubkey: _author,
            relaySeed: any(named: 'relaySeed'),
          ),
          () => h.repo.getAuthorFeed(
            authorPubkey: _author,
            relaySeed: any(named: 'relaySeed'),
            skipCache: true,
          ),
        ]);
      },
    );

    test(
      'cold load: partial first page backfills to a complete initial page',
      () async {
        h.stubAuthorFeedSequence([
          _result(
            [_video('a', createdAt: 4000), _video('b', createdAt: 3000)],
            totalCount: 4,
            nextBefore: 3001,
            hasMore: true,
          ),
          _result(
            [_video('c', createdAt: 2000), _video('d')],
            totalCount: 4,
            hasMore: false,
          ),
        ]);

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue(times: 5);

        expect(cubit.state.status, ProfileFeedStatus.ready);
        expect(cubit.state.videos.map((video) => video.id), [
          'a',
          'b',
          'c',
          'd',
        ]);
        expect(cubit.state.hasMoreContent, isFalse);
        expect(cubit.state.nextBefore, isNull);
        verify(
          () => h.repo.getAuthorFeed(authorPubkey: _author, before: 3001),
        ).called(1);
      },
    );

    test('cold load: backfill goes on below an empty REST page', () async {
      h.stubAuthorFeedSequence([
        _result(
          [_video('a', createdAt: 5000), _video('b', createdAt: 4000)],
          totalCount: 4,
          nextBefore: 4001,
          hasMore: true,
        ),
        _result(const [], totalCount: 4, nextBefore: 3501, hasMore: true),
        _result(
          [_video('c', createdAt: 3000), _video('d', createdAt: 2000)],
          totalCount: 4,
          hasMore: false,
        ),
      ]);

      final cubit = h.build();
      addTearDown(cubit.close);
      await pumpEventQueue(times: 8);

      expect(cubit.state.videos.map((video) => video.id), ['a', 'b', 'c', 'd']);
      expect(cubit.state.hasMoreContent, isFalse);
      expect(cubit.state.nextBefore, isNull);
      verify(
        () => h.repo.getAuthorFeed(authorPubkey: _author, before: 4001),
      ).called(1);
      verify(
        () => h.repo.getAuthorFeed(authorPubkey: _author, before: 3501),
      ).called(1);
    });

    test('cold load: REST failure, no relay -> failure + addError', () async {
      h.stubAuthorFeedThrows(Exception('boom'));
      final cubit = h.build();
      addTearDown(cubit.close);
      await pumpEventQueue();

      expect(cubit.state.status, ProfileFeedStatus.failure);
      expect(cubit.state.videos, isEmpty);
      expect(cubit.state.isFetchingTotalCount, isFalse);
      expect(cubit.state.isInitialLoad, isFalse);
    });

    test(
      'cold load: REST failure but relay has videos -> stays ready',
      () async {
        h.stubAuthorFeedThrows(Exception('boom'));
        when(() => h.ves.authorVideos(_author)).thenReturn([_video('relay')]);
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.status, ProfileFeedStatus.ready);
        expect(cubit.state.videos.single.id, 'relay');
      },
    );

    group('videos that arrive after a failed cold load', () {
      test('relay videos clear the failure', () {
        fakeAsync((clock) {
          final originalAudit = ProfileFeedCubit.relaySnapshotAudit;
          ProfileFeedCubit.relaySnapshotAudit = const Duration(
            milliseconds: 20,
          );
          addTearDown(
            () => ProfileFeedCubit.relaySnapshotAudit = originalAudit,
          );
          h.stubAuthorFeedThrows(Exception('unreachable'));
          final cubit = h.build();
          clock.flushMicrotasks();
          clock.elapse(Duration.zero);
          expect(cubit.state.status, ProfileFeedStatus.failure);

          when(() => h.ves.authorVideos(_author)).thenReturn([_video('r')]);
          h.onChanged!();
          clock.elapse(const Duration(milliseconds: 20));
          clock.flushMicrotasks();

          expect(cubit.state.videos.map((v) => v.id), ['r']);
          expect(cubit.state.status, ProfileFeedStatus.ready);
          unawaited(cubit.close());
          clock.flushMicrotasks();
        });
      });

      test('videos a filter change reveals clear the failure', () async {
        when(() => h.ves.authorVideos(_author)).thenReturn([_video('x')]);
        final answer = Completer<AuthorFeedResult>();
        when(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) => answer.future);
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();
        expect(cubit.state.videos.map((v) => v.id), ['x']);

        // The viewer blocks the author before the load fails.
        when(() => h.blocklist.shouldFilterFromFeeds(_author)).thenReturn(true);
        cubit.add(const ProfileFeedFiltersChanged());
        await pumpEventQueue();
        answer.completeError(Exception('unreachable'));
        await pumpEventQueue();
        expect(cubit.state.status, ProfileFeedStatus.failure);

        when(
          () => h.blocklist.shouldFilterFromFeeds(_author),
        ).thenReturn(false);
        cubit.add(const ProfileFeedFiltersChanged());
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['x']);
        expect(cubit.state.status, ProfileFeedStatus.ready);
      });
    });

    test(
      'loadMore REST: appends the next page and takes its nextBefore',
      () async {
        final cubit = await buildReady(
          _result(
            [_video('a', createdAt: 3000)],
            nextBefore: 3001,
            hasMore: true,
          ),
        );
        addTearDown(cubit.close);

        h.stubAuthorFeed(
          _result(
            [_video('b', createdAt: 2000)],
            nextBefore: 2001,
            hasMore: true,
          ),
        );
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);
        expect(cubit.state.nextBefore, 2001);
        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.isLoadingMore, isFalse);
      },
    );

    test(
      'loadMore REST: empty advancing page keeps REST pagination active',
      () async {
        final initialVideos = [
          for (var i = 0; i < AppConstants.paginationBatchSize; i++)
            _video('initial-$i', createdAt: 5000 - i),
        ];
        final cubit = await buildReady(
          _result(initialVideos, nextBefore: 4952, hasMore: true),
        );
        addTearDown(cubit.close);
        clearInteractions(h.repo);

        h.stubAuthorFeed(_result(const [], nextBefore: 4901, hasMore: true));
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(cubit.state.videos.map((video) => video.id), [
          for (var i = 0; i < AppConstants.paginationBatchSize; i++)
            'initial-$i',
        ]);
        expect(cubit.state.nextBefore, 4901);
        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.isLoadingMore, isFalse);
      },
    );

    test('loadMore REST: a page that names its own position as the next one '
        'ends the list', () async {
      final cubit = await buildReady(
        _result(
          [_video('a', createdAt: 3000)],
          nextBefore: 3001,
          hasMore: true,
        ),
      );
      addTearDown(cubit.close);

      h.stubAuthorFeed(
        _result(
          [_video('b', createdAt: 2000)],
          nextBefore: 3001,
          hasMore: true,
        ),
      );
      cubit.add(const ProfileFeedLoadMoreRequested());
      await pumpEventQueue();

      expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);
      expect(cubit.state.hasMoreContent, isFalse);
    });

    test('loadMore failure: hasLoadMoreError set, videos retained, no error '
        'string in state', () async {
      final cubit = await buildReady(
        _result([_video('a')], nextBefore: 1001, hasMore: true),
      );
      addTearDown(cubit.close);

      h.stubAuthorFeedThrows(Exception('page boom'));
      cubit.add(const ProfileFeedLoadMoreRequested());
      await pumpEventQueue();

      expect(cubit.state.status, ProfileFeedStatus.ready);
      expect(cubit.state.hasLoadMoreError, isTrue);
      expect(cubit.state.isLoadingMore, isFalse);
      expect(cubit.state.videos.single.id, 'a'); // retained
    });

    test(
      'loadMore recovers after a transient failure: the banner clears and the '
      'next page appends',
      () async {
        final cubit = await buildReady(
          _result(
            [_video('a', createdAt: 3000)],
            nextBefore: 3001,
            hasMore: true,
          ),
        );
        addTearDown(cubit.close);

        // The next page throws: degraded banner, videos + position retained.
        h.stubAuthorFeedThrows(Exception('transient'));
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(cubit.state.hasLoadMoreError, isTrue);
        expect(cubit.state.videos.map((v) => v.id), ['a']);
        expect(cubit.state.nextBefore, 3001);

        // Retry from the same position succeeds: banner clears, page appends.
        h.stubAuthorFeed(
          _result(
            [_video('b', createdAt: 2000)],
            nextBefore: 2001,
            hasMore: true,
          ),
        );
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(cubit.state.hasLoadMoreError, isFalse);
        expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);
        expect(cubit.state.nextBefore, 2001);
        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.isLoadingMore, isFalse);
      },
    );

    test(
      'cold load -> loadMore -> realtime add compose in newest-first order',
      () {
        fakeAsync((clock) {
          final originalAudit = ProfileFeedCubit.relaySnapshotAudit;
          ProfileFeedCubit.relaySnapshotAudit = const Duration(
            milliseconds: 20,
          );
          addTearDown(
            () => ProfileFeedCubit.relaySnapshotAudit = originalAudit,
          );

          // Cold load: first page, more available.
          final cubit = buildReadyWithClock(
            _result(
              [_video('a', createdAt: 3000)],
              nextBefore: 3001,
              hasMore: true,
            ),
            clock,
          );

          expect(cubit.state.videos.map((v) => v.id), ['a']);

          // loadMore appends an older page beneath the cold-load page.
          h.stubAuthorFeed(
            _result(
              [_video('b', createdAt: 2000)],
              nextBefore: 2001,
              hasMore: false,
            ),
          );
          cubit.add(const ProfileFeedLoadMoreRequested());
          clock.flushMicrotasks();
          clock.elapse(Duration.zero);
          expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);

          // A new relay video for this author slots ahead of the paginated list
          // without disturbing the pagination cursor. It flows through the
          // audited snapshot reconciliation (the sole realtime add path).
          when(
            () => h.ves.authorVideos(_author),
          ).thenReturn([_video('c', createdAt: 5000)]);
          h.onChanged!();
          clock.elapse(const Duration(milliseconds: 20));
          clock.flushMicrotasks();
          clock.elapse(Duration.zero);

          expect(cubit.state.videos.map((v) => v.id), ['c', 'a', 'b']);
          expect(cubit.state.nextBefore, 2001);
          expect(cubit.state.hasMoreContent, isFalse);
          unawaited(cubit.close());
          clock.flushMicrotasks();
        });
      },
    );

    test('C5: Nostr-fallback loadMore preserves totalVideoCount / isInitialLoad '
        '/ isFetchingTotalCount', () async {
      // No position from the API (nextBefore null): load-more reads the relays.
      final cubit = await buildReady(
        _result([_video('a', createdAt: 3000)], totalCount: 200, hasMore: true),
      );
      addTearDown(cubit.close);
      expect(cubit.state.nextBefore, isNull); // Nostr-fallback mode
      expect(cubit.state.totalVideoCount, 200);

      // Nostr loadMore: VES yields one more video.
      when(() => h.ves.authorVideos(_author)).thenReturn([
        _video('a', createdAt: 3000),
        _video('b', createdAt: 2000),
      ]);
      cubit.add(const ProfileFeedLoadMoreRequested());
      await pumpEventQueue();

      expect(cubit.state.videos.map((v) => v.id), containsAll(['a', 'b']));
      // The legacy bug dropped these; the fix preserves them.
      expect(cubit.state.totalVideoCount, 200);
      expect(cubit.state.isInitialLoad, isFalse);
      expect(cubit.state.isFetchingTotalCount, isFalse);
    });

    test('Nostr-fallback loadMore excludes tombstoned videos', () async {
      final cubit = await buildReady(
        _result([_video('a', createdAt: 3000)], hasMore: true),
      );
      addTearDown(cubit.close);
      expect(cubit.state.nextBefore, isNull);

      when(() => h.ves.authorVideos(_author)).thenReturn([
        _video('a', createdAt: 3000),
        _video('b', createdAt: 2000),
      ]);
      when(
        () => h.ves.isVideoEventKnownDeleted(
          any(that: isA<VideoEvent>().having((v) => v.id, 'id', 'b')),
        ),
      ).thenReturn(true);

      cubit.add(const ProfileFeedLoadMoreRequested());
      await pumpEventQueue();

      expect(cubit.state.videos.map((v) => v.id), ['a']);
    });

    group('relay pages', () {
      List<VideoEvent> videos(int count, {int newest = 5000}) => [
        for (var i = 0; i < count; i++)
          _video('v$i', createdAt: newest - i, dTag: 'v$i'),
      ];

      /// Holds each relay page open until the returned completer finishes it.
      Completer<bool> holdRelayPage() {
        final page = Completer<bool>();
        when(
          () => h.ves.queryHistoricalUserVideos(
            any(),
            until: any(named: 'until'),
          ),
        ).thenAnswer((_) => page.future);
        return page;
      }

      /// Opens a profile whose relays already sent [seed] and whose API has
      /// not answered yet, then starts a relay page.
      Future<(ProfileFeedCubit, Completer<AuthorFeedResult>)>
      startRelayPageBeforeApi(List<VideoEvent> seed) async {
        final api = Completer<AuthorFeedResult>();
        when(() => h.ves.authorVideos(_author)).thenReturn(seed);
        when(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) => api.future);
        final cubit = h.build();
        await pumpEventQueue();
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(cubit.state.isLoadingMore, isTrue);
        return (cubit, api);
      }

      test('an API page that arrives meanwhile decides what comes '
          'next', () async {
        final relayPage = holdRelayPage();
        final (cubit, api) = await startRelayPageBeforeApi(videos(12));
        addTearDown(cubit.close);

        api.complete(
          _result(
            videos(50),
            totalCount: 1524,
            nextBefore: 4952,
            hasMore: true,
          ),
        );
        await pumpEventQueue();
        relayPage.complete(true);
        await pumpEventQueue();

        expect(cubit.state.videos, hasLength(50));
        expect(cubit.state.isLoadingMore, isFalse);
        expect(cubit.state.hasMoreContent, isTrue);
        final saved = await readSnapshot();
        expect(saved!.hasMoreContent, isTrue);
        expect(saved.nextBefore, 4952);
      });

      test('stays loading until it ends when an API page arrives '
          'meanwhile', () async {
        final relayPage = holdRelayPage();
        final (cubit, api) = await startRelayPageBeforeApi(videos(12));
        addTearDown(cubit.close);

        api.complete(
          _result(
            videos(50),
            totalCount: 1524,
            nextBefore: 4952,
            hasMore: true,
          ),
        );
        await pumpEventQueue();

        expect(cubit.state.nextBefore, 4952);
        expect(cubit.state.isLoadingMore, isTrue);
        relayPage.complete(true);
        await pumpEventQueue();
        expect(cubit.state.isLoadingMore, isFalse);
      });

      test('an API page clears the failure of the relay page before '
          'it', () async {
        final relayPage = holdRelayPage();
        final (cubit, api) = await startRelayPageBeforeApi(videos(12));
        addTearDown(cubit.close);
        relayPage.complete(false);
        await pumpEventQueue();
        expect(cubit.state.hasLoadMoreError, isTrue);

        api.complete(
          _result(
            videos(50),
            totalCount: 1524,
            nextBefore: 4952,
            hasMore: true,
          ),
        );
        await pumpEventQueue();

        expect(cubit.state.hasLoadMoreError, isFalse);
        expect(cubit.state.nextBefore, 4952);
      });

      test('its read is ended once the API answers', () async {
        var ended = false;
        when(
          () => h.ves.queryHistoricalUserVideos(
            any(),
            until: any(named: 'until'),
          ),
        ).thenAnswer((_) {
          final page = Completer<bool>();
          ReadScope.current?.onEnd(() {
            ended = true;
            page.complete(false);
          });
          return page.future;
        });
        final (cubit, api) = await startRelayPageBeforeApi(videos(12));
        addTearDown(cubit.close);
        expect(ended, isFalse);

        api.complete(
          _result(
            videos(50),
            totalCount: 1524,
            nextBefore: 4952,
            hasMore: true,
          ),
        );
        await pumpEventQueue();

        expect(ended, isTrue);
        expect(cubit.state.isLoadingMore, isFalse);
        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.hasLoadMoreError, isFalse);
      });

      test('its read is ended when the profile closes', () async {
        var ended = false;
        when(
          () => h.ves.queryHistoricalUserVideos(
            any(),
            until: any(named: 'until'),
          ),
        ).thenAnswer((_) {
          final page = Completer<bool>();
          ReadScope.current?.onEnd(() {
            ended = true;
            page.complete(false);
          });
          return page.future;
        });
        final cubit = await buildReady(_result(videos(12)));
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(ended, isFalse);

        await cubit.close();

        expect(ended, isTrue);
      });

      test('a relay that does not answer in time is not the end of the '
          'list', () async {
        final relayPage = holdRelayPage();
        final cubit = await buildReady(_result(videos(12)));
        addTearDown(cubit.close);
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        relayPage.complete(false);
        await pumpEventQueue();

        expect(cubit.state.isLoadingMore, isFalse);
        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.hasLoadMoreError, isTrue);
        expect((await readSnapshot())!.hasMoreContent, isTrue);
      });

      test('an unfinished page that brought older videos is not a '
          'failure', () async {
        final relayPage = holdRelayPage();
        final cubit = await buildReady(_result(videos(12)));
        addTearDown(cubit.close);
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        when(() => h.ves.authorVideos(_author)).thenReturn(videos(20));
        relayPage.complete(false);
        await pumpEventQueue();

        expect(cubit.state.videos, hasLength(20));
        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.hasLoadMoreError, isFalse);
      });

      test('the list ends once every relay finished without an older '
          'video', () async {
        final cubit = await buildReady(_result(videos(12)));
        addTearDown(cubit.close);

        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(cubit.state.isLoadingMore, isFalse);
        expect(cubit.state.hasMoreContent, isFalse);
        expect(cubit.state.hasLoadMoreError, isFalse);
      });

      test('older videos count even when the app already held them, as after '
          'a failed API request took them off the list', () async {
        final everything = videos(112);
        var received = videos(12);
        when(() => h.ves.authorVideos(_author)).thenAnswer((_) => received);
        when(
          () => h.ves.queryHistoricalUserVideos(
            any(),
            until: any(named: 'until'),
          ),
        ).thenAnswer((i) async {
          final until = i.namedArguments[#until] as int;
          final ids = received.map((v) => v.id).toSet();
          received = [
            ...received,
            ...everything
                .where((v) => v.nostrCreatedAt <= until)
                .take(50)
                .where((v) => !ids.contains(v.id)),
          ];
          return true;
        });
        final api = Completer<AuthorFeedResult>();
        when(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) => api.future);
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(cubit.state.videos.length, greaterThan(12));

        // What the repository returns when the API is down: the first relay
        // videos alone.
        api.complete(_result(videos(12)));
        await pumpEventQueue();
        expect(cubit.state.videos, hasLength(12));
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(cubit.state.videos.length, greaterThan(12));
        expect(cubit.state.hasMoreContent, isTrue);
        expect((await readSnapshot())!.hasMoreContent, isTrue);
      });

      test('a video posted meanwhile does not count as an older one', () async {
        final relayPage = holdRelayPage();
        final cubit = await buildReady(_result(videos(12)));
        addTearDown(cubit.close);
        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        when(() => h.ves.authorVideos(_author)).thenReturn([
          _video('posted', createdAt: 6000, dTag: 'posted'),
          ...videos(12),
        ]);
        relayPage.complete(true);
        await pumpEventQueue();

        expect(cubit.state.videos, hasLength(13));
        expect(cubit.state.hasMoreContent, isFalse);
      });

      test('an old video edited recently does not move the next page past '
          'the videos between', () async {
        final cubit = await buildReady(
          _result([
            _video('new', createdAt: 5000, signedAt: 5000, dTag: 'new'),
            _video('middle', createdAt: 4000, signedAt: 4000, dTag: 'middle'),
            _video('edited', createdAt: 100, signedAt: 4900, dTag: 'edited'),
          ], hasMore: true),
        );
        addTearDown(cubit.close);

        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        verify(
          () => h.ves.queryHistoricalUserVideos(_author, until: 4000),
        ).called(1);
      });
    });

    group('restoring a saved list', () {
      List<VideoEvent> videos(int count) => [
        for (var i = 0; i < count; i++)
          _video('v$i', createdAt: 5000 - i, dTag: 'v$i'),
      ];

      Future<ProfileFeedCubit> reopen({
        required ProfileVideoSnapshot saved,
        required AuthorFeedResult head,
      }) async {
        await seedSnapshot(saved);
        h.stubAuthorFeed(head);
        final cubit = h.build();
        await pumpEventQueue();
        return cubit;
      }

      test('saved as finished too early goes on from where it '
          'stopped', () async {
        final cubit = await reopen(
          saved: ProfileVideoSnapshot(
            videos: videos(50),
            nextBefore: 4952,
            totalVideoCount: 1524,
            hasMoreContent: false,
          ),
          head: _result(
            videos(50),
            totalCount: 1524,
            nextBefore: 4952,
            hasMore: true,
          ),
        );
        addTearDown(cubit.close);

        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.nextBefore, 4952);
      });

      test('saved without an API position takes the one the API '
          'gives', () async {
        final cubit = await reopen(
          saved: ProfileVideoSnapshot(
            videos: videos(63),
            nextBefore: null,
            totalVideoCount: null,
            hasMoreContent: false,
          ),
          head: _result(
            videos(50),
            totalCount: 120,
            nextBefore: 4952,
            hasMore: true,
          ),
        );
        addTearDown(cubit.close);

        expect(cubit.state.videos, hasLength(63));
        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.nextBefore, 4952);
      });

      test('saved complete stays complete', () async {
        final cubit = await reopen(
          saved: ProfileVideoSnapshot(
            videos: videos(80),
            nextBefore: null,
            totalVideoCount: 80,
            hasMoreContent: false,
            newestListed: 5000,
          ),
          head: _result(
            videos(50),
            totalCount: 80,
            nextBefore: 4952,
            hasMore: true,
          ),
        );
        addTearDown(cubit.close);

        expect(cubit.state.videos, hasLength(80));
        expect(cubit.state.hasMoreContent, isFalse);
        expect(cubit.state.nextBefore, isNull);
      });

      test('paged from the relays, it ends where the API ends', () async {
        when(
          () => h.ves.queryHistoricalUserVideos(
            any(),
            until: any(named: 'until'),
          ),
        ).thenAnswer((_) async => false);
        await seedSnapshot(
          ProfileVideoSnapshot(
            videos: videos(63),
            nextBefore: null,
            totalVideoCount: null,
            hasMoreContent: true,
          ),
        );
        h.stubAuthorFeedSequence([
          _result(videos(50), totalCount: 63, nextBefore: 4952, hasMore: true),
          _result(videos(63).sublist(50), totalCount: 63, hasMore: false),
        ]);
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(cubit.state.videos, hasLength(63));
        expect(cubit.state.hasMoreContent, isFalse);
        expect(cubit.state.hasLoadMoreError, isFalse);
      });

      test('ends at once when the API lists every video on its first '
          'page', () async {
        final cubit = await reopen(
          saved: ProfileVideoSnapshot(
            videos: videos(12),
            nextBefore: null,
            totalVideoCount: null,
            hasMoreContent: true,
          ),
          head: _result(videos(12), totalCount: 12, hasMore: false),
        );
        addTearDown(cubit.close);

        expect(cubit.state.videos, hasLength(12));
        expect(cubit.state.hasMoreContent, isFalse);
      });

      test('keeps paging from the relays while the API is down', () async {
        // The repository serves the relay videos alone, with no position.
        final cubit = await reopen(
          saved: ProfileVideoSnapshot(
            videos: videos(50),
            nextBefore: null,
            totalVideoCount: null,
            hasMoreContent: true,
          ),
          head: _result(videos(5)),
        );
        addTearDown(cubit.close);

        expect(cubit.state.hasMoreContent, isTrue);
        expect(cubit.state.nextBefore, isNull);
      });
    });

    group('pages that answer late', () {
      late List<VideoEvent> everything;

      setUp(() {
        everything = [
          for (var i = 0; i < 400; i++)
            _video('v$i', createdAt: 5000 - i, dTag: 'v$i'),
        ];
      });

      /// The page of videos signed before [before], the first one for `null`.
      AuthorFeedResult page(int? before) {
        final videos = everything
            .where((v) => before == null || v.nostrCreatedAt < before)
            .take(50)
            .toList();
        return _result(
          videos,
          totalCount: 400,
          nextBefore: videos.length < 50 ? null : videos.last.createdAt + 1,
          hasMore: videos.length == 50,
        );
      }

      /// Serves [page]s, except that the first request for each of [held] is
      /// answered by completing the completer returned for it.
      Map<int?, Completer<AuthorFeedResult>> holdPages(Set<int?> held) {
        final waiting = {for (final before in held) before: before};
        final answers = {
          for (final before in held) before: Completer<AuthorFeedResult>(),
        };
        when(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((i) async {
          final before = i.namedArguments[#before] as int?;
          if (!waiting.containsKey(before)) return page(before);
          waiting.remove(before);
          return answers[before]!.future;
        });
        return answers;
      }

      group('after a refresh', () {
        Future<ProfileFeedCubit> refreshWhileLoadingThirdPage() async {
          final cubit = h.build();
          await pumpEventQueue();
          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4903);
          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();
          cubit.add(const ProfileFeedVideoUpdated());
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4952);
          return cubit;
        }

        test('leave no gap in the refreshed list', () async {
          final held = holdPages({4903});
          final cubit = await refreshWhileLoadingThirdPage();
          addTearDown(cubit.close);

          held[4903]!.complete(page(4903));
          await pumpEventQueue();

          expect(cubit.state.videos, everything.take(50));
          expect(cubit.state.nextBefore, 4952);
          expect(cubit.state.isLoadingMore, isFalse);
        });

        test('leave no gap when they were filling the first page', () async {
          // So few videos show that the first page is filled from later ones.
          h.showOnly((v) => (5000 - v.createdAt) % 10 == 0);
          final held = holdPages({4903});
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4903);
          cubit.add(const ProfileFeedVideoUpdated());
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4952);

          held[4903]!.complete(page(4903));
          await pumpEventQueue(times: 200);

          expect(cubit.state.videos.take(20).map((v) => v.id), [
            for (var i = 0; i < 200; i += 10) 'v$i',
          ]);
        });

        test('do not fail the refreshed list when they fail', () async {
          final held = holdPages({4903});
          final cubit = await refreshWhileLoadingThirdPage();
          addTearDown(cubit.close);

          held[4903]!.completeError(Exception('offline'));
          await pumpEventQueue();

          expect(cubit.state.videos, everything.take(50));
          expect(cubit.state.isLoadingMore, isFalse);
          expect(cubit.state.hasLoadMoreError, isFalse);
        });

        test('go on filling the first page when they fail', () async {
          // So few videos show that the first page is filled from later ones.
          h.showOnly((v) => (5000 - v.createdAt) % 10 == 0);
          final held = holdPages({4903});
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4903);
          cubit.add(const ProfileFeedVideoUpdated());
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4952);

          held[4903]!.completeError(Exception('offline'));
          await pumpEventQueue(times: 200);

          expect(cubit.state.hasLoadMoreError, isFalse);
          expect(cubit.state.videos.take(20).map((v) => v.id), [
            for (var i = 0; i < 200; i += 10) 'v$i',
          ]);
        });

        test('bring no deleted video back when they were filling the first '
            'page', () async {
          // So few videos show that the first page is filled from later ones.
          h.showOnly((v) => (5000 - v.createdAt) % 10 == 0);
          final held = holdPages({4952});
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          final late = page(4952);
          expect(late.videos.map((v) => v.id), contains('v60'));
          everything.removeWhere((v) => v.id == 'v60');
          cubit.add(const ProfileFeedVideoUpdated());
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4952);

          held[4952]!.complete(late);
          await pumpEventQueue(times: 200);

          expect(cubit.state.videos.take(19).map((v) => v.id), [
            for (var i = 0; i < 200; i += 10)
              if (i != 60) 'v$i',
          ]);
        });

        test('bring no deleted video back when the refreshed list has the '
            'same position', () async {
          final held = holdPages({4952});
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();
          final late = page(4952);
          expect(late.videos.map((v) => v.id), contains('v60'));
          everything.removeWhere((v) => v.id == 'v60');
          cubit.add(const ProfileFeedVideoUpdated());
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4952);

          held[4952]!.complete(late);
          await pumpEventQueue();
          expect(cubit.state.videos, everything.take(50));
          expect(cubit.state.isLoadingMore, isFalse);

          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(cubit.state.videos, everything.take(99));
        });

        test('leave no gap when a newer refresh fails', () async {
          holdPages({});
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4903);
          final refreshes = <Completer<AuthorFeedResult>>[];
          when(
            () => h.repo.getAuthorFeed(
              authorPubkey: any(named: 'authorPubkey'),
              before: any(named: 'before'),
              relaySeed: any(named: 'relaySeed'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((i) {
            final before = i.namedArguments[#before] as int?;
            if (before != null) return Future.value(page(before));
            refreshes.add(Completer());
            return refreshes.last.future;
          });
          cubit.add(const ProfileFeedVideoUpdated());
          await pumpEventQueue();
          cubit.add(const ProfileFeedVideoUpdated());
          await pumpEventQueue();
          expect(refreshes, hasLength(2));

          refreshes.first.complete(page(null));
          await pumpEventQueue();
          refreshes.last.completeError(Exception('offline'));
          await pumpEventQueue();
          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();

          expect(cubit.state.videos, everything.take(148));
        });

        test('do not end the refreshed list when they are empty', () async {
          final held = holdPages({4903});
          final cubit = await refreshWhileLoadingThirdPage();
          addTearDown(cubit.close);

          held[4903]!.complete(
            _result(const [], totalCount: 400, hasMore: false),
          );
          await pumpEventQueue();

          expect(cubit.state.hasMoreContent, isTrue);
          expect(cubit.state.isLoadingMore, isFalse);
        });
      });

      group('while the first page is being filled from the same position', () {
        late Map<int?, List<Completer<AuthorFeedResult>>> requests;

        Future<ProfileFeedCubit> askTwiceForSecondPage() async {
          // So few videos show that the first page is filled from later ones.
          h.showOnly((v) => (5000 - v.createdAt) % 10 == 0);
          requests = {};
          when(
            () => h.repo.getAuthorFeed(
              authorPubkey: any(named: 'authorPubkey'),
              before: any(named: 'before'),
              relaySeed: any(named: 'relaySeed'),
              skipCache: any(named: 'skipCache'),
            ),
          ).thenAnswer((i) {
            final before = i.namedArguments[#before] as int?;
            final request = Completer<AuthorFeedResult>();
            requests.putIfAbsent(before, () => []).add(request);
            if (before == null) request.complete(page(null));
            return request.future;
          });
          final cubit = h.build();
          await pumpEventQueue();
          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(requests[4952], hasLength(2));
          return cubit;
        }

        test('its failure does not clear that of the page after it', () async {
          final cubit = await askTwiceForSecondPage();
          addTearDown(cubit.close);
          final [filling, loadingMore] = requests[4952]!;
          filling.complete(page(4952));
          await pumpEventQueue();
          requests[4903]!.single.completeError(Exception('offline'));
          await pumpEventQueue();
          expect(cubit.state.hasLoadMoreError, isTrue);

          loadingMore.completeError(Exception('offline'));
          await pumpEventQueue();

          expect(cubit.state.isLoadingMore, isFalse);
          expect(cubit.state.hasLoadMoreError, isTrue);
        });

        test('its failure does not fail a list the filling moved on', () async {
          final cubit = await askTwiceForSecondPage();
          addTearDown(cubit.close);
          final [filling, loadingMore] = requests[4952]!;
          filling.complete(page(4952));
          await pumpEventQueue();
          expect(cubit.state.nextBefore, 4903);

          loadingMore.completeError(Exception('offline'));
          await pumpEventQueue();

          expect(cubit.state.isLoadingMore, isFalse);
          expect(cubit.state.hasLoadMoreError, isFalse);
          // The filling still waits for the page after; end it there.
          requests[4903]!.single.completeError(Exception('offline'));
          await pumpEventQueue();
        });

        for (final fails in [true, false]) {
          test('the filling does not repeat a page that failed, once its own '
              '${fails ? 'fails' : 'arrives'}', () async {
            final cubit = await askTwiceForSecondPage();
            addTearDown(cubit.close);
            final [filling, loadingMore] = requests[4952]!;
            loadingMore.complete(page(4952));
            await pumpEventQueue();
            cubit.add(const ProfileFeedLoadMoreRequested());
            await pumpEventQueue();
            requests[4903]!.single.completeError(Exception('offline'));
            await pumpEventQueue();
            expect(cubit.state.hasLoadMoreError, isTrue);

            fails
                ? filling.completeError(Exception('offline'))
                : filling.complete(page(4952));
            await pumpEventQueue();

            expect(requests[4903], hasLength(1));
            expect(cubit.state.hasLoadMoreError, isTrue);
          });
        }
      });

      group('for a restored list', () {
        late Duration originalAudit;

        setUp(() {
          originalAudit = ProfileFeedCubit.relaySnapshotAudit;
          ProfileFeedCubit.relaySnapshotAudit = Duration.zero;
        });

        tearDown(() => ProfileFeedCubit.relaySnapshotAudit = originalAudit);

        /// Saves v60 to v159 as the list of an earlier visit.
        Future<void> saveList() => seedSnapshot(
          ProfileVideoSnapshot(
            videos: everything.sublist(60, 160),
            nextBefore: 4842,
            newestListed: 4940,
            totalVideoCount: null,
            hasMoreContent: true,
          ),
        );

        /// Reopens a profile last left at v60 to v159.
        Future<ProfileFeedCubit> reopen() async {
          await saveList();
          final cubit = h.build();
          await pumpEventQueue();
          expect(cubit.state.videos, everything.sublist(60, 160));
          return cubit;
        }

        /// Lets the relays send [videos].
        Future<void> relaysSend(List<VideoEvent> videos) async {
          when(() => h.ves.authorVideos(_author)).thenReturn(videos);
          h.onChanged!();
          await pumpEventQueue();
        }

        test('leave no gap below the new videos of the first page', () async {
          final held = holdPages({null, 4842});
          final cubit = await reopen();
          addTearDown(cubit.close);
          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();

          held[null]!.complete(page(null));
          await pumpEventQueue();
          held[4842]!.complete(page(4842));
          await pumpEventQueue();

          expect(cubit.state.nextBefore, 4952);
          expect(cubit.state.isLoadingMore, isFalse);
        });

        test('bring no video back that the first page no longer has', () async {
          await seedSnapshot(
            ProfileVideoSnapshot(
              videos: everything.sublist(0, 50),
              nextBefore: 4952,
              newestListed: 5000,
              totalVideoCount: null,
              hasMoreContent: true,
            ),
          );
          final held = holdPages({null, 4952});
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();
          final late = page(4952);
          // The pages overlap by the last video of the first one.
          final deleted = late.videos.first;
          expect(cubit.state.videos.last, deleted);
          everything.remove(deleted);

          held[null]!.complete(page(null));
          await pumpEventQueue();
          expect(cubit.state.videos, isNot(contains(deleted)));
          expect(cubit.state.nextBefore, 4952);
          held[4952]!.complete(late);
          await pumpEventQueue();

          expect(cubit.state.videos, isNot(contains(deleted)));
          expect(cubit.state.isLoadingMore, isFalse);

          cubit.add(const ProfileFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(cubit.state.videos, everything.take(99));
        });

        test('bring nothing back that a refresh has dropped', () async {
          final held = holdPages({null});
          final cubit = await reopen();
          addTearDown(cubit.close);
          final before = page(null);
          final deleted = everything.removeAt(0);
          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();
          expect(cubit.state.videos, everything.take(50));

          held[null]!.complete(before);
          await pumpEventQueue();

          expect(cubit.state.videos, isNot(contains(deleted)));
        });

        test('fill up a list that a refresh got from the relays '
            'alone', () async {
          final held = holdPages({null});
          final cubit = await reopen();
          addTearDown(cubit.close);
          // The API is down for the refresh, and the relays hold three videos.
          h.stubAuthorFeed(_result(everything.take(3).toList()));
          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();
          expect(cubit.state.videos, everything.take(3));

          held[null]!.complete(page(null));
          await pumpEventQueue();

          expect(cubit.state.videos, everything.take(50));
          expect(cubit.state.hasMoreContent, isTrue);
          expect(cubit.state.nextBefore, 4952);
        });

        test('keep a new video that a relay sent meanwhile', () async {
          final held = holdPages({null});
          final cubit = await reopen();
          addTearDown(cubit.close);
          final fresh = _video('fresh', createdAt: 6000, dTag: 'fresh');
          await relaysSend([fresh]);
          expect(cubit.state.videos.first, fresh);

          held[null]!.complete(page(null));
          await pumpEventQueue();

          expect(cubit.state.videos.take(51), [fresh, ...everything.take(50)]);
        });

        test('bring the new videos also when a refresh was answered before '
            'the list was read', () async {
          final read = Completer<List<String>?>();
          when(() => h.pins.readCached(any())).thenAnswer((_) => read.future);
          holdPages({});
          await saveList();
          final cubit = h.build();
          addTearDown(cubit.close);
          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();
          expect(cubit.state.videos, everything.take(50));

          read.complete(null);
          await pumpEventQueue();

          expect(cubit.state.videos.take(50), everything.take(50));
          expect(cubit.state.isRefreshing, isFalse);
        });

        test('leave the saved list alone after a close', () async {
          final held = holdPages({null});
          final cubit = await reopen();

          final closed = cubit.close();
          held[null]!.complete(page(null));
          await closed;

          final saved = await readSnapshot();
          expect(saved!.videos, everything.sublist(60, 160));
          expect(saved.nextBefore, 4842);
        });

        test('leave the saved position as it is when only the relays '
            'answer', () async {
          final held = holdPages({null});
          final cubit = await reopen();
          addTearDown(cubit.close);

          // Neither the saved list nor the relays hold v50 to v59.
          await relaysSend(everything.sublist(0, 50));
          final beforeAnswer = await readSnapshot();
          // The API is down, so the relay videos are all there is.
          held[null]!.complete(_result(everything.sublist(0, 50)));
          await pumpEventQueue();
          final afterAnswer = await readSnapshot();

          expect(cubit.state.nextBefore, 4842);
          for (final saved in [beforeAnswer, afterAnswer]) {
            expect(saved!.videos, hasLength(150));
            expect(saved.nextBefore, 4842);
            // The next visit finds the gap by this.
            expect(saved.newestListed, 4940);
          }
        });
      });
    });

    test(
      'loadMore is droppable: two rapid requests cause one repo call',
      () async {
        final cubit = await buildReady(
          _result([_video('a')], nextBefore: 1001, hasMore: true),
        );
        addTearDown(cubit.close);
        clearInteractions(h.repo);

        h.stubAuthorFeed(_result([_video('b')], hasMore: false));
        cubit
          ..add(const ProfileFeedLoadMoreRequested())
          ..add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        verify(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).called(1);
      },
    );

    test('FiltersChanged re-filters in place without a re-fetch', () async {
      final cubit = await buildReady(
        _result([_video('a'), _video('b', pubkey: 'blocked')]),
      );
      addTearDown(cubit.close);
      expect(cubit.state.videos.length, 2);
      clearInteractions(h.repo);

      when(() => h.blocklist.shouldFilterFromFeeds('blocked')).thenReturn(true);
      cubit.add(const ProfileFeedFiltersChanged());
      await pumpEventQueue();

      expect(cubit.state.videos.map((v) => v.id), ['a']);
      verifyNever(
        () => h.repo.getAuthorFeed(
          authorPubkey: any(named: 'authorPubkey'),
          before: any(named: 'before'),
          relaySeed: any(named: 'relaySeed'),
          skipCache: any(named: 'skipCache'),
        ),
      );
    });

    test(
      'snapshot add: new video prepended; duplicate snapshot no-ops',
      () {
        fakeAsync((clock) {
          final originalAudit = ProfileFeedCubit.relaySnapshotAudit;
          ProfileFeedCubit.relaySnapshotAudit = const Duration(
            milliseconds: 20,
          );
          addTearDown(
            () => ProfileFeedCubit.relaySnapshotAudit = originalAudit,
          );

          final cubit = buildReadyWithClock(_result([_video('a')]), clock);

          // A new relay video flows through the audited snapshot path; allow the
          // window to elapse before asserting the merged result.
          when(
            () => h.ves.authorVideos(_author),
          ).thenReturn([_video('b', createdAt: 5000), _video('a')]);
          h.onChanged!();
          clock.elapse(const Duration(milliseconds: 20));
          clock.flushMicrotasks();
          clock.elapse(Duration.zero);
          expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);

          // A repeat snapshot with the same set produces no further change.
          clearInteractions(h.ves);
          final before = cubit.state;
          h.onChanged!();
          clock.elapse(const Duration(milliseconds: 20));
          clock.flushMicrotasks();
          clock.elapse(Duration.zero);
          verify(() => h.ves.authorVideos(_author)).called(1);
          expect(cubit.state, same(before));
          unawaited(cubit.close());
          clock.flushMicrotasks();
        });
      },
    );

    test('a relay snapshot fills missing series for the same video', () {
      fakeAsync((clock) {
        final episode = _video('episode', dTag: 'episode-3');
        const series = '30005:$_author:our-story';
        final cubit = buildReadyWithClock(_result([episode]), clock);

        when(() => h.ves.authorVideos(_author)).thenReturn([
          episode.copyWith(
            nostrEventTags: [
              ['a', series, '', videoSeriesTagMarker],
            ],
          ),
        ]);
        h.onChanged!();
        clock.elapse(ProfileFeedCubit.relaySnapshotAudit);
        clock.flushMicrotasks();

        expect(cubit.state.videos.single.seriesCoordinate, equals(series));
        unawaited(cubit.close());
        clock.flushMicrotasks();
      });
    });

    test('leaves out a video served over plain HTTP', () {
      fakeAsync((clock) {
        final kept = _video('kept');
        final insecure = _video(
          'insecure',
        ).copyWith(videoUrl: 'http://example.com/insecure.mp4');

        final cubit = buildReadyWithClock(_result([insecure, kept]), clock);

        expect(cubit.state.videos, [kept]);
        unawaited(cubit.close());
        clock.flushMicrotasks();
      });
    });

    test('an expired edit does not bring back the copy it replaced', () {
      fakeAsync((clock) {
        final original = _video('original', vineId: 'clip', signedAt: 1000);
        final cubit = buildReadyWithClock(_result([original]), clock);
        expect(cubit.state.videos, [original]);

        // The server still returns the copy from before the edit.
        when(() => h.ves.authorVideos(_author)).thenReturn([
          original.copyWith(
            id: 'edit',
            eventCreatedAt: 2000,
            expirationTimestamp: 3000,
          ),
        ]);
        h.onChanged!();
        clock.elapse(ProfileFeedCubit.relaySnapshotAudit);
        clock.flushMicrotasks();

        expect(cubit.state.videos, isEmpty);
        unawaited(cubit.close());
        clock.flushMicrotasks();
      });
    });

    test('a deleted expired edit leaves the server copy in place', () {
      fakeAsync((clock) {
        final original = _video('original', vineId: 'clip', signedAt: 1000);
        final edit = original.copyWith(
          id: 'edit',
          eventCreatedAt: 2000,
          expirationTimestamp: 3000,
        );
        final cubit = buildReadyWithClock(_result([original]), clock);

        when(() => h.ves.isVideoEventKnownDeleted(edit)).thenReturn(true);
        when(
          () => h.ves.authorVideos(_author),
        ).thenReturn([edit, _video('newer', createdAt: 9000)]);
        h.onChanged!();
        clock.elapse(ProfileFeedCubit.relaySnapshotAudit);
        clock.flushMicrotasks();

        expect(
          cubit.state.videos.map((video) => video.id),
          equals(['newer', 'original']),
        );
        unawaited(cubit.close());
        clock.flushMicrotasks();
      });
    });

    test(
      'relay-snapshot bursts coalesce into a single reconciliation (audit)',
      () {
        fakeAsync((clock) {
          final originalAudit = ProfileFeedCubit.relaySnapshotAudit;
          ProfileFeedCubit.relaySnapshotAudit = const Duration(
            milliseconds: 20,
          );
          addTearDown(
            () => ProfileFeedCubit.relaySnapshotAudit = originalAudit,
          );

          final cubit = buildReadyWithClock(_result(const []), clock);

          // Cold-load interactions are irrelevant — only count the snapshot
          // reconciliation triggered by the burst below.
          clearInteractions(h.ves);
          when(
            () => h.ves.authorVideos(_author),
          ).thenReturn([_video('relay', createdAt: 9000)]);

          final emitted = <List<String>>[];
          final sub = cubit.stream.listen(
            (s) => emitted.add(s.videos.map((v) => v.id).toList()),
          );
          addTearDown(sub.cancel);

          // A burst of app-wide VideoEventService notifications (e.g. other feeds
          // streaming, or this author's backlog arriving as live events) all land
          // inside one audit window.
          for (var i = 0; i < 5; i++) {
            h.onChanged!();
          }
          clock.elapse(const Duration(milliseconds: 20));
          clock.flushMicrotasks();
          clock.elapse(Duration.zero);

          // The O(videos) snapshot reconciliation runs once, not once per
          // notification, and lands the new relay video in a single emit.
          verify(() => h.ves.authorVideos(_author)).called(1);
          expect(emitted, hasLength(1));
          expect(cubit.state.videos.map((v) => v.id), contains('relay'));
          unawaited(cubit.close());
          clock.flushMicrotasks();
        });
      },
    );

    test('VideoUpdated for this author triggers a refresh', () async {
      final cubit = await buildReady(_result([_video('a')], nextBefore: 1001));
      addTearDown(cubit.close);
      clearInteractions(h.repo);
      h.stubAuthorFeed(
        _result([_video('a'), _video('c')], nextBefore: 1001),
      );

      h.onUpdate!(_video('a'));
      await pumpEventQueue();

      verify(
        () => h.repo.getAuthorFeed(
          authorPubkey: any(named: 'authorPubkey'),
          before: any(named: 'before'),
          relaySeed: any(named: 'relaySeed'),
          skipCache: true,
        ),
      ).called(1);
    });

    test('tombstoned videos are excluded from emitted state', () async {
      when(
        () => h.ves.isVideoEventKnownDeleted(
          any(that: isA<VideoEvent>().having((v) => v.id, 'id', 'a')),
        ),
      ).thenReturn(true);
      final cubit = await buildReady(_result([_video('a'), _video('b')]));
      addTearDown(cubit.close);

      expect(cubit.state.videos.map((v) => v.id), ['b']);
    });

    test('service tombstone removes an already-loaded REST video', () {
      fakeAsync((clock) {
        final originalAudit = ProfileFeedCubit.relaySnapshotAudit;
        ProfileFeedCubit.relaySnapshotAudit = const Duration(milliseconds: 20);
        addTearDown(() => ProfileFeedCubit.relaySnapshotAudit = originalAudit);

        final cubit = buildReadyWithClock(
          _result([_video('a'), _video('b')]),
          clock,
        );

        expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);

        when(
          () => h.ves.isVideoEventKnownDeleted(
            any(that: isA<VideoEvent>().having((v) => v.id, 'id', 'a')),
          ),
        ).thenReturn(true);
        when(() => h.ves.authorVideos(_author))
            .thenReturn(const <VideoEvent>[]);

        h.onChanged!();
        clock.elapse(const Duration(milliseconds: 20));
        clock.flushMicrotasks();
        clock.elapse(Duration.zero);

        expect(cubit.state.videos.map((v) => v.id), ['b']);
        ProfileVideoSnapshot? saved;
        unawaited(readSnapshot().then((value) => saved = value));
        clock.flushMicrotasks();
        expect(saved?.videos.map((v) => v.id), ['b']);
        unawaited(cubit.close());
        clock.flushMicrotasks();
      });
    });

    test(
      'cold load excludes tombstoned replacement videos from REST',
      () async {
        final replacement = _video(
          'new-event-id-from-rest',
          vineId: 'deleted-addressable-d-tag',
          createdAt: 5000,
        );
        when(
          () => h.ves.isVideoEventKnownDeleted(
            any(
              that: isA<VideoEvent>()
                  .having((v) => v.id, 'id', 'new-event-id-from-rest')
                  .having(
                    (v) => v.stableId,
                    'stableId',
                    'deleted-addressable-d-tag',
                  ),
            ),
          ),
        ).thenReturn(true);

        final cubit = await buildReady(
          _result([replacement, _video('visible-event-id')]),
        );
        addTearDown(cubit.close);

        expect(cubit.state.videos.map((v) => v.id), ['visible-event-id']);
      },
    );

    test('blocklist is applied on the cold-load emit (#4782)', () async {
      when(() => h.blocklist.shouldFilterFromFeeds('blocked')).thenReturn(true);
      final cubit = await buildReady(
        _result([_video('a'), _video('b', pubkey: 'blocked')]),
      );
      addTearDown(cubit.close);

      expect(cubit.state.videos.map((v) => v.id), ['a']);
    });

    test('close() cancels the realtime listeners and the timer', () async {
      h.stubAuthorFeed(_result(const []));
      final cubit = h.build();
      await pumpEventQueue();
      await cubit.close();

      verify(() => h.ves.removeListener(any())).called(1);
    });

    test('spinner: isInitialLoad holds while the cold REST load is in '
        'flight', () {
      fakeAsync((async) {
        // A slow load must keep the skeleton rather than read as "No videos
        // yet" before REST has answered (#9773, #4164).
        final completer = Completer<AuthorFeedResult>();
        when(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) => completer.future);
        final cubit = h.build();
        async.flushMicrotasks();

        expect(cubit.state.isInitialLoad, isTrue);

        async.elapse(const Duration(seconds: 30));
        async.flushMicrotasks();

        expect(cubit.state.isInitialLoad, isTrue);

        completer.complete(_result(const []));
        async.flushMicrotasks();

        expect(cubit.state.isInitialLoad, isFalse);
        expect(cubit.state.status, ProfileFeedStatus.ready);

        // fakeAsync owns the zone's microtask queue, so close is intentionally
        // fire-and-forget here after settling the load; awaiting it outside
        // the zone would strand the test continuation in that queue.
        unawaited(cubit.close());
        async.flushMicrotasks();
        expect(cubit.isClosed, isTrue);
      });
    });

    test(
      'spinner: a refresh during the cold load keeps the skeleton',
      () async {
        final completer = Completer<AuthorFeedResult>();
        when(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) => completer.future);
        final cubit = h.build();
        addTearDown(cubit.close);
        // Runs before the close above, which waits for the in-flight load.
        addTearDown(() {
          if (!completer.isCompleted) completer.complete(_result(const []));
        });
        await pumpEventQueue();
        expect(cubit.state.isInitialLoad, isTrue);

        cubit.add(const ProfileFeedRefreshRequested());
        await pumpEventQueue();

        expect(cubit.state.isInitialLoad, isTrue);
        completer.complete(_result(const []));
        await pumpEventQueue();
        expect(cubit.state.isInitialLoad, isFalse);
      },
    );

    test('background enrichment re-emits with the enriched copies', () async {
      h.enrichOverride = (videos) async => [
        for (final v in videos) v.copyWith(title: 'enriched'),
      ];
      final cubit = await buildReady(_result([_video('a')]));
      addTearDown(cubit.close);

      expect(cubit.state.videos.single.title, 'enriched');
    });

    test(
      'stale background enrichment cannot reintroduce refreshed videos',
      () async {
        final enrichment = Completer<List<VideoEvent>>();
        var enrichCallCount = 0;
        h.enrichOverride = (videos) {
          enrichCallCount += 1;
          if (enrichCallCount == 1) return enrichment.future;
          return Future.value(videos);
        };
        h.stubAuthorFeedSequence([
          _result([_video('old-rest', vineId: 'old-vine')]),
          _result([_video('new-rest', vineId: 'new-vine')]),
        ]);

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();
        expect(cubit.state.videos.map((video) => video.id), ['old-rest']);

        cubit.add(const ProfileFeedRefreshRequested());
        await pumpEventQueue();
        expect(cubit.state.videos.map((video) => video.id), ['new-rest']);

        enrichment.complete([
          _video('old-nostr', vineId: 'old-vine', originalLikes: 10),
        ]);
        await pumpEventQueue();
        await pumpEventQueue();

        expect(cubit.state.videos.map((video) => video.id), ['new-rest']);
        expect(cubit.state.videos.single.originalLikes, isNull);
      },
    );

    group('pinned videos', () {
      test('cached pins lead the first emit; the relay list then replaces '
          'them', () async {
        when(
          () => h.pins.readCached(_author),
        ).thenAnswer((_) async => [_coordinate('c')]);
        final relayFetch = Completer<List<String>?>();
        when(() => h.pins.fetch(_author)).thenAnswer((_) => relayFetch.future);
        h.stubAuthorFeed(
          _result([
            _video('a', createdAt: 3000, dTag: 'a'),
            _video('b', createdAt: 2000, dTag: 'b'),
            _video('c', dTag: 'c'),
          ], hasMore: false),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['c', 'a', 'b']);
        expect(cubit.state.pinnedCoordinates, [_coordinate('c')]);
        expect(cubit.state.isPinned(_video('c', dTag: 'c')), isTrue);
        expect(cubit.state.isPinned(_video('a', dTag: 'a')), isFalse);

        relayFetch.complete([_coordinate('b'), _coordinate('c')]);
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['b', 'c', 'a']);
        expect(cubit.state.pinnedCoordinates, [
          _coordinate('b'),
          _coordinate('c'),
        ]);
      });

      test('no emit orders the grid by a pin it does not also report as '
          'pinned', () async {
        await seedSnapshot(
          ProfileVideoSnapshot(
            videos: [
              _video('a', createdAt: 3000, dTag: 'a'),
              _video('b', createdAt: 2000, dTag: 'b'),
              _video('c', dTag: 'c'),
            ],
            nextBefore: null,
            totalVideoCount: 3,
            hasMoreContent: false,
          ),
        );
        when(
          () => h.pins.readCached(_author),
        ).thenAnswer((_) async => [_coordinate('c')]);
        final relayFetch = Completer<List<String>?>();
        when(() => h.pins.fetch(_author)).thenAnswer((_) => relayFetch.future);
        h.stubAuthorFeed(
          _result(
            [
              _video('a', createdAt: 3000, dTag: 'a'),
            ],
            totalCount: 3,
            nextBefore: 3001,
            hasMore: true,
          ),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        final emitted = <ProfileFeedState>[];
        final sub = cubit.stream.listen(emitted.add);
        addTearDown(sub.cancel);
        await pumpEventQueue();

        final ordered = emitted
            .where((s) => s.videos.isNotEmpty && s.videos.first.id == 'c')
            .toList();
        expect(ordered, isNotEmpty);
        for (final state in ordered) {
          expect(state.pinnedCoordinates, [_coordinate('c')]);
          expect(state.isPinned(_video('c', dTag: 'c')), isTrue);
        }
      });

      test('a cold open seeded from the relay reports the cached pin on the '
          'same emit that orders by it', () async {
        when(() => h.ves.authorVideos(_author)).thenReturn([
          _video('a', createdAt: 3000, dTag: 'a'),
          _video('c', dTag: 'c'),
        ]);
        when(
          () => h.pins.readCached(_author),
        ).thenAnswer((_) async => [_coordinate('c')]);
        final relayFetch = Completer<List<String>?>();
        when(() => h.pins.fetch(_author)).thenAnswer((_) => relayFetch.future);
        h.stubAuthorFeed(
          _result([
            _video('a', createdAt: 3000, dTag: 'a'),
            _video('c', dTag: 'c'),
          ], hasMore: false),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        final emitted = <ProfileFeedState>[];
        final sub = cubit.stream.listen(emitted.add);
        addTearDown(sub.cancel);
        await pumpEventQueue();

        final ordered = emitted
            .where((s) => s.videos.isNotEmpty && s.videos.first.id == 'c')
            .toList();
        expect(ordered, isNotEmpty);
        for (final state in ordered) {
          expect(state.pinnedCoordinates, [_coordinate('c')]);
        }
      });

      test('an inconclusive relay read keeps the cached pins', () async {
        when(
          () => h.pins.readCached(_author),
        ).thenAnswer((_) async => [_coordinate('b')]);
        when(() => h.pins.fetch(_author)).thenAnswer((_) async => null);
        h.stubAuthorFeed(
          _result([
            _video('a', createdAt: 3000, dTag: 'a'),
            _video('b', createdAt: 2000, dTag: 'b'),
          ], hasMore: false),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);
      });

      test('a pinned video outside the loaded window is fetched by '
          'coordinate and placed first', () async {
        final old = _video('old', createdAt: 10, dTag: 'old');
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('old')]);
        when(
          () => h.repo.resolveVideosByAddressableIds(
            [
              _coordinate('old'),
            ],
            cacheResults: true,
            includeFeedShape: false,
          ),
        ).thenAnswer((_) async => (videos: [old], complete: true));
        h.stubAuthorFeed(
          _result([
            _video('a', createdAt: 3000, dTag: 'a'),
            _video('b', createdAt: 2000, dTag: 'b'),
          ], hasMore: false),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['old', 'a', 'b']);
        // Every pin shows a video, so there is nothing to offer for release.
        verifyNever(() => h.pins.releaseDeleted(any()));
        // The resolved copy is not part of the source window the snapshot
        // persists: it is re-resolved by coordinate on the next open.
        final snapshot = await readSnapshot();
        expect(snapshot?.videos.map((v) => v.id), ['a', 'b']);
      });

      test('a pinned coordinate that resolves nowhere is skipped, and kept '
          'on the list until the relays report it deleted', () async {
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('gone'), _coordinate('b')]);
        h.stubAuthorFeed(
          _result([
            _video('a', createdAt: 3000, dTag: 'a'),
            _video('b', createdAt: 2000, dTag: 'b'),
          ], hasMore: false),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);
        expect(cubit.state.pinnedCoordinates, [
          _coordinate('gone'),
          _coordinate('b'),
        ]);
        expect(cubit.state.unavailablePinnedCoordinates, [_coordinate('gone')]);
        verify(
          () => h.repo.resolveVideosByAddressableIds(
            [
              _coordinate('gone'),
            ],
            cacheResults: true,
            includeFeedShape: false,
          ),
        ).called(1);
        // Offered for release; the repository answered that nothing says
        // the video is gone, so the slot stays taken.
        verify(() => h.pins.releaseDeleted([_coordinate('gone')])).called(1);
      });

      test('a pinned coordinate that resolves nowhere is released once the '
          'relays report its video deleted', () async {
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('gone'), _coordinate('b')]);
        when(
          () => h.pins.releaseDeleted([_coordinate('gone')]),
        ).thenAnswer((_) async => [_coordinate('b')]);
        h.stubAuthorFeed(
          _result([
            _video('a', createdAt: 3000, dTag: 'a'),
            _video('b', createdAt: 2000, dTag: 'b'),
          ], hasMore: false),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.pinnedCoordinates, [_coordinate('b')]);
        expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);
        expect(cubit.state.canPinMore, isTrue);
        // Quiet: the owner did not ask for it, so no snackbar.
        expect(cubit.state.pinFeedback, ProfileFeedPinFeedback.none);
        expect(cubit.state.isPinMutationInFlight, isFalse);
      });

      test('a pin that resolves to a version this device knows is deleted '
          'is offered for release too', () async {
        final stale = _video('stale', createdAt: 10, dTag: 'gone');
        when(() => h.ves.isVideoEventKnownDeleted(stale)).thenReturn(true);
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('gone')]);
        when(
          () => h.repo.resolveVideosByAddressableIds(
            [
              _coordinate('gone'),
            ],
            cacheResults: true,
            includeFeedShape: false,
          ),
        ).thenAnswer((_) async => (videos: [stale], complete: true));
        when(
          () => h.pins.releaseDeleted([_coordinate('gone')]),
        ).thenAnswer((_) async => const []);
        h.stubAuthorFeed(
          _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: false),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.pinnedCoordinates, isEmpty);
        expect(cubit.state.videos.map((v) => v.id), ['a']);
      });

      test('a release that fails leaves the list alone', () async {
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('gone')]);
        when(
          () => h.pins.releaseDeleted(any()),
        ).thenThrow(Exception('relay'));
        h.stubAuthorFeed(
          _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: false),
        );

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        // The surviving list is also the list before the release ran, so
        // without this the test passes with the release step deleted.
        verify(
          () => h.pins.releaseDeleted([_coordinate('gone')]),
        ).called(1);
        expect(cubit.state.pinnedCoordinates, [_coordinate('gone')]);
        expect(cubit.state.videos.map((v) => v.id), ['a']);
      });

      group('pinned videos from the API', () {
        // The first page ends above the pinned video.
        final old = _video('old', createdAt: 10, dTag: 'old');
        final feed = _result(
          [_video('a', createdAt: 3000, dTag: 'a')],
          nextBefore: 3001,
          hasMore: true,
        );

        void stubApi(
          List<({List<String> coordinates, List<VideoEvent> videos})?> answers,
        ) {
          var call = 0;
          when(
            () => h.repo.getPinnedVideos(_author),
          ).thenAnswer((_) async => answers[call++]);
        }

        /// Leaves the relays' answer about the pinned videos to the test.
        Completer<({List<VideoEvent> videos, bool complete})>
        stubPendingRelayLookup() {
          final lookup =
              Completer<({List<VideoEvent> videos, bool complete})>();
          when(
            () => h.repo.resolveVideosByAddressableIds(
              any(),
              cacheResults: true,
              includeFeedShape: false,
            ),
          ).thenAnswer((_) => lookup.future);
          return lookup;
        }

        /// Stands in for turning on "Only show camera-verified videos".
        Future<void> showOnlyCameraVerified(ProfileFeedCubit cubit) async {
          h.showOnly((v) => v.isVerifiedArchive);
          cubit.add(const ProfileFeedFiltersChanged());
          await pumpEventQueue();
        }

        test('show at once while the relays have not answered', () async {
          stubApi([
            (coordinates: [_coordinate('old')], videos: [old]),
          ]);
          final relayList = Completer<List<String>?>();
          when(() => h.pins.fetch(_author)).thenAnswer((_) => relayList.future);

          final cubit = await buildReady(feed);
          addTearDown(cubit.close);

          expect(cubit.state.pinnedCoordinates, [_coordinate('old')]);
          expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);
          // Nobody has read the list yet, so the check is not finished.
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.incomplete);
          verifyNever(
            () => h.repo.resolveVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
              includeFeedShape: false,
            ),
          );
        });

        test('give way to the list the relays send', () async {
          stubApi([
            (coordinates: [_coordinate('old')], videos: [old]),
          ]);
          final relayList = Completer<List<String>?>();
          when(() => h.pins.fetch(_author)).thenAnswer((_) => relayList.future);
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          expect(cubit.state.pinnedCoordinates, [_coordinate('old')]);

          relayList.complete([_coordinate('a')]);
          await pumpEventQueue();

          expect(cubit.state.pinnedCoordinates, [_coordinate('a')]);
          expect(cubit.state.videos.map((v) => v.id), ['a']);
        });

        test('do not replace a list the relays already sent', () async {
          final apiAnswer =
              Completer<
                ({List<String> coordinates, List<VideoEvent> videos})?
              >();
          when(
            () => h.repo.getPinnedVideos(_author),
          ).thenAnswer((_) => apiAnswer.future);
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);

          apiAnswer.complete((
            coordinates: [_coordinate('old')],
            videos: [old],
          ));
          await pumpEventQueue();

          expect(cubit.state.pinnedCoordinates, isEmpty);
          expect(cubit.state.videos.map((v) => v.id), ['a']);
        });

        test('do not replace a cached list', () async {
          when(
            () => h.pins.readCached(_author),
          ).thenAnswer((_) async => [_coordinate('a')]);
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) => Completer<List<String>?>().future);
          stubApi([
            (coordinates: [_coordinate('old')], videos: [old]),
          ]);

          final cubit = await buildReady(feed);
          addTearDown(cubit.close);

          expect(cubit.state.pinnedCoordinates, [_coordinate('a')]);
          expect(cubit.state.videos.map((v) => v.id), ['a']);
        });

        test('fill a pin the relays have not resolved', () async {
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old')]);
          final apiAnswer =
              Completer<
                ({List<String> coordinates, List<VideoEvent> videos})?
              >();
          when(
            () => h.repo.getPinnedVideos(_author),
          ).thenAnswer((_) => apiAnswer.future);
          when(
            () => h.repo.resolveVideosByAddressableIds(
              any(),
              cacheResults: true,
              includeFeedShape: false,
            ),
          ).thenAnswer(
            (_) async => (videos: const <VideoEvent>[], complete: false),
          );
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.incomplete);

          apiAnswer.complete((
            coordinates: [_coordinate('old')],
            videos: [old],
          ));
          await pumpEventQueue();

          expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
        });

        test('keep the archive mark when the relays answer after the '
            'API', () async {
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old')]);
          stubApi([
            (
              coordinates: [_coordinate('old')],
              videos: [old.copyWith(isVerifiedArchive: true)],
            ),
          ]);
          final fromRelays = stubPendingRelayLookup();
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);

          fromRelays.complete((
            videos: [old.copyWith(altText: 'only in the relay copy')],
            complete: true,
          ));
          await pumpEventQueue();
          await showOnlyCameraVerified(cubit);

          expect(cubit.state.videos.map((v) => v.id), ['old']);
          expect(cubit.state.videos.single.altText, 'only in the relay copy');
        });

        test(
          'keep the archive mark next to a relay copy in the list',
          () async {
            await seedSnapshot(
              ProfileVideoSnapshot(
                videos: [...feed.videos, old],
                nextBefore: null,
                totalVideoCount: null,
                hasMoreContent: false,
              ),
            );
            when(
              () => h.pins.fetch(_author),
            ).thenAnswer((_) async => [_coordinate('old')]);
            final apiAnswer =
                Completer<
                  ({List<String> coordinates, List<VideoEvent> videos})?
                >();
            when(
              () => h.repo.getPinnedVideos(_author),
            ).thenAnswer((_) => apiAnswer.future);
            final cubit = await buildReady(feed);
            addTearDown(cubit.close);
            expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);
            expect(cubit.state.videos.first.isVerifiedArchive, isFalse);

            apiAnswer.complete((
              coordinates: [_coordinate('old')],
              videos: [old.copyWith(isVerifiedArchive: true)],
            ));
            await pumpEventQueue();
            expect(cubit.state.videos.first.isVerifiedArchive, isTrue);

            // The refreshed page no longer has the pinned video.
            cubit.add(const ProfileFeedRefreshRequested());
            await pumpEventQueue();
            await showOnlyCameraVerified(cubit);

            expect(cubit.state.videos.map((v) => v.id), ['old']);
          },
        );

        test('lose the archive mark when the API takes it back', () async {
          // The second pin has no video, so a refresh asks the API again.
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old'), _coordinate('gone')]);
          stubApi([
            (
              coordinates: [_coordinate('old')],
              videos: [old.copyWith(isVerifiedArchive: true)],
            ),
            (coordinates: [_coordinate('old')], videos: [old]),
          ]);
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          await showOnlyCameraVerified(cubit);
          expect(cubit.state.videos.map((v) => v.id), ['old']);

          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();

          expect(cubit.state.videos, isEmpty);
        });

        test('lose a content warning that an edit removed', () async {
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old')]);
          stubApi([
            (
              coordinates: [_coordinate('old')],
              videos: [
                old.copyWith(contentWarningLabels: ['nudity']),
              ],
            ),
          ]);
          final fromRelays = stubPendingRelayLookup();
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          expect(cubit.state.videos.first.contentWarningLabels, ['nudity']);

          final edit = _video(
            'old-v2',
            createdAt: 10,
            dTag: 'old',
          ).copyWith(eventCreatedAt: 20);
          fromRelays.complete((videos: [edit], complete: true));
          await pumpEventQueue();

          expect(cubit.state.videos.first.id, 'old-v2');
          expect(cubit.state.videos.first.contentWarningLabels, isEmpty);
        });

        test('lose a removed content warning on a refresh', () async {
          // Merging an edit into the list can leave the old warning on it.
          await seedSnapshot(
            ProfileVideoSnapshot(
              videos: [
                ...feed.videos,
                old.copyWith(contentWarningLabels: ['nudity']),
              ],
              nextBefore: null,
              totalVideoCount: null,
              hasMoreContent: false,
            ),
          );
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old')]);
          h.stubAuthorFeedSequence([
            feed,
            _result([...feed.videos, old], hasMore: false),
            feed,
          ]);
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          expect(cubit.state.videos.first.contentWarningLabels, ['nudity']);

          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();
          expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);
          expect(cubit.state.videos.first.contentWarningLabels, isEmpty);

          // The next page no longer has the pinned video.
          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();
          expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);
          expect(cubit.state.videos.first.contentWarningLabels, isEmpty);
        });

        test('clear a pin an earlier check reported unavailable', () async {
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old')]);
          stubApi([
            null,
            (coordinates: [_coordinate('old')], videos: [old]),
          ]);
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          expect(cubit.state.unavailablePinnedCoordinates, [
            _coordinate('old'),
          ]);

          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();

          expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
          expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);
        });

        test('leave the pins to the relays when the request fails', () async {
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old')]);
          when(
            () => h.repo.getPinnedVideos(_author),
          ).thenThrow(StateError('unexpected'));
          when(
            () => h.repo.resolveVideosByAddressableIds(
              any(),
              cacheResults: true,
              includeFeedShape: false,
            ),
          ).thenAnswer((_) async => (videos: [old], complete: true));

          final cubit = await buildReady(feed);
          addTearDown(cubit.close);

          expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
        });

        test('stand in only until a retry signal reads the list when the '
            'relays could not', () async {
          stubApi([
            (coordinates: [_coordinate('old')], videos: [old]),
            null,
          ]);
          when(() => h.pins.fetch(_author)).thenAnswer((_) async => null);
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          expect(cubit.state.pinnedCoordinates, [_coordinate('old')]);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.incomplete);

          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old'), _coordinate('a')]);
          h.retryTriggers.add(null);
          await pumpEventQueue();

          verify(() => h.pins.fetch(_author)).called(2);
          expect(cubit.state.pinnedCoordinates, [
            _coordinate('old'),
            _coordinate('a'),
          ]);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
        });

        test('do not replace an empty list the relays sent when a failed '
            'feed is retried', () async {
          h.stubAuthorFeedThrows(Exception('unreachable'));
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          expect(cubit.state.status, ProfileFeedStatus.failure);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);

          when(() => h.pins.fetch(_author)).thenAnswer((_) async => null);
          stubApi([
            (coordinates: [_coordinate('old')], videos: [old]),
          ]);
          h.stubAuthorFeed(feed);
          cubit.add(const ProfileFeedRetryRequested());
          await pumpEventQueue();

          // Once on the cold load, once on the retry.
          verify(() => h.repo.getPinnedVideos(_author)).called(2);
          expect(cubit.state.pinnedCoordinates, isEmpty);
          expect(cubit.state.videos.map((v) => v.id), ['a']);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
        });

        test('ignore a coordinate of another author', () async {
          final foreign = _coordinate('theirs', pubkey: testPubkeyFromSeed(7));
          stubApi([
            (coordinates: [foreign, _coordinate('old')], videos: [old]),
          ]);
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) => Completer<List<String>?>().future);

          final cubit = await buildReady(feed);
          addTearDown(cubit.close);

          expect(cubit.state.pinnedCoordinates, [_coordinate('old')]);
          verifyNever(
            () => h.repo.resolveVideosByAddressableIds(
              any(that: contains(foreign)),
              cacheResults: any(named: 'cacheResults'),
              includeFeedShape: false,
            ),
          );
        });

        test('keep a newer revision when an older one comes from the relays '
            'later', () async {
          // An edit keeps its published_at, so only the signed timestamp
          // tells the revisions apart.
          final newer = _video(
            'old-v2',
            createdAt: 10,
            dTag: 'old',
          ).copyWith(eventCreatedAt: 20);
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old')]);
          final lookup =
              Completer<({List<VideoEvent> videos, bool complete})>();
          when(
            () => h.repo.resolveVideosByAddressableIds(
              any(),
              cacheResults: true,
              includeFeedShape: false,
            ),
          ).thenAnswer((_) => lookup.future);
          final apiAnswer =
              Completer<
                ({List<String> coordinates, List<VideoEvent> videos})?
              >();
          when(
            () => h.repo.getPinnedVideos(_author),
          ).thenAnswer((_) => apiAnswer.future);
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);

          apiAnswer.complete((
            coordinates: [_coordinate('old')],
            videos: [newer],
          ));
          await pumpEventQueue();
          expect(cubit.state.videos.map((v) => v.id), ['old-v2', 'a']);

          lookup.complete((videos: [old], complete: true));
          await pumpEventQueue();

          expect(cubit.state.videos.map((v) => v.id), ['old-v2', 'a']);
        });

        test('clear a pin whose video arrives while a release is in '
            'flight', () async {
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('old'), _coordinate('gone')]);
          final release = Completer<List<String>?>();
          when(
            () => h.pins.releaseDeleted(any()),
          ).thenAnswer((_) => release.future);
          final apiAnswer =
              Completer<
                ({List<String> coordinates, List<VideoEvent> videos})?
              >();
          when(
            () => h.repo.getPinnedVideos(_author),
          ).thenAnswer((_) => apiAnswer.future);
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          expect(cubit.state.unavailablePinnedCoordinates, [
            _coordinate('old'),
            _coordinate('gone'),
          ]);

          apiAnswer.complete((
            coordinates: [_coordinate('old'), _coordinate('gone')],
            videos: [old],
          ));
          await pumpEventQueue();
          release.complete([_coordinate('old')]);
          await pumpEventQueue();

          expect(cubit.state.pinnedCoordinates, [_coordinate('old')]);
          expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
          expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);
        });

        test(
          'look up a pin the release brought back from the relays',
          () async {
            final b = _video('b', createdAt: 10, dTag: 'b');
            when(
              () => h.pins.fetch(_author),
            ).thenAnswer((_) async => [_coordinate('gone')]);
            when(
              () => h.pins.releaseDeleted([_coordinate('gone')]),
            ).thenAnswer((_) async => [_coordinate('b')]);
            when(
              () => h.repo.resolveVideosByAddressableIds(
                [_coordinate('b')],
                cacheResults: true,
                includeFeedShape: false,
              ),
            ).thenAnswer((_) async => (videos: [b], complete: true));

            final cubit = await buildReady(feed);
            addTearDown(cubit.close);

            expect(cubit.state.pinnedCoordinates, [_coordinate('b')]);
            expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);
            expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
            expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
          },
        );

        test('count a cached list matching the one from the API as read on a '
            'pins reload', () async {
          stubApi([
            (coordinates: [_coordinate('old')], videos: const <VideoEvent>[]),
          ]);
          when(() => h.pins.fetch(_author)).thenAnswer((_) async => null);
          final cubit = await buildReady(feed);
          addTearDown(cubit.close);
          expect(cubit.state.pinnedCoordinates, [_coordinate('old')]);
          expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.incomplete);

          // The recovery page read the same list from the relays.
          when(
            () => h.pins.readCached(_author),
          ).thenAnswer((_) async => [_coordinate('old')]);
          cubit.add(const ProfileFeedPinsReloadRequested());
          await pumpEventQueue();

          expect(cubit.state.unavailablePinnedCoordinates, [
            _coordinate('old'),
          ]);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
        });
      });

      group('a pin check that did not reach every relay', () {
        final slow = _video('slow', createdAt: 10, dTag: 'slow');
        const notFound = (videos: <VideoEvent>[], complete: false);
        final found = (videos: [slow], complete: true);

        void stubLookups(
          List<({List<VideoEvent> videos, bool complete})> answers,
        ) {
          var call = 0;
          when(
            () => h.repo.resolveVideosByAddressableIds(
              any(),
              cacheResults: true,
              includeFeedShape: false,
            ),
          ).thenAnswer((_) async => answers[call++]);
        }

        setUp(() {
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('slow')]);
        });

        test('does not report the pin unavailable', () async {
          stubLookups([notFound]);

          final cubit = await buildReady(
            _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: false),
          );
          addTearDown(cubit.close);

          expect(cubit.state.pinnedCoordinates, [_coordinate('slow')]);
          expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.incomplete);
        });

        test('checks again on a retry signal and shows the pin once it '
            'resolves', () async {
          stubLookups([notFound, found]);
          final cubit = await buildReady(
            _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: false),
          );
          addTearDown(cubit.close);
          expect(cubit.state.videos.map((v) => v.id), ['a']);

          // A relay connects, the network comes back, or the app resumes.
          h.retryTriggers.add(null);
          await pumpEventQueue();

          expect(cubit.state.videos.map((v) => v.id), ['slow', 'a']);
          expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
        });

        test(
          'keeps a pin an earlier complete check confirmed missing',
          () async {
            stubLookups([
              (videos: const <VideoEvent>[], complete: true),
              notFound,
            ]);
            final cubit = await buildReady(
              _result([
                _video('a', createdAt: 3000, dTag: 'a'),
              ], hasMore: false),
            );
            addTearDown(cubit.close);
            expect(cubit.state.unavailablePinnedCoordinates, [
              _coordinate('slow'),
            ]);

            // Pulling to refresh asks after the missing pin again.
            cubit.add(const ProfileFeedRefreshRequested());
            await pumpEventQueue();

            verify(
              () => h.repo.resolveVideosByAddressableIds(
                any(),
                cacheResults: true,
                includeFeedShape: false,
              ),
            ).called(2);
            expect(cubit.state.unavailablePinnedCoordinates, [
              _coordinate('slow'),
            ]);
            expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
          },
        );

        test('reports the check incomplete when the lookup fails', () async {
          when(
            () => h.repo.resolveVideosByAddressableIds(
              any(),
              cacheResults: true,
              includeFeedShape: false,
            ),
          ).thenThrow(Exception('relay'));

          final cubit = await buildReady(
            _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: false),
          );
          addTearDown(cubit.close);

          expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.incomplete);
        });
      });

      test('a refresh that drops a pinned video from the loaded window keeps '
          'it showing instead of reporting it unavailable', () async {
        final x = _video('x', createdAt: 2000, dTag: 'x');
        final a = _video('a', createdAt: 3000, dTag: 'a');
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('x'), _coordinate('slow')]);
        final refreshPage = Completer<AuthorFeedResult>();
        var feedCalls = 0;
        when(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer(
          (_) => feedCalls++ == 0
              ? Future<AuthorFeedResult>.value(_result([a, x], hasMore: false))
              : refreshPage.future,
        );
        final asked = <List<String>>[];
        final recheck = Completer<({List<VideoEvent> videos, bool complete})>();
        when(
          () => h.repo.resolveVideosByAddressableIds(
            any(),
            cacheResults: true,
            includeFeedShape: false,
          ),
        ).thenAnswer((i) {
          asked.add(List.of(i.positionalArguments[0] as List<String>));
          return asked.length == 1
              ? Future<({List<VideoEvent> videos, bool complete})>.value((
                  videos: const <VideoEvent>[],
                  complete: false,
                ))
              : recheck.future;
        });
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();
        expect(cubit.state.videos.map((v) => v.id), ['x', 'a']);
        expect(cubit.state.pinCheck, ProfileFeedPinCheck.incomplete);

        // The recheck looks up `slow` only, because `x` is in the window,
        // while the refreshed page that lands meanwhile no longer holds `x`.
        cubit.add(const ProfileFeedRefreshRequested());
        await pumpEventQueue();
        expect(asked.last, [_coordinate('slow')]);
        refreshPage.complete(_result([a], hasMore: false));
        await pumpEventQueue();
        recheck.complete((videos: const <VideoEvent>[], complete: true));
        await pumpEventQueue();

        expect(cubit.state.unavailablePinnedCoordinates, [_coordinate('slow')]);
        expect(cubit.state.videos.map((v) => v.id), ['x', 'a']);
      });

      test(
        'a refresh that drops an edited pin keeps the latest revision',
        () async {
          final original = _video('x', createdAt: 2000, dTag: 'x');
          final edited = original.copyWith(id: 'x-v2', eventCreatedAt: 2500);
          final a = _video('a', createdAt: 3000, dTag: 'a');
          final pins = [_coordinate('x')];
          when(() => h.pins.readCached(_author)).thenAnswer((_) async => pins);
          when(() => h.pins.fetch(_author)).thenAnswer((_) async => pins);
          h.stubAuthorFeedSequence([
            _result([a, original], hasMore: false),
            _result([a, edited], hasMore: false),
            _result([a], hasMore: false),
          ]);
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
          expect(cubit.state.videos.map((v) => v.id), ['x', 'a']);

          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();
          expect(cubit.state.videos.map((v) => v.id), ['x-v2', 'a']);

          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();
          expect(cubit.state.videos.map((v) => v.id), ['x-v2', 'a']);
        },
      );

      test('a refresh drops a held pin once the video expires', () async {
        var hasExpired = false;
        final expiring = _ExpiringPinnedVideo(() => hasExpired);
        final a = _video('a', createdAt: 3000, dTag: 'a');
        final pins = [_coordinate('expiring')];
        when(() => h.pins.readCached(_author)).thenAnswer((_) async => pins);
        when(() => h.pins.fetch(_author)).thenAnswer((_) async => pins);
        h.stubAuthorFeedSequence([
          _result([a, expiring], hasMore: false),
          _result([a], hasMore: false),
          _result([a], hasMore: false),
        ]);
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();
        expect(cubit.state.videos.map((v) => v.id), ['expiring', 'a']);

        cubit.add(const ProfileFeedRefreshRequested());
        await pumpEventQueue();
        expect(cubit.state.videos.map((v) => v.id), ['expiring', 'a']);

        hasExpired = true;
        cubit.add(const ProfileFeedRefreshRequested());
        await pumpEventQueue();
        expect(cubit.state.videos.map((v) => v.id), ['a']);
      });

      test(
        'reloading a removed then restored pin looks up its new revision',
        () async {
          final original = _video('x', createdAt: 2000, dTag: 'x');
          final edited = original.copyWith(id: 'x-v2', eventCreatedAt: 2500);
          final a = _video('a', createdAt: 3000, dTag: 'a');
          final pins = [_coordinate('x')];
          var cachedPins = pins;
          when(
            () => h.pins.readCached(_author),
          ).thenAnswer((_) async => cachedPins);
          when(() => h.pins.fetch(_author)).thenAnswer((_) async => pins);
          h.stubAuthorFeedSequence([
            _result([a, original], hasMore: false),
            _result([a], hasMore: false),
          ]);
          final cubit = h.build();
          addTearDown(cubit.close);
          await pumpEventQueue();
          cubit.add(const ProfileFeedRefreshRequested());
          await pumpEventQueue();
          expect(cubit.state.videos.map((v) => v.id), ['x', 'a']);

          cachedPins = [];
          cubit.add(const ProfileFeedPinsReloadRequested());
          await pumpEventQueue();
          expect(cubit.state.videos.map((v) => v.id), ['a']);

          when(
            () => h.repo.resolveVideosByAddressableIds(
              pins,
              cacheResults: true,
              includeFeedShape: false,
            ),
          ).thenAnswer((_) async => (videos: [edited], complete: true));
          cachedPins = pins;
          cubit.add(const ProfileFeedPinsReloadRequested());
          await pumpEventQueue();
          expect(cubit.state.videos.map((v) => v.id), ['x-v2', 'a']);
        },
      );

      test('the pin check stays pending until the lookup answers', () async {
        final lookup = Completer<({List<VideoEvent> videos, bool complete})>();
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('gone')]);
        when(
          () => h.repo.resolveVideosByAddressableIds(
            any(),
            cacheResults: true,
            includeFeedShape: false,
          ),
        ).thenAnswer((_) => lookup.future);

        final cubit = await buildReady(
          _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: false),
        );
        addTearDown(cubit.close);
        expect(cubit.state.status, ProfileFeedStatus.ready);
        expect(cubit.state.pinCheck, ProfileFeedPinCheck.pending);

        lookup.complete((videos: const <VideoEvent>[], complete: true));
        await pumpEventQueue();

        expect(cubit.state.unavailablePinnedCoordinates, [_coordinate('gone')]);
        expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
      });

      test('a retry signal leaves a completely checked pin alone', () async {
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('gone')]);
        final cubit = await buildReady(
          _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: false),
        );
        addTearDown(cubit.close);
        expect(cubit.state.unavailablePinnedCoordinates, [_coordinate('gone')]);
        clearInteractions(h.repo);

        h.retryTriggers.add(null);
        await pumpEventQueue();

        verifyNever(
          () => h.repo.resolveVideosByAddressableIds(
            any(),
            cacheResults: any(named: 'cacheResults'),
            includeFeedShape: false,
          ),
        );
      });

      test('an unreadable pin list leaves the check incomplete until a retry '
          'reads it', () async {
        when(() => h.pins.fetch(_author)).thenAnswer((_) async => null);
        final cubit = await buildReady(
          _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: false),
        );
        addTearDown(cubit.close);
        expect(cubit.state.pinCheck, ProfileFeedPinCheck.incomplete);

        when(() => h.pins.fetch(_author)).thenAnswer((_) async => const []);
        h.retryTriggers.add(null);
        await pumpEventQueue();

        expect(cubit.state.pinnedCoordinates, isEmpty);
        expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
      });

      test('pins survive every re-derivation: filter change, relay '
          'snapshot and refresh', () async {
        final originalAudit = ProfileFeedCubit.relaySnapshotAudit;
        ProfileFeedCubit.relaySnapshotAudit = const Duration(milliseconds: 20);
        addTearDown(() => ProfileFeedCubit.relaySnapshotAudit = originalAudit);
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('b')]);
        final cubit = await buildReady(
          _result([
            _video('a', createdAt: 3000, dTag: 'a'),
            _video('b', createdAt: 2000, dTag: 'b'),
          ], hasMore: false),
        );
        addTearDown(cubit.close);
        expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);

        cubit.add(const ProfileFeedFiltersChanged());
        await pumpEventQueue();
        expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);

        when(() => h.ves.authorVideos(_author)).thenReturn([
          _video('c', createdAt: 4000, dTag: 'c'),
          _video('a', createdAt: 3000, dTag: 'a'),
          _video('b', createdAt: 2000, dTag: 'b'),
        ]);
        h.onChanged!();
        await cubit.stream.firstWhere((s) => s.videos.length == 3);
        expect(cubit.state.videos.map((v) => v.id), ['b', 'c', 'a']);

        // The mocked REST head has no 'c'; the refreshed window is [a, b]
        // again and the pin still leads it.
        cubit.add(const ProfileFeedRefreshRequested());
        await pumpEventQueue();
        expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);
      });

      test('Nostr-fallback loadMore pages from the source window, not the '
          'pinned display order', () async {
        final old = _video('old', createdAt: 10, dTag: 'old');
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('old')]);
        when(
          () => h.repo.resolveVideosByAddressableIds(
            any(),
            cacheResults: true,
            includeFeedShape: false,
          ),
        ).thenAnswer((_) async => (videos: [old], complete: true));
        final cubit = await buildReady(
          _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: true),
        );
        addTearDown(cubit.close);
        expect(cubit.state.nextBefore, isNull);
        expect(cubit.state.videos.map((v) => v.id), ['old', 'a']);

        cubit.add(const ProfileFeedLoadMoreRequested());
        await pumpEventQueue();

        verify(
          () => h.ves.queryHistoricalUserVideos(_author, until: 3000),
        ).called(1);
      });

      test(
        'pin: names a Kind 34235 video by the 34236 key pins have used',
        () async {
          final normal = _video(
            'normal',
            createdAt: 2000,
            dTag: 'normal',
            eventKind: 34235,
          );
          when(() => h.pins.pin(_coordinate('normal'))).thenAnswer(
            (_) async => ProfilePinMutation.succeeded([_coordinate('normal')]),
          );
          final cubit = await buildReady(
            _result([
              _video('a', createdAt: 3000, dTag: 'a'),
              normal,
            ], hasMore: false),
          );
          addTearDown(cubit.close);

          cubit.add(ProfileFeedPinRequested(normal));
          await pumpEventQueue();

          verify(() => h.pins.pin(_coordinate('normal'))).called(1);
          expect(cubit.state.videos.map((v) => v.id), ['normal', 'a']);
          expect(cubit.state.isPinned(normal), isTrue);
        },
      );

      test(
        'pin: publishes, adopts the accepted list, reports pinned',
        () async {
          final b = _video('b', createdAt: 2000, dTag: 'b');
          when(
            () => h.pins.pin(_coordinate('b')),
          ).thenAnswer(
            (_) async => ProfilePinMutation.succeeded([_coordinate('b')]),
          );
          final cubit = await buildReady(
            _result([
              _video('a', createdAt: 3000, dTag: 'a'),
              b,
            ], hasMore: false),
          );
          addTearDown(cubit.close);
          final feedback = <ProfileFeedPinFeedback>[];
          final sub = cubit.stream.listen((s) => feedback.add(s.pinFeedback));
          addTearDown(sub.cancel);

          cubit.add(ProfileFeedPinRequested(b));
          await pumpEventQueue();

          expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);
          expect(cubit.state.pinnedCoordinates, [_coordinate('b')]);
          expect(cubit.state.isPinMutationInFlight, isFalse);
          expect(feedback, contains(ProfileFeedPinFeedback.pinned));
        },
      );

      test('unpinning drops the resolved copy, so a later pin list resolves '
          'the video again instead of serving the stale one', () async {
        final oldV1 = _video('old-v1', createdAt: 10, dTag: 'old');
        final oldV2 = _video('old-v2', createdAt: 10, dTag: 'old');
        var resolveCount = 0;
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('old')]);
        when(
          () => h.repo.resolveVideosByAddressableIds(
            [
              _coordinate('old'),
            ],
            cacheResults: true,
            includeFeedShape: false,
          ),
        ).thenAnswer(
          (_) async => (
            videos: [if (resolveCount++ == 0) oldV1 else oldV2],
            complete: true,
          ),
        );
        when(
          () => h.pins.unpin(_coordinate('old')),
        ).thenAnswer((_) async => const ProfilePinMutation.succeeded([]));

        final cubit = await buildReady(
          _result([_video('a', createdAt: 3000, dTag: 'a')], hasMore: false),
        );
        addTearDown(cubit.close);
        expect(cubit.state.videos.map((v) => v.id), ['old-v1', 'a']);

        cubit.add(ProfileFeedUnpinRequested(oldV1));
        await pumpEventQueue();
        expect(cubit.state.pinnedCoordinates, isEmpty);

        // The relay reports it pinned again — from Divine Web, or a re-pin
        // after the video was edited.
        cubit.add(ProfileFeedPinsChanged([_coordinate('old')]));
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['old-v2', 'a']);
      });

      test('unpin: adopts the accepted list, reports unpinned', () async {
        final b = _video('b', createdAt: 2000, dTag: 'b');
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('b')]);
        when(
          () => h.pins.unpin(_coordinate('b')),
        ).thenAnswer((_) async => const ProfilePinMutation.succeeded([]));
        final cubit = await buildReady(
          _result([_video('a', createdAt: 3000, dTag: 'a'), b], hasMore: false),
        );
        addTearDown(cubit.close);
        expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);

        cubit.add(ProfileFeedUnpinRequested(b));
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);
        expect(cubit.state.pinnedCoordinates, isEmpty);
        expect(cubit.state.pinFeedback, ProfileFeedPinFeedback.unpinned);
      });

      test('removes an unavailable pin directly by coordinate', () async {
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('gone'), _coordinate('b')]);
        when(
          () => h.pins.unpin(_coordinate('gone')),
        ).thenAnswer(
          (_) async => ProfilePinMutation.succeeded([_coordinate('b')]),
        );
        final cubit = await buildReady(
          _result([_video('b', dTag: 'b')], hasMore: false),
        );
        addTearDown(cubit.close);
        expect(cubit.state.unavailablePinnedCoordinates, [_coordinate('gone')]);

        cubit.add(
          ProfileFeedPinnedCoordinateRemoveRequested(_coordinate('gone')),
        );
        await pumpEventQueue();

        verify(() => h.pins.unpin(_coordinate('gone'))).called(1);
        expect(cubit.state.pinnedCoordinates, [_coordinate('b')]);
        expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
        expect(
          cubit.state.unavailablePinFeedback,
          ProfileFeedUnavailablePinFeedback.removed,
        );
        expect(cubit.state.isPinMutationInFlight, isFalse);
      });

      test('a pins reload adopts a list another route changed and clears '
          'the unavailable pin it removed', () async {
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('gone'), _coordinate('b')]);
        final cubit = await buildReady(
          _result([_video('b', dTag: 'b')], hasMore: false),
        );
        addTearDown(cubit.close);
        expect(cubit.state.unavailablePinnedCoordinates, [_coordinate('gone')]);

        // The recovery page removed the coordinate through the shared
        // repository, which cached the accepted list.
        when(
          () => h.pins.readCached(_author),
        ).thenAnswer((_) async => [_coordinate('b')]);
        cubit.add(const ProfileFeedPinsReloadRequested());
        await pumpEventQueue();

        expect(cubit.state.pinnedCoordinates, [_coordinate('b')]);
        expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
        verifyNever(() => h.pins.unpin(any()));
      });

      test('a pins reload checks again a pin the recovery page may have '
          'found', () async {
        final old = _video('old', createdAt: 10, dTag: 'old');
        var call = 0;
        when(
          () => h.pins.fetch(_author),
        ).thenAnswer((_) async => [_coordinate('old'), _coordinate('b')]);
        when(
          () => h.repo.resolveVideosByAddressableIds(
            any(),
            cacheResults: true,
            includeFeedShape: false,
          ),
        ).thenAnswer(
          (_) async => (
            videos: [if (call++ > 0) old],
            complete: true,
          ),
        );
        final cubit = await buildReady(
          _result([_video('b', dTag: 'b')], hasMore: false),
        );
        addTearDown(cubit.close);
        expect(cubit.state.unavailablePinnedCoordinates, [_coordinate('old')]);

        // The recovery page found it and cached it; the list is unchanged.
        when(
          () => h.pins.readCached(_author),
        ).thenAnswer((_) async => [_coordinate('old'), _coordinate('b')]);
        cubit.add(const ProfileFeedPinsReloadRequested());
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['old', 'b']);
        expect(cubit.state.unavailablePinnedCoordinates, isEmpty);
        expect(cubit.state.pinCheck, ProfileFeedPinCheck.complete);
      });

      test(
        'reports connection and publish failures without changing pins',
        () async {
          for (final failure in [
            ProfilePinFailure.couldNotReachRelays,
            ProfilePinFailure.publishDidNotComplete,
          ]) {
            when(
              () => h.pins.fetch(_author),
            ).thenAnswer((_) async => [_coordinate('gone')]);
            when(() => h.pins.unpin(_coordinate('gone'))).thenAnswer(
              (_) async => ProfilePinMutation.failed(failure),
            );
            final cubit = await buildReady(_result(const [], hasMore: false));
            addTearDown(cubit.close);
            cubit.add(
              ProfileFeedPinnedCoordinateRemoveRequested(_coordinate('gone')),
            );
            await pumpEventQueue();

            expect(cubit.state.pinnedCoordinates, [_coordinate('gone')]);
            expect(cubit.state.unavailablePinnedCoordinates, [
              _coordinate('gone'),
            ]);
            expect(
              cubit.state.unavailablePinFeedback,
              failure == ProfilePinFailure.couldNotReachRelays
                  ? ProfileFeedUnavailablePinFeedback.connectionFailed
                  : ProfileFeedUnavailablePinFeedback.failed,
            );
          }
        },
      );

      test('a quiet unpin adopts the accepted list and leaves the last '
          'feedback in place', () async {
        final b = _video('b', createdAt: 2000, dTag: 'b');
        when(
          () => h.pins.pin(_coordinate('b')),
        ).thenAnswer(
          (_) async => ProfilePinMutation.succeeded([_coordinate('b')]),
        );
        when(
          () => h.pins.unpin(_coordinate('b')),
        ).thenAnswer((_) async => const ProfilePinMutation.succeeded([]));
        final cubit = await buildReady(
          _result([_video('a', createdAt: 3000, dTag: 'a'), b], hasMore: false),
        );
        addTearDown(cubit.close);
        cubit.add(ProfileFeedPinRequested(b));
        await pumpEventQueue();
        expect(cubit.state.pinFeedback, ProfileFeedPinFeedback.pinned);
        final feedback = <ProfileFeedPinFeedback>[];
        final sub = cubit.stream.listen((s) => feedback.add(s.pinFeedback));
        addTearDown(sub.cancel);

        cubit.add(ProfileFeedUnpinRequested(b, quiet: true));
        await pumpEventQueue();

        expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);
        expect(cubit.state.pinnedCoordinates, isEmpty);
        expect(cubit.state.isPinMutationInFlight, isFalse);
        // Neither the reset a loud request starts with nor an outcome.
        expect(feedback, isNotEmpty);
        expect(feedback, everyElement(ProfileFeedPinFeedback.pinned));
      });

      test('a quiet unpin that fails reports nothing either', () async {
        final b = _video('b', createdAt: 2000, dTag: 'b');
        when(
          () => h.pins.pin(_coordinate('b')),
        ).thenAnswer(
          (_) async => ProfilePinMutation.succeeded([_coordinate('b')]),
        );
        when(() => h.pins.unpin(_coordinate('b'))).thenAnswer(
          (_) async => const ProfilePinMutation.failed(
            ProfilePinFailure.couldNotReachRelays,
          ),
        );
        final cubit = await buildReady(
          _result([_video('a', createdAt: 3000, dTag: 'a'), b], hasMore: false),
        );
        addTearDown(cubit.close);
        cubit.add(ProfileFeedPinRequested(b));
        await pumpEventQueue();
        expect(cubit.state.pinFeedback, ProfileFeedPinFeedback.pinned);
        final feedback = <ProfileFeedPinFeedback>[];
        final sub = cubit.stream.listen((s) => feedback.add(s.pinFeedback));
        addTearDown(sub.cancel);

        cubit.add(ProfileFeedUnpinRequested(b, quiet: true));
        await pumpEventQueue();

        expect(cubit.state.pinnedCoordinates, [_coordinate('b')]);
        expect(cubit.state.videos.map((v) => v.id), ['b', 'a']);
        expect(cubit.state.isPinMutationInFlight, isFalse);
        expect(feedback, isNotEmpty);
        expect(feedback, everyElement(ProfileFeedPinFeedback.pinned));
      });

      test(
        'pin failure leaves the order alone and reports the cause',
        () async {
          final b = _video('b', createdAt: 2000, dTag: 'b');
          when(
            () => h.pins.pin(_coordinate('b')),
          ).thenAnswer(
            (_) async =>
                const ProfilePinMutation.failed(ProfilePinFailure.limitReached),
          );
          final cubit = await buildReady(
            _result([
              _video('a', createdAt: 3000, dTag: 'a'),
              b,
            ], hasMore: false),
          );
          addTearDown(cubit.close);

          cubit.add(ProfileFeedPinRequested(b));
          await pumpEventQueue();

          expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);
          expect(cubit.state.pinnedCoordinates, isEmpty);
          expect(
            cubit.state.pinFeedback,
            ProfileFeedPinFeedback.pinLimitReached,
          );
          expect(cubit.state.isPinMutationInFlight, isFalse);
        },
      );

      for (final testCase
          in <
            (
              ProfilePinFailure,
              ProfileFeedPinFeedback,
            )
          >[
            (
              ProfilePinFailure.notAuthenticated,
              ProfileFeedPinFeedback.pinFailed,
            ),
            (
              ProfilePinFailure.couldNotReachRelays,
              ProfileFeedPinFeedback.pinConnectionFailed,
            ),
            (
              ProfilePinFailure.timedOut,
              ProfileFeedPinFeedback.pinConnectionFailed,
            ),
            (
              ProfilePinFailure.limitReached,
              ProfileFeedPinFeedback.pinLimitReached,
            ),
            (
              ProfilePinFailure.publishDidNotComplete,
              ProfileFeedPinFeedback.pinFailed,
            ),
          ]) {
        test('pin maps ${testCase.$1.name} to ${testCase.$2.name}', () async {
          final video = _video('b', createdAt: 2000, dTag: 'b');
          when(() => h.pins.pin(_coordinate('b'))).thenAnswer(
            (_) async => ProfilePinMutation.failed(testCase.$1),
          );
          final cubit = await buildReady(
            _result([video], hasMore: false),
          );
          addTearDown(cubit.close);

          cubit.add(ProfileFeedPinRequested(video));
          await pumpEventQueue();

          expect(cubit.state.pinFeedback, testCase.$2);
        });
      }

      for (final testCase
          in <
            (
              ProfilePinFailure,
              ProfileFeedPinFeedback,
            )
          >[
            (
              ProfilePinFailure.notAuthenticated,
              ProfileFeedPinFeedback.unpinFailed,
            ),
            (
              ProfilePinFailure.couldNotReachRelays,
              ProfileFeedPinFeedback.pinConnectionFailed,
            ),
            (
              ProfilePinFailure.timedOut,
              ProfileFeedPinFeedback.pinConnectionFailed,
            ),
            (
              ProfilePinFailure.limitReached,
              ProfileFeedPinFeedback.unpinFailed,
            ),
            (
              ProfilePinFailure.publishDidNotComplete,
              ProfileFeedPinFeedback.unpinFailed,
            ),
          ]) {
        test('unpin maps ${testCase.$1.name} to ${testCase.$2.name}', () async {
          final video = _video('b', createdAt: 2000, dTag: 'b');
          when(
            () => h.pins.fetch(_author),
          ).thenAnswer((_) async => [_coordinate('b')]);
          when(() => h.pins.unpin(_coordinate('b'))).thenAnswer(
            (_) async => ProfilePinMutation.failed(testCase.$1),
          );
          final cubit = await buildReady(
            _result([video], hasMore: false),
          );
          addTearDown(cubit.close);

          cubit.add(ProfileFeedUnpinRequested(video));
          await pumpEventQueue();

          expect(cubit.state.pinFeedback, testCase.$2);
        });
      }

      test(
        'pin at the cap reports the limit without a relay round trip',
        () async {
          final videos = [
            for (var i = 0; i <= ProfilePinsRepository.maxPins; i++)
              _video('v$i', createdAt: 3000 - i, dTag: 'v$i'),
          ];
          when(() => h.pins.fetch(_author)).thenAnswer(
            (_) async => [for (final v in videos.skip(1)) v.addressableId!],
          );
          final cubit = await buildReady(_result(videos, hasMore: false));
          addTearDown(cubit.close);
          expect(cubit.state.canPinMore, isFalse);

          cubit.add(ProfileFeedPinRequested(videos[0]));
          await pumpEventQueue();

          expect(
            cubit.state.pinFeedback,
            ProfileFeedPinFeedback.pinLimitReached,
          );
          expect(cubit.state.isPinMutationInFlight, isFalse);
          verifyNever(() => h.pins.pin(any()));

          // Unpin is still allowed at the cap.
          when(() => h.pins.unpin(videos[1].addressableId!)).thenAnswer(
            (_) async => ProfilePinMutation.succeeded([
              for (final v in videos.skip(2)) v.addressableId!,
            ]),
          );
          cubit.add(ProfileFeedUnpinRequested(videos[1]));
          await pumpEventQueue();
          expect(cubit.state.pinFeedback, ProfileFeedPinFeedback.unpinned);
          expect(cubit.state.canPinMore, isTrue);
        },
      );

      test(
        'a legacy video without a d tag is never sent to the repository',
        () async {
          final legacy = _video('legacy', createdAt: 2000);
          final cubit = await buildReady(
            _result([legacy], hasMore: false),
          );
          addTearDown(cubit.close);

          cubit.add(ProfileFeedPinRequested(legacy));
          await pumpEventQueue();

          verifyNever(() => h.pins.pin(any()));
          expect(cubit.state.pinFeedback, ProfileFeedPinFeedback.none);
        },
      );

      test('a second mutation waits for the one in flight instead of being '
          'dropped', () async {
        final a = _video('a', createdAt: 3000, dTag: 'a');
        final b = _video('b', createdAt: 2000, dTag: 'b');
        final inFlight = Completer<ProfilePinMutation>();
        when(
          () => h.pins.pin(_coordinate('a')),
        ).thenAnswer((_) => inFlight.future);
        when(() => h.pins.unpin(_coordinate('b'))).thenAnswer(
          (_) async => ProfilePinMutation.succeeded([_coordinate('a')]),
        );
        final cubit = await buildReady(_result([a, b], hasMore: false));
        addTearDown(cubit.close);

        // The delete-path cleanup lands while a pin is still publishing.
        cubit
          ..add(ProfileFeedPinRequested(a))
          ..add(ProfileFeedUnpinRequested(b, quiet: true));
        await pumpEventQueue();
        expect(cubit.state.isPinMutationInFlight, isTrue);
        verifyNever(() => h.pins.unpin(any()));

        inFlight.complete(ProfilePinMutation.succeeded([_coordinate('a')]));
        await pumpEventQueue();

        verify(() => h.pins.pin(_coordinate('a'))).called(1);
        verify(() => h.pins.unpin(_coordinate('b'))).called(1);
        expect(cubit.state.isPinMutationInFlight, isFalse);
        expect(cubit.state.pinnedCoordinates, [_coordinate('a')]);
        expect(cubit.state.videos.map((v) => v.id), ['a', 'b']);
      });
    });

    group('ProfileFeedRefreshRequested completer', () {
      test('fires once the refresh has settled', () async {
        final cubit = await buildReady(_result([_video('a')]));
        addTearDown(cubit.close);

        final refresh = Completer<void>();
        cubit.add(ProfileFeedRefreshRequested(completer: refresh));

        await refresh.future.timeout(
          const Duration(seconds: 1),
          onTimeout: () => fail(
            'the refresh completer never fired — pull-to-refresh '
            'would spin forever',
          ),
        );
      });

      test('a superseded refresh still fires its own completer', () async {
        Completer<AuthorFeedResult>? gate;
        when(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) {
          final parked = gate;
          gate = null;
          return parked?.future ?? Future.value(_result([_video('a')]));
        });

        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();

        // Park the first refresh mid-load, then supersede it. `restartable()`
        // cancels the loser's emitter but still runs its handler, so its
        // `finally` — and therefore its waiter — must survive the swap.
        final firstLoad = Completer<AuthorFeedResult>();
        gate = firstLoad;
        final first = Completer<void>();
        cubit.add(ProfileFeedRefreshRequested(completer: first));
        await pumpEventQueue();
        expect(first.isCompleted, isFalse);

        final second = Completer<void>();
        cubit.add(ProfileFeedRefreshRequested(completer: second));
        firstLoad.complete(_result([_video('b')]));

        await Future.wait([first.future, second.future]).timeout(
          const Duration(seconds: 1),
          onTimeout: () => fail(
            'a superseded refresh stranded its completer — '
            'pull-to-refresh would spin forever',
          ),
        );
      });
    });

    group('retry after a failed cold load', () {
      Future<ProfileFeedCubit> buildFailed() async {
        h.stubAuthorFeedThrows(Exception('unreachable'));
        final cubit = h.build();
        addTearDown(cubit.close);
        await pumpEventQueue();
        expect(cubit.state.status, ProfileFeedStatus.failure);
        h.stubAuthorFeed(_result(const []));
        return cubit;
      }

      test('$ProfileFeedRetryRequested reloads a failed feed', () async {
        final cubit = await buildFailed();

        cubit.add(const ProfileFeedRetryRequested());
        await pumpEventQueue();

        expect(cubit.state.status, ProfileFeedStatus.ready);
        expect(cubit.state.isInitialLoad, isFalse);
      });

      test('a retry loads as much as the cold load would have', () async {
        final cubit = await buildFailed();
        h.stubAuthorFeedSequence([
          _result(
            [_video('a', createdAt: 4000), _video('b', createdAt: 3000)],
            nextBefore: 3001,
            hasMore: true,
          ),
          _result([
            _video('c', createdAt: 2000),
            _video('d'),
          ], hasMore: false),
        ]);

        cubit.add(const ProfileFeedRetryRequested());
        await pumpEventQueue(times: 8);

        expect(cubit.state.videos.map((v) => v.id), ['a', 'b', 'c', 'd']);
      });

      test('a retry fetches the pin list again', () async {
        final cubit = await buildFailed();
        clearInteractions(h.pins);

        cubit.add(const ProfileFeedRetryRequested());
        await pumpEventQueue();

        verify(() => h.pins.fetch(_author)).called(1);
      });

      test('$ProfileFeedRetryRequested leaves a loaded feed alone', () async {
        final cubit = await buildReady(_result([_video('a')]));
        addTearDown(cubit.close);
        clearInteractions(h.repo);

        cubit.add(const ProfileFeedRetryRequested());
        await pumpEventQueue();

        verifyNever(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        );
        expect(cubit.state.videos.map((v) => v.id), ['a']);
      });

      test('a retry trigger reloads a failed feed', () async {
        final cubit = await buildFailed();

        h.retryTriggers.add(null);
        await pumpEventQueue();

        expect(cubit.state.status, ProfileFeedStatus.ready);
      });

      test('a retry trigger leaves a loaded feed alone', () async {
        final cubit = await buildReady(_result([_video('a')]));
        addTearDown(cubit.close);
        clearInteractions(h.repo);

        h.retryTriggers.add(null);
        await pumpEventQueue();

        verifyNever(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        );
      });
    });

    group('load telemetry', () {
      late ScreenLoadRecorder recorder;

      setUp(() => recorder = ScreenLoadRecorder());

      ProfileFeedCubit buildTimed() =>
          h.build(loadTelemetry: recorder.telemetry(AnalyticsSurface.profile));

      /// Holds the REST author feed open, so a test controls what shows first.
      ///
      /// The cold load runs `sequential()`, so closing the cubit waits for it:
      /// each test answers the feed before the cubit's close is awaited.
      Completer<AuthorFeedResult> holdAuthorFeed() {
        final feed = Completer<AuthorFeedResult>();
        when(
          () => h.repo.getAuthorFeed(
            authorPubkey: any(named: 'authorPubkey'),
            before: any(named: 'before'),
            relaySeed: any(named: 'relaySeed'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) => feed.future);
        return feed;
      }

      test('completes when the first page of videos shows', () async {
        h.stubAuthorFeed(
          _result(
            [_video('v1'), _video('v2')],
            nextBefore: 1001,
            hasMore: true,
          ),
        );
        final cubit = buildTimed();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(recorder.results, [SurfaceLoadResult.success]);
        expect(
          recorder.loads.single,
          allOf(
            containsPair(AnalyticsParam.itemCount, 2),
            containsPair(AnalyticsParam.hasMore, 1),
          ),
        );
      });

      test('completes on the persisted videos, before REST answers', () async {
        await seedSnapshot(
          ProfileVideoSnapshot(
            videos: [_video('v1', createdAt: 5000)],
            nextBefore: 5001,
            totalVideoCount: 80,
            hasMoreContent: true,
          ),
        );
        final feed = holdAuthorFeed();
        final cubit = buildTimed();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.isRefreshing, isTrue);
        expect(recorder.results, [SurfaceLoadResult.success]);

        feed.complete(_result([_video('v1', createdAt: 5000)]));
        await pumpEventQueue();
        expect(recorder.results, [SurfaceLoadResult.success]);
      });

      test('reports empty for a profile without videos', () async {
        h.stubAuthorFeed(_result(const [], hasMore: false));
        final cubit = buildTimed();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(recorder.results, [SurfaceLoadResult.empty]);
      });

      test('reports failure when the cold load fails', () async {
        h.stubAuthorFeedThrows(Exception('offline'));
        final cubit = buildTimed();
        addTearDown(cubit.close);
        await pumpEventQueue();

        expect(cubit.state.status, ProfileFeedStatus.failure);
        expect(recorder.results, [SurfaceLoadResult.failure]);
      });

      test('reports dismissed when closed during the cold load', () async {
        final feed = holdAuthorFeed();
        final cubit = buildTimed();
        await pumpEventQueue();
        expect(cubit.state.isLoadingVideos, isTrue);

        final closing = cubit.close();
        feed.complete(_result([_video('v1')]));
        await closing;

        expect(recorder.results, [SurfaceLoadResult.dismissed]);
      });
    });
  });

  group('ProfileFeedState.newestVideos', () {
    VideoEvent posted(int createdAt) => VideoEvent(
      id: '$createdAt',
      pubkey: testPubkeyFromSeed(1),
      createdAt: createdAt,
      content: '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
    );

    test('puts a pinned old video back in its place by date', () {
      final state = ProfileFeedState(
        videos: [posted(100), posted(400), posted(300), posted(200)],
        pinnedCoordinates: const ['34236:author:oldest'],
      );

      expect(
        state.newestVideos(3).map((video) => video.createdAt),
        equals([400, 300, 200]),
      );
      expect(state.videos.first.createdAt, equals(100));
    });

    test("keeps the feed's order when nothing is pinned", () {
      final state = ProfileFeedState(videos: [posted(300), posted(400)]);

      expect(
        state.newestVideos(6).map((video) => video.createdAt),
        equals([300, 400]),
      );
    });
  });

  group('ProfileFeedState.isLoadingVideos', () {
    test('is true until the first load starts and while it runs', () {
      expect(const ProfileFeedState().isLoadingVideos, isTrue);
      expect(
        const ProfileFeedState(status: ProfileFeedStatus.loading)
            .isLoadingVideos,
        isTrue,
      );
      expect(
        const ProfileFeedState(
          status: ProfileFeedStatus.ready,
          isInitialLoad: true,
        ).isLoadingVideos,
        isTrue,
      );
    });

    test('is false once videos loaded or the load failed', () {
      expect(
        const ProfileFeedState(status: ProfileFeedStatus.ready).isLoadingVideos,
        isFalse,
      );
      expect(
        const ProfileFeedState(status: ProfileFeedStatus.failure)
            .isLoadingVideos,
        isFalse,
      );
    });
  });
}
