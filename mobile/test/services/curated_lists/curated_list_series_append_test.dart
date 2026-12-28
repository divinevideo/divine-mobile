// ABOUTME: Verifies adding episodes to an owned series and arranging them:
// ABOUTME: relay acceptance, kept local changes, refusals, the lookup cache.

import 'dart:async';
import 'dart:convert';

import 'package:cache_sync/cache_sync.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:openvine/blocs/manage_series_episodes/manage_series_episodes_cubit.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../../helpers/committed_list_account.dart';
import '../../helpers/completed_owned_list_snapshot.dart';
import '../../helpers/curated_list_publish_stubs.dart';
import '../../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _InMemoryCacheDao implements CacheDao {
  final Map<String, String> store = {};

  @override
  Future<CacheEntry?> readEntry(String key) async {
    final payload = store[key];
    return payload == null
        ? null
        : CacheEntry(payload: payload, isStale: false);
  }

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {
    store[key] = payload;
  }

  @override
  Future<void> delete(String key) async => store.remove(key);

  @override
  Future<void> deletePrefix(String prefix) async =>
      store.removeWhere((key, _) => key.startsWith(prefix));

  @override
  Future<int> totalPayloadBytes() async =>
      store.values.fold<int>(0, (sum, v) => sum + v.length);

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

/// Can refuse the next write of the list cache that holds a coordinate.
class _Storage extends InMemorySharedPreferencesStore {
  _Storage() : super.empty();

  /// The relay read before an append also writes the cache, so a refusal
  /// keyed on the episode is the one that reaches the append's own save.
  String? rejectWriteHolding;

  /// Throws an [Error], not an [Exception], on that write instead.
  String? throwOnWriteHolding;

  @override
  Future<bool> setValue(String type, String key, Object value) async {
    bool holds(String? coordinate) =>
        coordinate != null &&
        key == 'flutter.${CuratedListService.listsStorageKey}' &&
        value is String &&
        value.contains(coordinate);
    if (holds(throwOnWriteHolding)) {
      throwOnWriteHolding = null;
      throw StateError('list cache write failed');
    }
    if (holds(rejectWriteHolding)) {
      rejectWriteHolding = null;
      return false;
    }
    return super.setValue(type, key, value);
  }
}

final String _owner = testPubkeyFromSeed(1);
final String _otherOwner = testPubkeyFromSeed(2);
final String _episode1 = '34236:$_owner:episode-1';
final String _episode2 = '34236:$_owner:episode-2';

void main() {
  group(CuratedListService, () {
    TestWidgetsFlutterBinding.ensureInitialized();

    late SharedPreferences prefs;
    late SharedPreferencesStorePlatform previousStorage;
    late _Storage storage;
    late _MockNostrClient client;
    late _MockAuthService auth;
    late LocalNostrSigner signer;
    late List<Event> sent;
    late List<Event> relayEvents;
    late List<String> forgotten;
    late ForgetCachedSeries forgetCachedSeries;

    Future<CuratedListService> buildService() async {
      await stubCommittedListAccount(auth: auth, preferences: prefs);
      final service = CuratedListService(
        nostrService: client,
        authService: auth,
        prefs: prefs,
        forgetCachedSeries: (coordinate) => forgetCachedSeries(coordinate),
      );
      addTearDown(service.dispose);
      return service;
    }

    void answerPublishes(PublishOutcome Function(Event event) outcome) {
      when(() => client.publishEventAwaitOk(any())).thenAnswer((i) async {
        final event = i.positionalArguments.single as Event;
        sent.add(event);
        final result = outcome(event);
        if (result.acceptedByAny) relayEvents.add(event);
        return result;
      });
    }

    void failCurrentVersionReads() {
      when(
        () => client.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          dTag: any(named: 'dTag'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
    }

    Future<List<CuratedList>> savedLists() async {
      final stored = await storage.getAll();
      final raw = stored['flutter.${CuratedListService.listsStorageKey}'];
      return (jsonDecode(raw as String? ?? '[]') as List)
          .map((row) => CuratedList.fromJson(row as Map<String, dynamic>))
          .toList();
    }

    Future<CuratedList> createSeries(CuratedListService service) async {
      final result = await service.createSeries('Road trip');
      return (result as SeriesCreated).series;
    }

    /// The series as an older build on another of the owner's devices
    /// published it, with the filler as its content, holding
    /// [episodes], one second after this device's newest revision. Unless
    /// [marked], that device made it an ordinary list.
    Future<Event> publishedElsewhere(
      CuratedList series,
      List<String> episodes, {
      bool marked = true,
    }) async {
      final revision = series.copyWith(
        videoEventIds: episodes,
        preservedTags: [
          for (final tag in series.preservedTags)
            if (marked || tag.first != 'series') tag,
        ],
      );
      final event = Event(
        _owner,
        30005,
        CuratedListConverter.toEventTags(revision),
        'Curated video list: ${series.name}',
        createdAt: sent.last.createdAt + 1,
      );
      await signer.signEvent(event);
      return event;
    }

    /// Answers one read of the account's lists after the other with [reads],
    /// repeating the last, each given what the relays hold by then.
    void answerListReads(
      List<Stream<Event> Function(Invocation, Iterable<Event>)> reads,
    ) {
      var read = 0;
      when(
        () => client.subscribe(
          any(),
          closeOnEose: true,
          onEose: any(named: 'onEose'),
        ),
      ).thenAnswer(
        (i) => reads[read < reads.length ? read++ : reads.length - 1](
          i,
          relayEvents,
        ),
      );
    }

    /// A read that ended before any relay had sent everything it holds.
    Stream<Event> cutShort(Invocation _, Iterable<Event> _) =>
        const Stream.empty();

    /// Nothing was read from relays or sent since the last clearInteractions.
    void verifyNoRelayWork() {
      verifyNever(
        () => client.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          dTag: any(named: 'dTag'),
          timeout: any(named: 'timeout'),
        ),
      );
      verifyNever(() => client.publishEvent(any()));
      verifyNever(() => client.publishEventAwaitOk(any()));
    }

    List<String> addressTags(Event event) => [
      for (final tag in event.tags)
        if (tag.first == 'a') tag[1],
    ];

    setUpAll(() => registerFallbackValue(<Filter>[]));

    setUp(() async {
      previousStorage = SharedPreferencesStorePlatform.instance;
      storage = _Storage();
      SharedPreferencesStorePlatform.instance = storage;
      SharedPreferences.resetStatic();
      prefs = await SharedPreferences.getInstance();
      client = _MockNostrClient();
      auth = _MockAuthService();
      signer = LocalNostrSigner('1'.padLeft(64, '0'));
      sent = [];
      relayEvents = [];
      forgotten = [];
      forgetCachedSeries = (coordinate) async => forgotten.add(coordinate);
      when(() => auth.isAuthenticated).thenReturn(true);
      when(() => auth.currentPublicKeyHex).thenReturn(_owner);
      stubListPublishing(client: client, auth: auth, pubkey: _owner);
      stubAuthoritativeListRead(client, events: () => relayEvents);
      when(
        () => auth.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((i) async {
        final event = Event(
          _owner,
          i.namedArguments[#kind] as int,
          [
            ...i.namedArguments[#tags] as List<List<String>>,
            Nip89ClientTag.tag,
          ],
          i.namedArguments[#content] as String,
          createdAt: i.namedArguments[#createdAt] as int?,
        );
        await signer.signEvent(event);
        return event;
      });
      answerPublishes(acceptedOutcome);
    });

    tearDown(() {
      SharedPreferences.resetStatic();
      SharedPreferencesStorePlatform.instance = previousStorage;
    });

    Future<(CuratedListService, CuratedList)> seriesOf(
      List<String> episodes,
    ) async {
      final service = await buildService();
      final series = await createSeries(service);
      await service.appendAllToSeries(series.authorScopedId, episodes);
      sent.clear();
      forgotten.clear();
      return (service, series);
    }

    PublishOutcome blocked(Event event) => PublishOutcome(
      eventId: event.id,
      acceptedBy: const [],
      rejectedBy: const {'wss://relay.test': 'blocked: list unavailable'},
      noResponseFrom: const [],
    );

    PublishOutcome noReply(Event event) => PublishOutcome(
      eventId: event.id,
      acceptedBy: const [],
      rejectedBy: const {},
      noResponseFrom: const ['wss://relay.test'],
    );

    group('relay refusals', () {
      test(
        'a blocked append fails and stays off the retry queue after a refresh',
        () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(blocked);
          sent.clear();

          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesAppendFailed>().having(
              (result) => result.relayBlocked,
              'relayBlocked',
              isTrue,
            ),
          );
          expect(sent, hasLength(1));
          final stored = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(stored.localEditDraft?.desired.seriesEpisodes, [_episode1]);
          expect(stored.localEditDraft?.canReplay, isFalse);
          expect(stored.pendingRepublish, isFalse);
          expect(stored.hasRelayConflict, isTrue);

          answerPublishes(acceptedOutcome);
          answerListReads([completedOwnedListSnapshot]);
          await service.fetchUserListsFromRelays(force: true);
          expect(await service.retryListSync(series.id), isFalse);
          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesAppendFailed>().having(
              (result) => result.relayBlocked,
              'relayBlocked',
              isTrue,
            ),
          );
          expect(sent, hasLength(1));
        },
      );

      test(
        'a blocked reorder does not report the local order as saved',
        () async {
          final (service, series) = await seriesOf([_episode1, _episode2]);
          answerPublishes(blocked);
          final saved = await service.arrangeSeries(
            series.authorScopedId,
            before: [_episode1, _episode2],
            after: [_episode2, _episode1],
          );
          expect(saved, isFalse);
          final stored = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(stored.localEditDraft?.canReplay, isFalse);
          expect(stored.pendingRepublish, isFalse);
        },
      );

      test(
        'a blocked edit keeps the text for recovery without auto-publishing',
        () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(blocked);
          expect(
            await service.updateList(listId: series.id, name: 'New title'),
            isFalse,
          );
          final stored = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(stored.localEditDraft?.desired.name, 'New title');
          expect(stored.localEditDraft?.canReplay, isFalse);
          expect(stored.pendingRepublish, isFalse);
        },
      );

      test(
        'a rate limit reports failure but leaves a retryable draft',
        () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(
            (event) => PublishOutcome(
              eventId: event.id,
              acceptedBy: const [],
              rejectedBy: const {'wss://relay.test': 'rate-limited: slow down'},
              noResponseFrom: const [],
            ),
          );
          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesAppendFailed>(),
          );
          expect(
            service.getListById(series.id)?.localEditDraft?.canReplay,
            isTrue,
          );
          answerPublishes(acceptedOutcome);
          expect(await service.retryListSync(series.id), isTrue);
        },
      );

      test(
        'an acceptance still wins over a refusal from another relay',
        () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(
            (event) => PublishOutcome(
              eventId: event.id,
              acceptedBy: const ['wss://other.test'],
              rejectedBy: const {
                'wss://relay.test': 'blocked: list unavailable',
              },
              noResponseFrom: const [],
            ),
          );
          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesEpisodeAppended>(),
          );
          expect(service.getListById(series.id)?.needsSync, isFalse);
        },
      );

      test(
        'a blocked reply with an unanswered relay keeps the draft replayable',
        () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(
            (event) => PublishOutcome(
              eventId: event.id,
              acceptedBy: const [],
              rejectedBy: const {
                'wss://secondary.test': 'blocked: not on whitelist',
              },
              noResponseFrom: const ['wss://relay.test'],
            ),
          );

          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesEpisodeAppendedLocally>(),
          );
          final stored = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(stored.localEditDraft?.relayBlocked, isFalse);
          expect(stored.localEditDraft?.canReplay, isTrue);
          expect(stored.hasRelayConflict, isFalse);

          answerPublishes(acceptedOutcome);
          expect(await service.retryListSync(series.id), isTrue);
        },
      );

      test(
        'a blocked reply alongside a rate limit fails without locking the draft',
        () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(
            (event) => PublishOutcome(
              eventId: event.id,
              acceptedBy: const [],
              rejectedBy: const {
                'wss://secondary.test': 'blocked: not on whitelist',
                'wss://relay.test': 'rate-limited: slow down',
              },
              noResponseFrom: const [],
            ),
          );

          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesAppendFailed>().having(
              (result) => result.relayBlocked,
              'relayBlocked',
              isFalse,
            ),
          );
          final stored = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(stored.localEditDraft?.relayBlocked, isFalse);
          expect(stored.localEditDraft?.canReplay, isTrue);
          expect(stored.hasRelayConflict, isFalse);

          answerPublishes(acceptedOutcome);
          expect(await service.retryListSync(series.id), isTrue);
        },
      );

      test(
        'discardLocalEditsAndAdoptRelay restores the published baseline when '
        'a banned address returns no relay events and does not auto-republish',
        () async {
          final service = await buildService();
          final series = await createSeries(service);
          expect(series.nostrEventId, isNotNull);
          answerPublishes(blocked);
          sent.clear();

          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesAppendFailed>().having(
              (result) => result.relayBlocked,
              'relayBlocked',
              isTrue,
            ),
          );
          expect(sent, hasLength(1));

          // Moderation address ban hides stored revisions on REQ, so the read
          // completes normally with zero events.
          relayEvents.clear();
          answerListReads([completedOwnedListSnapshot]);
          expect(
            await service.discardLocalEditsAndAdoptRelay(series.id),
            isTrue,
          );

          final recovered = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(recovered.nostrEventId, series.nostrEventId);
          expect(recovered.seriesEpisodes, isEmpty);
          expect(recovered.localEditDraft, isNull);
          expect(recovered.hasRelayConflict, isFalse);
          expect(recovered.pendingRepublish, isFalse);
          expect(recovered.needsSync, isFalse);

          // Restoring the baseline must not trigger an automatic republish.
          sent.clear();
          answerPublishes(acceptedOutcome);
          answerListReads([completedOwnedListSnapshot]);
          await service.fetchUserListsFromRelays(force: true);
          expect(sent, isEmpty);
        },
      );
    });

    group('refreshSeriesMoveSource', () {
      test('loads an uncached source series before the move', () async {
        final service = await buildService();
        final target = await createSeries(service);
        final source = target.copyWith(id: 'old-show');
        relayEvents.add(await publishedElsewhere(source, [_episode1]));
        sent.clear();

        expect(service.getListById(source.authorScopedId), isNull);
        expect(
          await service.refreshSeriesMoveSource(source.authorScopedId),
          isTrue,
        );

        expect(
          service.getListById(source.authorScopedId)?.seriesEpisodes,
          equals([_episode1]),
        );
        expect(sent, isEmpty);
      });

      test(
        'distinguishes an absent source from an incomplete relay read',
        () async {
          final service = await buildService();

          expect(await service.refreshSeriesMoveSource('$_owner:gone'), isTrue);
          failCurrentVersionReads();
          expect(
            await service.refreshSeriesMoveSource('$_owner:unknown'),
            isFalse,
          );
        },
      );

      test('resolves a source deleted here that a relay still sends', () async {
        final service = await buildService();
        final source = await createSeries(service);
        expect(await service.deleteOwnedList(source.authorScopedId), isTrue);
        relayEvents = [
          await publishedElsewhere(source, [_episode1]),
        ];

        expect(
          await service.refreshSeriesMoveSource(source.authorScopedId),
          isTrue,
        );

        expect(service.getListById(source.authorScopedId), isNull);
      });
    });

    group('refreshSeriesForEpisodes', () {
      test('accepts an owned public series without sending anything', () async {
        final service = await buildService();
        final series = await createSeries(service);
        sent.clear();

        expect(
          await service.refreshSeriesForEpisodes(series.authorScopedId),
          isTrue,
        );
        expect(sent, isEmpty);
      });

      test('refuses a series another device stopped marking as one', () async {
        final service = await buildService();
        final series = await createSeries(service);
        relayEvents.add(
          await publishedElsewhere(series, const [], marked: false),
        );

        expect(
          await service.refreshSeriesForEpisodes(series.authorScopedId),
          isFalse,
        );
      });

      test('refuses a series whose current version cannot be read', () async {
        final service = await buildService();
        final series = await createSeries(service);
        failCurrentVersionReads();

        expect(
          await service.refreshSeriesForEpisodes(series.authorScopedId),
          isFalse,
        );
      });

      test('refuses a series waiting to become private', () async {
        final service = await buildService();
        final series = await createSeries(service);
        failCurrentVersionReads();
        await service.updateList(listId: series.id, isPublic: false);
        stubAuthoritativeListRead(client, events: () => relayEvents);
        final waiting = service.getListById(series.authorScopedId);
        expect(waiting?.isPublic, isTrue);
        expect(waiting?.hasPendingPermissionDraft, isTrue);

        expect(
          await service.refreshSeriesForEpisodes(series.authorScopedId),
          isFalse,
        );
      });

      test('refuses a private series', () async {
        final service = await buildService();
        final series = await createSeries(service);
        expect(
          await service.updateList(listId: series.id, isPublic: false),
          isTrue,
        );

        expect(
          await service.refreshSeriesForEpisodes(series.authorScopedId),
          isFalse,
        );
      });
    });

    group('chosen cover', () {
      const coverImage = 'https://media.example/episode-2.jpg';

      List<List<String>> coverTags(Event event) => [
        for (final tag in event.tags)
          if (tag.first == 'image' || tag.first == 'thumbnail') tag,
      ];

      /// A series holding both episodes, covered by the second one, with an
      /// image saved for it as this app did before it stopped publishing one.
      Future<CuratedList> coveredSeries(CuratedListService service) async {
        final series = await createSeries(service);
        await service.appendAllToSeries(series.id, [_episode1, _episode2]);
        final result = await service.updateListWithResult(
          listId: series.authorScopedId,
          imageUrl: coverImage,
          thumbnailEventId: _episode2,
        );
        expect(result.succeeded, isTrue);
        // Clients that read only the image would show it without the
        // episode's warnings.
        expect(
          coverTags(sent.last),
          equals([
            ['thumbnail', _episode2],
          ]),
        );
        return series;
      }

      test('is dropped when its episode leaves the series, and only '
          'then', () async {
        final service = await buildService();
        final series = await coveredSeries(service);

        await service.removeEpisodeFromSeries(
          series.authorScopedId,
          _episode1,
        );
        expect(coverTags(sent.last), hasLength(1));

        await service.removeEpisodeFromSeries(
          series.authorScopedId,
          _episode2,
        );

        expect(addressTags(sent.last), isEmpty);
        expect(coverTags(sent.last), isEmpty);
        final saved = (await savedLists()).singleWhere(
          (list) => list.id == series.id,
        );
        expect(saved.thumbnailEventId, isNull);
        expect(saved.imageUrl, isNull);
      });

      test('drops an image saved before when an empty one is saved', () async {
        final service = await buildService();
        final series = await coveredSeries(service);

        final result = await service.updateListWithResult(
          listId: series.authorScopedId,
          imageUrl: '',
          thumbnailEventId: _episode1,
        );

        expect(result.succeeded, isTrue);
        expect(
          coverTags(sent.last),
          equals([
            ['thumbnail', _episode1],
          ]),
        );
        final saved = (await savedLists()).singleWhere(
          (list) => list.id == series.id,
        );
        expect(saved.thumbnailEventId, equals(_episode1));
        expect(saved.imageUrl, isNull);
      });

      test('is dropped, image included, when the series turns '
          'private', () async {
        final service = await buildService();
        final series = await coveredSeries(service);

        CuratedList? savedBeforeAcceptance;
        final result = await service.updateListWithResult(
          listId: series.authorScopedId,
          isPublic: false,
          onLocalSaved: () => savedBeforeAcceptance = service.getListById(
            series.authorScopedId,
          ),
        );

        expect(result.succeeded, isTrue);
        // Dropped from the start, not only once a relay's copy is read back.
        expect(savedBeforeAcceptance, isNotNull);
        expect(savedBeforeAcceptance?.thumbnailEventId, isNull);
        expect(savedBeforeAcceptance?.imageUrl, isNull);
        expect(addressTags(sent.last), isEmpty);
        expect(coverTags(sent.last), isEmpty);
        final saved = (await savedLists()).singleWhere(
          (list) => list.id == series.id,
        );
        expect(saved.isPublic, isFalse);
        expect(saved.thumbnailEventId, isNull);
        expect(saved.imageUrl, isNull);
        expect(saved.seriesEpisodes, equals([_episode1, _episode2]));
      });
    });

    group('removeEpisodeFromSeries', () {
      test(
        'removes successive episodes while the relay serves the old revision',
        () async {
          final service = await buildService();
          final series = await createSeries(service);
          await service.appendAllToSeries(series.id, [_episode1, _episode2]);
          sent.clear();
          when(() => client.publishEventAwaitOk(any())).thenAnswer((i) async {
            final event = i.positionalArguments.single as Event;
            sent.add(event);
            // The relay accepted the write but still reads the original series.
            return acceptedOutcome(event);
          });

          expect(
            await service.removeEpisodeFromSeries(
              series.authorScopedId,
              _episode1,
            ),
            isTrue,
          );
          expect(
            await service.removeEpisodeFromSeries(
              series.authorScopedId,
              _episode2,
            ),
            isTrue,
          );

          expect(sent.map(addressTags), [
            [_episode2],
            <String>[],
          ]);
          final list = service.getListById(series.authorScopedId)!;
          expect(list.seriesEpisodes, isEmpty);
          expect(list.needsSync, isFalse);
          expect(list.hasRelayConflict, isFalse);
        },
      );

      test('takes the episode out once a relay accepts it', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendAllToSeries(series.id, [_episode1, _episode2]);
        forgotten.clear();

        expect(
          await service.removeEpisodeFromSeries(
            series.authorScopedId,
            _episode1,
          ),
          isTrue,
        );
        expect(addressTags(sent.last), equals([_episode2]));
        // A cached copy would still count the episode that left.
        expect(forgotten, equals(['30005:$_owner:${series.id}']));
      });

      test('keeps the video in a list another device stopped marking as a '
          'series', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendToSeries(series.id, _episode1);
        relayEvents.add(
          await publishedElsewhere(series, [_episode1], marked: false),
        );
        sent.clear();

        expect(
          await service.removeEpisodeFromSeries(
            series.authorScopedId,
            _episode1,
          ),
          isTrue,
        );

        expect(sent, isEmpty);
        final list = service.getListById(series.authorScopedId);
        expect(list?.isSeries, isFalse);
        expect(list?.videoEventIds, equals([_episode1]));
      });

      test('forgets the cached series when this device already holds it as '
          'an ordinary list', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendToSeries(series.id, _episode1);
        relayEvents.add(
          await publishedElsewhere(series, [_episode1], marked: false),
        );
        await service.removeEpisodeFromSeries(
          series.authorScopedId,
          _episode1,
        );
        expect(service.getListById(series.authorScopedId)?.isSeries, isFalse);
        sent.clear();
        forgotten.clear();

        expect(
          await service.removeEpisodeFromSeries(
            series.authorScopedId,
            _episode1,
          ),
          isTrue,
        );

        expect(sent, isEmpty);
        expect(forgotten, equals(['30005:$_owner:${series.id}']));
      });

      test('queues nothing when no relay accepts the removal', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendToSeries(series.id, _episode1);
        final before = service.getListById(series.authorScopedId);
        forgotten.clear();
        answerPublishes(rejectedOutcome);

        expect(
          await service.removeEpisodeFromSeries(
            series.authorScopedId,
            _episode1,
          ),
          isFalse,
        );

        expect(forgotten, isEmpty);
        expect(service.getListById(series.authorScopedId), equals(before));
        final saved = (await savedLists()).singleWhere(
          (list) => list.id == series.id,
        );
        expect(saved.localEditDraft, isNull);
        expect(saved.pendingRepublish, isFalse);

        // Another device makes it an ordinary list, which keeps its video.
        answerPublishes(acceptedOutcome);
        relayEvents.add(
          await publishedElsewhere(series, [_episode1], marked: false),
        );
        sent.clear();
        await service.retryListSync(series.authorScopedId);

        expect(
          sent.map(addressTags),
          everyElement(contains(_episode1)),
        );
        expect(
          service.getListById(series.authorScopedId)?.videoEventIds,
          equals([_episode1]),
        );
      });

      test('saves nothing until a relay accepts the removal', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendAllToSeries(series.id, [_episode1, _episode2]);
        final savedWhileSending = <CuratedList>[];
        when(() => client.publishEventAwaitOk(any())).thenAnswer((i) async {
          savedWhileSending.addAll(await savedLists());
          final event = i.positionalArguments.single as Event;
          relayEvents.add(event);
          return acceptedOutcome(event);
        });

        expect(
          await service.removeEpisodeFromSeries(
            series.authorScopedId,
            _episode1,
          ),
          isTrue,
        );

        final whileSending = savedWhileSending.singleWhere(
          (list) => list.id == series.id,
        );
        expect(whileSending.videoEventIds, equals([_episode1, _episode2]));
        expect(whileSending.needsSync, isFalse);
        final after = (await savedLists()).singleWhere(
          (list) => list.id == series.id,
        );
        expect(after.videoEventIds, equals([_episode2]));
        expect(after.nostrEventId, equals(relayEvents.last.id));
        expect(after.needsSync, isFalse);
      });

      test('succeeds when a concurrent read observes the removal before it is '
          'confirmed', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendAllToSeries(series.id, [_episode1, _episode2]);
        final beforeEventId = service
            .getListById(series.authorScopedId)
            ?.nostrEventId;
        when(
          () => client.subscribe(
            any(),
            closeOnEose: any(named: 'closeOnEose'),
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((_) => Stream.fromIterable([relayEvents.last]));
        forgotten.clear();
        String? storedWhileSending;
        Future<void>? concurrentSync;
        when(() => client.publishEventAwaitOk(any())).thenAnswer((i) async {
          final event = i.positionalArguments.single as Event;
          relayEvents.add(event);
          concurrentSync = service.fetchUserListsFromRelays(force: true);
          await pumpEventQueue();
          storedWhileSending = service
              .getListById(series.authorScopedId)
              ?.nostrEventId;
          return acceptedOutcome(event);
        });

        expect(
          await service.removeEpisodeFromSeries(
            series.authorScopedId,
            _episode1,
          ),
          isTrue,
        );
        await concurrentSync;
        expect(storedWhileSending, equals(beforeEventId));
        expect(forgotten, equals(['30005:$_owner:${series.id}']));
        final list = service.getListById(series.authorScopedId);
        expect(list?.nostrEventId, equals(relayEvents.last.id));
        expect(list?.videoEventIds, equals([_episode2]));
        expect(list?.needsSync, isFalse);
      });

      test('queues nothing when the series cannot be read', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendToSeries(series.id, _episode1);
        failCurrentVersionReads();

        expect(
          await service.removeEpisodeFromSeries(
            series.authorScopedId,
            _episode1,
          ),
          isFalse,
        );

        // A queued removal would also run on a list that stopped being a
        // series meanwhile.
        final list = service.getListById(series.authorScopedId);
        expect(list?.localEditDraft, isNull);
        expect(list?.seriesEpisodes, equals([_episode1]));
      });
    });

    group('removeVideoFromList', () {
      test('forgets the cached series the episode left', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendAllToSeries(series.id, [_episode1, _episode2]);
        forgotten.clear();

        expect(await service.removeVideoFromList(series.id, _episode1), isTrue);

        expect(forgotten, equals(['30005:$_owner:${series.id}']));
      });

      test('forgets it when the removal is saved to send later', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendAllToSeries(series.id, [_episode1, _episode2]);
        failCurrentVersionReads();
        forgotten.clear();

        expect(
          await service.removeVideoFromList(series.id, _episode1),
          isFalse,
        );

        expect(
          service.getListById(series.id)?.videoEventIds,
          equals([_episode2]),
        );
        expect(forgotten, equals(['30005:$_owner:${series.id}']));
      });

      for (final removedElsewhere in [false, true]) {
        test(
          'forgets the series after syncing a queued removal '
          '(already removed on another device: $removedElsewhere)',
          () async {
            final service = await buildService();
            final series = await createSeries(service);
            await service.appendAllToSeries(series.id, [_episode1, _episode2]);
            failCurrentVersionReads();
            expect(
              await service.removeVideoFromList(series.id, _episode1),
              isFalse,
            );
            // A lookup can have cached the still-published revision in the
            // meantime.
            forgotten.clear();
            if (removedElsewhere) {
              relayEvents.add(await publishedElsewhere(series, [_episode2]));
            }
            stubAuthoritativeListRead(client, events: () => relayEvents);

            expect(await service.retryListSync(series.id), isTrue);

            expect(addressTags(sent.last), [_episode2]);
            expect(forgotten.toSet(), equals({'30005:$_owner:${series.id}'}));
          },
        );
      }

      group('when a queued removal is sent later', () {
        late CuratedListRepository lookups;

        Future<CuratedListService> queueRemoval() async {
          await CacheSync.init(dao: _InMemoryCacheDao());
          lookups = CuratedListRepository(
            nostrClient: client,
            funnelcakeApiClient: _MockFunnelcakeApiClient(),
          );
          forgetCachedSeries = lookups.forgetSeries;
          when(
            () => client.queryEvents(any(), timeout: any(named: 'timeout')),
          ).thenAnswer((_) async => relayEvents);
          final service = await buildService();
          final series = await createSeries(service);
          await service.appendAllToSeries(series.id, [_episode1, _episode2]);
          failCurrentVersionReads();
          expect(
            await service.removeVideoFromList(series.id, _episode1),
            isFalse,
          );
          // Opening the video now caches the revision relays still hold.
          expect(
            (await lookups.fetchSeriesContaining(
              seriesCoordinate: '30005:$_owner:${series.id}',
              episodeCoordinate: _episode1,
            ))?.seriesEpisodes,
            equals([_episode1, _episode2]),
          );
          stubAuthoritativeListRead(client, events: () => relayEvents);
          return service;
        }

        Future<void> expectEpisodeGone(CuratedList series) async {
          expect(
            await lookups.fetchSeriesContaining(
              seriesCoordinate: '30005:$_owner:${series.id}',
              episodeCoordinate: _episode1,
            ),
            isNull,
          );
        }

        for (final ordinaryNow in [false, true]) {
          group('(made an ordinary list elsewhere: $ordinaryNow)', () {
            late CuratedListService service;
            late CuratedList series;

            setUp(() async {
              service = await queueRemoval();
              series = service.lists.singleWhere((list) => list.isSeries);
              if (ordinaryNow) {
                relayEvents.add(
                  await publishedElsewhere(
                    series,
                    [_episode1, _episode2],
                    marked: false,
                  ),
                );
              }
            });

            test('a retry forgets the series cached meanwhile', () async {
              expect(await service.retryListSync(series.id), isTrue);

              expect(addressTags(sent.last), equals([_episode2]));
              await expectEpisodeGone(series);
            });

            test('the automatic backup forgets it', () async {
              when(
                () => client.subscribe(
                  any(),
                  onEose: any(named: 'onEose'),
                  closeOnEose: any(named: 'closeOnEose'),
                ),
              ).thenAnswer((i) => completedOwnedListSnapshot(i, relayEvents));

              await service.fetchUserListsFromRelays(force: true);

              expect(addressTags(sent.last), equals([_episode2]));
              await expectEpisodeGone(series);
            });

            test('another edit that carries the removal forgets it', () async {
              expect(
                await service.updateList(listId: series.id, name: 'Coast days'),
                isTrue,
              );

              expect(addressTags(sent.last), equals([_episode2]));
              await expectEpisodeGone(series);
            });
          });
        }

        test('discarding it for a revision published elsewhere forgets the '
            'series cached meanwhile', () async {
          final service = await queueRemoval();
          final series = service.lists.singleWhere((list) => list.isSeries);
          relayEvents.add(await publishedElsewhere(series, [_episode2]));

          expect(
            await service.discardLocalEditsAndAdoptRelay(series.id),
            isTrue,
          );

          await expectEpisodeGone(series);
        });
      });

      test('forgets nothing for an ordinary list', () async {
        final service = await buildService();
        final list = await service.createList(name: 'Favorites');
        await service.addVideoToList(list!.id, _episode1);
        forgotten.clear();

        expect(await service.removeVideoFromList(list.id, _episode1), isTrue);

        expect(forgotten, isEmpty);
      });
    });

    group('arrangeSeries', () {
      final episode3 = '34236:$_owner:episode-3';

      test('sends a new order and a removal in one revision', () async {
        final (service, series) = await seriesOf([
          _episode1,
          _episode2,
          episode3,
        ]);

        final saved = await service.arrangeSeries(
          series.authorScopedId,
          before: [_episode1, _episode2, episode3],
          after: [episode3, _episode1],
        );

        expect(saved, isTrue);
        expect(addressTags(sent.single), equals([episode3, _episode1]));
        final current = service.getListById(series.authorScopedId)!;
        expect(current.seriesEpisodes, equals([episode3, _episode1]));
        expect(current.isSeries, isTrue);
        expect(current.localEditDraft, isNull);
      });

      test('keeps an episode another device added meanwhile, last', () async {
        final (service, series) = await seriesOf([_episode1, _episode2]);
        final current = service.getListById(series.authorScopedId)!;
        final elsewhere = Event(
          _owner,
          30005,
          CuratedListConverter.toEventTags(
            current.copyWith(
              videoEventIds: [_episode1, _episode2, episode3],
            ),
          ),
          'Curated video list: ${series.name}',
          createdAt: relayEvents.last.createdAt + 1,
        );
        await signer.signEvent(elsewhere);
        relayEvents.add(elsewhere);

        final saved = await service.arrangeSeries(
          series.authorScopedId,
          before: [_episode1, _episode2],
          after: [_episode2, _episode1],
        );

        expect(saved, isTrue);
        expect(
          addressTags(sent.single),
          equals([_episode2, _episode1, episode3]),
        );
      });

      test(
        'removes older versions first seen in the fresh relay revision',
        () async {
          final service = await buildService();
          final series = await createSeries(service);
          await service.appendAllToSeries(series.id, [_episode1, _episode2]);
          final older = 'a' * 64;
          final unrelated = 'c' * 64;
          final reads = <List<String>>[];
          final editor = ManageSeriesEpisodesCubit(
            service: service,
            seriesId: series.authorScopedId,
            resolveVideoAddresses: (ids) async {
              reads.add(ids);
              return {older: _episode1, unrelated: _episode2};
            },
          )..remove(_episode1);
          addTearDown(editor.close);
          relayEvents.add(
            await publishedElsewhere(series, [
              _episode1,
              older,
              _episode2,
              unrelated,
            ]),
          );

          sent.clear();
          await editor.save(const []);

          expect(editor.state.status, ManageSeriesEpisodesStatus.success);
          expect(reads, [
            [older, unrelated],
          ]);
          expect(addressTags(sent.single), [_episode2]);
          expect(
            sent.single.tags
                .where((tag) => tag.first == 'e')
                .map((tag) => tag[1]),
            [unrelated],
          );
          expect(service.getListById(series.authorScopedId)?.videoEventIds, [
            _episode2,
            unrelated,
          ]);
        },
      );

      test(
        'does not write after an account change during alias lookup',
        () async {
          final (service, series) = await seriesOf([_episode1, _episode2]);
          final started = Completer<void>();
          final aliases = Completer<Set<String>>();
          final save = service.arrangeSeries(
            series.authorScopedId,
            before: [_episode1, _episode2],
            after: [_episode2],
            resolveRemovedAliases: (_) {
              started.complete();
              return aliases.future;
            },
          );

          await started.future;
          when(() => auth.currentPublicKeyHex).thenReturn(_otherOwner);
          aliases.complete({});

          expect(await save, isFalse);
          expect(sent, isEmpty);
          expect(forgotten, isEmpty);
        },
      );

      test('keeps the order to send later when no relay answers', () async {
        final (service, series) = await seriesOf([_episode1, _episode2]);
        answerPublishes(noReply);

        final saved = await service.arrangeSeries(
          series.authorScopedId,
          before: [_episode1, _episode2],
          after: [_episode2, _episode1],
        );

        expect(saved, isTrue);
        final stored = (await savedLists()).singleWhere(
          (list) => list.id == series.id,
        );
        expect(stored.seriesEpisodes, equals([_episode2, _episode1]));
        expect(stored.localEditDraft, isNotNull);
        expect(forgotten, equals(['30005:$_owner:${series.id}']));
      });

      test(
        'keeps a durable draft when sending it throws',
        () async {
          final (service, series) = await seriesOf([_episode1, _episode2]);
          answerPublishes((_) => throw StateError('publish failed'));

          final saved = await service.arrangeSeries(
            series.authorScopedId,
            before: [_episode1, _episode2],
            after: [_episode2, _episode1],
          );

          expect(saved, isTrue);
          expect(sent, hasLength(1));
          final stored = (await savedLists()).singleWhere(
            (row) => row.id == series.id,
          );
          expect(stored.seriesEpisodes, [_episode2, _episode1]);
          expect(stored.localEditDraft, isNotNull);
        },
      );

      test('reports a save that throws as not saved', () async {
        final (service, series) = await seriesOf([_episode1, _episode2]);
        storage.throwOnWriteHolding = '"$_episode2","$_episode1"';

        final saved = await service.arrangeSeries(
          series.authorScopedId,
          before: [_episode1, _episode2],
          after: [_episode2, _episode1],
        );

        expect(saved, isFalse);
        final restored = service.getListById(series.authorScopedId)!;
        expect(restored.seriesEpisodes, [_episode1, _episode2]);
        expect(restored.localEditDraft, isNull);
        await service.fetchUserListsFromRelays(force: true);
        expect(service.getListById(series.authorScopedId)!.seriesEpisodes, [
          _episode1,
          _episode2,
        ]);
        expect(sent, isEmpty);
      });

      test('stores the order on an offline retry after a save that '
          'threw', () async {
        final (service, series) = await seriesOf([_episode1, _episode2]);
        storage.throwOnWriteHolding = '"$_episode2","$_episode1"';
        Future<bool> save() => service.arrangeSeries(
          series.authorScopedId,
          before: [_episode1, _episode2],
          after: [_episode2, _episode1],
        );
        Future<List<String>> stored() async => (await savedLists())
            .singleWhere((list) => list.id == series.id)
            .seriesEpisodes;
        expect(await save(), isFalse);
        expect(await stored(), equals([_episode1, _episode2]));
        failCurrentVersionReads();

        expect(await save(), isTrue);

        expect(await stored(), equals([_episode2, _episode1]));
        expect(sent, isEmpty);
      });

      test('sends nothing when the series is already arranged so', () async {
        final (service, series) = await seriesOf([_episode1, _episode2]);

        final saved = await service.arrangeSeries(
          series.authorScopedId,
          before: [_episode2, _episode1],
          after: [_episode1, _episode2],
        );

        expect(saved, isTrue);
        expect(sent, isEmpty);
      });

      test(
        'refuses a list another device stopped marking as a series',
        () async {
          final (service, series) = await seriesOf([_episode1, _episode2]);
          final current = service.getListById(series.authorScopedId)!;
          final ordinary = Event(
            _owner,
            30005,
            CuratedListConverter.toEventTags(
              current.copyWith(preservedTags: const []),
            ),
            'Curated video list: ${series.name}',
            createdAt: relayEvents.last.createdAt + 1,
          );
          await signer.signEvent(ordinary);
          relayEvents.add(ordinary);

          final saved = await service.arrangeSeries(
            series.authorScopedId,
            before: [_episode1, _episode2],
            after: [_episode2, _episode1],
          );

          expect(saved, isFalse);
          expect(sent, isEmpty);
        },
      );
    });

    group('deleteOwnedList', () {
      test('forgets the cached series and remembers the deletion', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendToSeries(series.id, _episode1);
        expect(service.wasListDeleted(series.authorScopedId), isFalse);
        forgotten.clear();

        expect(await service.deleteOwnedList(series.authorScopedId), isTrue);

        expect(service.getListById(series.authorScopedId), isNull);
        expect(service.wasListDeleted(series.authorScopedId), isTrue);
        expect(forgotten, equals(['30005:$_owner:${series.id}']));
      });

      test('forgets nothing when no relay accepts the deletion', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendToSeries(series.id, _episode1);
        forgotten.clear();
        answerPublishes(rejectedOutcome);

        expect(await service.deleteOwnedList(series.authorScopedId), isFalse);

        expect(service.getListById(series.authorScopedId), isNotNull);
        expect(service.wasListDeleted(series.authorScopedId), isFalse);
        expect(forgotten, isEmpty);
      });
    });

    group('appendAllToSeries', () {
      test('appends every episode in order, in one revision', () async {
        final service = await buildService();
        final series = await createSeries(service);
        sent.clear();

        final result = await service.appendAllToSeries(series.id, [
          _episode2,
          _episode1,
        ]);

        expect(result, isA<SeriesEpisodeAppended>());
        expect(sent, hasLength(1));
        expect(
          service.getListById(series.id)!.videoEventIds,
          equals([_episode2, _episode1]),
        );
      });

      test('keeps the place of an episode the series holds', () async {
        final service = await buildService();
        final series = await createSeries(service);
        await service.appendToSeries(series.id, _episode1);

        await service.appendAllToSeries(series.id, [_episode2, _episode1]);

        expect(
          service.getListById(series.id)!.videoEventIds,
          equals([_episode1, _episode2]),
        );
      });

      for (final (name, episodes) in [
        ('no episode', <String>[]),
        (
          "a batch holding someone else's video",
          [_episode1, '34236:$_otherOwner:clip'],
        ),
      ]) {
        test('refuses $name', () async {
          final service = await buildService();
          final series = await createSeries(service);
          sent.clear();

          expect(
            await service.appendAllToSeries(series.id, episodes),
            isA<SeriesAppendInvalidEpisode>(),
          );

          expect(sent, isEmpty);
          expect(service.getListById(series.id)!.videoEventIds, isEmpty);
        });
      }
    });

    group('appendToSeries', () {
      group('when a relay accepts the series', () {
        test('appends the episode last and publishes the series', () async {
          final service = await buildService();
          final series = await createSeries(service);

          final result = await service.appendToSeries(series.id, _episode1);

          final appended = (result as SeriesEpisodeAppended).series;
          expect(appended.seriesEpisodes, equals([_episode1]));
          expect(appended.pendingRepublish, isFalse);
          expect(appended.nostrEventId, equals(sent.last.id));
          expect(sent, hasLength(2));
          expect(sent.last.kind, equals(30005));
          expect(sent.last.dTagValue, equals(series.id));
          expect(addressTags(sent.last), equals([_episode1]));
          expect(
            CuratedListConverter.fromEvent(sent.last)!.isSeries,
            isTrue,
          );
          expect(await savedLists(), contains(appended));
        });

        test('keeps the episodes in the order they were appended', () async {
          final service = await buildService();
          final series = await createSeries(service);

          await service.appendToSeries(series.id, _episode1);
          final result = await service.appendToSeries(
            series.authorScopedId,
            _episode2,
          );

          expect(
            (result as SeriesEpisodeAppended).series.seriesEpisodes,
            equals([_episode1, _episode2]),
          );
          expect(addressTags(sent.last), equals([_episode1, _episode2]));
        });

        test('keeps an episode another device appended first', () async {
          final service = await buildService();
          final series = await createSeries(service);
          relayEvents.add(await publishedElsewhere(series, [_episode2]));

          final result = await service.appendToSeries(series.id, _episode1);

          expect(
            (result as SeriesEpisodeAppended).series.seriesEpisodes,
            equals([_episode2, _episode1]),
          );
          expect(addressTags(sent.last), equals([_episode2, _episode1]));
        });

        test('forgets the cached series lookup before it completes', () async {
          final forgetting = Completer<void>();
          forgetCachedSeries = (coordinate) {
            forgotten.add(coordinate);
            return forgetting.future;
          };
          final service = await buildService();
          final series = await createSeries(service);

          var completed = false;
          final appending = service
              .appendToSeries(series.id, _episode1)
              .whenComplete(() => completed = true);
          await pumpEventQueue();

          expect(forgotten, equals(['30005:$_owner:${series.id}']));
          expect(completed, isFalse);
          forgetting.complete();
          expect(await appending, isA<SeriesEpisodeAppended>());
        });

        test('still reports the append when forgetting the lookup '
            'fails', () async {
          forgetCachedSeries = (_) async => throw StateError('cache');
          final service = await buildService();
          final series = await createSeries(service);

          final result = await service.appendToSeries(series.id, _episode1);

          expect(result, isA<SeriesEpisodeAppended>());
          expect(
            service.getListById(series.id)?.seriesEpisodes,
            equals([_episode1]),
          );
        });
      });

      group('when no relay accepts the series', () {
        test('keeps the episode marked for republishing', () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(noReply);

          final result = await service.appendToSeries(series.id, _episode1);

          final kept = (result as SeriesEpisodeAppendedLocally).series;
          expect(kept.seriesEpisodes, equals([_episode1]));
          expect(kept.pendingRepublish, isTrue);
          expect(addressTags(sent.last), equals([_episode1]));
          final saved = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(saved.seriesEpisodes, equals([_episode1]));
          expect(saved.pendingRepublish, isTrue);
          expect(forgotten, equals(['30005:$_owner:${series.id}']));
        });

        test('keeps the episode as a draft without sending when a relay '
            'cannot be read, and sends it once relays answer', () async {
          final service = await buildService();
          final series = await createSeries(service);
          failCurrentVersionReads();

          final result = await service.appendToSeries(series.id, _episode1);

          expect(
            (result as SeriesEpisodeAppendedLocally).series.seriesEpisodes,
            equals([_episode1]),
          );
          expect(sent, hasLength(1));
          final saved = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(saved.seriesEpisodes, equals([_episode1]));
          expect(forgotten, equals(['30005:$_owner:${series.id}']));

          stubAuthoritativeListRead(client, events: () => relayEvents);
          expect(await service.retryListSync(series.id), isTrue);
          expect(sent, hasLength(2));
          expect(addressTags(sent.last), equals([_episode1]));
        });

        test('does not send the draft episode once another device made the '
            'series an ordinary list', () async {
          final service = await buildService();
          final series = await createSeries(service);
          failCurrentVersionReads();
          await service.appendToSeries(series.id, _episode1);
          relayEvents.add(
            await publishedElsewhere(series, const [], marked: false),
          );
          stubAuthoritativeListRead(client, events: () => relayEvents);

          expect(await service.retryListSync(series.id), isFalse);

          expect(sent, hasLength(1));
          expect(service.getListById(series.id)?.hasRelayConflict, isTrue);
        });

        test('replays a queued removal after another device made the series '
            'an ordinary list', () async {
          final service = await buildService();
          final series = await createSeries(service);
          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesEpisodeAppended>(),
          );
          failCurrentVersionReads();
          expect(
            await service.removeVideoFromList(series.id, _episode1),
            isFalse,
          );
          final saved = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(saved.localEditDraft?.baseline.videoEventIds, [_episode1]);
          expect(saved.localEditDraft?.desired.videoEventIds, isEmpty);
          relayEvents.add(
            await publishedElsewhere(series, [
              _episode1,
              _episode2,
            ], marked: false),
          );
          stubAuthoritativeListRead(client, events: () => relayEvents);

          expect(await service.retryListSync(series.id), isTrue);
          expect(sent, hasLength(3));
          expect(addressTags(sent.last), [_episode2]);
          expect(CuratedListConverter.fromEvent(sent.last)?.isSeries, isFalse);
        });

        test('does not resend a refused episode once another device made the '
            'series an ordinary list', () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(rejectedOutcome);
          await service.appendToSeries(series.id, _episode1);
          relayEvents.add(
            await publishedElsewhere(series, const [], marked: false),
          );
          answerPublishes(acceptedOutcome);
          final sentBefore = sent.length;

          expect(await service.retryListSync(series.id), isFalse);

          expect(sent, hasLength(sentBefore));
          expect(service.getListById(series.id)?.hasRelayConflict, isTrue);
        });

        test('answers a repeated append as appended locally until the next '
            'sync sends the series', () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(noReply);
          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesEpisodeAppendedLocally>(),
          );
          final sentBefore = sent.length;

          final repeated = await service.appendToSeries(series.id, _episode1);

          expect(
            (repeated as SeriesEpisodeAppendedLocally).series.seriesEpisodes,
            equals([_episode1]),
          );
          expect(sent, hasLength(sentBefore));

          // The sync that runs at startup and on a profile refresh sends it.
          answerPublishes(acceptedOutcome);
          when(
            () => client.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer((i) => completedOwnedListSnapshot(i, relayEvents));
          await service.fetchUserListsFromRelays(force: true);
          expect(sent, hasLength(sentBefore + 1));
          expect(addressTags(sent.last), equals([_episode1]));
          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesEpisodeAlreadyInSeries>(),
          );
        });

        test('answers a repeated append as appended locally while the draft '
            'waits for relays', () async {
          final service = await buildService();
          final series = await createSeries(service);
          failCurrentVersionReads();
          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesEpisodeAppendedLocally>(),
          );

          final repeated = await service.appendToSeries(series.id, _episode1);

          expect(
            (repeated as SeriesEpisodeAppendedLocally).series.seriesEpisodes,
            equals([_episode1]),
          );
          expect(sent, hasLength(1));
        });

        test('fails a repeated append once the series is held as a '
            'conflict', () async {
          final service = await buildService();
          final series = await createSeries(service);
          answerPublishes(rejectedOutcome);
          await service.appendToSeries(series.id, _episode1);
          relayEvents.add(
            await publishedElsewhere(series, const [], marked: false),
          );
          answerPublishes(acceptedOutcome);
          expect(await service.retryListSync(series.id), isFalse);
          final sentBefore = sent.length;

          final repeated = await service.appendToSeries(series.id, _episode1);

          expect(repeated, isA<SeriesAppendFailed>());
          expect(sent, hasLength(sentBefore));
          expect(service.getListById(series.id)?.hasRelayConflict, isTrue);
        });
      });

      group('when the account changes during the send', () {
        test('fails without forgetting the lookup', () async {
          final service = await buildService();
          final series = await createSeries(service);
          final dispatched = Completer<Event>();
          final answer = Completer<PublishOutcome>();
          when(() => client.publishEventAwaitOk(any())).thenAnswer((i) {
            dispatched.complete(i.positionalArguments.single as Event);
            return answer.future;
          });

          final appending = service.appendToSeries(series.id, _episode1);
          final event = await dispatched.future;
          when(() => auth.currentPublicKeyHex).thenReturn(_otherOwner);
          answer.complete(acceptedOutcome(event));

          expect(addressTags(event), equals([_episode1]));
          expect(await appending, isA<SeriesAppendFailed>());
          expect(forgotten, isEmpty);
        });
      });

      group('when the series already holds the episode', () {
        test('succeeds without publishing or forgetting the lookup', () async {
          final service = await buildService();
          final series = await createSeries(service);
          await service.appendToSeries(series.id, _episode1);
          final sentBefore = sent.length;
          forgotten.clear();
          clearInteractions(client);

          final result = await service.appendToSeries(series.id, _episode1);

          verifyNever(() => client.publishEventAwaitOk(any()));

          expect(
            (result as SeriesEpisodeAlreadyInSeries).series.seriesEpisodes,
            equals([_episode1]),
          );
          expect(sent, hasLength(sentBefore));
          expect(forgotten, isEmpty);
        });

        test('succeeds when another device appended it first', () async {
          final service = await buildService();
          final series = await createSeries(service);
          relayEvents.add(await publishedElsewhere(series, [_episode1]));

          final result = await service.appendToSeries(series.id, _episode1);

          expect(result, isA<SeriesEpisodeAlreadyInSeries>());
          expect(sent, hasLength(1));
          // The read brought a revision the cached lookup may predate.
          expect(forgotten, equals(['30005:$_owner:${series.id}']));
        });
      });

      group('when the saved lists are gone', () {
        late CuratedList series;
        late CuratedListService service;

        setUp(() async {
          series = await createSeries(await buildService());
          await prefs.remove(CuratedListService.listsStorageKey);
          service = await buildService();
          expect(service.getListById(series.authorScopedId), isNull);
        });

        group('when a capped account snapshot omits the series', () {
          setUp(() async {
            final newer = await publishedElsewhere(
              series.copyWith(id: 'newer-series'),
              [],
            );
            answerListReads([
              (i, _) => completedOwnedListSnapshot(i, [newer]),
            ]);
            await service.fetchUserListsFromRelays();
            expect(service.getListById('newer-series'), isNotNull);
            expect(service.getListById(series.authorScopedId), isNull);
            sent.clear();
            clearInteractions(client);
          });

          test('finds the original series by its coordinate', () async {
            final result = await service.appendToSeries(
              series.authorScopedId,
              _episode1,
            );

            expect(result, isA<SeriesEpisodeAppended>());
            expect(sent.single.dTagValue, series.id);
            expect(addressTags(sent.single), [_episode1]);
          });

          test('retries a failed coordinate read on the next append', () async {
            failCurrentVersionReads();

            expect(
              await service.appendToSeries(series.authorScopedId, _episode1),
              isA<SeriesAppendFailed>(),
            );
            expect(sent, isEmpty);

            stubAuthoritativeListRead(client, events: () => relayEvents);
            expect(
              await service.appendToSeries(series.authorScopedId, _episode1),
              isA<SeriesEpisodeAppended>(),
            );
            expect(addressTags(sent.single), [_episode1]);
          });

          test('stops once the coordinate is confirmed absent', () async {
            relayEvents.clear();

            final result = await service.appendToSeries(
              series.authorScopedId,
              _episode1,
            );

            verify(
              () => client.readCurrentVersion(
                kind: 30005,
                pubkey: _owner,
                dTag: series.id,
                timeout: any(named: 'timeout'),
              ),
            ).called(1);
            expect(
              result,
              isA<SeriesAppendSeriesUnavailable>().having(
                (unavailable) => unavailable.mayStillArrive,
                'mayStillArrive',
                isFalse,
              ),
            );
            expect(sent, isEmpty);
          });
        });

        test('reads the lists again after a read that was cut short', () async {
          answerListReads([cutShort, cutShort, completedOwnedListSnapshot]);
          await service.initialize();
          await pumpEventQueue();

          expect(
            await service.appendToSeries(series.authorScopedId, _episode1),
            isA<SeriesAppendSeriesUnavailable>().having(
              (unavailable) => unavailable.mayStillArrive,
              'mayStillArrive',
              isTrue,
            ),
          );
          expect(
            await service.appendToSeries(series.authorScopedId, _episode1),
            isA<SeriesEpisodeAppended>(),
          );
          expect(addressTags(sent.last), equals([_episode1]));
        });

        test('waits for the read that startup still has running', () async {
          final gate = Completer<void>();
          var reads = 0;
          answerListReads([
            (i, events) async* {
              reads++;
              await gate.future;
              yield* completedOwnedListSnapshot(i, events);
            },
          ]);
          await service.initialize();

          final appending = service.appendToSeries(
            series.authorScopedId,
            _episode1,
          );
          await pumpEventQueue();
          gate.complete();

          expect(await appending, isA<SeriesEpisodeAppended>());
          expect(reads, 1);
        });

        test('fails when the account changes during the read', () async {
          answerListReads([
            (i, events) async* {
              when(() => auth.currentPublicKeyHex).thenReturn(_otherOwner);
              yield* completedOwnedListSnapshot(i, events);
            },
          ]);

          expect(
            await service.appendToSeries(series.authorScopedId, _episode1),
            isA<SeriesAppendFailed>(),
          );
        });
      });

      group('refuses', () {
        test('a list that is not a series', () async {
          final service = await buildService();
          final list = await service.createList(name: 'Favorites');
          final sentBefore = sent.length;
          clearInteractions(client);

          final result = await service.appendToSeries(list!.id, _episode1);

          verifyNoRelayWork();

          expect(result, isA<SeriesAppendSeriesUnavailable>());
          expect(service.getListById(list.id)?.videoEventIds, isEmpty);
          expect(sent, hasLength(sentBefore));
        });

        test('a series this device does not hold', () async {
          final service = await buildService();
          answerListReads([completedOwnedListSnapshot]);

          final result = await service.appendToSeries('no-series', _episode1);

          expect(
            result,
            isA<SeriesAppendSeriesUnavailable>().having(
              (unavailable) => unavailable.mayStillArrive,
              'mayStillArrive',
              isFalse,
            ),
          );
          expect(sent, isEmpty);
          expect(forgotten, isEmpty);
        });

        test('a series by another account', () async {
          final theirs = CuratedList(
            id: 'their-story',
            name: 'Their story',
            pubkey: _otherOwner,
            videoEventIds: const [],
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
            playOrder: PlayOrder.manual,
            preservedTags: const [
              ['series', 'true'],
            ],
          );
          await prefs.setString(
            CuratedListService.listsStorageKey,
            jsonEncode([theirs.toJson()]),
          );
          final service = await buildService();
          expect(service.getListById(theirs.authorScopedId), isNotNull);

          final result = await service.appendToSeries(
            theirs.authorScopedId,
            _episode1,
          );

          expect(result, isA<SeriesAppendSeriesUnavailable>());
          expect(sent, isEmpty);
        });

        test('a private series, whose episodes no lookup can see', () async {
          final service = await buildService();
          final series = await createSeries(service);
          expect(
            await service.updateList(listId: series.id, isPublic: false),
            isTrue,
          );
          final sentBefore = sent.length;
          clearInteractions(client);

          final result = await service.appendToSeries(series.id, _episode1);

          verifyNoRelayWork();

          expect(result, isA<SeriesAppendSeriesUnavailable>());
          expect(sent, hasLength(sentBefore));
        });

        test('a series another device stopped marking as one', () async {
          final service = await buildService();
          final series = await createSeries(service);
          relayEvents.add(
            await publishedElsewhere(series, const [], marked: false),
          );

          final result = await service.appendToSeries(series.id, _episode1);

          expect(result, isA<SeriesAppendSeriesUnavailable>());
          expect(service.getListById(series.id)?.isSeries, isFalse);
          expect(service.getListById(series.id)?.videoEventIds, isEmpty);
          expect(sent, hasLength(1));
          // The read brought a revision the cached lookup may predate.
          expect(forgotten, equals(['30005:$_owner:${series.id}']));
        });

        for (final (name, episode) in [
          ('an episode by another creator', '34236:$_otherOwner:episode-1'),
          ('a normal-length video', '34235:$_owner:episode-1'),
          ('an address without a d tag', '34236:$_owner:'),
          ('an event id', 'e' * 64),
        ]) {
          test(name, () async {
            final service = await buildService();
            final series = await createSeries(service);
            clearInteractions(client);

            final result = await service.appendToSeries(series.id, episode);

            verifyNoRelayWork();

            expect(result, isA<SeriesAppendInvalidEpisode>());
            expect(service.getListById(series.id)?.videoEventIds, isEmpty);
            expect(sent, hasLength(1));
            expect(forgotten, isEmpty);
          });
        }
      });

      group('appends nothing', () {
        test('when the series cannot be saved', () async {
          final service = await buildService();
          final series = await createSeries(service);
          storage.rejectWriteHolding = _episode1;

          final result = await service.appendToSeries(series.id, _episode1);

          expect(storage.rejectWriteHolding, isNull);
          expect(result, isA<SeriesAppendFailed>());
          expect(service.getListById(series.id)?.videoEventIds, isEmpty);
          expect(
            (await savedLists())
                .singleWhere((list) => list.id == series.id)
                .videoEventIds,
            isEmpty,
          );
          expect(sent, hasLength(1));
          expect(forgotten, isEmpty);
        });

        test('when no account is signed in', () async {
          final service = await buildService();
          final series = await createSeries(service);
          when(() => auth.isAuthenticated).thenReturn(false);

          final result = await service.appendToSeries(series.id, _episode1);

          expect(result, isA<SeriesAppendUnauthenticated>());
          expect(sent, hasLength(1));
        });

        test('once the service has stopped', () async {
          final service = await buildService();
          final series = await createSeries(service);
          service.dispose();

          final result = await service.appendToSeries(series.id, _episode1);

          expect(result, isA<SeriesAppendFailed>());
          expect(sent, hasLength(1));
          expect(forgotten, isEmpty);
        });
      });

      group('when saving the series throws', () {
        test('fails without saving or publishing the episode', () async {
          final service = await buildService();
          final series = await createSeries(service);
          storage.throwOnWriteHolding = _episode1;

          final result = await service.appendToSeries(series.id, _episode1);

          expect(storage.throwOnWriteHolding, isNull);
          expect(result, isA<SeriesAppendFailed>());
          expect(
            (await savedLists())
                .singleWhere((list) => list.id == series.id)
                .videoEventIds,
            isEmpty,
          );
          expect(sent, hasLength(1));
          expect(forgotten, isEmpty);
        });

        test('answers a repeated append as appended locally once the copy in '
            'memory is saved', () async {
          final service = await buildService();
          final series = await createSeries(service);
          storage.throwOnWriteHolding = _episode1;
          expect(
            await service.appendToSeries(series.id, _episode1),
            isA<SeriesAppendFailed>(),
          );

          final repeated = await service.appendToSeries(series.id, _episode1);

          expect(
            (repeated as SeriesEpisodeAppendedLocally).series.seriesEpisodes,
            equals([_episode1]),
          );
          final saved = (await savedLists()).singleWhere(
            (list) => list.id == series.id,
          );
          expect(saved.seriesEpisodes, equals([_episode1]));
          expect(saved.localEditDraft?.baseline.videoEventIds, isEmpty);
          expect(sent, hasLength(1));
        });
      });
    });
  });
}
