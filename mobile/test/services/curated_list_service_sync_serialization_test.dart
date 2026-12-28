// ABOUTME: Regression tests for curated-list relay sync coalescing and per-list
// ABOUTME: operation-lane serialization with in-flight list mutations (#7207).

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../helpers/committed_list_account.dart';
import '../helpers/completed_owned_list_snapshot.dart';
import '../helpers/curated_list_publish_stubs.dart';
import '../helpers/test_provider_overrides.dart';

const _videoA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _videoB =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _videoRemote =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const _videoOther =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

class _MockNostrClient extends Mock implements NostrClient {}

class _PausingPreferencesStore extends InMemorySharedPreferencesStore {
  _PausingPreferencesStore() : super.empty();

  bool pauseNextListsWrite = false;
  Completer<void>? listsWriteEntered;
  Completer<void>? listsWriteRelease;

  @override
  Future<bool> setValue(String type, String key, Object value) async {
    if (pauseNextListsWrite &&
        key.endsWith(CuratedListService.listsStorageKey)) {
      pauseNextListsWrite = false;
      listsWriteEntered?.complete();
      await listsWriteRelease?.future;
    }
    return super.setValue(type, key, value);
  }
}

Future<Event> _signedPublicListEvent(
  LocalNostrSigner signer, {
  required String owner,
  required String id,
  required String name,
  required List<String> videos,
  required int createdAt,
}) async {
  final event = Event(
    owner,
    30005,
    [
      ['d', id],
      ['title', name],
      for (final video in videos) ['e', video],
    ],
    '',
    createdAt: createdAt,
  );
  await signer.signEvent(event);
  return event;
}

class _SyncHarness {
  _SyncHarness({
    required this.signer,
    required this.owner,
    required this.store,
    required this.prefs,
    required this.client,
    required this.auth,
    required this.service,
  });

  final LocalNostrSigner signer;
  final String owner;
  final _PausingPreferencesStore store;
  final SharedPreferences prefs;
  final _MockNostrClient client;
  final AuthService auth;
  final CuratedListService service;

  final List<Event> remoteEvents = [];
  final List<Event> publishedEvents = [];
  int subscribeCalls = 0;

  String scoped(String id) => '$owner:$id';

  Future<Event> seedPublicList({
    required String id,
    required String name,
    required List<String> videos,
    int createdAt = 1700000000,
  }) async {
    final event = await _signedPublicListEvent(
      signer,
      owner: owner,
      id: id,
      name: name,
      videos: videos,
      createdAt: createdAt,
    );
    remoteEvents
      ..removeWhere((e) => e.dTagValue == id)
      ..add(event);
    final existing = <Map<String, dynamic>>[];
    final raw = prefs.getString(CuratedListService.listsStorageKey);
    if (raw != null) {
      existing.addAll((jsonDecode(raw) as List).cast<Map<String, dynamic>>());
    }
    final ts = DateTime.fromMillisecondsSinceEpoch(createdAt * 1000);
    existing.add(
      CuratedList(
        id: id,
        name: name,
        pubkey: owner,
        videoEventIds: videos,
        createdAt: ts,
        updatedAt: ts,
        nostrEventId: event.id,
      ).toJson(),
    );
    await prefs.setString(
      CuratedListService.listsStorageKey,
      jsonEncode(existing),
    );
    return event;
  }
}

Future<_SyncHarness> _createHarness({
  List<CuratedList> initialLists = const [],
  Duration relaySyncTimeout = const Duration(seconds: 5),
}) async {
  final signer = LocalNostrSigner('1'.padLeft(64, '0'));
  final owner = (await signer.getPublicKey())!;
  final store = _PausingPreferencesStore();
  final previousStore = SharedPreferencesStorePlatform.instance;
  SharedPreferences.resetStatic();
  SharedPreferencesStorePlatform.instance = store;
  addTearDown(() {
    SharedPreferences.resetStatic();
    SharedPreferencesStorePlatform.instance = previousStore;
  });

  final prefs = await SharedPreferences.getInstance();
  if (initialLists.isNotEmpty) {
    await prefs.setString(
      CuratedListService.listsStorageKey,
      jsonEncode(initialLists.map((list) => list.toJson()).toList()),
    );
  }

  final auth = createMockAuthService(
    authState: AuthState.authenticated,
    currentPublicKeyHex: owner,
  );
  await stubCommittedListAccount(auth: auth, preferences: prefs);

  final client = _MockNostrClient();
  when(() => client.signer).thenReturn(signer);
  when(
    () => auth.createAndSignEvent(
      kind: any(named: 'kind'),
      content: any(named: 'content'),
      tags: any(named: 'tags'),
      createdAt: any(named: 'createdAt'),
    ),
  ).thenAnswer((invocation) async {
    final event = Event(
      owner,
      invocation.namedArguments[#kind] as int,
      invocation.namedArguments[#tags] as List<List<String>>,
      invocation.namedArguments[#content] as String,
      createdAt: invocation.namedArguments[#createdAt] as int?,
    );
    await signer.signEvent(event);
    return event;
  });

  late _SyncHarness harness;
  stubAuthoritativeListRead(client, events: () => harness.remoteEvents);
  when(() => client.publishEvent(any())).thenAnswer((invocation) async {
    final event = invocation.positionalArguments.single as Event;
    harness.publishedEvents.add(event);
    return PublishSuccess(event: event);
  });
  when(() => client.publishEventAwaitOk(any())).thenAnswer((invocation) async {
    final event = invocation.positionalArguments.single as Event;
    harness.publishedEvents.add(event);
    return acceptedOutcome(event);
  });
  when(
    () => client.subscribe(
      any(),
      closeOnEose: true,
      onEose: any(named: 'onEose'),
    ),
  ).thenAnswer((invocation) {
    harness.subscribeCalls++;
    return completedOwnedListSnapshot(
      invocation,
      List<Event>.of(harness.remoteEvents),
    );
  });

  final service = CuratedListService(
    nostrService: client,
    authService: auth,
    prefs: prefs,
    relaySyncTimeout: relaySyncTimeout,
  );
  addTearDown(service.dispose);

  return harness = _SyncHarness(
    signer: signer,
    owner: owner,
    store: store,
    prefs: prefs,
    client: client,
    auth: auth,
    service: service,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(Event('a' * 64, 1, <List<String>>[], ''));
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(Duration.zero);
  });

  group('CuratedListService relay sync coalescing (#7207)', () {
    test(
      'coalesces concurrent non-forced fetchUserListsFromRelays calls behind one subscription',
      () async {
        final h = await _createHarness();
        final relayEvent = await _signedPublicListEvent(
          h.signer,
          owner: h.owner,
          id: 'coalesced_list',
          name: 'Coalesced',
          videos: const [_videoA],
          createdAt: 1700000010,
        );

        final streamController = StreamController<Event>();
        void Function()? capturedOnEose;
        when(
          () => h.client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          h.subscribeCalls++;
          capturedOnEose =
              invocation.namedArguments[#onEose] as void Function()?;
          return streamController.stream;
        });

        final first = h.service.fetchUserListsFromRelays();
        final second = h.service.fetchUserListsFromRelays();
        await pumpEventQueue();

        expect(h.subscribeCalls, 1);

        streamController.add(relayEvent);
        capturedOnEose?.call();
        await streamController.close();

        await Future.wait([first, second]);

        expect(h.subscribeCalls, 1);
        expect(
          h.service.getListById(h.scoped('coalesced_list'))?.videoEventIds,
          [_videoA],
        );
      },
    );

    test(
      'sets in-flight marker synchronously before subscribe returns (re-entrant call coalesces)',
      () async {
        final h = await _createHarness();
        Future<void>? reentrant;
        final streamController = StreamController<Event>();
        void Function()? capturedOnEose;

        when(
          () => h.client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          h.subscribeCalls++;
          capturedOnEose =
              invocation.namedArguments[#onEose] as void Function()?;
          if (h.subscribeCalls == 1) {
            reentrant = h.service.fetchUserListsFromRelays();
          }
          return streamController.stream;
        });

        final first = h.service.fetchUserListsFromRelays();
        await pumpEventQueue();

        expect(h.subscribeCalls, 1);
        expect(reentrant, isNotNull);

        capturedOnEose?.call();
        await streamController.close();

        await Future.wait([first, reentrant!]);
        expect(h.subscribeCalls, 1);
      },
    );

    test(
      'clears in-flight marker in finally after failure so subsequent sync runs',
      () async {
        final h = await _createHarness();
        final relayEvent = await _signedPublicListEvent(
          h.signer,
          owner: h.owner,
          id: 'after_failure',
          name: 'Recovered',
          videos: const [_videoA],
          createdAt: 1700000010,
        );

        var attempt = 0;
        when(
          () => h.client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          attempt++;
          if (attempt == 1) {
            throw StateError('transient relay error');
          }
          return completedOwnedListSnapshot(invocation, [relayEvent]);
        });

        await h.service.fetchUserListsFromRelays();
        expect(h.service.getListById(h.scoped('after_failure')), isNull);

        await h.service.fetchUserListsFromRelays();
        expect(attempt, 2);
        expect(
          h.service.getListById(h.scoped('after_failure'))?.videoEventIds,
          [_videoA],
        );
      },
    );

    test(
      'forced sync during an in-flight sync does not overlap and runs one fresh follow-up pass',
      () async {
        final h = await _createHarness();
        final v1 = await _signedPublicListEvent(
          h.signer,
          owner: h.owner,
          id: 'refresh_list',
          name: 'Refresh',
          videos: const [_videoA],
          createdAt: 1700000010,
        );
        final v2 = await _signedPublicListEvent(
          h.signer,
          owner: h.owner,
          id: 'refresh_list',
          name: 'Refresh',
          videos: const [_videoA, _videoB],
          createdAt: 1700000020,
        );

        final firstStream = StreamController<Event>();
        void Function()? firstOnEose;
        final secondStream = StreamController<Event>();
        void Function()? secondOnEose;

        when(
          () => h.client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          h.subscribeCalls++;
          final onEose = invocation.namedArguments[#onEose] as void Function()?;
          if (h.subscribeCalls == 1) {
            firstOnEose = onEose;
            return firstStream.stream;
          }
          secondOnEose = onEose;
          return secondStream.stream;
        });

        var firstDone = false;
        var forcedDone = false;
        final first = h.service.fetchUserListsFromRelays().whenComplete(
          () => firstDone = true,
        );
        await pumpEventQueue();
        expect(h.subscribeCalls, 1);

        final forced = h.service
            .fetchUserListsFromRelays(force: true)
            .whenComplete(() => forcedDone = true);
        await pumpEventQueue();

        // Must NOT open a second concurrent relay subscription while pass #1 runs.
        expect(h.subscribeCalls, 1);
        expect(forcedDone, isFalse);

        // Complete pass #1 with v1.
        firstStream.add(v1);
        firstOnEose?.call();
        await firstStream.close();
        await first;

        expect(firstDone, isTrue);
        expect(
          h.service.getListById(h.scoped('refresh_list'))?.videoEventIds,
          [_videoA],
        );

        await pumpEventQueue();
        // Now the queued forced pass #2 has started.
        expect(h.subscribeCalls, 2);
        expect(forcedDone, isFalse);

        secondStream.add(v2);
        secondOnEose?.call();
        await secondStream.close();
        await forced;

        expect(forcedDone, isTrue);
        expect(h.subscribeCalls, 2);
        expect(
          h.service.getListById(h.scoped('refresh_list'))?.videoEventIds,
          [_videoA, _videoB],
        );
      },
    );

    test(
      'multiple forced syncs arriving during an in-flight sync coalesce into a single follow-up pass',
      () async {
        final h = await _createHarness();
        final v2 = await _signedPublicListEvent(
          h.signer,
          owner: h.owner,
          id: 'multi_force',
          name: 'Multi Force',
          videos: const [_videoA, _videoB],
          createdAt: 1700000020,
        );

        final firstStream = StreamController<Event>();
        void Function()? firstOnEose;

        when(
          () => h.client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          h.subscribeCalls++;
          if (h.subscribeCalls == 1) {
            firstOnEose =
                invocation.namedArguments[#onEose] as void Function()?;
            return firstStream.stream;
          }
          return completedOwnedListSnapshot(invocation, [v2]);
        });

        final first = h.service.fetchUserListsFromRelays();
        await pumpEventQueue();

        final forced1 = h.service.fetchUserListsFromRelays(force: true);
        final forced2 = h.service.fetchUserListsFromRelays(force: true);
        final forced3 = h.service.fetchUserListsFromRelays(force: true);
        await pumpEventQueue();
        expect(h.subscribeCalls, 1);

        firstOnEose?.call();
        await firstStream.close();
        await Future.wait([first, forced1, forced2, forced3]);

        expect(h.subscribeCalls, 2);
        expect(
          h.service.getListById(h.scoped('multi_force'))?.videoEventIds,
          [_videoA, _videoB],
        );
      },
    );

    test(
      'suspend and resume cancels a queued forced sync without starting a second pass',
      () async {
        final h = await _createHarness();
        final firstStream = StreamController<Event>();

        when(
          () => h.client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((_) {
          h.subscribeCalls++;
          return firstStream.stream;
        });

        final first = h.service.fetchUserListsFromRelays();
        await pumpEventQueue();
        final queued = h.service.fetchUserListsFromRelays(force: true);
        await pumpEventQueue();
        expect(h.subscribeCalls, 1);

        h.service
          ..suspend()
          ..resume();

        await Future.wait([first, queued]);
        await firstStream.close();

        expect(h.subscribeCalls, 1);
      },
    );

    test(
      'post-resume forced sync runs after suspend + resume instead of joining a cancelled waiter',
      () async {
        final h = await _createHarness();
        final postResumeEvent = await _signedPublicListEvent(
          h.signer,
          owner: h.owner,
          id: 'post_resume_list',
          name: 'Post Resume',
          videos: const [_videoA],
          createdAt: 1700000030,
        );
        final firstStream = StreamController<Event>();

        when(
          () => h.client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          h.subscribeCalls++;
          if (h.subscribeCalls == 1) {
            return firstStream.stream;
          }
          return completedOwnedListSnapshot(invocation, [postResumeEvent]);
        });

        final first = h.service.fetchUserListsFromRelays();
        await pumpEventQueue();
        final cancelledQueued = h.service.fetchUserListsFromRelays(force: true);
        await pumpEventQueue();
        expect(h.subscribeCalls, 1);

        // Immediately suspend, resume, and issue a fresh forced sync before the
        // cancelled pass's microtasks have cleared _inFlightRelaySync.
        h.service
          ..suspend()
          ..resume();
        final postResume = h.service.fetchUserListsFromRelays(force: true);

        await Future.wait([first, cancelledQueued, postResume]);
        await firstStream.close();

        expect(h.subscribeCalls, 2);
        expect(
          h.service.getListById(h.scoped('post_resume_list'))?.videoEventIds,
          [_videoA],
        );
      },
    );

    test(
      'forced sync during a pass started in a microtask does not reuse a stale waiter from the previous pass',
      () async {
        final h = await _createHarness();
        final v3 = await _signedPublicListEvent(
          h.signer,
          owner: h.owner,
          id: 'pass3_list',
          name: 'Pass Three',
          videos: const [_videoA, _videoB],
          createdAt: 1700000040,
        );

        final pass1Stream = StreamController<Event>();
        void Function()? pass1OnEose;
        final pass2Stream = StreamController<Event>();
        void Function()? pass2OnEose;

        when(
          () => h.client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          h.subscribeCalls++;
          final onEose = invocation.namedArguments[#onEose] as void Function()?;
          if (h.subscribeCalls == 1) {
            pass1OnEose = onEose;
            return pass1Stream.stream;
          }
          if (h.subscribeCalls == 2) {
            pass2OnEose = onEose;
            return pass2Stream.stream;
          }
          return completedOwnedListSnapshot(invocation, [v3]);
        });

        final pass1 = h.service.fetchUserListsFromRelays();
        Future<void>? pass2;
        Future<void>? forcedDuringPass2;
        // Register a listener on pass1 BEFORE queuing forced1 so pass2 starts
        // in the microtask between pass1 completing and forced1 waking up.
        final pass1Observer = pass1.then((_) {
          pass2 = h.service.fetchUserListsFromRelays(force: true);
          forcedDuringPass2 = h.service.fetchUserListsFromRelays(force: true);
        });
        await pumpEventQueue();

        final forcedDuringPass1 = h.service.fetchUserListsFromRelays(
          force: true,
        );
        await pumpEventQueue();
        expect(h.subscribeCalls, 1);

        // Complete pass1: pass1Observer starts pass2 and queues forcedDuringPass2
        // while forcedDuringPass1's stale waiter has not yet run its continuation.
        pass1OnEose?.call();
        await pass1Stream.close();
        await pass1Observer;
        await pumpEventQueue();
        expect(h.subscribeCalls, 2);

        // Complete pass2: forcedDuringPass2 must trigger pass3 instead of being
        // dropped by attaching to forcedDuringPass1's stale waiter.
        pass2OnEose?.call();
        await pass2Stream.close();
        await Future.wait([
          forcedDuringPass1,
          pass2!,
          forcedDuringPass2!,
        ]);

        expect(h.subscribeCalls, 3);
        expect(
          h.service.getListById(h.scoped('pass3_list'))?.videoEventIds,
          [_videoA, _videoB],
        );
      },
    );

    test(
      'direct fetchUserListsFromRelays coalesces with initialize background sync',
      () async {
        final h = await _createHarness();
        await h.seedPublicList(
          id: 'bg_list',
          name: 'BG List',
          videos: const [_videoA],
          createdAt: 1700000010,
        );
        h.service.dispose();
        final service = CuratedListService(
          nostrService: h.client,
          authService: h.auth,
          prefs: h.prefs,
        );
        addTearDown(service.dispose);

        final bgStream = StreamController<Event>();
        void Function()? bgOnEose;
        when(
          () => h.client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          h.subscribeCalls++;
          bgOnEose = invocation.namedArguments[#onEose] as void Function()?;
          return bgStream.stream;
        });

        await service.initialize();
        await pumpEventQueue();
        expect(h.subscribeCalls, 1);

        // Direct non-forced call must join the already-running background sync.
        final direct = service.fetchUserListsFromRelays();
        await pumpEventQueue();
        expect(h.subscribeCalls, 1);

        bgOnEose?.call();
        await bgStream.close();
        await direct;

        expect(h.subscribeCalls, 1);
      },
    );
  });

  group(
    'CuratedListService relay sync per-list lane serialization (#7207)',
    () {
      test(
        'relay merge waits for in-flight addVideoToList on the same list instead of clobbering publication persistence',
        () async {
          final h = await _createHarness();
          final baseline = await h.seedPublicList(
            id: 'lane_add',
            name: 'Lane Add',
            videos: const [_videoA],
            createdAt: 1700000010,
          );
          // Recreate service so it loads the seeded list from prefs.
          h.service.dispose();
          final service = CuratedListService(
            nostrService: h.client,
            authService: h.auth,
            prefs: h.prefs,
          );
          addTearDown(service.dispose);

          // Relay sync emits the pre-mutation baseline revision while
          // addVideoToList is paused mid-publish.
          final remoteDuringPublish = await _signedPublicListEvent(
            h.signer,
            owner: h.owner,
            id: 'lane_add',
            name: 'Lane Add',
            videos: const [_videoA],
            createdAt: 1700000010,
          );
          expect(remoteDuringPublish.id, baseline.id);

          final publishEntered = Completer<Event>();
          final publishRelease = Completer<void>();
          when(() => h.client.publishEvent(any()))
              .thenAnswer((invocation) async {
                final event = invocation.positionalArguments.single as Event;
                h.publishedEvents.add(event);
                if (!publishEntered.isCompleted) publishEntered.complete(event);
                await publishRelease.future;
                return PublishSuccess(event: event);
              });

          final addFuture = service.addVideoToList('lane_add', _videoB);
          final publishedEvent = await publishEntered.future;

          // Start relay sync returning the pre-mutation revision while addVideoToList
          // still holds the lane in publishEvent.
          var syncDone = false;
          final syncFuture = service
              .fetchUserListsFromRelays(force: true)
              .whenComplete(() => syncDone = true);
          await pumpEventQueue();

          // Sync must wait behind the in-flight mutation's lane and must NOT finish
          // or mark a conflict while addVideoToList is still publishing.
          expect(syncDone, isFalse);
          expect(
            service.getListById(h.scoped('lane_add'))?.hasRelayConflict,
            isFalse,
          );

          // Complete the mutation's publish.
          publishRelease.complete();
          expect(await addFuture, isTrue);

          // Now sync finishes cleanly after the lane is released.
          await syncFuture;
          expect(syncDone, isTrue);

          final settled = service.getListById(h.scoped('lane_add'))!;
          expect(settled.videoEventIds, [_videoA, _videoB]);
          expect(settled.nostrEventId, publishedEvent.id);
          expect(settled.hasRelayConflict, isFalse);
          expect(settled.localEditDraft, isNull);
        },
      );

      test(
        'relay merge waits for in-flight deleteOwnedList on the same list and cannot resurrect it',
        () async {
          final h = await _createHarness();
          await h.seedPublicList(
            id: 'lane_delete',
            name: 'Lane Delete',
            videos: const [_videoA],
            createdAt: 1700000010,
          );
          h.service.dispose();
          final service = CuratedListService(
            nostrService: h.client,
            authService: h.auth,
            prefs: h.prefs,
          );
          addTearDown(service.dispose);

          final newerRemote = await _signedPublicListEvent(
            h.signer,
            owner: h.owner,
            id: 'lane_delete',
            name: 'Lane Delete Newer',
            videos: const [_videoA, _videoRemote],
            createdAt: 1700000025,
          );

          final deletePublishEntered = Completer<Event>();
          final deletePublishRelease = Completer<void>();
          when(() => h.client.publishEventAwaitOk(any())).thenAnswer((
            invocation,
          ) async {
            final event = invocation.positionalArguments.single as Event;
            h.publishedEvents.add(event);
            if (event.kind == 5 && !deletePublishEntered.isCompleted) {
              deletePublishEntered.complete(event);
              await deletePublishRelease.future;
            }
            return acceptedOutcome(event);
          });

          final deleteFuture = service.deleteOwnedList('lane_delete');
          await deletePublishEntered.future;

          // While deletion is paused before recording the tombstone, relay sync
          // delivers a newer revision for the same list.
          when(
            () => h.client.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer(
            (invocation) =>
                completedOwnedListSnapshot(invocation, [newerRemote]),
          );

          var syncDone = false;
          final syncFuture = service
              .fetchUserListsFromRelays(force: true)
              .whenComplete(() => syncDone = true);
          await pumpEventQueue();

          // Sync must wait for deleteOwnedList to finish on lane_delete's lane.
          expect(syncDone, isFalse);
          expect(
            service.getListById(h.scoped('lane_delete'))?.name,
            'Lane Delete',
          );

          deletePublishRelease.complete();
          expect(await deleteFuture, isTrue);
          await syncFuture;

          expect(syncDone, isTrue);
          expect(service.getListById(h.scoped('lane_delete')), isNull);
          expect(service.wasListDeleted(h.scoped('lane_delete')), isTrue);
        },
      );

      test(
        'relay merge waiting on one list lane does not block mutations on an unrelated list',
        () async {
          final h = await _createHarness();
          await h.seedPublicList(
            id: 'list_one',
            name: 'List One',
            videos: const [_videoA],
            createdAt: 1700000010,
          );
          await h.seedPublicList(
            id: 'list_two',
            name: 'List Two',
            videos: const [_videoA],
            createdAt: 1700000010,
          );
          h.service.dispose();
          final service = CuratedListService(
            nostrService: h.client,
            authService: h.auth,
            prefs: h.prefs,
          );
          addTearDown(service.dispose);

          final listOnePublishEntered = Completer<void>();
          final listOnePublishRelease = Completer<void>();
          when(() => h.client.publishEvent(any()))
              .thenAnswer((invocation) async {
                final event = invocation.positionalArguments.single as Event;
                h.publishedEvents.add(event);
                if (event.dTagValue == 'list_one' &&
                    !listOnePublishEntered.isCompleted) {
                  listOnePublishEntered.complete();
                  await listOnePublishRelease.future;
                }
                return PublishSuccess(event: event);
              });

          final listOneMutation = service.addVideoToList('list_one', _videoB);
          await listOnePublishEntered.future;

          final syncFuture = service.fetchUserListsFromRelays(force: true);
          await pumpEventQueue();

          // Mutating list_two must complete immediately without waiting for list_one.
          expect(await service.addVideoToList('list_two', _videoOther), isTrue);
          expect(
            service.getListById(h.scoped('list_two'))?.videoEventIds,
            [_videoA, _videoOther],
          );

          listOnePublishRelease.complete();
          expect(await listOneMutation, isTrue);
          await syncFuture;
        },
      );

      test(
        'mutation arriving while relay sync is mid-merge waits on the same per-list lane until save and reconciliation finish',
        () async {
          final h = await _createHarness();
          await h.seedPublicList(
            id: 'sync_first',
            name: 'Sync First',
            videos: const [_videoA],
            createdAt: 1700000010,
          );
          h.service.dispose();
          final service = CuratedListService(
            nostrService: h.client,
            authService: h.auth,
            prefs: h.prefs,
          );
          addTearDown(service.dispose);

          final remoteV2 = await _signedPublicListEvent(
            h.signer,
            owner: h.owner,
            id: 'sync_first',
            name: 'Sync First',
            videos: const [_videoA, _videoRemote],
            createdAt: 1700000020,
          );
          h.remoteEvents
            ..removeWhere((e) => e.dTagValue == 'sync_first')
            ..add(remoteV2);

          h.store
            ..pauseNextListsWrite = true
            ..listsWriteEntered = Completer<void>()
            ..listsWriteRelease = Completer<void>();

          final syncFuture = service.fetchUserListsFromRelays(force: true);
          await h.store.listsWriteEntered!.future;

          // While relay sync is paused saving v2 inside sync_first's lane,
          // start an item mutation on sync_first.
          var readCurrentVersionCalls = 0;
          when(
            () => h.client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((invocation) async {
            readCurrentVersionCalls++;
            return currentVersionOf(h.remoteEvents, invocation);
          });

          var mutationDone = false;
          final mutationFuture = service
              .addVideoToList('sync_first', _videoB)
              .whenComplete(() => mutationDone = true);
          await pumpEventQueue();

          // Mutation must wait on sync_first's operation lane before even
          // starting its pre-mutation relay reconciliation read.
          expect(mutationDone, isFalse);
          expect(readCurrentVersionCalls, 0);

          h.store.listsWriteRelease!.complete();
          await syncFuture;
          expect(await mutationFuture, isTrue);
          expect(readCurrentVersionCalls, 1);

          final settled = service.getListById(h.scoped('sync_first'))!;
          expect(
            settled.videoEventIds,
            containsAll([_videoA, _videoRemote, _videoB]),
          );
        },
      );

      test(
        'unpublished local list without pubkey shares the same per-list lane with relay sync when signed in',
        () async {
          final ts = DateTime.utc(2026);
          final unpublished = CuratedList(
            id: 'local_only',
            name: 'Local Only',
            videoEventIds: const [_videoA],
            createdAt: ts,
            updatedAt: ts,
          );
          final h = await _createHarness(initialLists: [unpublished]);
          final remoteCopy = await _signedPublicListEvent(
            h.signer,
            owner: h.owner,
            id: 'local_only',
            name: 'Local Only Remote',
            videos: const [_videoRemote],
            createdAt: 1700000020,
          );
          h.remoteEvents.add(remoteCopy);

          final publishEntered = Completer<void>();
          final publishRelease = Completer<void>();
          when(() => h.client.publishEvent(any()))
              .thenAnswer((invocation) async {
                final event = invocation.positionalArguments.single as Event;
                h.publishedEvents.add(event);
                if (!publishEntered.isCompleted) publishEntered.complete();
                await publishRelease.future;
                return PublishSuccess(event: event);
              });

          // Start mutation on the ownerless local list; it pauses while publishing.
          final addFuture = h.service.addVideoToList('local_only', _videoB);
          await publishEntered.future;

          // Relay sync delivers a signed event for $owner:local_only while addFuture
          // is still in flight. Sync must queue behind addFuture on the same lane.
          var syncDone = false;
          final syncFuture = h.service
              .fetchUserListsFromRelays(force: true)
              .whenComplete(() => syncDone = true);
          await pumpEventQueue();

          expect(syncDone, isFalse);

          publishRelease.complete();
          expect(await addFuture, isTrue);
          await syncFuture;

          expect(syncDone, isTrue);
          final settled = h.service.getListById(h.scoped('local_only'))!;
          expect(settled.videoEventIds, containsAll([_videoA, _videoB]));
          expect(settled.nostrEventId, isNotNull);
          expect(settled.pubkey, h.owner);
        },
      );

      test(
        'retryListSync does not self-deadlock when subscribeToList adds an ownerless namesake mid-retry',
        () async {
          final h = await _createHarness();
          // Retain unreadable opaque evidence for $owner:flip_list so
          // CuratedListRelayEvidence holds that coordinate.
          final opaqueCiphertext = await h.signer.nip44Encrypt(
            h.owner,
            'unsupported opaque payload',
          );
          final opaqueEvent = Event(
            h.owner,
            30005,
            const [
              ['d', 'flip_list'],
              ['title', 'Flip List'],
            ],
            opaqueCiphertext!,
            createdAt: 1700000010,
          );
          await h.signer.signEvent(opaqueEvent);
          h.remoteEvents.add(opaqueEvent);
          await h.service.fetchUserListsFromRelays(force: true);

          // Start retryListSync for the uncached bare d-tag while concurrently
          // subscribing an ownerless list with the same id. Must resolve cleanly
          // without re-entering the lane or deadlocking.
          final retryFuture = h.service.retryListSync('flip_list');
          final subscribeFuture = h.service.subscribeToList(
            'flip_list',
            CuratedList(
              id: 'flip_list',
              name: 'Ownerless Subscribed',
              videoEventIds: const [_videoA],
              createdAt: DateTime.utc(2026),
              updatedAt: DateTime.utc(2026),
            ),
          );

          final retryResult = await retryFuture.timeout(
            const Duration(seconds: 2),
          );
          await subscribeFuture;
          expect(retryResult, isFalse);
        },
      );

      test(
        'acceptedEventId allows committing our own echoed publish while still blocking a different newer opaque revision',
        () async {
          final h = await _createHarness();
          await h.seedPublicList(
            id: 'echo_guard',
            name: 'Echo Guard',
            videos: const [_videoA],
            createdAt: 1700000010,
          );
          h.service.dispose();
          final service = CuratedListService(
            nostrService: h.client,
            authService: h.auth,
            prefs: h.prefs,
          );
          addTearDown(service.dispose);

          // Case 1: Concurrent sync echoes our own exact published event while
          // publishEventAwaitOk is awaiting OK -> commit succeeds cleanly.
          Future<void>? echoSync;
          when(() => h.client.publishEventAwaitOk(any())).thenAnswer((
            invocation,
          ) async {
            final event = invocation.positionalArguments.single as Event;
            h.publishedEvents.add(event);
            h.remoteEvents
              ..removeWhere((e) => e.dTagValue == 'echo_guard')
              ..add(event);
            echoSync = service.fetchUserListsFromRelays(force: true);
            await pumpEventQueue();
            return acceptedOutcome(event);
          });

          expect(
            await service.updateList(listId: 'echo_guard', name: 'Renamed'),
            isTrue,
          );
          await echoSync;
          expect(service.getListById(h.scoped('echo_guard'))?.name, 'Renamed');

          // Case 2: Concurrent sync observes a DIFFERENT newer opaque event
          // during publishEventAwaitOk -> commit is still blocked.
          final opaqueCiphertext = await h.signer.nip44Encrypt(
            h.owner,
            'unsupported opaque payload',
          );
          final newerOpaque = Event(
            h.owner,
            30005,
            const [
              ['d', 'echo_guard'],
              ['title', 'Newer Opaque'],
            ],
            opaqueCiphertext!,
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 + 5,
          );
          await h.signer.signEvent(newerOpaque);

          Future<void>? opaqueSync;
          when(() => h.client.publishEventAwaitOk(any())).thenAnswer((
            invocation,
          ) async {
            final event = invocation.positionalArguments.single as Event;
            h.publishedEvents.add(event);
            when(
              () => h.client.subscribe(
                any(),
                closeOnEose: true,
                onEose: any(named: 'onEose'),
              ),
            ).thenAnswer(
              (subInvocation) =>
                  completedOwnedListSnapshot(subInvocation, [newerOpaque]),
            );
            opaqueSync = service.fetchUserListsFromRelays(force: true);
            await pumpEventQueue();
            return acceptedOutcome(event);
          });

          expect(
            await service.updateList(
              listId: 'echo_guard',
              name: 'Blocked Edit',
            ),
            isFalse,
          );
          expect(opaqueSync, isNotNull);
          await opaqueSync;
        },
      );

      test(
        'sync waiting on a list lane does not drop an offline draft when pre-mutation read fails',
        () async {
          final h = await _createHarness();
          final baseline = await h.seedPublicList(
            id: 'offline_lane',
            name: 'Offline Lane',
            videos: const [_videoA],
            createdAt: 1700000010,
          );
          h.service.dispose();
          final service = CuratedListService(
            nostrService: h.client,
            authService: h.auth,
            prefs: h.prefs,
          );
          addTearDown(service.dispose);

          final readEntered = Completer<void>();
          final readFinish = Completer<CurrentVersionRead>();
          when(
            () => h.client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((_) {
            if (!readEntered.isCompleted) readEntered.complete();
            return readFinish.future;
          });

          // Start an edit that holds offline_lane while readCurrentVersion is open.
          final editFuture = service.addVideoToList('offline_lane', _videoB);
          await readEntered.future;

          // A concurrent relay sync observes E0 (the already-cached revision)
          // and queues behind offline_lane's operation lane.
          final syncObserved = Completer<void>();
          when(
            () => h.client.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer((invocation) async* {
            yield* completedOwnedListSnapshot(invocation, [baseline]);
            if (!syncObserved.isCompleted) syncObserved.complete();
          });
          final syncFuture = service.fetchUserListsFromRelays(force: true);
          await syncObserved.future;
          await pumpEventQueue();

          // Pre-mutation read fails (e.g. one relay timed out).
          readFinish.complete(const CurrentVersionFailed(noRelay: false));

          // Signed-in offline draft staging returns false, but must retain the
          // user's edit as an offline draft instead of dropping it.
          expect(await editFuture, isFalse);
          await syncFuture;

          final saved = service.getListById(h.scoped('offline_lane'))!;
          expect(saved.videoEventIds, [_videoA, _videoB]);
          expect(saved.localEditDraft, isNotNull);
          expect(saved.localEditDraft!.desired.videoEventIds, [
            _videoA,
            _videoB,
          ]);
        },
      );

      test(
        'deleteOwnedList uses author-scoped lane even when a subscribed ownerless namesake precedes the owned list',
        () async {
          final ts = DateTime.utc(2026);
          final ownerlessNamesake = CuratedList(
            id: 'shared_dtag',
            name: 'Subscribed Ownerless',
            videoEventIds: const [_videoOther],
            createdAt: ts,
            updatedAt: ts,
          );
          final h = await _createHarness(initialLists: [ownerlessNamesake]);
          expect(await h.service.subscribeToList('shared_dtag'), isTrue);

          final ownedRemote = await _signedPublicListEvent(
            h.signer,
            owner: h.owner,
            id: 'shared_dtag',
            name: 'Owned Shared',
            videos: const [_videoA],
            createdAt: 1700000010,
          );
          h.remoteEvents.add(ownedRemote);
          await h.service.fetchUserListsFromRelays(force: true);
          expect(
            h.service.getListById(h.scoped('shared_dtag'))?.name,
            'Owned Shared',
          );

          final newerOwnedRemote = await _signedPublicListEvent(
            h.signer,
            owner: h.owner,
            id: 'shared_dtag',
            name: 'Owned Shared Newer',
            videos: const [_videoA, _videoRemote],
            createdAt: 1700000025,
          );

          final deleteEntered = Completer<void>();
          final deleteRelease = Completer<void>();
          when(() => h.client.publishEventAwaitOk(any())).thenAnswer((
            invocation,
          ) async {
            final event = invocation.positionalArguments.single as Event;
            h.publishedEvents.add(event);
            if (event.kind == 5 && !deleteEntered.isCompleted) {
              deleteEntered.complete();
              await deleteRelease.future;
            }
            return acceptedOutcome(event);
          });

          final deleteFuture = h.service.deleteOwnedList(
            h.scoped('shared_dtag'),
          );
          await deleteEntered.future;

          when(
            () => h.client.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer(
            (invocation) =>
                completedOwnedListSnapshot(invocation, [newerOwnedRemote]),
          );

          var syncDone = false;
          final syncFuture = h.service
              .fetchUserListsFromRelays(force: true)
              .whenComplete(() => syncDone = true);
          await pumpEventQueue();

          // Relay sync for $owner:shared_dtag must wait behind deleteOwnedList
          // on $owner:shared_dtag's lane instead of interleaving while delete
          // ran on ':shared_dtag'.
          expect(syncDone, isFalse);

          deleteRelease.complete();
          expect(await deleteFuture, isTrue);
          await syncFuture;

          expect(syncDone, isTrue);
          expect(h.service.getListById(h.scoped('shared_dtag')), isNull);
          expect(h.service.wasListDeleted(h.scoped('shared_dtag')), isTrue);
        },
      );

      test(
        'adopts NIP-01 equal-second tiebreak winner when draftless createList publish is superseded',
        () => withClock(Clock.fixed(DateTime.utc(2026, 6, 1, 12, 0, 10)), () async {
          final h = await _createHarness();
          Future<void>? competingSync;
          Event? tieWinner;
          String? createdListId;
          String? tieWinnerName;

          when(() => h.client.publishEventAwaitOk(any())).thenAnswer((
            invocation,
          ) async {
            final event = invocation.positionalArguments.single as Event;
            h.publishedEvents.add(event);
            createdListId = event.dTagValue;
            // Construct a competing signed event at the exact same second with
            // a lexicographically smaller event ID (NIP-01 tiebreak winner).
            for (var nonce = 0; nonce < 4096; nonce++) {
              final candidateName = 'Tie Winner $nonce';
              final candidate = await _signedPublicListEvent(
                h.signer,
                owner: h.owner,
                id: createdListId!,
                name: candidateName,
                videos: const [_videoRemote],
                createdAt: event.createdAt,
              );
              if (candidate.id.compareTo(event.id) < 0) {
                tieWinner = candidate;
                tieWinnerName = candidateName;
                break;
              }
            }
            expect(tieWinner, isNotNull);

            when(
              () => h.client.subscribe(
                any(),
                closeOnEose: true,
                onEose: any(named: 'onEose'),
              ),
            ).thenAnswer(
              (subInvocation) =>
                  completedOwnedListSnapshot(subInvocation, [tieWinner!]),
            );
            competingSync = h.service.fetchUserListsFromRelays(force: true);
            await pumpEventQueue();
            return acceptedOutcome(event);
          });

          final created = await h.service.createList(
            name: 'Local Created List',
          );
          expect(created, isNotNull);
          expect(competingSync, isNotNull);
          await competingSync;

          final saved = h.service.getListById(h.scoped(createdListId!))!;
          expect(saved.nostrEventId, tieWinner!.id);
          expect(saved.name, tieWinnerName);
          expect(saved.videoEventIds, [_videoRemote]);
          expect(saved.pendingRepublish, isFalse);
          expect(saved.hasRelayConflict, isFalse);
          expect(h.publishedEvents, hasLength(1));
        }),
      );

      test(
        'adopts NIP-01 equal-second tiebreak winner when draftless pendingRepublish row is superseded',
        () => withClock(
          Clock.fixed(DateTime.utc(2026, 6, 1, 12, 0, 10)),
          () async {
            final ts = DateTime.fromMillisecondsSinceEpoch(1700000010 * 1000);
            final h = await _createHarness();
            final olderEvent = await _signedPublicListEvent(
              h.signer,
              owner: h.owner,
              id: 'legacy_pending',
              name: 'Older Legacy',
              videos: const [_videoA],
              createdAt: 1700000010,
            );
            final legacyRow = CuratedList(
              id: 'legacy_pending',
              name: 'Pending Legacy Edit',
              pubkey: h.owner,
              videoEventIds: const [_videoA, _videoB],
              createdAt: ts,
              updatedAt: ts,
              nostrEventId: olderEvent.id,
              pendingRepublish: true,
            );
            await h.prefs.setString(
              CuratedListService.listsStorageKey,
              jsonEncode([legacyRow.toJson()]),
            );
            h.service.dispose();
            final service = CuratedListService(
              nostrService: h.client,
              authService: h.auth,
              prefs: h.prefs,
            );
            addTearDown(service.dispose);

            Future<void>? competingSync;
            Event? tieWinner;
            String? tieWinnerName;

            when(() => h.client.publishEventAwaitOk(any())).thenAnswer((
              invocation,
            ) async {
              final event = invocation.positionalArguments.single as Event;
              h.publishedEvents.add(event);
              for (var nonce = 0; nonce < 4096; nonce++) {
                final candidateName = 'Legacy Tie Winner $nonce';
                final candidate = await _signedPublicListEvent(
                  h.signer,
                  owner: h.owner,
                  id: 'legacy_pending',
                  name: candidateName,
                  videos: const [_videoRemote],
                  createdAt: event.createdAt,
                );
                if (candidate.id.compareTo(event.id) < 0) {
                  tieWinner = candidate;
                  tieWinnerName = candidateName;
                  break;
                }
              }
              expect(tieWinner, isNotNull);

              when(
                () => h.client.subscribe(
                  any(),
                  closeOnEose: true,
                  onEose: any(named: 'onEose'),
                ),
              ).thenAnswer(
                (subInvocation) =>
                    completedOwnedListSnapshot(subInvocation, [tieWinner!]),
              );
              competingSync = service.fetchUserListsFromRelays(force: true);
              await pumpEventQueue();
              return acceptedOutcome(event);
            });

            expect(
              await service.retryListSync(h.scoped('legacy_pending')),
              isFalse,
            );
            expect(competingSync, isNotNull);
            await competingSync;

            final saved = service.getListById(h.scoped('legacy_pending'))!;
            expect(saved.nostrEventId, tieWinner!.id);
            expect(saved.name, tieWinnerName);
            expect(saved.videoEventIds, [_videoRemote]);
            expect(saved.pendingRepublish, isFalse);
            expect(saved.hasRelayConflict, isFalse);
          },
        ),
      );
    },
  );
}
