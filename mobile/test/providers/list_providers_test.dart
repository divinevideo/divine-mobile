// ABOUTME: Tests for the list providers: member videos, video events by id,
// ABOUTME: curated list videos and the public people and curated list reads.

import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:openvine/features/people_lists/bloc/people_list_info_cubit.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../packages/people_lists_repository/test/helpers/in_memory_followed_people_lists_store.dart';
import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart' show FixedNostrSession;
import '../helpers/test_video_visibility_policy.dart';

class _MockPeopleListsRepository extends Mock
    implements PeopleListsRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

/// Holds the repository a test's container serves, so the test can replace it
/// the way a filter change or an account switch rebuilds it.
class _ActiveRepository extends Notifier<VideosRepository> {
  _ActiveRepository(this._initial);

  final VideosRepository _initial;

  @override
  VideosRepository build() => _initial;

  void replace(VideosRepository repository) => state = repository;
}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockNostrClient extends Mock implements NostrClient {}

/// The setting that shows only camera-verified videos, turned on.
class _CameraVerifiedOnly extends Fake implements VideoProvenanceFilterService {
  @override
  bool get showVerifiedOnly => true;
}

/// Says that every video turned out to be gone.
class _NothingPlays extends Fake implements BrokenVideoTracker {
  @override
  bool isVideoBroken(String videoId) => true;
}

/// Says that every video has a shape the viewer keeps out of their feeds.
class _NoShapeFits extends Fake implements FeedAspectRatioPreferenceService {
  @override
  bool shouldHideVideo(VideoEvent video) => true;
}

// Full-length 64-char Nostr pubkeys — never truncate.
const String _ownerA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const String _ownerB =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const String _blockedAuthor =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const String _viewer =
    '2222222222222222222222222222222222222222222222222222222222222222';
// Full-length 64-char hex event ids — the plain-event-ID branch requires them.
const String _listEventId =
    'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';
const String _blockedVideoId =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const String _allowedVideoId =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

final DateTime _frozenNow = DateTime.utc(2026, 4, 20, 12);

VideoEvent _video({
  required String id,
  required String pubkey,
  String? dTag,
  int? createdAt,
}) {
  return VideoEvent(
    id: id,
    pubkey: pubkey,
    createdAt: createdAt ?? _frozenNow.millisecondsSinceEpoch ~/ 1000,
    content: '',
    timestamp: _frozenNow,
    title: id,
    videoUrl: 'https://example.com/$id.mp4',
    rawTags: dTag == null ? const {} : {'d': dTag},
  );
}

/// A repository whose reads find nothing and whose filter is the real one. A
/// service left out hides nothing.
_MockVideosRepository _repository({
  ContentBlocklistRepository? blocklistRepository,
  VideoProvenanceFilterService? provenanceFilterService,
  FeedAspectRatioPreferenceService? feedAspectRatioPreferenceService,
  BrokenVideoTracker? brokenVideoTracker,
}) {
  final repository = _MockVideosRepository();
  stubVideoVisibility(
    repository,
    visibilityPolicy: testVideoVisibilityPolicy(
      blocklistRepository: blocklistRepository,
      provenanceFilterService: provenanceFilterService,
      feedAspectRatioPreferenceService: feedAspectRatioPreferenceService,
      brokenVideoTracker: () => brokenVideoTracker,
    ),
  );
  when(
    () => repository.watchVideosForList(
      any(),
      includeFeedShape: any(named: 'includeFeedShape'),
      relayOnly: any(named: 'relayOnly'),
      prioritizeFirstPage: any(named: 'prioritizeFirstPage'),
      onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
    ),
  ).thenAnswer((_) => const Stream.empty());
  return repository;
}

/// A block list with [pubkey] on it.
Future<ContentBlocklistRepository> _blocking(String pubkey) async {
  final blocklist = ContentBlocklistRepository();
  await blocklist.blockUser(pubkey);
  return blocklist;
}

/// The video settings a list follows, which these tests never change, a block
/// list without anyone on it, and [_viewer] signed in.
final List<Override> _unchangedSettings = [
  nostrSessionProvider.overrideWith(
    () => FixedNostrSession(
      const NostrSessionReadiness.identityKnown(pubkey: _viewer),
    ),
  ),
  contentBlocklistRepositoryProvider.overrideWith(
    (_) => ContentBlocklistRepository(),
  ),
  divineHostFilterVersionProvider.overrideWithBuild((_, _) => 0),
  videoProvenanceFilterVersionProvider.overrideWithBuild((_, _) => 0),
  contentFilterVersionProvider.overrideWithBuild((_, _) => 0),
];

/// The video ids of every value [provider] emits until [done] completes.
Future<List<List<String>>> _emittedIds(
  ProviderContainer container,
  ProviderListenable<AsyncValue<List<VideoEvent>>> provider,
  ProviderListenable<Future<List<VideoEvent>>> done,
) async {
  final emitted = <List<String>>[];
  final subscription = container.listen(provider, (_, next) {
    if (next case AsyncData(:final value)) {
      emitted.add([for (final video in value) video.id]);
    }
  });
  addTearDown(subscription.close);
  await container.read(done);
  await pumpEventQueue();
  return emitted;
}

void main() {
  group(userListMemberVideosProvider, () {
    const fetchedId =
        '0000000000000000000000000000000000000000000000000000000000000bb8';
    const otherId =
        '0000000000000000000000000000000000000000000000000000000000000bba';
    late _MockVideosRepository videosRepository;

    setUp(() {
      videosRepository = _MockVideosRepository();
    });

    ProviderContainer buildContainer() {
      final container = ProviderContainer(
        overrides: [
          videosRepositoryProvider.overrideWithValue(videosRepository),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    /// Collects every state the provider emits for [members]. Returns once the
    /// event queue drains; the list keeps collecting until the test ends.
    Future<List<AsyncValue<List<VideoEvent>>>> collect(
      ProviderContainer container,
      List<String> members,
    ) async {
      final states = <AsyncValue<List<VideoEvent>>>[];
      final subscription = container.listen(
        userListMemberVideosProvider(members),
        (_, next) => states.add(next),
      );
      addTearDown(subscription.close);
      await pumpEventQueue();
      return states;
    }

    List<List<String>> idsOf(List<AsyncValue<List<VideoEvent>>> states) => [
      for (final state in states)
        if (state.hasValue) [for (final video in state.value!) video.id],
    ];

    test('real info cubit rename cache add remove delete shares roster feeds '
        'and preserves source under a fixed clock', () async {
      await withClock(Clock.fixed(DateTime.utc(2026, 10, 4)), () async {
        final dir = await Directory.systemTemp.createTemp('review-roster-');
        Box<dynamic>? box;
        addTearDown(() async {
          await box?.close();
          await dir.delete(recursive: true);
        });
        registerFallbackValue(<Filter>[]);
        registerFallbackValue(Duration.zero);
        registerFallbackValue(Event(_ownerA, 1, [], ''));
        final client = _MockNostrClient();
        when(() => client.publicKey).thenReturn(_ownerA);
        final stamp = DateTime.utc(2026, 10, 4).millisecondsSinceEpoch ~/ 1000;
        var remote = Event(
          _ownerA,
          30000,
          [
            ['d', 'crew'],
            ['title', 'Old name'],
            ['p', _ownerB, 'wss://one.example', 'friend'],
            ['p', _ownerB, 'wss://two.example', 'hint'],
            ['expiration', '2000000000'],
          ],
          'foreign-ciphertext',
          createdAt: stamp,
        );
        final sent = <Event>[];
        when(
          () => client.queryEventsDetailed(
            any(),
            useCache: false,
            requireAllRelaysSettled: true,
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: [remote], timedOut: false, noRelays: false),
        );
        when(() => client.publishEventAwaitOk(any())).thenAnswer((i) async {
          final event = i.positionalArguments.first as Event;
          sent.add(event);
          if (event.kind == 30000 &&
              (event.createdAt > remote.createdAt ||
                  (event.createdAt == remote.createdAt &&
                      event.id.compareTo(remote.id) < 0))) {
            remote = event;
          }
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });
        final repository = PeopleListsRepositoryImpl(
          nostrClient: client,
          cache: LocalPeopleListsCache(
            openBox: () async =>
                box ??= await Hive.openBox<dynamic>('roster', path: dir.path),
          ),
          followedListsStore: InMemoryFollowedPeopleListsStore(),
        );
        final queries = <List<String>>[];
        when(
          () => videosRepository.watchVideosByAuthors(
            authorPubkeys: any(named: 'authorPubkeys'),
          ),
        ).thenAnswer((i) {
          final authors = i.namedArguments[#authorPubkeys] as List<String>;
          queries.add(List.of(authors));
          return Stream.value([
            for (final author in authors)
              _video(
                id: author == _ownerB ? fetchedId : otherId,
                pubkey: author,
              ),
          ]);
        });
        final container = buildContainer();
        await repository.syncOwner(ownerPubkey: _ownerA);
        final initial = (await repository.readLists(ownerPubkey: _ownerA))
            .single;
        expect(initial.pubkeys, [_ownerB]);
        await collect(container, initial.pubkeys);
        final mutations = PeopleListsBloc(
          repository: repository,
          ownerPubkeyStream: const Stream.empty(),
          repositoryStream: const Stream.empty(),
          initialOwnerPubkey: _ownerA,
          clock: () => DateTime.utc(2026, 10, 4),
        );
        addTearDown(mutations.close);
        final openingEpoch = mutations.mutationSessionEpoch;
        final cubit = PeopleListInfoCubit(
          submitMutation: mutations.submit,
          ownerPubkey: _ownerA,
          list: initial,
          currentOwnerPubkey: () =>
              !mutations.isClosed &&
                  mutations.mutationSessionEpoch == openingEpoch
              ? mutations.state.activeOwnerPubkey
              : null,
        );
        addTearDown(cubit.close);
        cubit.nameChanged('New name');
        expect(await cubit.submitted(), PeopleListInfoStatus.saved);
        final renamed = (await repository.readLists(ownerPubkey: _ownerA))
            .single;
        expect(renamed.name, 'New name');
        expect(identical(initial.pubkeys, renamed.pubkeys), isFalse);
        await collect(container, renamed.pubkeys);
        expect(queries, [
          [_ownerB],
        ]);
        expect(
          (await repository.addPubkey(
            ownerPubkey: _ownerA,
            listId: 'crew',
            pubkey: _blockedAuthor,
          )).submitted,
          isTrue,
        );
        final expanded = (await repository.readLists(ownerPubkey: _ownerA))
            .single;
        await collect(container, expanded.pubkeys);
        expect(queries, [
          [_ownerB],
          [_ownerB, _blockedAuthor],
        ]);
        expect(
          remote.tags.where((t) => t.first == 'p' && t[1] == _ownerB),
          hasLength(2),
        );
        expect(
          (await repository.removePubkey(
            ownerPubkey: _ownerA,
            listId: 'crew',
            pubkey: _ownerB,
          )).submitted,
          isTrue,
        );
        final reduced = (await repository.readLists(ownerPubkey: _ownerA))
            .single;
        await collect(container, reduced.pubkeys);
        expect(queries, [
          [_ownerB],
          [_ownerB, _blockedAuthor],
          [_blockedAuthor],
        ]);
        expect(remote.content, 'foreign-ciphertext');
        expect(remote.tags, contains(equals(['expiration', '2000000000'])));
        expect(
          (await repository.deleteList(
            ownerPubkey: _ownerA,
            listId: 'crew',
          )).submitted,
          isTrue,
        );
        expect(await repository.readLists(ownerPubkey: _ownerA), isEmpty);
        var previous = stamp;
        for (final event in sent) {
          expect(event.createdAt, greaterThan(previous));
          previous = event.createdAt;
        }
      });
    });

    test(
      'reuses the feed after unchanged members are decoded from cache',
      () async {
        when(
          () => videosRepository.watchVideosByAuthors(
            authorPubkeys: any(named: 'authorPubkeys'),
          ),
        ).thenAnswer((_) => Stream.value(const []));
        final initial = UserList(
          id: 'crew',
          name: 'Old name',
          pubkeys: const [_ownerA, _ownerB],
          createdAt: _frozenNow,
          updatedAt: _frozenNow,
        );
        final renamed = UserList.fromJson(
          initial.copyWith(name: 'New name').toJson(),
        );
        expect(identical(initial.pubkeys, renamed.pubkeys), isFalse);

        final container = buildContainer();
        await collect(container, initial.pubkeys);
        await collect(container, renamed.pubkeys);

        verify(
          () => videosRepository.watchVideosByAuthors(
            authorPubkeys: any(named: 'authorPubkeys'),
          ),
        ).called(1);
      },
    );

    test(
      'reuses reordered members without changing the caller roster',
      () async {
        when(
          () => videosRepository.watchVideosByAuthors(
            authorPubkeys: any(named: 'authorPubkeys'),
          ),
        ).thenAnswer((_) => Stream.value(const []));
        final members = [_ownerB, _ownerA, _ownerB];
        final container = buildContainer();

        await collect(container, members);
        await collect(container, [_ownerA, _ownerB]);

        expect(members, [_ownerB, _ownerA, _ownerB]);
        final queriedMembers = verify(
          () => videosRepository.watchVideosByAuthors(
            authorPubkeys: captureAny(named: 'authorPubkeys'),
          ),
        ).captured;
        expect(queriedMembers, [
          equals([_ownerA, _ownerB]),
        ]);
      },
    );

    test('fetches a different feed when membership changes', () async {
      when(
        () => videosRepository.watchVideosByAuthors(
          authorPubkeys: any(named: 'authorPubkeys'),
        ),
      ).thenAnswer((_) => Stream.value(const []));
      final container = buildContainer();

      await collect(container, [_ownerA]);
      await collect(container, [_ownerA, _ownerB]);

      verify(
        () => videosRepository.watchVideosByAuthors(
          authorPubkeys: any(named: 'authorPubkeys'),
        ),
      ).called(2);
    });

    test('keeps delimiter-containing malformed rosters separate', () async {
      when(
        () => videosRepository.watchVideosByAuthors(
          authorPubkeys: any(named: 'authorPubkeys'),
        ),
      ).thenAnswer((_) => Stream.value(const []));
      final container = buildContainer();

      await collect(container, [_ownerA, _ownerB]);
      await collect(container, ['$_ownerA,$_ownerB']);

      verify(
        () => videosRepository.watchVideosByAuthors(
          authorPubkeys: any(named: 'authorPubkeys'),
        ),
      ).called(2);
    });

    test("fetches the members' videos through the repository", () async {
      final fetched = _video(
        id: fetchedId,
        pubkey: _ownerA,
      );
      when(
        () => videosRepository.watchVideosByAuthors(
          authorPubkeys: any(named: 'authorPubkeys'),
        ),
      ).thenAnswer((_) => Stream.value([fetched]));

      final states = await collect(buildContainer(), [_ownerA, _ownerB]);

      expect(
        idsOf(states),
        equals([
          [fetchedId],
        ]),
      );
      final asked =
          verify(
                () => videosRepository.watchVideosByAuthors(
                  authorPubkeys: captureAny(named: 'authorPubkeys'),
                ),
              ).captured.single
              as List<String>;
      expect(asked, equals([_ownerA, _ownerB]));
    });

    test(
      'drops the videos of a member blocked while the list is open',
      () async {
        // A block only bumps the blocklist version, so the list has to ask the
        // repository again to lose the blocked member's videos.
        final blocked = <String>{};
        final videos = [
          _video(id: fetchedId, pubkey: _ownerB, createdAt: 200),
          _video(id: otherId, pubkey: _ownerA, createdAt: 100),
        ];
        when(
          () => videosRepository.watchVideosByAuthors(
            authorPubkeys: any(named: 'authorPubkeys'),
          ),
        ).thenAnswer(
          (_) => Stream.value([
            for (final video in videos)
              if (!blocked.contains(video.pubkey)) video,
          ]),
        );
        final container = buildContainer();
        final states = await collect(container, [_ownerA, _ownerB]);
        expect(idsOf(states).last, equals([fetchedId, otherId]));

        blocked.add(_ownerA);
        container.read(blocklistVersionProvider.notifier).increment();
        await pumpEventQueue();

        expect(idsOf(states).last, equals([fetchedId]));
      },
    );

    test('refetches through the repository when it is rebuilt', () async {
      // A filter change or an account switch rebuilds the repository.
      const beforeId =
          '0000000000000000000000000000000000000000000000000000000000000bbb';
      const afterId =
          '0000000000000000000000000000000000000000000000000000000000000bbc';
      final rebuilt = _MockVideosRepository();
      when(
        () => videosRepository.watchVideosByAuthors(
          authorPubkeys: any(named: 'authorPubkeys'),
        ),
      ).thenAnswer(
        (_) => Stream.value([_video(id: beforeId, pubkey: _ownerA)]),
      );
      when(
        () => rebuilt.watchVideosByAuthors(
          authorPubkeys: any(named: 'authorPubkeys'),
        ),
      ).thenAnswer((_) => Stream.value([_video(id: afterId, pubkey: _ownerA)]));
      final active = NotifierProvider<_ActiveRepository, VideosRepository>(
        () => _ActiveRepository(videosRepository),
      );
      final container = ProviderContainer(
        overrides: [
          videosRepositoryProvider.overrideWith((ref) => ref.watch(active)),
        ],
      );
      addTearDown(container.dispose);
      final states = await collect(container, [_ownerA]);
      expect(idsOf(states).last, equals([beforeId]));

      container.read(active.notifier).replace(rebuilt);
      await pumpEventQueue();

      expect(idsOf(states).last, equals([afterId]));
    });

    test(
      "shows each set the repository emits, Funnelcake's then the relays'",
      () async {
        const relayOnlyId =
            '0000000000000000000000000000000000000000000000000000000000000bbd';
        final indexed = _video(id: fetchedId, pubkey: _ownerA, createdAt: 100);
        final relayOnly = _video(
          id: relayOnlyId,
          pubkey: _ownerB,
          createdAt: 200,
        );
        when(
          () => videosRepository.watchVideosByAuthors(
            authorPubkeys: any(named: 'authorPubkeys'),
          ),
        ).thenAnswer(
          (_) => Stream.fromIterable([
            [indexed],
            [relayOnly, indexed],
          ]),
        );

        final states = await collect(buildContainer(), [_ownerA, _ownerB]);

        expect(
          idsOf(states),
          equals([
            [fetchedId],
            [relayOnlyId, fetchedId],
          ]),
        );
      },
    );

    test('surfaces a failed read at once, without retrying', () async {
      when(
        () => videosRepository.watchVideosByAuthors(
          authorPubkeys: any(named: 'authorPubkeys'),
        ),
      ).thenAnswer((_) => Stream.error(Exception('relay down')));

      final states = await collect(buildContainer(), [_ownerA]);

      // The state type, not `hasError`: a provider that is quietly retrying
      // is loading while carrying the error, which the screen renders as a
      // spinner rather than its retry view.
      expect(states.last, isA<AsyncError<List<VideoEvent>>>());
      expect(idsOf(states), isEmpty);
      verify(
        () => videosRepository.watchVideosByAuthors(
          authorPubkeys: any(named: 'authorPubkeys'),
        ),
      ).called(1);
    });
  });

  group(videoEventsByIdsProvider, () {
    const missingVideoId =
        '0000000000000000000000000000000000000000000000000000000000000abc';

    late _MockVideoEventService videoEventService;
    late _MockVideosRepository videosRepository;

    setUp(() {
      registerFallbackValue(_video(id: 'fallback', pubkey: _ownerA));
      videoEventService = _MockVideoEventService();
      videosRepository = _repository();
      when(() => videoEventService.discoveryVideos).thenReturn(const []);
      when(() => videoEventService.homeFeedVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideos(SubscriptionType.hashtag),
      ).thenReturn(const []);
      when(() => videoEventService.profileVideos).thenReturn(const []);
      when(() => videoEventService.getVideoEventById(any())).thenReturn(null);
    });

    final refs = ['34236:$_viewer:first', '34236:$_viewer:next'];
    final series = CuratedList(
      id: 'road-trip',
      name: 'Road trip',
      pubkey: _viewer,
      videoEventIds: refs,
      createdAt: _frozenNow,
      updatedAt: _frozenNow,
      nostrEventId: _listEventId,
    );
    for (final (description, stored, relayOnly) in [
      ('of a public series from Funnelcake first', series, false),
      (
        'of a private series only from relays',
        series.copyWith(isPublic: false),
        true,
      ),
      (
        'only from relays once a public series no longer holds one',
        series.copyWith(videoEventIds: [refs.first]),
        true,
      ),
      (
        'only from relays before a public series was published',
        series.copyWith(clearNostrEventId: true),
        true,
      ),
      (
        'from Funnelcake first for a followed series stored without its event',
        series.copyWith(pubkey: _ownerA, clearNostrEventId: true),
        false,
      ),
    ]) {
      test('stored series editor reads uncached episodes '
          '$description', () async {
        final service = _MockCuratedListService();
        when(
          () => service.getListById(stored.authorScopedId),
        ).thenReturn(stored);
        final episode = _video(
          id: missingVideoId,
          pubkey: _viewer,
          dTag: 'first',
        ).copyWith(eventKind: 34236);
        when(
          () => videosRepository.watchVideosForList(
            refs,
            includeFeedShape: false,
            relayOnly: relayOnly,
            prioritizeFirstPage: true,
            onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
          ),
        ).thenAnswer((_) => Stream.value([episode]));
        final container = ProviderContainer(
          overrides: [
            ..._unchangedSettings,
            curatedListsStateProvider.overrideWith(
              () => _StubCuratedListsState(service),
            ),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            videosRepositoryProvider.overrideWithValue(videosRepository),
          ],
        );
        addTearDown(container.dispose);
        final provider = storedListVideoEventsByIdsProvider(
          stored.authorScopedId,
          refs,
        );
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);

        expect(await container.read(provider.future), [episode]);
        await pumpEventQueue();
        expect(container.read(videoEventsByIdsSettledProvider(refs)), isTrue);
        verifyNever(
          () => videosRepository.watchVideosForList(
            any(),
            includeFeedShape: any(named: 'includeFeedShape'),
            relayOnly: !relayOnly,
            prioritizeFirstPage: any(named: 'prioritizeFirstPage'),
            onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
          ),
        );
      });
    }

    void answerRepository(Stream<List<VideoEvent>> answer) {
      when(
        () => videosRepository.watchVideosForList(
          any(),
          includeFeedShape: any(named: 'includeFeedShape'),
          relayOnly: any(named: 'relayOnly'),
          prioritizeFirstPage: true,
          onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
        ),
      ).thenAnswer((_) => answer);
    }

    Future<(ProviderContainer, List<AsyncValue<List<VideoEvent>>>)> openList(
      List<String> videoRefs,
    ) async {
      final container = ProviderContainer(
        overrides: [
          ..._unchangedSettings,
          videoEventServiceProvider.overrideWithValue(videoEventService),
          videosRepositoryProvider.overrideWithValue(videosRepository),
        ],
      );
      addTearDown(container.dispose);
      final states = <AsyncValue<List<VideoEvent>>>[];
      final subscription = container.listen(
        videoEventsByIdsProvider(videoRefs),
        (_, next) => states.add(next),
      );
      addTearDown(subscription.close);
      await pumpEventQueue();
      return (container, states);
    }

    Future<List<AsyncValue<List<VideoEvent>>>> collect(
      List<String> videoRefs,
    ) async {
      final (container, states) = await openList(videoRefs);
      await container
          .read(videoEventsByIdsProvider(videoRefs).future)
          .then<void>((_) {}, onError: (_) {});
      await pumpEventQueue();
      return states;
    }

    List<List<String>> idsOf(List<AsyncValue<List<VideoEvent>>> states) => [
      for (final state in states)
        if (state.hasValue) [for (final video in state.value!) video.id],
    ];

    test(
      'reads the videos the pool lacks, keeping those its author chose',
      () async {
        final pooled = _video(id: _allowedVideoId, pubkey: _ownerA);
        when(
          () => videoEventService.getVideoEventById(_allowedVideoId),
        ).thenReturn(pooled);
        answerRepository(Stream.value(const []));

        await collect([_allowedVideoId, missingVideoId, '34236:$_ownerB:d']);

        // A discovered list is public, so Funnelcake may answer first: the
        // omitted relayOnly matches only its default, false.
        verify(
          () => videosRepository.watchVideosForList(
            [missingVideoId, '34236:$_ownerB:d'],
            includeFeedShape: false,
            prioritizeFirstPage: true,
            onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
          ),
        ).called(1);
      },
    );

    test(
      'shows pooled videos first, then every video in the list order',
      () async {
        final pooled = _video(id: _allowedVideoId, pubkey: _ownerA);
        final fetched = _video(id: missingVideoId, pubkey: _ownerB);
        when(
          () => videoEventService.getVideoEventById(_allowedVideoId),
        ).thenReturn(pooled);
        answerRepository(Stream.value([fetched]));

        final states = await collect([missingVideoId, _allowedVideoId]);

        expect(
          idsOf(states),
          equals([
            [_allowedVideoId],
            [missingVideoId, _allowedVideoId],
            [missingVideoId, _allowedVideoId],
          ]),
        );
        verify(() => videoEventService.addVideoEvent(fetched)).called(1);
      },
    );

    test('keeps pooled legacy videos in their requested order', () async {
      final legacy = _video(
        id: 'legacy-video',
        pubkey: _ownerA,
        dTag: 'chapter-1',
      ).copyWith(eventKind: 34235);
      final later = _video(
        id: 'later-video',
        pubkey: _ownerA,
        dTag: 'chapter-2',
      ).copyWith(eventKind: 34236);
      when(() => videoEventService.discoveryVideos).thenReturn([later, legacy]);
      answerRepository(Stream.value(const []));

      final states = await collect([
        '34236:$_ownerA:chapter-1',
        '34236:$_ownerA:chapter-2',
      ]);

      expect(idsOf(states).last, [legacy.id, later.id]);
      // The legacy video only stands in: the exact address is still read.
      verify(
        () => videosRepository.watchVideosForList(
          ['34236:$_ownerA:chapter-1'],
          includeFeedShape: false,
          prioritizeFirstPage: true,
          onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
        ),
      ).called(1);
    });

    test('matches pooled addresses by kind and the entire d-tag', () async {
      final wrong = _video(
        id: 'wrong-video',
        pubkey: _ownerA,
        dTag: 'chapter',
      ).copyWith(eventKind: 34235);
      final expected = _video(
        id: _allowedVideoId,
        pubkey: _ownerA,
        dTag: 'chapter:one',
      ).copyWith(eventKind: 34236);
      when(() => videoEventService.discoveryVideos)
          .thenReturn([wrong, expected]);
      when(
        () => videoEventService.getVideoEventById(_allowedVideoId),
      ).thenReturn(expected);

      final states = await collect([
        _allowedVideoId,
        '34236:$_ownerA:chapter:one',
      ]);

      expect(idsOf(states).last, [_allowedVideoId]);
    });

    for (final (exactAddressExists, description) in [
      (true, 'prefers the exact address over a pooled legacy video'),
      (
        false,
        'keeps a pooled legacy video when the exact address has no media',
      ),
    ]) {
      test(description, () async {
        final read = StreamController<List<VideoEvent>>();
        addTearDown(read.close);
        final legacy = _video(
          id: 'legacy-video',
          pubkey: _ownerA,
          dTag: 'chapter',
        ).copyWith(eventKind: 34235);
        final exact = VideoEvent.fromNostrEvent(
          Event(_ownerA, 34236, [
            ['d', 'chapter'],
            ['url', 'https://example.com/chapter.mp4'],
          ], ''),
          permissive: true,
        );
        final withoutMedia = VideoEvent.fromNostrEvent(
          Event(_ownerA, 34236, [
            ['d', 'chapter'],
          ], ''),
          permissive: true,
        );
        when(() => videoEventService.discoveryVideos).thenReturn([legacy]);
        answerRepository(read.stream);
        final container = ProviderContainer(
          overrides: [
            ..._unchangedSettings,
            videoEventServiceProvider.overrideWithValue(videoEventService),
            videosRepositoryProvider.overrideWithValue(videosRepository),
          ],
        );
        addTearDown(container.dispose);
        final provider = videoEventsByIdsProvider(['34236:$_ownerA:chapter']);
        final emitted = <List<String>>[];
        final subscription = container.listen(provider, (_, next) {
          if (next case AsyncData(:final value)) {
            emitted.add([for (final video in value) video.id]);
          }
        });
        addTearDown(subscription.close);
        await pumpEventQueue();

        expect(emitted, [
          [legacy.id],
        ]);
        read.add([if (exactAddressExists) exact else withoutMedia]);
        await read.close();
        await pumpEventQueue();
        final expectedId = exactAddressExists ? exact.id : legacy.id;
        expect(emitted.last, [expectedId]);
      });
    }

    test(
      'ignores an older revision that arrives later',
      () async {
        const dTag = 'clip';
        final first = _video(
          id: _allowedVideoId,
          pubkey: _ownerA,
          createdAt: 200,
        ).copyWith(addressableDTag: dTag);
        final second = _video(
          id: missingVideoId,
          pubkey: _ownerA,
          createdAt: 100,
        ).copyWith(addressableDTag: dTag);
        answerRepository(
          Stream.fromIterable([
            [first],
            [second],
          ]),
        );

        final states = await collect(['34236:$_ownerA:$dTag', _allowedVideoId]);

        expect(idsOf(states).last, [_allowedVideoId]);
        verifyNever(() => videoEventService.addVideoEvent(second));
      },
    );

    test('uses the signed revision time without moving the tile', () async {
      const dTag = 'clip';
      const otherId =
          '0000000000000000000000000000000000000000000000000000000000000abd';
      final older = _video(
        id: missingVideoId,
        pubkey: _ownerA,
        createdAt: 100,
      ).copyWith(addressableDTag: dTag, eventCreatedAt: 150);
      final other = _video(id: otherId, pubkey: _ownerB);
      final newer = _video(
        id: _allowedVideoId,
        pubkey: _ownerA,
        createdAt: 100,
      ).copyWith(addressableDTag: dTag, eventCreatedAt: 200);
      answerRepository(
        Stream.fromIterable([
          [older, other],
          [newer],
        ]),
      );

      final states = await collect([
        missingVideoId,
        otherId,
        '34236:$_ownerA:$dTag',
      ]);

      expect(idsOf(states).last, [_allowedVideoId, otherId]);
      verify(() => videoEventService.addVideoEvent(newer)).called(1);
    });

    test('leaves out a video the read finds that the viewer hides', () async {
      final fetched = _video(id: missingVideoId, pubkey: _blockedAuthor);
      videosRepository = _repository(
        blocklistRepository: await _blocking(_blockedAuthor),
      );
      answerRepository(Stream.value([fetched]));

      final states = await collect([missingVideoId]);

      expect(states.last.value, isEmpty);
      verifyNever(() => videoEventService.addVideoEvent(any()));
    });

    group('for a pooled video', () {
      late VideoEvent pooled;

      void pool(VideoEvent video) {
        pooled = video;
        when(
          () => videoEventService.getVideoEventById(video.id),
        ).thenReturn(video);
      }

      void verifyNothingRead() => verifyNever(
        () => videosRepository.watchVideosForList(
          any(),
          includeFeedShape: any(named: 'includeFeedShape'),
          relayOnly: any(named: 'relayOnly'),
          prioritizeFirstPage: any(named: 'prioritizeFirstPage'),
          onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
        ),
      );

      test('keeps a reply its author kept in the comment thread', () async {
        pool(
          _video(id: _allowedVideoId, pubkey: _ownerA).copyWith(
            eventKind: NIP71VideoKinds.addressableShortVideo,
            rawTags: {'E': _blockedVideoId, 'e': _blockedVideoId},
          ),
        );

        final states = await collect([_allowedVideoId]);

        expect(states.last.value, [pooled]);
        verifyNothingRead();
      });

      test('keeps one that no longer plays, without reading it', () async {
        videosRepository = _repository(brokenVideoTracker: _NothingPlays());
        pool(_video(id: _allowedVideoId, pubkey: _ownerA));

        final states = await collect([_allowedVideoId]);

        expect(states.last.value, [pooled]);
        verifyNothingRead();
      });

      test('keeps one whose shape the feeds leave out', () async {
        videosRepository = _repository(
          feedAspectRatioPreferenceService: _NoShapeFits(),
        );
        pool(_video(id: _allowedVideoId, pubkey: _ownerA));

        final states = await collect([_allowedVideoId]);

        expect(states.last.value, [pooled]);
        verifyNothingRead();
      });

      test('leaves out one that has expired', () async {
        pool(
          _video(
            id: _allowedVideoId,
            pubkey: _ownerA,
          ).copyWith(expirationTimestamp: 1),
        );

        final states = await collect([_allowedVideoId]);

        expect(states.last.value, isEmpty);
      });
    });

    test('reads a classic Vine again when the viewer hides its relay copy, '
        'which lacks the archive verdict', () async {
      final relayCopy = _video(
        id: _allowedVideoId,
        pubkey: _ownerA,
        dTag: 'classic',
      ).copyWith(eventKind: 34236, addressableDTag: 'classic');
      final verified = relayCopy.copyWith(isVerifiedArchive: true);
      when(() => videoEventService.discoveryVideos).thenReturn([relayCopy]);
      videosRepository = _repository(
        provenanceFilterService: _CameraVerifiedOnly(),
      );
      answerRepository(Stream.value([verified]));

      final states = await collect(['34236:$_ownerA:classic']);

      expect(states.last.requireValue, [verified]);
    });

    group('read again', () {
      Future<void> readAgain(ProviderContainer container) async {
        container.read(blocklistVersionProvider.notifier).increment();
        await pumpEventQueue();
      }

      test('keeps an archived Vine on screen meanwhile', () async {
        final relayCopy = _video(
          id: _blockedVideoId,
          pubkey: _ownerA,
          dTag: 'classic',
        ).copyWith(eventKind: 34236, addressableDTag: 'classic');
        final verified = relayCopy.copyWith(isVerifiedArchive: true);
        final other = _video(
          id: _allowedVideoId,
          pubkey: _ownerA,
        ).copyWith(isVerifiedArchive: true);
        when(() => videoEventService.discoveryVideos).thenReturn([relayCopy]);
        when(
          () => videoEventService.getVideoEventById(_allowedVideoId),
        ).thenReturn(other);
        videosRepository = _repository(
          provenanceFilterService: _CameraVerifiedOnly(),
        );
        answerRepository(Stream.value([verified]));
        final (container, states) = await openList([
          '34236:$_ownerA:classic',
          _allowedVideoId,
        ]);
        expect(idsOf(states).last, [_blockedVideoId, _allowedVideoId]);

        states.clear();
        answerRepository(Stream.value([verified]));
        await readAgain(container);

        expect(states, isNotEmpty);
        expect(
          idsOf(states),
          everyElement([_blockedVideoId, _allowedVideoId]),
        );
      });

      test('drops a video that is gone', () async {
        final deleted = _video(id: missingVideoId, pubkey: _ownerA);
        answerRepository(Stream.value([deleted]));
        final (container, states) = await openList([missingVideoId]);
        expect(states.last.value, [deleted]);

        answerRepository(Stream.value(const []));
        await readAgain(container);

        expect(states.last.value, isEmpty);
      });

      test('ignores what a replaced read finds late', () async {
        final deleted = _video(id: missingVideoId, pubkey: _ownerA);
        final replaced = StreamController<List<VideoEvent>>();
        addTearDown(replaced.close);
        answerRepository(replaced.stream);
        final (container, states) = await openList([missingVideoId]);
        answerRepository(Stream.value(const []));
        await readAgain(container);
        expect(states.last.value, isEmpty);

        replaced.add([deleted]);
        await pumpEventQueue();
        states.clear();
        final silent = StreamController<List<VideoEvent>>();
        addTearDown(silent.close);
        answerRepository(silent.stream);
        await readAgain(container);

        expect(states, isNotEmpty);
        expect(states.last.value, isEmpty);
      });

      test('keeps what it showed when the read fails', () async {
        final video = _video(id: missingVideoId, pubkey: _ownerA);
        answerRepository(Stream.value([video]));
        final (container, states) = await openList([missingVideoId]);
        expect(states.last.value, [video]);

        states.clear();
        answerRepository(Stream.error(Exception('relays down')));
        await readAgain(container);

        expect(states, isNotEmpty);
        expect(states.last.hasError, isFalse);
        expect(states.last.value, [video]);
      });

      test('refills an emptied pool, so an offline read keeps it', () async {
        final pool = <VideoEvent>[];
        when(() => videoEventService.discoveryVideos).thenAnswer((_) => pool);
        when(() => videoEventService.addVideoEvent(any())).thenAnswer((call) {
          pool.add(call.positionalArguments.single as VideoEvent);
        });
        final video = _video(id: missingVideoId, pubkey: _ownerA, dTag: 'clip');
        answerRepository(Stream.value([video]));
        final (container, states) = await openList(['34236:$_ownerA:clip']);
        expect(states.last.value, [video]);

        // Finishing sign-in replaces the video service.
        pool.clear();
        answerRepository(Stream.value([video]));
        await readAgain(container);
        // Offline, the repository answers with nothing instead of throwing.
        answerRepository(Stream.value(const []));
        await readAgain(container);

        expect(states.last.value, [video]);
      });

      test('keeps a legacy video it names by id and old coordinate', () async {
        final legacy = _video(
          id: _allowedVideoId,
          pubkey: _ownerA,
        ).copyWith(eventKind: 34235, addressableDTag: 'episode');
        // Pooled by a hashtag page, so only its id finds it.
        when(
          () => videoEventService.getVideoEventById(_allowedVideoId),
        ).thenReturn(legacy);
        answerRepository(Stream.value(const []));
        final (container, states) = await openList([
          _allowedVideoId,
          '34236:$_ownerA:episode',
        ]);
        expect(states.last.value, [legacy]);

        answerRepository(Stream.value(const []));
        await readAgain(container);

        expect(states.last.value, [legacy]);
      });

      group('with a legacy stand-in', () {
        final standIn = _video(
          id: 'legacy-video',
          pubkey: _ownerA,
        ).copyWith(eventKind: 34235, addressableDTag: 'episode');
        final exact = _video(
          id: 'exact-video',
          pubkey: _ownerA,
        ).copyWith(eventKind: 34236, addressableDTag: 'episode');
        final later = _video(id: _allowedVideoId, pubkey: _ownerA);
        final silent = StreamController<List<VideoEvent>>.broadcast();
        // The last one keeps the read open.
        const videoRefs = [
          '34236:$_ownerA:episode',
          _allowedVideoId,
          missingVideoId,
        ];

        tearDownAll(silent.close);

        setUp(() {
          when(
            () => videoEventService.getVideoEventById(_allowedVideoId),
          ).thenReturn(later);
          when(() => videoEventService.discoveryVideos).thenReturn([standIn]);
          answerRepository(silent.stream);
        });

        test('shows the exact video alone once the pool has it', () async {
          final (container, states) = await openList(videoRefs);
          expect(states.last.value, [standIn, later]);

          when(
            () => videoEventService.discoveryVideos,
          ).thenReturn([standIn, exact]);
          await readAgain(container);

          expect(states.last.value, [exact, later]);
        });

        test('shows it alone once the pool lost the exact video', () async {
          when(() => videoEventService.discoveryVideos).thenReturn([exact]);
          final (container, states) = await openList(videoRefs);
          expect(states.last.value, [exact, later]);

          when(() => videoEventService.discoveryVideos).thenReturn([standIn]);
          await readAgain(container);

          expect(states.last.value, [standIn, later]);
        });

        test('drops it once the pool and the read both lost it', () async {
          final (container, states) = await openList(videoRefs);
          expect(states.last.value, [standIn, later]);

          when(() => videoEventService.discoveryVideos).thenReturn(const []);
          answerRepository(Stream.value(const []));
          await readAgain(container);

          expect(states.last.value, [later]);
        });

        test('keeps its place when the pool lost it', () async {
          final (container, states) = await openList(videoRefs);
          expect(states.last.value, [standIn, later]);

          states.clear();
          when(() => videoEventService.discoveryVideos).thenReturn(const []);
          await readAgain(container);

          expect(states, isNotEmpty);
          expect(states.last.value, [standIn, later]);
        });
      });
    });

    test('keeps pooled videos when the read fails', () async {
      final pooled = _video(id: _allowedVideoId, pubkey: _ownerA);
      when(
        () => videoEventService.getVideoEventById(_allowedVideoId),
      ).thenReturn(pooled);
      answerRepository(Stream.error(Exception('relays down')));

      final states = await collect([_allowedVideoId, missingVideoId]);

      expect(states.where((state) => state.hasError), isEmpty);
      expect(idsOf(states).last, equals([_allowedVideoId]));
    });

    test('surfaces a failed read when nothing is pooled', () async {
      answerRepository(Stream.error(Exception('relays down')));

      final states = await collect([missingVideoId]);

      expect(states.last, isA<AsyncError<List<VideoEvent>>>());
    });

    test('skips references that are neither ids nor coordinates', () async {
      final states = await collect(['not-an-event-id', '34236:$_ownerA']);

      expect(states.last.value, isEmpty);
      verifyNever(
        () => videosRepository.watchVideosForList(
          any(),
          includeFeedShape: any(named: 'includeFeedShape'),
          relayOnly: any(named: 'relayOnly'),
          prioritizeFirstPage: true,
          onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
        ),
      );
    });

    test(
      'filters hidden addressable videos found in the local cache',
      () async {
        const dTag = 'blocked-video';
        const coord = '34236:$_blockedAuthor:$dTag';
        final blockedVideo = _video(
          id: 'blocked-video-event',
          pubkey: _blockedAuthor,
          dTag: dTag,
        );
        final videoEventService = _MockVideoEventService();
        when(() => videoEventService.discoveryVideos).thenReturn(const []);
        when(() => videoEventService.homeFeedVideos).thenReturn(const []);
        when(
          () => videoEventService.getVideos(SubscriptionType.hashtag),
        ).thenReturn(const []);
        when(() => videoEventService.profileVideos).thenReturn([blockedVideo]);
        final blocklist = await _blocking(_blockedAuthor);

        final container = ProviderContainer(
          overrides: [
            ..._unchangedSettings,
            videoEventServiceProvider.overrideWithValue(videoEventService),
            videosRepositoryProvider.overrideWithValue(
              _repository(blocklistRepository: blocklist),
            ),
          ],
        );
        addTearDown(container.dispose);
        final provider = videoEventsByIdsProvider([coord]);
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);

        await expectLater(
          container.read(provider.future),
          completion(isEmpty),
        );
      },
    );

    test(
      'filters hidden videos found by plain event id in the local cache',
      () async {
        final blockedVideo = _video(
          id: _blockedVideoId,
          pubkey: _blockedAuthor,
        );
        final allowedVideo = _video(id: _allowedVideoId, pubkey: _ownerA);
        final videoEventService = _MockVideoEventService();
        when(() => videoEventService.discoveryVideos).thenReturn(const []);
        when(() => videoEventService.homeFeedVideos).thenReturn(const []);
        when(
          () => videoEventService.getVideos(SubscriptionType.hashtag),
        ).thenReturn(const []);
        when(() => videoEventService.profileVideos).thenReturn(const []);
        when(
          () => videoEventService.getVideoEventById(_blockedVideoId),
        ).thenReturn(blockedVideo);
        when(
          () => videoEventService.getVideoEventById(_allowedVideoId),
        ).thenReturn(allowedVideo);
        final blocklist = await _blocking(_blockedAuthor);

        final container = ProviderContainer(
          overrides: [
            ..._unchangedSettings,
            videoEventServiceProvider.overrideWithValue(videoEventService),
            videosRepositoryProvider.overrideWithValue(
              _repository(blocklistRepository: blocklist),
            ),
          ],
        );
        addTearDown(container.dispose);
        final provider = videoEventsByIdsProvider([
          _blockedVideoId,
          _allowedVideoId,
        ]);
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);

        final result = await container.read(provider.future);
        expect(result.map((v) => v.id), [_allowedVideoId]);
      },
    );

    test('re-runs and re-filters when the blocklist version changes', () async {
      final video = _video(id: _allowedVideoId, pubkey: _ownerA);
      final videoEventService = _MockVideoEventService();
      when(() => videoEventService.discoveryVideos).thenReturn(const []);
      when(() => videoEventService.homeFeedVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideos(SubscriptionType.hashtag),
      ).thenReturn(const []);
      when(() => videoEventService.profileVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideoEventById(_allowedVideoId),
      ).thenReturn(video);
      final blocklist = ContentBlocklistRepository();

      final container = ProviderContainer(
        overrides: [
          ..._unchangedSettings,
          videoEventServiceProvider.overrideWithValue(videoEventService),
          videosRepositoryProvider.overrideWithValue(
            _repository(blocklistRepository: blocklist),
          ),
        ],
      );
      addTearDown(container.dispose);

      final provider = videoEventsByIdsProvider([_allowedVideoId]);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      final first = await container.read(provider.future);
      expect(first.map((v) => v.id), [_allowedVideoId]);

      // Block the author and bump the blocklist version (a broad change emits
      // no removed-id signal — only the version bump).
      await blocklist.blockUser(_ownerA);
      container.read(blocklistVersionProvider.notifier).increment();

      final second = await container.read(provider.future);
      expect(second, isEmpty);
    });
  });

  group(videoEventsByIdsSettledProvider, () {
    test('settles once the read is over, even when it failed after a first '
        'paint, and unsettles when it starts over', () async {
      registerFallbackValue(_video(id: 'fallback', pubkey: _ownerA));
      final videoEventService = _MockVideoEventService();
      final videosRepository = _repository();
      when(() => videoEventService.discoveryVideos).thenReturn(const []);
      when(() => videoEventService.homeFeedVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideos(SubscriptionType.hashtag),
      ).thenReturn(const []);
      when(() => videoEventService.profileVideos).thenReturn(const []);
      when(() => videoEventService.getVideoEventById(any())).thenReturn(null);
      when(
        () => videoEventService.getVideoEventById(_allowedVideoId),
      ).thenReturn(_video(id: _allowedVideoId, pubkey: _ownerA));
      final reads = <StreamController<List<VideoEvent>>>[];
      when(
        () => videosRepository.watchVideosForList(
          any(),
          includeFeedShape: any(named: 'includeFeedShape'),
          relayOnly: any(named: 'relayOnly'),
          prioritizeFirstPage: true,
          onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
        ),
      ).thenAnswer((_) {
        final read = StreamController<List<VideoEvent>>();
        addTearDown(() => unawaited(read.close()));
        reads.add(read);
        return read.stream;
      });
      final container = ProviderContainer(
        overrides: [
          ..._unchangedSettings,
          videoEventServiceProvider.overrideWithValue(videoEventService),
          videosRepositoryProvider.overrideWithValue(videosRepository),
        ],
      );
      addTearDown(container.dispose);
      final ids = [_allowedVideoId, '34236:$_ownerB:missing'];
      // Only the read is listened to: whoever asks later still learns that it
      // ended.
      final videos = container.listen(videoEventsByIdsProvider(ids), (_, _) {});
      addTearDown(videos.close);
      bool isSettled() => container.read(videoEventsByIdsSettledProvider(ids));

      await pumpEventQueue();
      expect(videos.read().value, hasLength(1));
      expect(isSettled(), isFalse);

      reads.single.addError(Exception('offline'));
      await pumpEventQueue();
      expect(videos.read().hasError, isFalse);
      expect(isSettled(), isTrue);

      container.read(blocklistVersionProvider.notifier).increment();
      await pumpEventQueue();
      expect(reads, hasLength(2));
      expect(isSettled(), isFalse);
    });
  });

  group(curatedListVideosProvider, () {
    test('reads a stored list with the video added last first', () async {
      final list = CuratedList(
        id: 'stored-list',
        name: 'Videos',
        pubkey: _viewer,
        videoEventIds: const [_allowedVideoId, _blockedVideoId],
        createdAt: _frozenNow,
        updatedAt: _frozenNow,
      );
      final service = _MockCuratedListService();
      when(() => service.getListById(list.id)).thenReturn(list);
      when(
        () => service.getOrderedVideoIds(list.id),
      ).thenAnswer((_) => list.inPlayOrder(list.videoEventIds));
      final container = ProviderContainer(
        overrides: [
          curatedListsStateProvider.overrideWith(
            () => _StubCuratedListsState(service),
          ),
        ],
      );
      addTearDown(container.dispose);

      final provider = curatedListVideosProvider(list.id);
      container.listen(provider, (_, _) {});

      expect(await container.read(provider.future), [
        _blockedVideoId,
        _allowedVideoId,
      ]);
    });
  });

  group(curatedListVideoEventsProvider, () {
    test('emits the videos in the list order as the read answers', () async {
      const listId = 'series-list';
      registerFallbackValue(_video(id: 'fallback', pubkey: _ownerA));
      final fromRead = _video(
        id: 'part-1-video',
        pubkey: _ownerA,
        dTag: 'part-1',
      ).copyWith(eventKind: 34236);
      final pooled = _video(id: _allowedVideoId, pubkey: _ownerA);
      final videoEventService = _MockVideoEventService();
      final videosRepository = _repository();
      when(() => videoEventService.discoveryVideos).thenReturn(const []);
      when(() => videoEventService.homeFeedVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideos(SubscriptionType.hashtag),
      ).thenReturn(const []);
      when(() => videoEventService.profileVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideoEventById(_allowedVideoId),
      ).thenReturn(pooled);
      when(
        () => videosRepository.watchVideosForList(
          ['34236:$_ownerA:part-1'],
          includeFeedShape: false,
          relayOnly: true,
          prioritizeFirstPage: true,
          onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
        ),
      ).thenAnswer((_) => Stream.value([fromRead]));
      final container = ProviderContainer(
        overrides: [
          ..._unchangedSettings,
          videoEventServiceProvider.overrideWithValue(videoEventService),
          curatedListsStateProvider.overrideWith(
            () => _StubCuratedListsState(null),
          ),
          videosRepositoryProvider.overrideWithValue(videosRepository),
          curatedListVideosProvider(
            listId,
          ).overrideWith((ref) => ['34236:$_ownerA:part-1', _allowedVideoId]),
        ],
      );
      addTearDown(container.dispose);

      final provider = curatedListVideoEventsProvider(listId);
      final emitted = await _emittedIds(container, provider, provider.future);

      expect(emitted.first, equals([_allowedVideoId]));
      expect(emitted.last, equals([fromRead.id, _allowedVideoId]));
    });

    test('reads only the episodes of a series, so another entry never '
        'shows before them', () async {
      const listId = 'road-trip';
      registerFallbackValue(_video(id: 'fallback', pubkey: _ownerA));
      final series = CuratedList(
        id: listId,
        name: 'Road trip',
        pubkey: _ownerA,
        videoEventIds: const [
          _allowedVideoId,
          '34236:$_ownerB:guest',
          '34236:$_ownerA:part-1',
        ],
        createdAt: _frozenNow,
        updatedAt: _frozenNow,
        preservedTags: const [
          ['series', 'true'],
        ],
      );
      final episode = _video(
        id: 'part-1-video',
        pubkey: _ownerA,
        dTag: 'part-1',
      ).copyWith(eventKind: 34236);
      final service = _MockCuratedListService();
      when(() => service.getListById(listId)).thenReturn(series);
      final videoEventService = _MockVideoEventService();
      final videosRepository = _repository();
      when(() => videoEventService.discoveryVideos).thenReturn(const []);
      when(() => videoEventService.homeFeedVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideos(SubscriptionType.hashtag),
      ).thenReturn(const []);
      when(() => videoEventService.profileVideos).thenReturn(const []);
      // The pool already holds the entry that is not an episode.
      when(
        () => videoEventService.getVideoEventById(_allowedVideoId),
      ).thenReturn(_video(id: _allowedVideoId, pubkey: _ownerA));
      when(
        () => videosRepository.watchVideosForList(
          ['34236:$_ownerA:part-1'],
          includeFeedShape: false,
          prioritizeFirstPage: true,
          onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
        ),
      ).thenAnswer((_) => Stream.value([episode]));
      final container = ProviderContainer(
        overrides: [
          ..._unchangedSettings,
          videoEventServiceProvider.overrideWithValue(videoEventService),
          videosRepositoryProvider.overrideWithValue(videosRepository),
          curatedListsStateProvider.overrideWith(
            () => _StubCuratedListsState(service),
          ),
          curatedListVideosProvider(
            listId,
          ).overrideWith((ref) => series.videoEventIds),
        ],
      );
      addTearDown(container.dispose);

      final provider = curatedListVideoEventsProvider(listId);
      final emitted = await _emittedIds(container, provider, provider.future);

      // Nothing shows before the episode: no value holds the pooled entry.
      expect(emitted, isNotEmpty);
      expect(emitted, everyElement(equals([episode.id])));
    });

    test('keeps authoritative series episode order even when playOrder '
        'reverses the list', () async {
      const listId = 'reversed-series';
      registerFallbackValue(_video(id: 'fallback', pubkey: _ownerA));
      final series = CuratedList(
        id: listId,
        name: 'Road trip',
        pubkey: _ownerA,
        videoEventIds: const [
          '34236:$_ownerA:part-1',
          '34236:$_ownerA:part-2',
        ],
        playOrder: PlayOrder.reverse,
        createdAt: _frozenNow,
        updatedAt: _frozenNow,
        preservedTags: const [
          ['series', 'true'],
        ],
      );
      final ep1 = _video(
        id: 'part-1-video',
        pubkey: _ownerA,
        dTag: 'part-1',
      ).copyWith(eventKind: 34236);
      final ep2 = _video(
        id: 'part-2-video',
        pubkey: _ownerA,
        dTag: 'part-2',
      ).copyWith(eventKind: 34236);
      final service = _MockCuratedListService();
      when(() => service.getListById(listId)).thenReturn(series);
      final videoEventService = _MockVideoEventService();
      final videosRepository = _repository();
      when(() => videoEventService.discoveryVideos).thenReturn(const []);
      when(() => videoEventService.homeFeedVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideos(SubscriptionType.hashtag),
      ).thenReturn(const []);
      when(() => videoEventService.profileVideos).thenReturn(const []);
      when(
        () => videosRepository.watchVideosForList(
          ['34236:$_ownerA:part-1', '34236:$_ownerA:part-2'],
          includeFeedShape: false,
          prioritizeFirstPage: true,
          onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
        ),
      ).thenAnswer((_) => Stream.value([ep2, ep1]));
      final container = ProviderContainer(
        overrides: [
          ..._unchangedSettings,
          videoEventServiceProvider.overrideWithValue(videoEventService),
          videosRepositoryProvider.overrideWithValue(videosRepository),
          curatedListsStateProvider.overrideWith(
            () => _StubCuratedListsState(service),
          ),
          curatedListVideosProvider(
            listId,
          ).overrideWith((ref) => series.videoEventIds.reversed.toList()),
        ],
      );
      addTearDown(container.dispose);

      final provider = curatedListVideoEventsProvider(listId);
      final emitted = await _emittedIds(container, provider, provider.future);

      expect(emitted, isNotEmpty);
      expect(emitted.last, equals([ep1.id, ep2.id]));
    });

    final publicList = CuratedList(
      id: 'repository-list',
      name: 'Videos',
      pubkey: _viewer,
      videoEventIds: const [_allowedVideoId],
      createdAt: _frozenNow,
      updatedAt: _frozenNow,
      nostrEventId: _listEventId,
    );
    for (final (description, list) in [
      ('a private list', publicList.copyWith(isPublic: false)),
      (
        'a public list read with a video it no longer holds',
        publicList.copyWith(videoEventIds: const []),
      ),
      (
        'a public list that was never published',
        publicList.copyWith(clearNostrEventId: true),
      ),
      ('a list that is not known here', null),
    ]) {
      test('reads the videos the pool lacks from the relays alone for '
          '$description', () async {
        const listId = 'repository-list';
        final service = _MockCuratedListService();
        when(() => service.getListById(listId)).thenReturn(list);
        final fetched = _video(id: _allowedVideoId, pubkey: _ownerA);
        final videoEventService = _MockVideoEventService();
        final videosRepository = _repository();
        when(() => videoEventService.discoveryVideos).thenReturn(const []);
        when(() => videoEventService.homeFeedVideos).thenReturn(const []);
        when(
          () => videoEventService.getVideos(SubscriptionType.hashtag),
        ).thenReturn(const []);
        when(() => videoEventService.profileVideos).thenReturn(const []);
        when(
          () => videoEventService.getVideoEventById(_allowedVideoId),
        ).thenReturn(null);
        when(
          () => videosRepository.watchVideosForList(
            [_allowedVideoId],
            includeFeedShape: false,
            relayOnly: true,
            prioritizeFirstPage: true,
            onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
          ),
        ).thenAnswer((_) => Stream.value([fetched]));

        final container = ProviderContainer(
          overrides: [
            ..._unchangedSettings,
            videoEventServiceProvider.overrideWithValue(videoEventService),
            curatedListsStateProvider.overrideWith(
              () => _StubCuratedListsState(service),
            ),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            curatedListVideosProvider(
              listId,
            ).overrideWith((ref) => [_allowedVideoId]),
          ],
        );
        addTearDown(container.dispose);
        final provider = curatedListVideoEventsProvider(listId);
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);

        final result = await container.read(provider.future);

        expect(result.map((video) => video.id), [_allowedVideoId]);
      });
    }

    test('asks Funnelcake for a followed list stored without its event once '
        'the viewer is known', () async {
      const listId = 'repository-list';
      final service = _MockCuratedListService();
      when(() => service.getListById(listId)).thenReturn(
        publicList.copyWith(pubkey: _ownerA, clearNostrEventId: true),
      );
      final videoEventService = _MockVideoEventService();
      final videosRepository = _repository();
      when(() => videoEventService.discoveryVideos).thenReturn(const []);
      when(() => videoEventService.homeFeedVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideos(SubscriptionType.hashtag),
      ).thenReturn(const []);
      when(() => videoEventService.profileVideos).thenReturn(const []);
      when(() => videoEventService.getVideoEventById(any())).thenReturn(null);
      final container = ProviderContainer(
        overrides: [
          ..._unchangedSettings,
          videoEventServiceProvider.overrideWithValue(videoEventService),
          curatedListsStateProvider.overrideWith(
            () => _StubCuratedListsState(service),
          ),
          videosRepositoryProvider.overrideWithValue(videosRepository),
          curatedListVideosProvider(
            listId,
          ).overrideWith((ref) => [_allowedVideoId]),
        ],
      );
      addTearDown(container.dispose);
      void verifyRead({required bool relayOnly}) {
        verify(
          () => videosRepository.watchVideosForList(
            [_allowedVideoId],
            includeFeedShape: false,
            relayOnly: relayOnly,
            prioritizeFirstPage: true,
            onApiVideoWithheld: any(named: 'onApiVideoWithheld'),
          ),
        ).called(1);
        verifyNoMoreInteractions(videosRepository);
      }

      final session = container.read(nostrSessionProvider.notifier)
        ..update(const NostrSessionReadiness.signedOut());
      final subscription = container.listen(
        curatedListVideoEventsProvider(listId),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await pumpEventQueue();
      verifyRead(relayOnly: true);

      session.update(
        const NostrSessionReadiness.identityKnown(pubkey: _viewer),
      );
      await pumpEventQueue();
      verifyRead(relayOnly: false);
    });

    test(
      'filters hidden videos found by plain event id in the local cache',
      () async {
        const listId = 'curated-list-1';
        final blockedVideo = _video(
          id: _blockedVideoId,
          pubkey: _blockedAuthor,
        );
        final allowedVideo = _video(id: _allowedVideoId, pubkey: _ownerA);
        final videoEventService = _MockVideoEventService();
        when(() => videoEventService.discoveryVideos).thenReturn(const []);
        when(() => videoEventService.homeFeedVideos).thenReturn(const []);
        when(
          () => videoEventService.getVideos(SubscriptionType.hashtag),
        ).thenReturn(const []);
        when(() => videoEventService.profileVideos).thenReturn(const []);
        when(
          () => videoEventService.getVideoEventById(_blockedVideoId),
        ).thenReturn(blockedVideo);
        when(
          () => videoEventService.getVideoEventById(_allowedVideoId),
        ).thenReturn(allowedVideo);
        final blocklist = await _blocking(_blockedAuthor);

        final container = ProviderContainer(
          overrides: [
            ..._unchangedSettings,
            videoEventServiceProvider.overrideWithValue(videoEventService),
            videosRepositoryProvider.overrideWithValue(
              _repository(blocklistRepository: blocklist),
            ),
            curatedListsStateProvider.overrideWith(
              () => _StubCuratedListsState(null),
            ),
            curatedListVideosProvider(
              listId,
            ).overrideWith((ref) => [_blockedVideoId, _allowedVideoId]),
          ],
        );
        addTearDown(container.dispose);
        final provider = curatedListVideoEventsProvider(listId);
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);

        final result = await container.read(provider.future);
        expect(result.map((v) => v.id), [_allowedVideoId]);
      },
    );

    test('re-runs and re-filters when the blocklist version changes', () async {
      const listId = 'curated-list-2';
      final video = _video(id: _allowedVideoId, pubkey: _ownerA);
      final videoEventService = _MockVideoEventService();
      when(() => videoEventService.discoveryVideos).thenReturn(const []);
      when(() => videoEventService.homeFeedVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideos(SubscriptionType.hashtag),
      ).thenReturn(const []);
      when(() => videoEventService.profileVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideoEventById(_allowedVideoId),
      ).thenReturn(video);
      final blocklist = ContentBlocklistRepository();

      final container = ProviderContainer(
        overrides: [
          ..._unchangedSettings,
          videoEventServiceProvider.overrideWithValue(videoEventService),
          videosRepositoryProvider.overrideWithValue(
            _repository(blocklistRepository: blocklist),
          ),
          curatedListsStateProvider.overrideWith(
            () => _StubCuratedListsState(null),
          ),
          curatedListVideosProvider(
            listId,
          ).overrideWith((ref) => [_allowedVideoId]),
        ],
      );
      addTearDown(container.dispose);

      final provider = curatedListVideoEventsProvider(listId);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      final first = await container.read(provider.future);
      expect(first.map((v) => v.id), [_allowedVideoId]);

      await blocklist.blockUser(_ownerA);
      container.read(blocklistVersionProvider.notifier).increment();

      final second = await container.read(provider.future);
      expect(second, isEmpty);
    });
  });

  // Regression: an `async*` provider body does not start until the returned
  // stream is listened to, so a provider that is invalidated (pull-to-refresh)
  // or unmounted (screen dismissed) first would reach its `ref.watch` /
  // `ref.read` on an already-disposed Ref and throw
  // "Cannot use the Ref … after it has been disposed" (#6274, #7294).
  group('Ref lifecycle on immediate disposal (#7294)', () {
    _MockVideoEventService buildVideoEventService() {
      final video = _video(id: _allowedVideoId, pubkey: _ownerA);
      final videoEventService = _MockVideoEventService();
      when(() => videoEventService.discoveryVideos).thenReturn(const []);
      when(() => videoEventService.homeFeedVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideos(SubscriptionType.hashtag),
      ).thenReturn(const []);
      when(() => videoEventService.profileVideos).thenReturn(const []);
      when(
        () => videoEventService.getVideoEventById(_allowedVideoId),
      ).thenReturn(video);
      return videoEventService;
    }

    test(
      '$videoEventsByIdsProvider abandons its fetch without touching Ref',
      () async {
        final videoEventService = buildVideoEventService();
        final container = ProviderContainer(
          overrides: [
            ..._unchangedSettings,
            videoEventServiceProvider.overrideWithValue(videoEventService),
            videosRepositoryProvider.overrideWithValue(
              _repository(),
            ),
          ],
        );
        addTearDown(container.dispose);

        final provider = videoEventsByIdsProvider([_allowedVideoId]);

        final uncaughtErrors = await _captureUncaughtErrors(() async {
          final subscription = container.listen(provider, (_, _) {});
          container.invalidate(provider);
          subscription.close();
          await Future<void>.delayed(Duration.zero);
        });

        expect(uncaughtErrors, isEmpty);
        // The work is abandoned, not merely silent: nothing reads the cache
        // on behalf of a provider that no longer exists.
        verifyNever(() => videoEventService.getVideoEventById(any()));
      },
    );

    test(
      '$curatedListVideoEventsProvider abandons its fetch without touching Ref',
      () async {
        const listId = 'curated-list-disposed';
        final videoEventService = buildVideoEventService();
        final container = ProviderContainer(
          overrides: [
            ..._unchangedSettings,
            videoEventServiceProvider.overrideWithValue(videoEventService),
            videosRepositoryProvider.overrideWithValue(
              _repository(),
            ),
            curatedListsStateProvider.overrideWith(
              () => _StubCuratedListsState(null),
            ),
            curatedListVideosProvider(
              listId,
            ).overrideWith((ref) => [_allowedVideoId]),
          ],
        );
        addTearDown(container.dispose);

        final provider = curatedListVideoEventsProvider(listId);

        final uncaughtErrors = await _captureUncaughtErrors(() async {
          final subscription = container.listen(provider, (_, _) {});
          container.invalidate(provider);
          subscription.close();
          await Future<void>.delayed(Duration.zero);
          await Future<void>.delayed(Duration.zero);
        });

        expect(uncaughtErrors, isEmpty);
        verifyNever(() => videoEventService.getVideoEventById(any()));
      },
    );
  });

  group(publicPeopleListProvider, () {
    test('resolves through the people repository', () async {
      final repository = _MockPeopleListsRepository();
      final crew = UserList(
        id: 'crew',
        name: 'Crew',
        pubkeys: const [_ownerB],
        createdAt: _frozenNow,
        updatedAt: _frozenNow,
        isEditable: false,
      );
      when(
        () => repository.fetchPublicList(
          ownerPubkey: any(named: 'ownerPubkey'),
          listId: any(named: 'listId'),
        ),
      ).thenAnswer((_) async => crew);

      final container = ProviderContainer(
        overrides: [
          peopleListsRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final list = await container.read(
        publicPeopleListProvider(
          ownerPubkey: _ownerA,
          listId: 'crew',
        ).future,
      );

      expect(list, same(crew));
      verify(
        () => repository.fetchPublicList(ownerPubkey: _ownerA, listId: 'crew'),
      ).called(1);
    });

    test(
      'surfaces a failed read at once instead of retrying behind a spinner',
      () async {
        final repository = _MockPeopleListsRepository();
        when(
          () => repository.fetchPublicList(
            ownerPubkey: any(named: 'ownerPubkey'),
            listId: any(named: 'listId'),
          ),
        ).thenThrow(Exception('relay timed out'));
        final container = ProviderContainer(
          overrides: [
            peopleListsRepositoryProvider.overrideWithValue(repository),
          ],
        );
        addTearDown(container.dispose);
        final states = <AsyncValue<UserList?>>[];
        container.listen(
          publicPeopleListProvider(ownerPubkey: _ownerA, listId: 'crew'),
          (_, next) => states.add(next),
          fireImmediately: true,
        );

        await pumpEventQueue();

        // The state type, not `hasError`: a provider that is quietly retrying
        // is loading while carrying the error, which the screen renders as a
        // spinner rather than its retry view.
        expect(states.last, isA<AsyncError<UserList?>>());
        verify(
          () =>
              repository.fetchPublicList(ownerPubkey: _ownerA, listId: 'crew'),
        ).called(1);
      },
    );
  });

  group(publicCuratedListProvider, () {
    test(
      'fetches once and does not re-run when the lists state re-emits',
      () async {
        final mockService = _MockCuratedListService();
        when(
          () => mockService.fetchPublicList(
            authorPubkey: any(named: 'authorPubkey'),
            listId: any(named: 'listId'),
          ),
        ).thenAnswer((_) async => null);

        late _StubCuratedListsState notifier;
        final container = ProviderContainer(
          overrides: [
            curatedListsStateProvider.overrideWith(
              () => notifier = _StubCuratedListsState(mockService),
            ),
          ],
        );
        addTearDown(container.dispose);

        final provider = publicCuratedListProvider(
          authorPubkey: _ownerA,
          listId: 'my-vines',
        );
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);

        await container.read(provider.future);
        verify(
          () => mockService.fetchPublicList(
            authorPubkey: _ownerA,
            listId: 'my-vines',
          ),
        ).called(1);

        // Background relay sync and list add/remove fire
        // CuratedListService.notifyListeners, which re-emits the lists
        // state. The deep-link fetch must not re-run (and reset its screen
        // to loading) on those emissions.
        notifier.reEmit();
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        verifyNever(
          () => mockService.fetchPublicList(
            authorPubkey: _ownerA,
            listId: 'my-vines',
          ),
        );
      },
    );
  });
}

class _MockCuratedListService extends Mock implements CuratedListService {}

class _StubCuratedListsState extends CuratedListsState {
  _StubCuratedListsState(this._mockService);

  final CuratedListService? _mockService;

  @override
  CuratedListService? get service => _mockService;

  @override
  Future<List<CuratedList>> build() async => [];

  void reEmit() => state = const AsyncValue.data(<CuratedList>[]);
}

/// Collects everything that escapes [body] as an unhandled error — both
/// zone-level async errors and `FlutterError.onError` reports.
///
/// A disposed-Ref access surfaces this way rather than as a thrown exception
/// at the call site, so an `expect(..., isEmpty)` on the result is what makes
/// the lifecycle regression above visible.
Future<List<Object>> _captureUncaughtErrors(
  Future<void> Function() body,
) async {
  final errors = <Object>[];
  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    errors.add(details.exception);
  };

  try {
    await runZonedGuarded(body, (error, _) {
      errors.add(error);
    });
  } finally {
    FlutterError.onError = previousFlutterError;
  }

  return errors;
}
