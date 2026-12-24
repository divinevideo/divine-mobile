// ABOUTME: Regression tests for #10812 cross-device blocklist reconciliation.
// ABOUTME: Remote unblocks must stick without republishing stale blocks.

import 'dart:async';
import 'dart:convert';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/relay/relay_type.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    when(() => queryEvents(any())).thenAnswer((_) async => []);
    when(
      () => readCurrentVersion(
        kind: 30000,
        pubkey: any(named: 'pubkey'),
        dTag: 'block',
      ),
    ).thenAnswer((call) async {
      final author = call.namedArguments[#pubkey] as String;
      final events =
          (await queryEvents([
                Filter(authors: [author], kinds: [30000]),
              ]))
              .where(
                (event) =>
                    event.pubkey == author &&
                    event.kind == 30000 &&
                    event.tags.any(
                      (tag) =>
                          tag.length >= 2 && tag[0] == 'd' && tag[1] == 'block',
                    ),
              )
              .toList()
            ..sort(
              (a, b) => a.createdAt == b.createdAt
                  ? a.id.compareTo(b.id)
                  : b.createdAt.compareTo(a.createdAt),
            );
      return events.isEmpty
          ? const CurrentVersionAbsent()
          : CurrentVersionFound(events.first);
    });
    // Existing fixtures describe the network answer; adapt them to the
    // exhaustive current-version boundary used by the repository.
    when(
      () => readCurrentVersion(
        kind: any(named: 'kind'),
        pubkey: any(named: 'pubkey'),
      ),
    ).thenAnswer((call) async {
      final author = call.namedArguments[#pubkey] as String;
      final kind = call.namedArguments[#kind] as int;
      final result = await queryEventsDetailed(
        [
          Filter(authors: [author], kinds: [kind]),
        ],
        relayTypes: RelayType.network,
        useCache: false,
        requireAllRelaysSettled: true,
      );
      if (result.timedOut || result.noRelays) {
        return CurrentVersionFailed(noRelay: result.noRelays);
      }
      final events =
          result.events
              .where((e) => e.pubkey == author && e.kind == kind)
              .toList()
            ..sort(
              (a, b) => a.createdAt == b.createdAt
                  ? a.id.compareTo(b.id)
                  : b.createdAt.compareTo(a.createdAt),
            );
      final found = events.firstOrNull ?? _relayVersions[author];
      return found == null
          ? const CurrentVersionAbsent()
          : CurrentVersionFound(found);
    });
    when(
      () => subscribe(
        any(),
        relayTypes: RelayType.network,
        onStoredEventsStart: any(named: 'onStoredEventsStart'),
        onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
      ),
    ).thenAnswer((call) {
      startStoredEvents =
          call.namedArguments[#onStoredEventsStart] as void Function();
      endStoredEvents =
          call.namedArguments[#onStoredEventsEnd]
              as void Function(StoredEventsEnd);
      endStoredEvents(const StoredEventsEnd(deliveredEventCount: 0));
      return subscribe(call.positionalArguments.single as List<Filter>).map((
        event,
      ) {
        if (event.kind == 10000) {
          final previous = _relayVersions[event.pubkey];
          if (previous == null ||
              event.createdAt > previous.createdAt ||
              (event.createdAt == previous.createdAt &&
                  event.id.compareTo(previous.id) < 0)) {
            _relayVersions[event.pubkey] = event;
          }
        }
        return event;
      });
    });
  }

  late void Function() startStoredEvents;
  late void Function(StoredEventsEnd) endStoredEvents;
  final _relayVersions = <String, Event>{};
}

class _MockBlockListSigner extends Mock implements BlockListSigner {}

class _FakeEvent extends Fake implements Event {}

class _MockPrefs extends Mock implements SharedPreferences {}

void main() {
  const ourPubkey =
      '0000000000000000000000000000000000000000000000000000000000000001';
  const otherAccount =
      '0000000000000000000000000000000000000000000000000000000000000002';
  const targetA =
      '00000000000000000000000000000000000000000000000000000000000000aa';
  const targetB =
      '00000000000000000000000000000000000000000000000000000000000000bc';

  setUpAll(() {
    registerFallbackValue(const <int>[]);
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(const <Filter>[]);
  });

  Event buildOwnMuteList({
    List<String> pubkeys = const [],
    List<List<String>> extraTags = const [],
    String content = '',
    int createdAt = 2000,
    String? id,
    String author = ourPubkey,
  }) {
    final event = Event(
      author,
      10000,
      [
        for (final pk in pubkeys) ['p', pk],
        ...extraTags,
      ],
      content,
      createdAt: createdAt,
    );
    if (id != null) {
      event.id = id;
    }
    event.sig = 'signature';
    return event;
  }

  group('ContentBlocklistRepository cross-device reconciliation (#10812)', () {
    late _MockNostrClient mockClient;
    late _MockBlockListSigner mockSigner;
    late StreamController<Event> ownListStream;
    late int signedCounter;

    PublishOutcome accepted(Event event) => PublishOutcome(
      eventId: event.id,
      acceptedBy: const ['wss://relay.test'],
      rejectedBy: const {},
      noResponseFrom: const [],
    );

    void stubSigningAndPublishing({
      int Function()? createdAt,
      String author = ourPubkey,
      Future<void> Function()? beforeSign,
      Future<PublishOutcome> Function(Event event)? onPublish,
    }) {
      when(() => mockSigner.isAuthenticated).thenReturn(true);
      Future<Event> signFrom(Invocation invocation) async {
        if (beforeSign != null) await beforeSign();
        final stamp =
            invocation.namedArguments[#createdAt] as int? ??
            createdAt?.call() ??
            (3000 + ++signedCounter);
        return Event(
            author,
            invocation.namedArguments[#kind] as int,
            invocation.namedArguments[#tags] as List<List<String>>,
            invocation.namedArguments[#content] as String,
            createdAt: stamp,
          )
          ..id = 'signed-mute-${signedCounter.toString().padLeft(4, '0')}'
          ..sig = 'signature';
      }

      when(
        () => mockSigner.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer(signFrom);
      when(
        () => mockSigner.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer(signFrom);

      // Retiring the legacy block list publishes through this call.
      when(() => mockClient.publishEvent(any())).thenAnswer(
        (invocation) async => PublishSuccess(
          event: invocation.positionalArguments.first as Event,
        ),
      );
      when(() => mockClient.publishEventAwaitOk(any())).thenAnswer((
        invocation,
      ) async {
        final event = invocation.positionalArguments.first as Event;
        if (onPublish != null) return onPublish(event);
        return accepted(event);
      });
    }

    void stubMuteRead({
      List<Event> events = const [],
      bool timedOut = false,
      bool noRelays = false,
    }) {
      when(
        () => mockClient.queryEventsDetailed(
          any(),
          relayTypes: any(named: 'relayTypes'),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (
          events: events,
          timedOut: timedOut,
          noRelays: noRelays,
        ),
      );
    }

    String knownRelayState(List<String> keys) => jsonEncode({
      'version': 1,
      'remaining': null,
      'relaySnapshot': null,
      'relayEstablished': keys,
      'localDecisions': <String, bool>{},
      'accountedBlocks': <String, int>{},
      'accountedUnblocks': <String, int>{},
    });

    Future<SharedPreferences> createPrefs([
      Map<String, Object> initial = const {},
    ]) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'block_list_migrated_to_mute_list.$ourPubkey': true,
        'block_list_retired.$ourPubkey': true,
        ...initial,
      });
      return SharedPreferences.getInstance();
    }

    setUp(() {
      signedCounter = 0;
      mockClient = _MockNostrClient();
      mockSigner = _MockBlockListSigner();
      ownListStream = StreamController<Event>.broadcast();
      when(
        () => mockClient.subscribe(any()),
      ).thenAnswer((_) => ownListStream.stream);
      when(() => mockClient.queryEvents(any())).thenAnswer((_) async => []);
      stubSigningAndPublishing();
      stubMuteRead();
    });

    tearDown(() async {
      await ownListStream.close();
    });

    Event legacyList(List<String> keys) => Event(
      ourPubkey,
      30000,
      [
        ['d', 'block'],
        for (final key in keys) ['p', key],
      ],
      '',
      createdAt: 1000,
    );

    String syncState({
      List<String>? remaining,
      List<String>? snapshot,
      List<String> established = const [],
      List<String> provisional = const [],
      Map<String, bool> local = const {},
      Map<String, int> blocks = const {},
      Map<String, int> unblocks = const {},
    }) => jsonEncode({
      'version': 1,
      'remaining': remaining,
      'relaySnapshot': snapshot,
      'relayEstablished': established,
      'provisionalMutes': provisional,
      'localDecisions': local,
      'accountedBlocks': blocks,
      'accountedUnblocks': unblocks,
    });

    _MockPrefs trackedPrefs(
      Map<String, Object> storage, {
      Future<bool> Function(String, String)? writeString,
      Future<bool> Function(String, {required bool value})? writeBool,
    }) {
      final prefs = _MockPrefs();
      when(() => prefs.getString(any())).thenAnswer(
        (call) => storage[call.positionalArguments.single] as String?,
      );
      when(() => prefs.getBool(any())).thenAnswer(
        (call) => storage[call.positionalArguments.single] as bool?,
      );
      when(() => prefs.setString(any(), any())).thenAnswer((call) async {
        final key = call.positionalArguments[0] as String;
        final value = call.positionalArguments[1] as String;
        if (writeString != null && !await writeString(key, value)) return false;
        storage[key] = value;
        return true;
      });
      when(() => prefs.setBool(any(), any())).thenAnswer((call) async {
        final key = call.positionalArguments[0] as String;
        final value = call.positionalArguments[1] as bool;
        if (writeBool != null && !await writeBool(key, value: value)) {
          return false;
        }
        storage[key] = value;
        return true;
      });
      when(() => prefs.remove(any())).thenAnswer((call) async {
        storage.remove(call.positionalArguments.single);
        return true;
      });
      return prefs;
    }

    Future<void> connect(ContentBlocklistRepository repo) async {
      await repo.syncMuteListsInBackground(mockClient, ourPubkey);
      await repo.syncBlockListsInBackground(mockClient, mockSigner, ourPubkey);
    }

    for (final pendingUnblock in [false, true]) {
      test(
        'partial own additions retain DM ownership and the revocation barrier '
        '(pendingUnblock=$pendingUnblock)',
        () async {
          final prefs = await createPrefs({
            'blocklist_active_pubkey': ourPubkey,
            if (pendingUnblock)
              'pending_unblocks.$ourPubkey': jsonEncode({targetA: 1000}),
          });
          when(
            () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
          ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
          final committed = Completer<void>();
          final captures = <(String, Set<String>, int?)>[];
          final repo = ContentBlocklistRepository(
            prefs: prefs,
            onDmPeersHidden: (owner, peers, through, known) async {
              captures.add((owner, peers, through));
              await committed.future;
            },
          );
          addTearDown(repo.dispose);
          await connect(repo);
          final before = repo.dmHiddenRevision;
          ownListStream.add(buildOwnMuteList(pubkeys: [targetA]));
          await pumpEventQueue();
          if (pendingUnblock) {
            expect(repo.dmHiddenRevision, before);
            expect(captures, isEmpty);
            expect(repo.dmHiddenPubkeysForAccount(ourPubkey), isEmpty);
          } else {
            expect(repo.dmHiddenRevision, greaterThan(before));
            expect(captures, hasLength(1));
            expect(captures.single.$1, ourPubkey);
            expect(captures.single.$2, {targetA});
            expect(captures.single.$3, 2000);
            expect(repo.dmHiddenPubkeysForAccount(ourPubkey), isNull);
          }
          committed.complete();
          await pumpEventQueue();
          expect(
            repo.dmHiddenPubkeysForAccount(ourPubkey),
            pendingUnblock ? isEmpty : {targetA},
          );
        },
      );
    }

    test('remote unblock invalidates the DM ownership revision', () async {
      final prefs = await createPrefs({
        'blocklist_active_pubkey': ourPubkey,
        'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        'blocklist_sync_state.$ourPubkey': syncState(
          snapshot: [targetA],
          established: [targetA],
        ),
      });
      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);
      await connect(repo);
      final before = repo.dmHiddenRevision;
      stubMuteRead(events: [buildOwnMuteList()]);
      expect(await repo.refreshOwnMuteList(), isTrue);
      expect(repo.dmHiddenRevision, greaterThan(before));
      expect(repo.dmHiddenPubkeysForAccount(ourPubkey), isEmpty);
    });

    for (final provisional in [false, true]) {
      test('canonical hide recovery updates DM ownership before grants '
          '(provisional=$provisional)', () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'muted_users_list.$ourPubkey': jsonEncode(<String>[]),
          'blocklist_sync_state.$ourPubkey': syncState(
            snapshot: provisional ? [] : [targetA],
            established: provisional ? [] : [targetA],
            provisional: provisional ? [targetA] : [],
          ),
        });
        final committed = Completer<void>();
        final captures = <Set<String>>[];
        final repo = ContentBlocklistRepository(
          prefs: prefs,
          onDmPeersHidden: (owner, peers, through, known) async {
            captures.add(peers);
            await committed.future;
          },
        );
        addTearDown(repo.dispose);
        expect(repo.dmHiddenRevision, greaterThan(0));
        expect(captures, [
          {targetA},
        ]);
        expect(repo.dmHiddenPubkeysForAccount(ourPubkey), isNull);
        committed.complete();
        await pumpEventQueue();
        expect(repo.dmHiddenPubkeysForAccount(ourPubkey), {targetA});
      });
    }

    for (final accounted in ['none', 'block', 'unblock', 'newer-block']) {
      test('the prior DM block journal respects canonical intent ownership '
          '($accounted)', () async {
        final pending = accounted == 'none' || accounted == 'newer-block';
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          ContentBlocklistRepository.moderationJournalKey(
            ourPubkey,
          ): jsonEncode({
            'blocks': [targetA],
          }),
          'blocklist_sync_state.$ourPubkey': syncState(
            snapshot: [],
            blocks: accounted == 'block' || accounted == 'newer-block'
                ? {targetA: 1000}
                : {},
            unblocks: accounted == 'unblock' ? {targetA: 1000} : {},
          ),
          if (accounted == 'newer-block')
            'pending_blocks.$ourPubkey': jsonEncode({targetA: 2000}),
        });
        final sent = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            sent.add(event);
            return accepted(event);
          },
        );
        final captures = <Set<String>>[];
        final repo = ContentBlocklistRepository(
          prefs: prefs,
          onDmPeersHidden: (_, peers, _, _) async {
            captures.add(peers);
          },
        );
        addTearDown(repo.dispose);
        expect(repo.isBlocked(targetA), pending);
        await pumpEventQueue();
        if (pending) {
          expect(captures, [
            {targetA},
          ]);
          expect(
            jsonDecode(prefs.getString('pending_blocks.$ourPubkey')!) as Map,
            contains(targetA),
          );
        } else {
          expect(captures, isEmpty);
        }
        await connect(repo);
        expect(await repo.refreshOwnMuteList(), isTrue);
        if (pending) {
          expect(sent.single.tags, [
            ['p', targetA],
          ]);
        } else {
          expect(sent, isEmpty);
        }
        final restarted = ContentBlocklistRepository(
          prefs: prefs,
          onDmPeersHidden: (_, _, _, _) async {},
        );
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), pending);
      });
    }

    test(
      'clearing an offline runtime block cancels its pending intent',
      () async {
        final prefs = await createPrefs({'blocklist_active_pubkey': ourPubkey});
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        expect(await repo.blockUser(targetA), isFalse);
        await repo.clearRuntimeBlocks();
        expect(repo.isBlocked(targetA), isFalse);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), isFalse);
        expect(
          restarted.publishableBlockedPubkeysForAccount(ourPubkey),
          isEmpty,
        );
      },
    );

    test('a runtime clear waiting on journal cleanup cannot erase a newer '
        'reblock revision', () async {
      final storage = <String, Object>{'blocklist_active_pubkey': ourPubkey};
      final prefs = trackedPrefs(storage);
      final repo = ContentBlocklistRepository(
        prefs: prefs,
        onDmPeersHidden: (_, _, _, _) async {},
      );
      addTearDown(repo.dispose);
      expect(await repo.blockUser(targetA), isFalse);
      final started = Completer<void>();
      final finish = Completer<void>();
      var hold = true;
      final key = ContentBlocklistRepository.moderationJournalKey(ourPubkey);
      when(() => prefs.remove(key)).thenAnswer((_) async {
        if (hold) {
          hold = false;
          started.complete();
          await finish.future;
        }
        storage.remove(key);
        return true;
      });
      final clearing = repo.clearRuntimeBlocks();
      await started.future;
      expect(await repo.unblockUser(targetA), isFalse);
      expect(await repo.blockUser(targetA), isFalse);
      finish.complete();
      await clearing;
      expect(repo.isBlocked(targetA), isTrue);
      final restarted = ContentBlocklistRepository(prefs: prefs);
      addTearDown(restarted.dispose);
      expect(restarted.isBlocked(targetA), isTrue);
      expect(restarted.publishableBlockedPubkeysForAccount(ourPubkey), {
        targetA,
      });
    });

    test('runtime cleanup retains upgrade holds until an explicit unblock '
        'while clearing ordinary pending blocks', () async {
      final prefs = await createPrefs({
        'blocklist_active_pubkey': ourPubkey,
        'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        'blocklist_sync_state.$ourPubkey': syncState(local: {targetA: true}),
      });
      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);
      expect(await repo.blockUser(targetB), isFalse);
      await repo.clearRuntimeBlocks();
      expect(repo.isBlocked(targetA), isTrue);
      expect(repo.isBlocked(targetB), isFalse);
      expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);
      final heldRevision = repo.dmHiddenRevision;
      await repo.clearRuntimeBlocks();
      expect(repo.isBlocked(targetA), isTrue);
      expect(repo.dmHiddenRevision, heldRevision);
      final afterCleanup = ContentBlocklistRepository(prefs: prefs);
      addTearDown(afterCleanup.dispose);
      expect(afterCleanup.isBlocked(targetA), isTrue);
      expect(afterCleanup.isBlocked(targetB), isFalse);
      expect(await repo.unblockUser(targetA), isTrue);
      final afterUnblock = ContentBlocklistRepository(prefs: prefs);
      addTearDown(afterUnblock.dispose);
      expect(afterUnblock.isBlocked(targetA), isFalse);
      verifyNever(() => mockClient.publishEventAwaitOk(any()));
    });

    for (final previous in ['block', 'unblock']) {
      for (final cacheRefused in [false, true]) {
        test('a fresh DM journal intent survives typed-journal refusal '
            '(previous=$previous, cacheRefused=$cacheRefused)', () async {
          final storage = <String, Object>{
            'blocklist_active_pubkey': ourPubkey,
            'block_list_migrated_to_mute_list.$ourPubkey': true,
            'block_list_retired.$ourPubkey': true,
            'blocklist_sync_state.$ourPubkey': syncState(
              snapshot: [],
              established: [targetA],
              blocks: previous == 'block' ? {targetA: 1000} : {},
              unblocks: previous == 'unblock' ? {targetA: 1000} : {},
              local: previous == 'unblock' ? {targetA: false} : {},
            ),
          };
          final prefs = trackedPrefs(
            storage,
            writeString: (key, value) async =>
                key != 'pending_blocks.$ourPubkey' &&
                (!cacheRefused || key != 'blocked_users_list.$ourPubkey'),
          );
          final repo = ContentBlocklistRepository(
            prefs: prefs,
            onDmPeersHidden: (_, _, _, _) async {},
          );
          expect(await repo.blockUser(targetA), isFalse);
          repo.dispose();
          final restarted = ContentBlocklistRepository(
            prefs: prefs,
            onDmPeersHidden: (_, _, _, _) async {},
          );
          addTearDown(restarted.dispose);
          expect(restarted.isBlocked(targetA), isTrue);
          await connect(restarted);
          stubMuteRead(events: [buildOwnMuteList()]);
          expect(await restarted.refreshOwnMuteList(), isTrue);
          expect(restarted.isBlocked(targetA), isTrue);
        });
      }
    }

    for (final state in [
      'accounted-block',
      'accounted-unblock',
      'newer-unblock',
      'older-unblock',
      'newer-block',
      'older-block',
    ]) {
      test(
        'stamped DM recovery preserves exact intent ordering ($state)',
        () async {
          final shouldBlock =
              state == 'older-unblock' ||
              state == 'newer-block' ||
              state == 'older-block';
          final prefs = await createPrefs({
            'blocklist_active_pubkey': ourPubkey,
            ContentBlocklistRepository.moderationJournalKey(
              ourPubkey,
            ): jsonEncode({
              'blocks': [targetA],
              'blockIntents': {targetA: 2000},
            }),
            'blocklist_sync_state.$ourPubkey': syncState(
              snapshot: [],
              established: [targetA],
              blocks: {targetA: state == 'accounted-block' ? 2000 : 1000},
              unblocks: state == 'accounted-unblock' ? {targetA: 2000} : {},
            ),
            if (state == 'newer-unblock' || state == 'older-unblock')
              'pending_unblocks.$ourPubkey': jsonEncode({
                targetA: state == 'newer-unblock' ? 3000 : 1500,
              }),
            if (state == 'newer-block' || state == 'older-block')
              'pending_blocks.$ourPubkey': jsonEncode({
                targetA: state == 'newer-block' ? 3000 : 1500,
              }),
          });
          final sent = <Event>[];
          stubSigningAndPublishing(
            onPublish: (event) async {
              sent.add(event);
              return accepted(event);
            },
          );
          final repo = ContentBlocklistRepository(
            prefs: prefs,
            onDmPeersHidden: (_, _, _, _) async {},
          );
          addTearDown(repo.dispose);
          expect(repo.isBlocked(targetA), shouldBlock);
          await pumpEventQueue();
          if (shouldBlock) {
            expect(
              jsonDecode(prefs.getString('pending_blocks.$ourPubkey')!) as Map,
              {targetA: state == 'newer-block' ? 3000 : 2000},
            );
          }
          await connect(repo);
          expect(await repo.refreshOwnMuteList(), isTrue);
          expect(repo.isBlocked(targetA), shouldBlock);
          if (shouldBlock) {
            expect(sent.single.tags, [
              ['p', targetA],
            ]);
          } else {
            expect(
              sent.every(
                (event) => !event.tags.any(
                  (tag) => tag.length > 1 && tag[1] == targetA,
                ),
              ),
              isTrue,
            );
          }
          final restarted = ContentBlocklistRepository(
            prefs: prefs,
            onDmPeersHidden: (_, _, _, _) async {},
          );
          addTearDown(restarted.dispose);
          expect(restarted.isBlocked(targetA), shouldBlock);
        },
      );
    }

    test('exhaustive absence retires provisional DM ownership and completed '
        'grant-revocation markers', () async {
      final prefs = await createPrefs({
        'blocklist_active_pubkey': ourPubkey,
        'blocklist_sync_state.$ourPubkey': syncState(
          snapshot: [],
          provisional: [targetA],
        ),
      });
      final repo = ContentBlocklistRepository(
        prefs: prefs,
        knownIssuedHashes: (_, _) async => {},
        onDmPeersHidden: (_, _, _, _) async {},
      );
      addTearDown(repo.dispose);
      await pumpEventQueue();
      final before = repo.dmHiddenRevision;
      expect(
        prefs.containsKey(
          ContentBlocklistRepository.moderationJournalKey(ourPubkey),
        ),
        isTrue,
      );
      await connect(repo);
      expect(await repo.refreshOwnMuteList(), isTrue);
      await pumpEventQueue();
      expect(repo.dmHiddenRevision, greaterThan(before));
      expect(repo.dmHiddenPubkeysForAccount(ourPubkey), isEmpty);
      expect(
        prefs.containsKey(
          ContentBlocklistRepository.moderationJournalKey(ourPubkey),
        ),
        isFalse,
      );
    });

    test(
      'legacy migration captures the signed DM cutoff before publishing',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
        });
        when(() => mockClient.queryEvents(any())).thenAnswer(
          (_) async => [
            legacyList([targetA]),
          ],
        );
        final committed = Completer<void>();
        final cutoffs = <int?>[];
        final repo = ContentBlocklistRepository(
          prefs: prefs,
          knownIssuedHashes: (_, _) async =>
              fail('signed hide needs no adoption'),
          onDmPeersHidden: (owner, peers, through, known) async {
            expect(owner, ourPubkey);
            expect(peers, {targetA});
            expect(known, isEmpty);
            cutoffs.add(through);
            await committed.future;
          },
        );
        addTearDown(repo.dispose);
        await connect(repo);
        await pumpEventQueue();
        expect(cutoffs, [1000]);
        expect(repo.dmHiddenPubkeysForAccount(ourPubkey), isNull);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
        committed.complete();
        await pumpEventQueue();
        expect(repo.dmHiddenPubkeysForAccount(ourPubkey), {targetA});
        expect(
          prefs.getBool('block_list_migrated_to_mute_list.$ourPubkey'),
          isTrue,
        );
      },
    );

    test('a refused local-only unblock revokes grants from its optimistic '
        'unhidden interval', () async {
      final storage = <String, Object>{
        'blocklist_active_pubkey': ourPubkey,
        'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        'blocklist_sync_state.$ourPubkey': syncState(local: {targetA: true}),
      };
      var refuse = false;
      final started = Completer<void>();
      final finishWrite = Completer<void>();
      final finishRevocation = Completer<void>();
      final prefs = trackedPrefs(
        storage,
        writeString: (key, value) async {
          if (refuse && key == 'blocklist_sync_state.$ourPubkey') {
            refuse = false;
            started.complete();
            await finishWrite.future;
            return false;
          }
          return true;
        },
      );
      var snapshots = 0;
      final captures = <(int?, Set<String>)>[];
      final newHash = '2' * 64;
      final repo = ContentBlocklistRepository(
        prefs: prefs,
        knownIssuedHashes: (_, _) async => ++snapshots == 1 ? {} : {newHash},
        onDmPeersHidden: (owner, peers, through, known) async {
          expect(owner, ourPubkey);
          expect(peers, {targetA});
          captures.add((through, known));
          if (captures.length == 2) await finishRevocation.future;
        },
      );
      addTearDown(repo.dispose);
      await pumpEventQueue();
      expect(captures, hasLength(1));
      final hidden = repo.dmHiddenRevision;
      refuse = true;
      final unblocking = repo.unblockUser(targetA);
      await started.future;
      expect(repo.dmHiddenPubkeysForAccount(ourPubkey), isEmpty);
      expect(repo.dmHiddenRevision, greaterThan(hidden));
      final unhidden = repo.dmHiddenRevision;
      finishWrite.complete();
      expect(await unblocking, isFalse);
      await pumpEventQueue();
      expect(repo.dmHiddenRevision, greaterThan(unhidden));
      expect(repo.dmHiddenPubkeysForAccount(ourPubkey), isNull);
      expect(captures, hasLength(2));
      expect(captures.last.$1, isNotNull);
      expect(captures.last.$2, {newHash});
      finishRevocation.complete();
      await pumpEventQueue();
      expect(repo.dmHiddenPubkeysForAccount(ourPubkey), {targetA});
      verifyNever(() => mockClient.publishEventAwaitOk(any()));
    });

    for (final snapshot in [
      null,
      [targetA, targetB],
    ]) {
      for (final pendingUnblock in [false, true]) {
        test(
          'absent own list retains imported mutes across restart '
          '(snapshot=${snapshot != null}, pendingUnblock=$pendingUnblock)',
          () async {
            final prefs = await createPrefs({
              'blocklist_active_pubkey': ourPubkey,
              'muted_users_list.$ourPubkey': jsonEncode([targetA, targetB]),
              'blocklist_sync_state.$ourPubkey': syncState(
                snapshot: snapshot,
                established: [targetA, targetB],
              ),
              if (pendingUnblock)
                'pending_unblocks.$ourPubkey': jsonEncode({targetB: 1000}),
            });
            when(() => mockSigner.isAuthenticated).thenReturn(false);
            final repo = ContentBlocklistRepository(prefs: prefs);
            addTearDown(repo.dispose);
            await connect(repo);
            expect(await repo.refreshOwnMuteList(), isTrue);
            expect(repo.isMutedByUs(targetA), isTrue);
            expect(repo.isMutedByUs(targetB), !pendingUnblock);
            final restarted = ContentBlocklistRepository(prefs: prefs);
            addTearDown(restarted.dispose);
            expect(restarted.isMutedByUs(targetA), isTrue);
            expect(restarted.isMutedByUs(targetB), !pendingUnblock);
            // A signed empty replacement is stronger than an absent list.
            stubMuteRead(events: [buildOwnMuteList()]);
            await connect(restarted);
            expect(await restarted.refreshOwnMuteList(), isTrue);
            expect(restarted.isMutedByUs(targetA), isFalse);
            expect(restarted.isMutedByUs(targetB), isFalse);
            final afterEmpty = ContentBlocklistRepository(prefs: prefs);
            addTearDown(afterEmpty.dispose);
            expect(afterEmpty.isMutedByUs(targetA), isFalse);
            expect(afterEmpty.isMutedByUs(targetB), isFalse);
            verifyNever(() => mockClient.publishEventAwaitOk(any()));
          },
        );
      }
    }

    for (final throws in [false, true]) {
      test('an unrelated mute-cache save cannot export a refused overlay '
          '(${throws ? 'exception' : 'refusal'})', () async {
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'block_list_migrated_to_mute_list.$ourPubkey': true,
          'block_list_retired.$ourPubkey': true,
          'muted_users_list.$ourPubkey': jsonEncode([targetB]),
          'blocklist_sync_state.$ourPubkey': syncState(),
        };
        var refuse = true;
        final prefs = trackedPrefs(
          storage,
          writeString: (key, value) async {
            storage[key] = value;
            if (key == 'blocklist_sync_state.$ourPubkey' && refuse) {
              refuse = false;
              if (throws) throw StateError('Refused overlay');
              return false;
            }
            return true;
          },
        );
        when(
          () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
        final repo = ContentBlocklistRepository(prefs: prefs);
        await connect(repo);
        ownListStream.add(buildOwnMuteList(pubkeys: [targetA]));
        await pumpEventQueue();
        expect(repo.isMutedByUs(targetA), isTrue);
        expect(await repo.unblockUser(targetB), isFalse);
        expect(
          jsonDecode(storage['muted_users_list.$ourPubkey']! as String),
          isNot(contains(targetA)),
        );
        repo.dispose();
        when(
          () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
        ).thenAnswer((_) async => const CurrentVersionAbsent());
        final sent = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            sent.add(event);
            return accepted(event);
          },
        );
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isMutedByUs(targetA), isFalse);
        expect(restarted.isMutedByUs(targetB), isFalse);
        await connect(restarted);
        expect(await restarted.blockUser(otherAccount), isTrue);
        expect(sent.single.tags, [
          ['p', otherAccount],
        ]);
        final record =
            jsonDecode(
                  storage['blocklist_sync_state.$ourPubkey']! as String,
                )
                as Map<String, dynamic>;
        expect(record['relayEstablished'], isNot(contains(targetA)));
      });
    }

    test(
      'legacy mute-cache migration excludes a refused provisional overlay',
      () async {
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'block_list_migrated_to_mute_list.$ourPubkey': true,
          'block_list_retired.$ourPubkey': true,
          'muted_users_list': jsonEncode([targetB]),
          'blocked_users_list': jsonEncode(<String>[]),
          'blocked_users_list.$ourPubkey': jsonEncode(<String>[]),
          'blocklist_sync_state.$ourPubkey': syncState(),
        };
        var refuse = true;
        final prefs = trackedPrefs(
          storage,
          writeString: (key, value) async {
            storage[key] = value;
            if (key == 'blocklist_sync_state.$ourPubkey' && refuse) {
              refuse = false;
              return false;
            }
            return true;
          },
        );
        final migrationStarted = Completer<void>();
        final finishMigration = Completer<void>();
        when(() => prefs.remove('blocked_users_list')).thenAnswer((_) async {
          migrationStarted.complete();
          await finishMigration.future;
          storage.remove('blocked_users_list');
          return true;
        });
        when(
          () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        await migrationStarted.future;
        ownListStream.add(buildOwnMuteList(pubkeys: [targetA]));
        await pumpEventQueue();
        expect(repo.isMutedByUs(targetA), isTrue);
        expect(repo.isMutedByUs(targetB), isTrue);
        finishMigration.complete();
        await pumpEventQueue();
        expect(
          jsonDecode(storage['muted_users_list.$ourPubkey']! as String),
          [targetB],
        );
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isMutedByUs(targetA), isFalse);
        expect(restarted.isMutedByUs(targetB), isTrue);
      },
    );

    for (final throws in [false, true]) {
      test(
        'failed metadata writes cannot poison the preference hydration cache '
        '(${throws ? 'exception' : 'refusal'})',
        () async {
          final cache = <String, String>{
            'blocklist_active_pubkey': ourPubkey,
            'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
            'blocklist_sync_state.$ourPubkey': syncState(
              local: {targetA: true},
            ),
          };
          final prefs = _MockPrefs();
          when(
            () => prefs.getString(any()),
          ).thenAnswer((call) => cache[call.positionalArguments.single]);
          when(() => prefs.getBool(any())).thenReturn(true);
          when(() => prefs.setString(any(), any())).thenAnswer((call) async {
            final key = call.positionalArguments[0] as String;
            // SharedPreferences changes its cache before the platform result.
            cache[key] = call.positionalArguments[1] as String;
            if (throws) throw StateError('Platform write failed');
            return false;
          });
          final repo = ContentBlocklistRepository(prefs: prefs);
          addTearDown(repo.dispose);
          expect(await repo.unblockUser(targetA), isFalse);
          expect(repo.isBlocked(targetA), isTrue);
          final recreated = ContentBlocklistRepository(prefs: prefs);
          addTearDown(recreated.dispose);
          expect(recreated.isBlocked(targetA), isTrue);
        },
      );
    }

    for (final reverse in [false, true]) {
      for (final acceptFirst in [false, true]) {
        for (final acceptSecond in [false, true]) {
          test(
            'distinct local holds commit only accepted decisions '
            '(reverse=$reverse first=$acceptFirst second=$acceptSecond)',
            () async {
              final firstTarget = reverse ? targetB : targetA;
              final secondTarget = reverse ? targetA : targetB;
              final storage = <String, Object>{
                'blocklist_active_pubkey': ourPubkey,
                'blocked_users_list.$ourPubkey': jsonEncode([targetA, targetB]),
                'blocklist_sync_state.$ourPubkey': syncState(
                  local: {targetA: true, targetB: true},
                ),
              };
              final firstStarted = Completer<void>();
              final finishFirst = Completer<bool>();
              final finishSecond = Completer<bool>();
              var metadataWrites = 0;
              final prefs = trackedPrefs(
                storage,
                writeString: (key, value) async {
                  if (key != 'blocklist_sync_state.$ourPubkey') return true;
                  final order = ++metadataWrites;
                  if (order == 1) {
                    firstStarted.complete();
                    return finishFirst.future;
                  }
                  return finishSecond.future;
                },
              );
              final repo = ContentBlocklistRepository(prefs: prefs);
              addTearDown(repo.dispose);
              final first = repo.unblockUser(firstTarget);
              await firstStarted.future;
              final second = repo.unblockUser(secondTarget);
              await pumpEventQueue();
              expect(repo.isBlocked(firstTarget), isFalse);
              expect(repo.isBlocked(secondTarget), isFalse);
              expect(
                metadataWrites,
                1,
                reason: 'the later write cannot overtake the earlier write',
              );
              // Complete the later operation first; it must still use the
              // committed result of the earlier operation.
              finishSecond.complete(acceptSecond);
              finishFirst.complete(acceptFirst);
              expect(await first, acceptFirst);
              expect(await second, acceptSecond);
              expect(repo.isBlocked(firstTarget), !acceptFirst);
              expect(repo.isBlocked(secondTarget), !acceptSecond);
              final restarted = ContentBlocklistRepository(prefs: prefs);
              addTearDown(restarted.dispose);
              expect(restarted.isBlocked(firstTarget), !acceptFirst);
              expect(restarted.isBlocked(secondTarget), !acceptSecond);
            },
          );
        }
      }
    }

    for (final acceptFirst in [false, true]) {
      for (final acceptSecond in [false, true]) {
        test('overlapping local unblocks retain the latest committed decision '
            '(first=$acceptFirst second=$acceptSecond)', () async {
          final storage = <String, Object>{
            'blocklist_active_pubkey': ourPubkey,
            'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
            'blocklist_sync_state.$ourPubkey': syncState(
              local: {targetA: true},
            ),
          };
          final started = Completer<void>();
          final finish = Completer<bool>();
          var writes = 0;
          final prefs = trackedPrefs(
            storage,
            writeString: (key, value) async {
              if (key != 'blocklist_sync_state.$ourPubkey') return true;
              if (++writes == 1) {
                started.complete();
                return finish.future;
              }
              return acceptSecond;
            },
          );
          final repo = ContentBlocklistRepository(prefs: prefs);
          addTearDown(repo.dispose);
          final first = repo.unblockUser(targetA);
          await started.future;
          final second = repo.unblockUser(targetA);
          finish.complete(acceptFirst);
          expect(await first, acceptFirst);
          expect(await second, acceptSecond);
          final protected = !acceptFirst && !acceptSecond;
          expect(repo.isBlocked(targetA), protected);
          final restarted = ContentBlocklistRepository(prefs: prefs);
          addTearDown(restarted.dispose);
          expect(restarted.isBlocked(targetA), protected);
        });
      }
    }

    test(
      'an explicit unblock supersedes hold classification still being written',
      () async {
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'block_list_migrated_to_mute_list.$ourPubkey': true,
          'block_list_retired.$ourPubkey': true,
        };
        final started = Completer<void>();
        final finish = Completer<void>();
        final prefs = trackedPrefs(
          storage,
          writeString: (key, value) async {
            if (key == 'blocklist_sync_state.$ourPubkey' &&
                !started.isCompleted) {
              started.complete();
              await finish.future;
            }
            return true;
          },
        );
        stubMuteRead(events: [buildOwnMuteList()]);
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        final refreshing = repo.refreshOwnMuteList();
        await started.future;
        final unblocking = repo.unblockUser(targetA);
        expect(repo.isBlocked(targetA), isFalse);
        finish.complete();
        expect(await refreshing, isTrue);
        expect(await unblocking, isTrue);
        await pumpEventQueue();
        expect(repo.isBlocked(targetA), isFalse);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), isFalse);
      },
    );

    test(
      'a later remote mute cannot export a local-only hold to publishers',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': syncState(local: {targetA: true}),
        });
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        final sent = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            sent.add(event);
            return accepted(event);
          },
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(repo.isBlocked(targetA), isTrue);
        expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);
        expect(await repo.blockUser(targetB), isTrue);
        expect(sent.single.tags, [
          ['p', targetA],
          ['p', targetB],
        ], reason: 'ordinary kind10000 writes preserve the remote mute');
        expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), {targetB});
      },
    );

    test(
      'unblocking a restarted local hold preserves '
      'its known remote mute intent',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': syncState(
            snapshot: [targetA],
            established: [targetA],
            local: {targetA: true},
          ),
        });
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        expect(
          await repo.unblockUser(targetA),
          isFalse,
          reason: 'removing a known remote mute still needs publication',
        );
        expect(
          jsonDecode(prefs.getString('pending_unblocks.$ourPubkey')!) as Map,
          contains(targetA),
        );
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), isFalse);
        expect(restarted.isMutedByUs(targetA), isFalse);
      },
    );

    test(
      'a confirmed explicit global block supersedes its local-only hold',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
          'blocklist_sync_state.$ourPubkey': syncState(local: {targetA: true}),
        });
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), {targetA});
        await connect(repo);
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), {targetA});
        final state =
            jsonDecode(prefs.getString('blocklist_sync_state.$ourPubkey')!)
                as Map;
        expect(state['localDecisions'], isNot(contains(targetA)));
      },
    );

    test(
      'partial migration never imports an accounted entry after restart',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA, targetB]),
          'pending_blocks.$ourPubkey': jsonEncode({
            targetA: 1000,
            targetB: 1000,
          }),
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
        });
        when(() => mockClient.queryEvents(any())).thenAnswer(
          (_) async => [
            legacyList([targetA, targetB]),
          ],
        );
        when(() => mockSigner.isAuthenticated).thenReturn(false);
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        final first = ContentBlocklistRepository(prefs: prefs);
        await connect(first);
        expect(await first.refreshOwnMuteList(), isTrue);
        expect(
          jsonDecode(prefs.getString('pending_blocks.$ourPubkey')!) as Map,
          isNot(contains(targetA)),
        );
        stubMuteRead(events: [buildOwnMuteList(createdAt: 6000)]);
        expect(await first.refreshOwnMuteList(), isTrue);
        expect(first.isBlocked(targetA), isFalse);
        first.dispose();

        final sent = <Event>[];
        stubSigningAndPublishing(
          createdAt: () => 7000,
          onPublish: (event) async {
            sent.add(event);
            return accepted(event);
          },
        );
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        await connect(restarted);
        await pumpEventQueue();
        await restarted.refreshOwnMuteList();
        expect(restarted.isBlocked(targetA), isFalse);
        expect(restarted.isBlocked(targetB), isTrue);
        expect(sent, isNotEmpty);
        expect(
          sent.expand((event) => event.tags),
          isNot(contains(equals(['p', targetA]))),
        );
        expect(
          sent.expand((event) => event.tags),
          contains(equals(['p', targetB])),
        );
      },
    );

    test(
      'a cached migration entry never becomes a permanent local-only hold',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
        });
        when(() => mockClient.queryEvents(any())).thenAnswer(
          (_) async => [
            legacyList([targetA]),
          ],
        );
        stubMuteRead(events: [buildOwnMuteList()]);
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(
          repo.isBlocked(targetA),
          isTrue,
          reason: 'known legacy ownership preserves protection until migration',
        );
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        await pumpEventQueue();
        final metadata =
            jsonDecode(prefs.getString('blocklist_sync_state.$ourPubkey')!)
                as Map;
        expect(metadata['localDecisions'], isNot(contains(targetA)));
        stubMuteRead(events: [buildOwnMuteList(createdAt: 7000)]);
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(repo.isBlocked(targetA), isFalse);
      },
    );

    for (final phase in ['ownership', 'confirmation']) {
      test('refused $phase metadata cannot retire migration intents', () async {
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
          if (phase == 'confirmation')
            'blocklist_sync_state.$ourPubkey': syncState(remaining: [targetA]),
        };
        var metadataWrites = 0;
        final prefs = trackedPrefs(
          storage,
          writeString: (key, value) async {
            if (key != 'blocklist_sync_state.$ourPubkey') return true;
            metadataWrites++;
            // Existing ownership is durable; refuse the later progress write.
            return phase == 'confirmation' && metadataWrites == 1;
          },
        );
        when(() => mockClient.queryEvents(any())).thenAnswer(
          (_) async => [
            legacyList([targetA]),
          ],
        );
        when(() => mockSigner.isAuthenticated).thenReturn(false);
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        expect(await repo.refreshOwnMuteList(), isFalse);
        expect(
          jsonDecode(storage['pending_blocks.$ourPubkey']! as String) as Map,
          contains(targetA),
        );
        expect(repo.isBlocked(targetA), isTrue);
        expect(storage['block_list_migrated_to_mute_list.$ourPubkey'], isFalse);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      });
    }

    test(
      'durable empty cohort survives a refused completion flag '
      'and stale journal',
      () async {
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
          'blocklist_sync_state.$ourPubkey': syncState(remaining: [targetA]),
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
        };
        final prefs = trackedPrefs(
          storage,
          writeBool: (_, {required value}) async => false,
        );
        when(() => mockClient.queryEvents(any())).thenAnswer(
          (_) async => [
            legacyList([targetA]),
          ],
        );
        when(() => mockSigner.isAuthenticated).thenReturn(false);
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        final first = ContentBlocklistRepository(prefs: prefs);
        await connect(first);
        expect(await first.refreshOwnMuteList(), isFalse);
        expect(
          jsonDecode(storage['pending_blocks.$ourPubkey']! as String) as Map,
          contains(targetA),
        );
        final metadata =
            jsonDecode(storage['blocklist_sync_state.$ourPubkey']! as String)
                as Map;
        expect(metadata['remaining'], isEmpty);
        expect(metadata['accountedBlocks'], {targetA: 1000});
        first.dispose();

        stubMuteRead(events: [buildOwnMuteList(createdAt: 6000)]);
        final sent = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            sent.add(event);
            return accepted(event);
          },
        );
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        await connect(restarted);
        await pumpEventQueue();
        await restarted.refreshOwnMuteList();
        expect(
          sent.expand((event) => event.tags),
          isNot(contains(equals(['p', targetA]))),
        );
        expect(
          restarted.publishableBlockedPubkeysForAccount(ourPubkey),
          isEmpty,
        );
      },
    );

    test(
      'upgrade local-only hold survives restart and unrelated publication',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        });
        stubMuteRead(events: [buildOwnMuteList()]);
        final sent = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            sent.add(event);
            return accepted(event);
          },
        );
        final first = ContentBlocklistRepository(prefs: prefs);
        await connect(first);
        expect(await first.refreshOwnMuteList(), isTrue);
        expect(first.isBlocked(targetA), isTrue);
        expect(first.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);
        expect(await first.blockUser(targetB), isTrue);
        expect(sent.single.tags, [
          ['p', targetB],
        ]);
        first.dispose();

        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.shouldFilterFromFeeds(targetA), isTrue);
        expect(restarted.canUnblock(targetA), isTrue);
        await connect(restarted);
        expect(await restarted.refreshOwnMuteList(), isTrue);
        expect(await restarted.unblockUser(targetA), isTrue);
        expect(restarted.isBlocked(targetA), isFalse);
        expect(
          sent,
          hasLength(1),
          reason: 'local-only unblock requires no Nostr event',
        );
        // A crash before cache cleanup must not restore the lifted hold.
        await prefs.setString(
          'blocked_users_list.$ourPubkey',
          jsonEncode([targetA]),
        );
        final afterCrash = ContentBlocklistRepository(prefs: prefs);
        addTearDown(afterCrash.dispose);
        expect(afterCrash.isBlocked(targetA), isFalse);
      },
    );

    test(
      'relay-established cache still follows a remote unblock after restart',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        });
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        final first = ContentBlocklistRepository(prefs: prefs);
        await connect(first);
        expect(await first.refreshOwnMuteList(), isTrue);
        first.dispose();
        stubMuteRead(events: [buildOwnMuteList(createdAt: 6000)]);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        await connect(restarted);
        expect(await restarted.refreshOwnMuteList(), isTrue);
        expect(restarted.isBlocked(targetA), isFalse);
      },
    );

    for (final present in [false, true]) {
      test('confirmed relay membership recovers before the mute cache write '
          '(${present ? 'added' : 'removed'})', () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'muted_users_list.$ourPubkey': jsonEncode(present ? [] : [targetA]),
          'blocklist_sync_state.$ourPubkey': syncState(
            snapshot: present ? [targetA] : [],
            established: [targetA],
          ),
        });
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        expect(repo.isMutedByUs(targetA), present);
      });
    }

    test(
      'legacy key cleanup cannot restore an already accounted journal',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'pending_blocks': jsonEncode({targetA: 1000}),
          'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
          'blocklist_sync_state.$ourPubkey': syncState(
            remaining: [],
            snapshot: [],
            established: [targetA],
            blocks: {targetA: 1000},
          ),
        });
        stubMuteRead(events: [buildOwnMuteList()]);
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        await pumpEventQueue();
        expect(repo.isBlocked(targetA), isFalse);
        expect(await repo.refreshOwnMuteList(), isTrue);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      },
    );

    test(
      'legacy key cleanup cannot restore an acknowledged unblock '
      'over a reblock',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'pending_unblocks': jsonEncode({targetA: 1000}),
          'pending_unblocks.$ourPubkey': jsonEncode({targetA: 1000}),
          'blocklist_sync_state.$ourPubkey': syncState(
            remaining: [],
            snapshot: [],
            established: [targetA],
            unblocks: {targetA: 1000},
          ),
        });
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        await pumpEventQueue();
        expect(prefs.getString('pending_unblocks'), isNull);
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(
          repo.isMutedByUs(targetA),
          isTrue,
          reason: 'the old completed unblock must not suppress a newer mute',
        );
        await pumpEventQueue();
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isMutedByUs(targetA), isTrue);
        expect(restarted.shouldFilterFromFeeds(targetA), isTrue);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      },
    );

    test(
      'explicit owner erasure removes recovery state and keeps other accounts',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'muted_users_list.$ourPubkey': jsonEncode([targetB]),
          'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
          'pending_unblocks.$ourPubkey': jsonEncode({targetB: 1000}),
          'blocklist_sync_state.$ourPubkey': syncState(
            local: {targetA: true},
            provisional: [otherAccount],
          ),
          'severed_followers_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$otherAccount': syncState(
            local: {targetB: true},
          ),
        });
        final before = ContentBlocklistRepository(prefs: prefs);
        expect(before.isBlocked(targetA), isTrue);
        expect(before.isMutedByUs(otherAccount), isTrue);
        await pumpEventQueue();
        before.dispose();
        for (final key in ContentBlocklistRepository.localAccountKeys(
          ourPubkey,
        )) {
          expect(await prefs.remove(key), isTrue);
        }
        final cleared = ContentBlocklistRepository(prefs: prefs);
        addTearDown(cleared.dispose);
        expect(cleared.blockedPubkeysForAccount(ourPubkey), isEmpty);
        expect(cleared.currentState.mutedPubkeys, isEmpty);
        expect(prefs.getString('pending_blocks.$ourPubkey'), isNull);
        expect(prefs.getString('pending_unblocks.$ourPubkey'), isNull);
        expect(
          prefs.getBool('block_list_migrated_to_mute_list.$ourPubkey'),
          isNull,
        );
        expect(prefs.getBool('block_list_retired.$ourPubkey'), isNull);
        expect(prefs.getString('severed_followers_list.$ourPubkey'), isNull);
        await prefs.setString('blocklist_active_pubkey', otherAccount);
        final retained = ContentBlocklistRepository(prefs: prefs);
        addTearDown(retained.dispose);
        expect(retained.isBlocked(targetB), isTrue);
        expect(retained.shouldFilterFromFeeds(targetB), isTrue);
      },
    );

    test(
      'an acknowledged unblock cannot erase a newer remote reblock on restart',
      () async {
        final prefs = await createPrefs({'blocklist_active_pubkey': ourPubkey});
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(repo.isMutedByUs(targetA), isTrue);
        expect(await repo.unblockUser(targetA), isTrue);
        expect(repo.isMutedByUs(targetA), isFalse);
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA], createdAt: 7000),
          ],
        );
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(repo.isMutedByUs(targetA), isTrue);
        await pumpEventQueue();
        expect(
          jsonDecode(prefs.getString('muted_users_list.$ourPubkey')!),
          contains(targetA),
        );
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isMutedByUs(targetA), isTrue);
        expect(restarted.shouldFilterFromFeeds(targetA), isTrue);
      },
    );

    test(
      'same-clock new block cannot alias an accounted unblock on restart',
      () async {
        const futureTimestamp = 99999999999;
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_unblocks.$ourPubkey': jsonEncode({targetA: futureTimestamp}),
          'blocklist_sync_state.$ourPubkey': syncState(
            remaining: [],
            established: [targetA],
            unblocks: {targetA: futureTimestamp},
          ),
        });
        stubMuteRead(timedOut: true);
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        expect(repo.isBlocked(targetA), isFalse);
        await connect(repo);
        expect(await repo.blockUser(targetA), isFalse);
        final pending =
            jsonDecode(prefs.getString('pending_blocks.$ourPubkey')!) as Map;
        expect(pending[targetA], greaterThan(futureTimestamp));
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), isTrue);
      },
    );

    for (final finalUnblock in [false, true]) {
      test('local-only unblock persistence preserves a concurrent '
          '${finalUnblock ? 'final unblock' : 'reblock'}', () async {
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': syncState(local: {targetA: true}),
          'block_list_migrated_to_mute_list.$ourPubkey': true,
          'block_list_retired.$ourPubkey': true,
        };
        final started = Completer<void>();
        final finish = Completer<void>();
        final prefs = trackedPrefs(
          storage,
          writeString: (key, value) async {
            if (key == 'blocklist_sync_state.$ourPubkey' &&
                !started.isCompleted) {
              started.complete();
              await finish.future;
            }
            return true;
          },
        );
        stubMuteRead(timedOut: true);
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        final unblocking = repo.unblockUser(targetA);
        await started.future;
        final edits = <Future<bool>>[repo.blockUser(targetA)];
        if (finalUnblock) edits.add(repo.unblockUser(targetA));
        finish.complete();
        await unblocking;
        await Future.wait(edits);
        expect(repo.isBlocked(targetA), !finalUnblock);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), !finalUnblock);
      });
    }

    test(
      'a local hold also on relay preserves a reblock during metadata write',
      () async {
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': syncState(
            snapshot: [targetA],
            established: [targetA],
            local: {targetA: true},
          ),
          'block_list_migrated_to_mute_list.$ourPubkey': true,
          'block_list_retired.$ourPubkey': true,
        };
        var armed = false;
        final started = Completer<void>();
        final finish = Completer<void>();
        final prefs = trackedPrefs(
          storage,
          writeString: (key, value) async {
            if (armed &&
                key == 'blocklist_sync_state.$ourPubkey' &&
                !started.isCompleted) {
              started.complete();
              await finish.future;
            }
            return true;
          },
        );
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        expect(await repo.refreshOwnMuteList(), isTrue);
        armed = true;
        final unblocking = repo.unblockUser(targetA);
        await started.future;
        final reblocking = repo.blockUser(targetA);
        finish.complete();
        await unblocking;
        await reblocking;
        expect(repo.isBlocked(targetA), isTrue);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), isTrue);
      },
    );

    test(
      'refused local-only unblock persistence retains its protection',
      () async {
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': syncState(local: {targetA: true}),
        };
        final prefs = trackedPrefs(
          storage,
          writeString: (key, value) async =>
              key != 'blocklist_sync_state.$ourPubkey',
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        expect(await repo.unblockUser(targetA), isFalse);
        expect(repo.isBlocked(targetA), isTrue);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), isTrue);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      },
    );

    test(
      'local unblock tombstone defeats stale cache even with relay provenance',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': syncState(
            established: [targetA],
            local: {targetA: false},
          ),
        });
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        expect(repo.isBlocked(targetA), isFalse);
        await connect(repo);
        expect(await repo.blockUser(targetA), isTrue);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(
          restarted.isBlocked(targetA),
          isTrue,
          reason:
              'a newly acknowledged explicit block supersedes the tombstone',
        );
      },
    );

    test(
      'a recovery record with the wrong preference type fails closed',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': true,
        });
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        expect(await repo.refreshOwnMuteList(), isFalse);
        expect(repo.isBlocked(targetA), isTrue);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      },
    );

    for (final invalid in [
      'not json',
      '{"version":2}',
      '{"version":1}',
      jsonEncode({
        ...jsonDecode(syncState()) as Map<String, dynamic>,
        'provisionalMutes': null,
      }),
      jsonEncode({
        ...jsonDecode(syncState()) as Map<String, dynamic>,
        'provisionalMutes': [1],
      }),
    ]) {
      test('unknown or corrupt metadata fails closed: $invalid', () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_blocks.$ourPubkey': jsonEncode({targetB: 1000}),
          'blocklist_sync_state.$ourPubkey': invalid,
        });
        stubMuteRead(events: [buildOwnMuteList()]);
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        expect(await repo.refreshOwnMuteList(), isFalse);
        expect(repo.isBlocked(targetA), isTrue);
        expect(repo.isBlocked(targetB), isTrue);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      });
    }

    for (final phase in ['ownership', 'confirmation']) {
      for (final change in ['account', 'client']) {
        test(
          '$change switch during $phase metadata persistence '
          'cannot apply old read',
          () async {
            final storage = <String, Object>{
              'blocklist_active_pubkey': ourPubkey,
              'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
              if (phase == 'confirmation')
                'blocklist_sync_state.$ourPubkey': knownRelayState([targetA]),
              'block_list_migrated_to_mute_list.$ourPubkey':
                  phase == 'confirmation',
              'block_list_retired.$ourPubkey': true,
            };
            final started = Completer<void>();
            final finish = Completer<void>();
            final prefs = trackedPrefs(
              storage,
              writeString: (key, value) async {
                if (key == 'blocklist_sync_state.$ourPubkey' &&
                    !started.isCompleted) {
                  started.complete();
                  await finish.future;
                }
                return true;
              },
            );
            when(() => mockClient.queryEvents(any())).thenAnswer(
              (_) async => [
                legacyList([targetA]),
              ],
            );
            when(() => mockSigner.isAuthenticated).thenReturn(false);
            stubMuteRead(events: [buildOwnMuteList()]);
            final repo = ContentBlocklistRepository(prefs: prefs);
            addTearDown(repo.dispose);
            await connect(repo);
            final refreshing = repo.refreshOwnMuteList();
            await started.future;
            if (change == 'account') {
              await repo.syncMuteListsInBackground(mockClient, otherAccount);
            } else {
              final replacement = _MockNostrClient();
              when(
                () => replacement.subscribe(any()),
              ).thenAnswer((_) => const Stream.empty());
              await repo.syncMuteListsInBackground(replacement, ourPubkey);
            }
            finish.complete();
            expect(await refreshing, isFalse);
            if (change == 'account') {
              expect(repo.blockedPubkeysForAccount(otherAccount), isEmpty);
              expect(
                storage,
                isNot(contains('blocklist_sync_state.$otherAccount')),
              );
            } else {
              expect(repo.isBlocked(targetA), isTrue);
            }
          },
        );
      }
    }

    for (final published in [true, false]) {
      for (final sequence in [
        'unblock',
        'unblock-reblock',
        'unblock-reblock-unblock',
      ]) {
        test(
          'startup ownership preserves $sequence with '
          '${published ? 'published' : 'unpublished'} migration',
          () async {
            final prefs = await createPrefs({
              'blocklist_active_pubkey': ourPubkey,
              'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
              'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
              'block_list_migrated_to_mute_list.$ourPubkey': false,
              'block_list_retired.$ourPubkey': false,
            });
            final legacyRead = Completer<List<Event>>();
            when(
              () => mockClient.queryEvents(any()),
            ).thenAnswer((_) => legacyRead.future);
            var networkEvent = buildOwnMuteList(
              pubkeys: published ? [targetA] : [],
            );
            when(
              () =>
                  mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
            ).thenAnswer((_) async => CurrentVersionFound(networkEvent));
            stubSigningAndPublishing(
              onPublish: (event) async {
                networkEvent = event;
                return accepted(event);
              },
            );
            when(() => mockClient.publishEvent(any())).thenAnswer(
              (c) async =>
                  PublishSuccess(event: c.positionalArguments[0] as Event),
            );
            final repo = ContentBlocklistRepository(prefs: prefs);
            addTearDown(repo.dispose);
            await repo.syncMuteListsInBackground(mockClient, ourPubkey);
            await repo.syncBlockListsInBackground(
              mockClient,
              mockSigner,
              ourPubkey,
            );
            final refreshing = repo.refreshOwnMuteList();
            await pumpEventQueue();
            final pendingDuringDiscovery =
                jsonDecode(
                      prefs.getString('pending_blocks.$ourPubkey')!,
                    )
                    as Map;
            final toggles = <Future<bool>>[repo.unblockUser(targetA)];
            if (sequence != 'unblock') {
              toggles.add(repo.blockUser(targetA));
            }
            if (sequence == 'unblock-reblock-unblock') {
              toggles.add(repo.unblockUser(targetA));
            }
            final remainsBlocked = sequence == 'unblock-reblock';
            await pumpEventQueue();
            expect(repo.isBlocked(targetA), remainsBlocked);
            legacyRead.complete([
              Event(
                ourPubkey,
                30000,
                [
                  ['d', 'block'],
                  ['p', targetA],
                ],
                '',
                createdAt: 1000,
              ),
            ]);
            await refreshing;
            expect((await Future.wait(toggles)).last, isTrue);
            await pumpEventQueue();
            expect(pendingDuringDiscovery, contains(targetA));
            expect(
              repo.isBlocked(targetA),
              remainsBlocked,
              reason:
                  'the delayed legacy read must preserve the latest '
                  'local toggle',
            );
            final restarted = ContentBlocklistRepository(prefs: prefs);
            addTearDown(restarted.dispose);
            expect(restarted.isBlocked(targetA), remainsBlocked);
          },
        );
      }
    }

    for (final reblock in [false, true]) {
      test(
        'a newer ${reblock ? 'reblock' : 'unblock'} survives an older read',
        () async {
          final prefs = await createPrefs({
            'blocklist_active_pubkey': ourPubkey,
            'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
            if (reblock)
              'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
          });
          final readStarted = Completer<void>();
          final finishRead = Completer<void>();
          var reads = 0;
          when(
            () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
          ).thenAnswer((_) async {
            if (++reads > 1) return const CurrentVersionFailed(noRelay: false);
            readStarted.complete();
            await finishRead.future;
            return CurrentVersionFound(
              buildOwnMuteList(pubkeys: reblock ? [targetA] : []),
            );
          });
          stubSigningAndPublishing(
            onPublish: (event) async => PublishOutcome(
              eventId: event.id,
              acceptedBy: const [],
              rejectedBy: const {'wss://relay.test': 'retry'},
              noResponseFrom: const [],
            ),
          );
          final repo = ContentBlocklistRepository(prefs: prefs);
          addTearDown(repo.dispose);
          await repo.syncMuteListsInBackground(mockClient, ourPubkey);
          await repo.syncBlockListsInBackground(
            mockClient,
            mockSigner,
            ourPubkey,
          );
          final refreshing = repo.refreshOwnMuteList();
          await readStarted.future;
          final toggles = <Future<bool>>[repo.unblockUser(targetA)];
          if (reblock) toggles.add(repo.blockUser(targetA));
          await pumpEventQueue();
          finishRead.complete();
          await refreshing;
          await Future.wait(toggles);

          final key = reblock ? 'pending_blocks' : 'pending_unblocks';
          expect(
            jsonDecode(prefs.getString('$key.$ourPubkey')!) as Map,
            contains(targetA),
          );
          expect(repo.isBlocked(targetA), reblock);
        },
      );
    }

    for (final path in ['refresh', 'migration']) {
      test(
        'a newer live list invalidates $path while migration '
        'completion persists',
        () async {
          final storage = <String, Object>{
            'blocklist_active_pubkey': ourPubkey,
            'blocked_users_list.$ourPubkey': jsonEncode([targetB]),
            'blocklist_sync_state.$ourPubkey': knownRelayState([targetB]),
            'block_list_migrated_to_mute_list.$ourPubkey': false,
            'block_list_retired.$ourPubkey': false,
          };
          final prefs = _MockPrefs();
          when(
            () => prefs.getString(any()),
          ).thenAnswer((c) => storage[c.positionalArguments[0]] as String?);
          when(
            () => prefs.getBool(any()),
          ).thenAnswer((c) => storage[c.positionalArguments[0]] as bool?);
          when(() => prefs.setString(any(), any())).thenAnswer((c) async {
            storage[c.positionalArguments[0] as String] =
                c.positionalArguments[1] as String;
            return true;
          });
          final completionStarted = Completer<void>();
          final completeWrite = Completer<void>();
          when(() => prefs.setBool(any(), any())).thenAnswer((c) async {
            if (!completionStarted.isCompleted) completionStarted.complete();
            await completeWrite.future;
            storage[c.positionalArguments[0] as String] =
                c.positionalArguments[1] as bool;
            return true;
          });
          when(() => mockClient.queryEvents(any())).thenAnswer(
            (_) async => [
              Event(
                ourPubkey,
                30000,
                [
                  ['d', 'block'],
                  ['p', targetA],
                ],
                '',
                createdAt: 1000,
              ),
            ],
          );
          stubSigningAndPublishing(
            onPublish: (event) async => PublishOutcome(
              eventId: event.id,
              acceptedBy: const [],
              rejectedBy: const {'wss://relay.test': 'retry'},
              noResponseFrom: const [],
            ),
          );
          if (path == 'migration') {
            stubMuteRead(
              events: [
                buildOwnMuteList(pubkeys: [targetA], createdAt: 4000),
              ],
            );
          }
          final repo = ContentBlocklistRepository(prefs: prefs);
          addTearDown(repo.dispose);
          await repo.syncMuteListsInBackground(mockClient, ourPubkey);
          await repo.syncBlockListsInBackground(
            mockClient,
            mockSigner,
            ourPubkey,
          );
          await pumpEventQueue();
          expect(repo.isBlocked(targetB), isTrue);
          Future<bool>? refreshing;
          if (path == 'refresh') {
            stubMuteRead(
              events: [
                buildOwnMuteList(pubkeys: [targetA], createdAt: 4000),
              ],
            );
            refreshing = repo.refreshOwnMuteList();
          }
          await completionStarted.future;
          ownListStream.add(
            buildOwnMuteList(pubkeys: [targetA, targetB], createdAt: 5000),
          );
          await pumpEventQueue();
          when(
            () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
          ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
          completeWrite.complete();
          await refreshing;
          await pumpEventQueue();
          expect(
            repo.isBlocked(targetB),
            isTrue,
            reason: 'known newer own list still carries this confirmed block',
          );
        },
      );
    }

    for (final complete in [false, true]) {
      test(
        'legacy ownership ${complete ? 'absence' : 'failure'} is explicit',
        () async {
          final prefs = await createPrefs({
            'blocklist_active_pubkey': ourPubkey,
            'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
            'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
            'block_list_migrated_to_mute_list.$ourPubkey': false,
            'block_list_retired.$ourPubkey': false,
          });
          when(
            () => mockClient.readCurrentVersion(
              kind: 30000,
              pubkey: ourPubkey,
              dTag: 'block',
            ),
          ).thenAnswer(
            (_) async => complete
                ? const CurrentVersionAbsent()
                : const CurrentVersionFailed(noRelay: false),
          );
          stubMuteRead(
            events: [
              buildOwnMuteList(pubkeys: [targetA]),
            ],
          );
          final repo = ContentBlocklistRepository(prefs: prefs);
          addTearDown(repo.dispose);
          await repo.syncMuteListsInBackground(mockClient, ourPubkey);
          await repo.syncBlockListsInBackground(
            mockClient,
            mockSigner,
            ourPubkey,
          );

          expect(await repo.refreshOwnMuteList(), complete);
          expect(repo.isBlocked(targetA), isTrue);
          final pending =
              jsonDecode(prefs.getString('pending_blocks.$ourPubkey')!) as Map;
          expect(pending, complete ? isEmpty : contains(targetA));
          if (!complete) {
            verifyNever(() => mockClient.publishEventAwaitOk(any()));
          }
        },
      );
    }

    test(
      'all configured relays must answer before a cached block is lifted',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        });
        // The connected relay has an older list; another configured relay
        // holding the confirmed block did not answer the exhaustive read.
        stubMuteRead(events: [buildOwnMuteList()]);
        when(
          () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);

        expect(await repo.refreshOwnMuteList(), isFalse);
        expect(repo.isBlocked(targetA), isTrue);
        expect(repo.hasReconciledOwnListForAccount(ourPubkey), isFalse);
      },
    );

    test(
      'all configured relays must answer before publishing a replacement',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        });
        stubMuteRead(events: [buildOwnMuteList()]);
        when(
          () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        expect(await repo.blockUser(targetB), isFalse);
        expect(repo.isBlocked(targetA), isTrue);
        expect(repo.isBlocked(targetB), isTrue);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      },
    );

    for (final delivery in ['live', 'stored']) {
      test(
        'partial $delivery own lists hide additions before all relays answer '
        'and survive restart',
        () async {
          final prefs = await createPrefs({
            'blocklist_active_pubkey': ourPubkey,
            'blocked_users_list.$ourPubkey': jsonEncode([targetB]),
            'blocklist_sync_state.$ourPubkey': syncState(
              snapshot: [targetB],
              established: [targetB],
            ),
          });
          when(
            () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
          ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
          final repo = ContentBlocklistRepository(prefs: prefs);
          addTearDown(repo.dispose);
          await connect(repo);
          final changes = <BlocklistChange>[];
          final subscription = repo.changes.listen(changes.add);
          addTearDown(subscription.cancel);
          if (delivery == 'stored') mockClient.startStoredEvents();
          ownListStream.add(buildOwnMuteList(pubkeys: [targetA]));
          await pumpEventQueue();

          expect(repo.isMutedByUs(targetA), isTrue);
          expect(repo.shouldFilterFromFeeds(targetA), isTrue);
          expect(repo.shouldFilterFromDms(targetA), isTrue);
          expect(repo.isBlocked(targetB), isTrue);
          expect(repo.hasReconciledOwnListForAccount(ourPubkey), isFalse);
          expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);
          expect(
            changes.where((change) => change.pubkey == targetA),
            hasLength(1),
          );
          verifyNever(() => mockClient.publishEventAwaitOk(any()));
          final restarted = ContentBlocklistRepository(prefs: prefs);
          addTearDown(restarted.dispose);
          expect(restarted.isMutedByUs(targetA), isTrue);
          expect(restarted.isBlocked(targetB), isTrue);
        },
      );
    }

    test(
      'an absent own list preserves confirmed blocks when a new block '
      'publishes and restarts without exporting old local-only holds',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA, otherAccount]),
          'blocklist_sync_state.$ourPubkey': syncState(
            snapshot: [targetA],
            established: [targetA, otherAccount],
            local: {otherAccount: true},
          ),
        });
        final sent = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            sent.add(event);
            return accepted(event);
          },
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        await connect(repo);
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(repo.isBlocked(targetA), isTrue);
        expect(await repo.blockUser(targetB), isTrue);
        expect(sent.single.tags, [
          ['p', targetA],
          ['p', targetB],
        ]);
        await pumpEventQueue();
        repo.dispose();
        stubMuteRead(events: [sent.single]);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        await connect(restarted);
        expect(await restarted.refreshOwnMuteList(), isTrue);
        expect(restarted.isBlocked(targetA), isTrue);
        expect(restarted.isBlocked(targetB), isTrue);
        expect(restarted.isBlocked(otherAccount), isTrue);
        expect(sent, hasLength(1));
      },
    );

    test(
      'a pending unblock stays out of the confirmed no-list fallback',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_unblocks.$ourPubkey': jsonEncode({targetA: 1000}),
          'blocklist_sync_state.$ourPubkey': syncState(
            snapshot: [targetA],
            established: [targetA],
          ),
        });
        final sent = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            sent.add(event);
            return accepted(event);
          },
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        expect(await repo.blockUser(targetB), isTrue);
        expect(sent.single.tags, [
          ['p', targetB],
        ]);
        expect(repo.shouldFilterFromFeeds(targetA), isFalse);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.shouldFilterFromFeeds(targetA), isFalse);
      },
    );

    for (final delivery in ['live', 'stored']) {
      test(
        'pending unblocks defeat partial $delivery additions across restart',
        () async {
          final prefs = await createPrefs({
            'blocklist_active_pubkey': ourPubkey,
            'blocklist_sync_state.$ourPubkey': syncState(
              snapshot: [targetA],
              established: [targetA],
            ),
            'pending_unblocks.$ourPubkey': jsonEncode({targetA: 1000}),
          });
          when(
            () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
          ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
          final repo = ContentBlocklistRepository(prefs: prefs);
          addTearDown(repo.dispose);
          await connect(repo);
          if (delivery == 'stored') mockClient.startStoredEvents();
          final event = buildOwnMuteList(pubkeys: [targetA, targetB]);
          ownListStream
            ..add(event)
            ..add(event);
          await pumpEventQueue();
          expect(repo.shouldFilterFromFeeds(targetA), isFalse);
          expect(repo.isMutedByUs(targetB), isTrue);
          expect(await repo.retryPendingMuteListPublish(), isFalse);
          final restarted = ContentBlocklistRepository(prefs: prefs);
          addTearDown(restarted.dispose);
          expect(restarted.shouldFilterFromFeeds(targetA), isFalse);
          expect(restarted.isMutedByUs(targetB), isTrue);
          verifyNever(() => mockClient.publishEventAwaitOk(any()));
        },
      );
    }

    for (final absent in [false, true]) {
      test(
        'provisional additions never enter an unrelated publish after '
        'a complete ${absent ? 'absent' : 'empty'} read on restart',
        () async {
          final prefs = await createPrefs({
            'blocklist_active_pubkey': ourPubkey,
            'blocklist_sync_state.$ourPubkey': syncState(snapshot: []),
          });
          when(
            () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
          ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
          final first = ContentBlocklistRepository(prefs: prefs);
          await connect(first);
          ownListStream.add(buildOwnMuteList(pubkeys: [targetA]));
          await pumpEventQueue();
          expect(first.isMutedByUs(targetA), isTrue);
          first.dispose();
          final sent = <Event>[];
          stubSigningAndPublishing(
            onPublish: (event) async {
              sent.add(event);
              return accepted(event);
            },
          );
          when(
            () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
          ).thenAnswer(
            (_) async => absent
                ? const CurrentVersionAbsent()
                : CurrentVersionFound(buildOwnMuteList(createdAt: 2500)),
          );
          final restarted = ContentBlocklistRepository(prefs: prefs);
          addTearDown(restarted.dispose);
          expect(restarted.isMutedByUs(targetA), isTrue);
          await connect(restarted);
          expect(await restarted.refreshOwnMuteList(), isTrue);
          expect(restarted.shouldFilterFromFeeds(targetA), isFalse);
          expect(await restarted.blockUser(targetB), isTrue);
          expect(sent.single.tags, [
            ['p', targetB],
          ]);
          final record =
              jsonDecode(
                    prefs.getString('blocklist_sync_state.$ourPubkey')!,
                  )
                  as Map<String, dynamic>;
          expect(record['relayEstablished'], isNot(contains(targetA)));
          await pumpEventQueue();
          final afterPublish = ContentBlocklistRepository(prefs: prefs);
          addTearDown(afterPublish.dispose);
          expect(afterPublish.isMutedByUs(targetA), isFalse);
          expect(afterPublish.isBlocked(targetB), isTrue);
        },
      );
    }

    test(
      'a complete own list confirms provisional additions for restart',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocklist_sync_state.$ourPubkey': syncState(snapshot: []),
        });
        var complete = false;
        final event = buildOwnMuteList(pubkeys: [targetA]);
        when(
          () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
        ).thenAnswer(
          (_) async => complete
              ? CurrentVersionFound(event)
              : const CurrentVersionFailed(noRelay: false),
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        ownListStream.add(event);
        await pumpEventQueue();
        expect(repo.hasReconciledOwnListForAccount(ourPubkey), isFalse);
        complete = true;
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(repo.isMutedByUs(targetA), isTrue);
        final record =
            jsonDecode(
                  prefs.getString('blocklist_sync_state.$ourPubkey')!,
                )
                as Map<String, dynamic>;
        expect(record['provisionalMutes'], isEmpty);
        expect(record['relayEstablished'], contains(targetA));
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isMutedByUs(targetA), isTrue);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      },
    );

    for (final throws in [false, true]) {
      test('a refused provisional transaction cannot poison confirmed recovery '
          '(${throws ? 'exception' : 'refusal'})', () async {
        final committed = syncState(
          snapshot: [targetB],
          established: [targetB],
        );
        final cache = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'block_list_migrated_to_mute_list.$ourPubkey': true,
          'block_list_retired.$ourPubkey': true,
          'blocklist_sync_state.$ourPubkey': committed,
        };
        var refuse = true;
        final prefs = trackedPrefs(
          cache,
          writeString: (key, value) async {
            // Match the platform's optimistic preference cache on failure.
            cache[key] = value;
            if (key == 'blocklist_sync_state.$ourPubkey' && refuse) {
              refuse = false;
              if (throws) throw StateError('Refused overlay');
              return false;
            }
            return true;
          },
        );
        when(
          () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        ownListStream.add(buildOwnMuteList(pubkeys: [targetA]));
        await pumpEventQueue();
        expect(repo.isMutedByUs(targetA), isTrue);
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isMutedByUs(targetA), isFalse);
        expect(restarted.isMutedByUs(targetB), isTrue);
        final record =
            jsonDecode(
                  cache['blocklist_sync_state.$ourPubkey']! as String,
                )
                as Map<String, dynamic>;
        expect(record['provisionalMutes'], isEmpty);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      });
    }

    test(
      'provisional overlays stay with their owner through an account switch',
      () async {
        final started = Completer<void>();
        final finish = Completer<void>();
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'block_list_migrated_to_mute_list.$ourPubkey': true,
          'block_list_retired.$ourPubkey': true,
        };
        final prefs = trackedPrefs(
          storage,
          writeString: (key, value) async {
            if (key == 'blocklist_sync_state.$ourPubkey' &&
                !started.isCompleted) {
              started.complete();
              await finish.future;
            }
            return true;
          },
        );
        when(
          () => mockClient.readCurrentVersion(
            kind: 10000,
            pubkey: any(named: 'pubkey'),
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await connect(repo);
        ownListStream.add(buildOwnMuteList(pubkeys: [targetA]));
        await started.future;
        expect(repo.isMutedByUs(targetA), isTrue);
        await repo.syncMuteListsInBackground(mockClient, otherAccount);
        expect(repo.isMutedByUs(targetA), isFalse);
        finish.complete();
        ownListStream.add(buildOwnMuteList(pubkeys: [targetB]));
        await pumpEventQueue();
        expect(repo.isMutedByUs(targetB), isFalse);
        ownListStream.add(
          buildOwnMuteList(author: otherAccount, pubkeys: [targetB]),
        );
        await pumpEventQueue();
        expect(repo.isMutedByUs(targetB), isTrue);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        expect(repo.isMutedByUs(targetA), isTrue);
        expect(repo.isMutedByUs(targetB), isFalse);
      },
    );

    test('an unconfirmed live list cannot lift a cached block', () async {
      final prefs = await createPrefs({
        'blocklist_active_pubkey': ourPubkey,
        'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
      });
      when(
        () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
      ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);
      await repo.syncMuteListsInBackground(mockClient, ourPubkey);

      ownListStream.add(buildOwnMuteList());
      await pumpEventQueue();

      expect(repo.isBlocked(targetA), isTrue);
      expect(repo.hasReconciledOwnListForAccount(ourPubkey), isFalse);
    });

    test(
      'a failed migration completed by a normal ACK never revives an unblock',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
        });
        final legacy = Event(
          ourPubkey,
          30000,
          [
            ['d', 'block'],
            ['p', targetA],
          ],
          '',
          createdAt: 1000,
        );
        when(
          () => mockClient.queryEvents(any()),
        ).thenAnswer((_) async => [legacy]);
        var attempts = 0;
        stubSigningAndPublishing(
          onPublish: (event) async {
            if (++attempts > 1) return accepted(event);
            return PublishOutcome(
              eventId: event.id,
              acceptedBy: const [],
              rejectedBy: const {'wss://relay.test': 'retry'},
              noResponseFrom: const [],
            );
          },
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        await pumpEventQueue();
        expect(attempts, 1);
        expect(
          prefs.getBool('block_list_migrated_to_mute_list.$ourPubkey'),
          isFalse,
        );

        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(
          prefs.getBool('block_list_migrated_to_mute_list.$ourPubkey'),
          isTrue,
        );
        expect(await repo.unblockUser(targetA), isTrue);
        repo.dispose();

        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        await restarted.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        await pumpEventQueue();
        expect(restarted.isBlocked(targetA), isFalse);
      },
    );

    test(
      'migration waits for every configured relay before journaling '
      'legacy entries',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
        });
        when(() => mockClient.queryEvents(any())).thenAnswer(
          (_) async => [
            Event(
              ourPubkey,
              30000,
              [
                ['d', 'block'],
                ['p', targetA],
              ],
              '',
              createdAt: 1000,
            ),
          ],
        );
        when(
          () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        await pumpEventQueue();

        expect(repo.isBlocked(targetA), isFalse);
        expect(
          prefs.getBool('block_list_migrated_to_mute_list.$ourPubkey'),
          isFalse,
        );
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      },
    );

    test(
      'migration completion is durable before its pending blocks retire',
      () async {
        final storage = <String, Object>{
          'blocklist_active_pubkey': ourPubkey,
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
        };
        final prefs = _MockPrefs();
        when(
          () => prefs.getString(any()),
        ).thenAnswer((call) => storage[call.positionalArguments[0]] as String?);
        when(
          () => prefs.getBool(any()),
        ).thenAnswer((call) => storage[call.positionalArguments[0]] as bool?);
        when(() => prefs.setString(any(), any())).thenAnswer((call) async {
          storage[call.positionalArguments[0] as String] =
              call.positionalArguments[1] as String;
          return true;
        });
        var allowCompletion = false;
        when(() => prefs.setBool(any(), any())).thenAnswer((call) async {
          if (!allowCompletion) return false;
          storage[call.positionalArguments[0] as String] =
              call.positionalArguments[1] as bool;
          return true;
        });
        when(() => mockClient.queryEvents(any())).thenAnswer(
          (_) async => [
            Event(
              ourPubkey,
              30000,
              [
                ['d', 'block'],
                ['p', targetA],
              ],
              '',
              createdAt: 1000,
            ),
          ],
        );
        var attempts = 0;
        stubSigningAndPublishing(
          onPublish: (event) async {
            if (++attempts > 1) return accepted(event);
            return PublishOutcome(
              eventId: event.id,
              acceptedBy: const [],
              rejectedBy: const {'wss://relay.test': 'retry'},
              noResponseFrom: const [],
            );
          },
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        await pumpEventQueue();
        await repo.refreshOwnMuteList();

        expect(attempts, 2);
        expect(
          jsonDecode(storage['pending_blocks.$ourPubkey']! as String) as Map,
          contains(targetA),
        );
        expect(storage['block_list_migrated_to_mute_list.$ourPubkey'], isFalse);

        allowCompletion = true;
        await repo.refreshOwnMuteList();
        expect(attempts, 3);
        expect(storage['block_list_migrated_to_mute_list.$ourPubkey'], isTrue);
        expect(
          jsonDecode(storage['pending_blocks.$ourPubkey']! as String),
          isEmpty,
        );
      },
    );

    test(
      'drops a remotely unblocked cached entry without republishing kind 10000',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': knownRelayState([targetA]),
        });
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        final changes = <BlocklistChange>[];
        final sub = repo.changes.listen(changes.add);
        addTearDown(sub.cancel);

        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        clearInteractions(mockSigner);

        // Device A unblocked targetA and published a newer kind-10000 event.
        ownListStream.add(
          buildOwnMuteList(
            createdAt: 5000,
            id:
                'aaaa0000000000000000000000000000'
                '00000000000000000000000000000001',
          ),
        );
        await pumpEventQueue();

        expect(repo.isBlocked(targetA), isFalse);
        expect(repo.shouldFilterFromFeeds(targetA), isFalse);
        expect(
          changes,
          contains(
            const BlocklistChange(
              pubkey: targetA,
              op: BlocklistOp.unblocked,
            ),
          ),
        );
        expect(
          jsonDecode(prefs.getString('blocked_users_list.$ourPubkey')!) as List,
          isEmpty,
        );
        verifyNever(
          () => mockSigner.createAndSignEvent(
            kind: 10000,
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        );
      },
    );

    test(
      'remote unblock remains removed after restart',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': knownRelayState([targetA]),
        });
        final first = ContentBlocklistRepository(prefs: prefs);
        await first.syncMuteListsInBackground(mockClient, ourPubkey);
        await first.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        ownListStream.add(buildOwnMuteList(createdAt: 5000));
        await pumpEventQueue();
        first.dispose();

        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), isFalse);
        expect(restarted.shouldFilterFromFeeds(targetA), isFalse);
      },
    );

    test(
      'explicit offline block survives restart and publishes over relay list '
      'while preserving unrelated tags and encrypted content',
      () async {
        final prefs = await createPrefs();
        stubMuteRead(timedOut: true);

        final first = ContentBlocklistRepository(prefs: prefs);
        await first.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        expect(await first.blockUser(targetA), isFalse);
        first.dispose();

        stubSigningAndPublishing(createdAt: () => 6000);
        final relayEvent = buildOwnMuteList(
          pubkeys: [targetB],
          extraTags: const [
            ['t', 'spoilers'],
            ['word', 'spoiler'],
          ],
          content: 'nip44-private-mutes',
          createdAt: 5000,
        );
        stubMuteRead(events: [relayEvent]);

        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        await restarted.syncMuteListsInBackground(mockClient, ourPubkey);
        await restarted.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        clearInteractions(mockSigner);

        ownListStream.add(relayEvent);
        await pumpEventQueue();

        expect(restarted.isBlocked(targetA), isTrue);
        expect(restarted.isMutedByUs(targetB), isTrue);
        final captured = verify(
          () => mockSigner.createAndSignEvent(
            kind: 10000,
            content: captureAny(named: 'content'),
            tags: captureAny(named: 'tags'),
          ),
        ).captured;
        expect(captured[0] as String, equals('nip44-private-mutes'));
        final tags = captured[1] as List<List<String>>;
        expect(tags, contains(equals(['p', targetA])));
        expect(tags, contains(equals(['p', targetB])));
        expect(tags, contains(equals(['t', 'spoilers'])));
        expect(tags, contains(equals(['word', 'spoiler'])));
        verify(() => mockClient.publishEventAwaitOk(any())).called(1);
        expect(
          jsonDecode(prefs.getString('pending_blocks.$ourPubkey')!) as Map,
          isEmpty,
        );
      },
    );

    test(
      'delayed publish ACK does not clear a newer edit made while in flight',
      () async {
        final prefs = await createPrefs();
        final firstPublish = Completer<PublishOutcome>();
        var publishCalls = 0;
        final publishedEvents = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            publishCalls++;
            publishedEvents.add(event);
            if (publishCalls == 1) {
              return firstPublish.future;
            }
            return accepted(event);
          },
        );
        stubMuteRead();

        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        // Start blocking targetA; hold its publish in flight.
        final blocking = repo.blockUser(targetA);
        await pumpEventQueue();
        expect(publishCalls, equals(1));

        // While the first publish is still in flight, user unblocks targetA.
        final unblocking = repo.unblockUser(targetA);
        await pumpEventQueue();
        expect(repo.isBlocked(targetA), isFalse);

        // Now complete the stale block publish.
        firstPublish.complete(accepted(publishedEvents.first));
        await Future.wait([blocking, unblocking]);
        await pumpEventQueue();

        // The unblock must still have published and remain effective.
        expect(publishCalls, equals(2));
        expect(repo.isBlocked(targetA), isFalse);
        expect(repo.shouldFilterFromFeeds(targetA), isFalse);
        final finalTags = publishedEvents.last.tags;
        expect(finalTags, isNot(contains(equals(['p', targetA]))));
      },
    );

    test(
      'a delayed ACK cannot retire a block re-added while it was in flight',
      () async {
        final prefs = await createPrefs();
        final firstPublish = Completer<PublishOutcome>();
        final sent = <Event>[];
        stubSigningAndPublishing(
          createdAt: () => 3000 + 10 * ++signedCounter,
          onPublish: (event) async {
            sent.add(event);
            if (sent.length == 1) return firstPublish.future;
            return accepted(event);
          },
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        final blocking = repo.blockUser(targetA);
        await pumpEventQueue();
        expect(sent, hasLength(1));
        final unblocking = repo.unblockUser(targetA);
        await pumpEventQueue();
        final reblocking = repo.blockUser(targetA);
        await pumpEventQueue();

        // Another device's list lands between the held publish and the next.
        stubMuteRead(events: [buildOwnMuteList(createdAt: 3015)]);
        firstPublish.complete(accepted(sent.first));
        await Future.wait([blocking, unblocking, reblocking]);
        await pumpEventQueue();

        expect(repo.isBlocked(targetA), isTrue);
        expect(sent.last.tags, contains(equals(['p', targetA])));
      },
    );

    test(
      'a delayed ACK cannot retire an unblock re-made while it was in flight',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        });
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA], createdAt: 3000),
          ],
        );
        final firstPublish = Completer<PublishOutcome>();
        final sent = <Event>[];
        stubSigningAndPublishing(
          createdAt: () => 3000 + 10 * ++signedCounter,
          onPublish: (event) async {
            sent.add(event);
            if (sent.length == 1) return firstPublish.future;
            return accepted(event);
          },
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        final unblocking = repo.unblockUser(targetA);
        await pumpEventQueue();
        expect(sent, hasLength(1));
        final reblocking = repo.blockUser(targetA);
        await pumpEventQueue();
        final reunblocking = repo.unblockUser(targetA);
        await pumpEventQueue();

        // Another device's list, still carrying targetA, lands between the
        // held publish and the next.
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA], createdAt: 3015),
          ],
        );
        firstPublish.complete(accepted(sent.first));
        await Future.wait([unblocking, reblocking, reunblocking]);
        await pumpEventQueue();

        expect(repo.isBlocked(targetA), isFalse);
        expect(repo.isMutedByUs(targetA), isFalse);
        expect(sent.last.tags, isNot(contains(equals(['p', targetA]))));
      },
    );

    test(
      'converges deterministically on same-second events by lowest NIP-01 id',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'blocklist_sync_state.$ourPubkey': knownRelayState([targetA]),
        });
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);

        // Deliver winning lower-id event first (unblocked targetA).
        ownListStream.add(
          buildOwnMuteList(
            createdAt: 4000,
            id:
                '00000000000000000000000000000000'
                '0000000000000000000000000000000a',
          ),
        );
        await pumpEventQueue();
        expect(repo.isBlocked(targetA), isFalse);

        // Same-second event with higher id carrying targetA must lose.
        ownListStream.add(
          buildOwnMuteList(
            pubkeys: [targetA],
            createdAt: 4000,
            id:
                'ffffffffffffffffffffffffffffffff'
                'ffffffffffffffffffffffffffffffff',
          ),
        );
        await pumpEventQueue();
        expect(repo.isBlocked(targetA), isFalse);
        expect(repo.isMutedByUs(targetA), isFalse);
      },
    );

    test(
      'a same-second lower id wins even when it arrives after the higher id',
      () async {
        final prefs = await createPrefs({'blocklist_active_pubkey': ourPubkey});
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);

        ownListStream.add(
          buildOwnMuteList(
            createdAt: 4000,
            id:
                'ffffffffffffffffffffffffffffffff'
                'ffffffffffffffffffffffffffffffff',
          ),
        );
        await pumpEventQueue();
        expect(repo.isMutedByUs(targetB), isFalse);

        // Same second, lower id: replaces the list it arrived after.
        ownListStream.add(
          buildOwnMuteList(
            pubkeys: [targetB],
            createdAt: 4000,
            id:
                '00000000000000000000000000000000'
                '0000000000000000000000000000000a',
          ),
        );
        await pumpEventQueue();
        expect(repo.isMutedByUs(targetB), isTrue);
      },
    );

    test(
      'retains legacy cached blocks locally while relays are unavailable, '
      'and keeps them locally until explicitly unblocked here',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        });
        stubMuteRead(timedOut: true);

        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        // Offline/unavailable: legacy cache still filters feeds locally, but
        // is not treated as an unconfirmed pending publish.
        expect(repo.isBlocked(targetA), isTrue);
        expect(repo.shouldFilterFromFeeds(targetA), isTrue);
        verifyNever(
          () => mockSigner.createAndSignEvent(
            kind: 10000,
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        );

        // A conclusive omission does not remove an old local-only protection.
        stubMuteRead(events: [buildOwnMuteList(createdAt: 5000)]);
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(repo.isBlocked(targetA), isTrue);
        verifyNever(
          () => mockSigner.createAndSignEvent(
            kind: 10000,
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        );
      },
    );

    test(
      'abandons an in-flight publish when the account switches mid-flight',
      () async {
        final prefs = await createPrefs();
        final readHold = Completer<void>();
        when(
          () => mockClient.queryEventsDetailed(
            any(),
            relayTypes: any(named: 'relayTypes'),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer((_) async {
          await readHold.future;
          return (events: <Event>[], timedOut: false, noRelays: false);
        });

        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        final blocking = repo.blockUser(targetA);
        await pumpEventQueue();

        // Switch account while the publish's relay read is in flight.
        await repo.syncMuteListsInBackground(mockClient, otherAccount);
        readHold.complete();

        expect(await blocking, isFalse);
        expect(repo.isBlocked(targetA), isFalse);
        verifyNever(
          () => mockSigner.createAndSignEvent(
            kind: 10000,
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        );
      },
    );

    test(
      'ignores corrupt pending_blocks JSON on startup without throwing',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_blocks.$ourPubkey': '{not valid json',
        });

        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);

        expect(repo.isBlocked(targetA), isTrue);
        expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);
      },
    );

    test(
      'reconciles overlapping pending blocks and unblocks by latest timestamp',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA, targetB]),
          'pending_blocks.$ourPubkey': jsonEncode({
            targetA: 1000,
            targetB: 2000,
          }),
          'pending_unblocks.$ourPubkey': jsonEncode({
            targetA: 2000, // newer unblock wins
            targetB: 1000, // newer block wins
          }),
        });

        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);

        expect(repo.isBlocked(targetA), isFalse);
        expect(repo.isBlocked(targetB), isTrue);
        expect(
          repo.publishableBlockedPubkeysForAccount(ourPubkey),
          equals({targetB}),
        );
      },
    );

    test(
      'refreshOwnMuteList flushes pending local blocks once relays settle',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
        });
        // Relays are unreachable during startup so the pending block remains
        // queued until refreshOwnMuteList runs after connectivity returns.
        stubMuteRead(timedOut: true);

        final published = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            published.add(event);
            return accepted(event);
          },
        );

        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);

        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        expect(published, isEmpty);

        stubMuteRead(events: [buildOwnMuteList(createdAt: 500)]);
        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(published, hasLength(1));
        expect(
          published.single.tags.any(
            (t) => t.length >= 2 && t[0] == 'p' && t[1] == targetA,
          ),
          isTrue,
        );
      },
    );

    test(
      'refreshOwnMuteList keeps pending local blocks unpublished while the '
      'read is unsettled',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
        });
        stubMuteRead(timedOut: true);
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        // A list we could not read must not be replaced (#6750).
        expect(await repo.refreshOwnMuteList(), isFalse);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
        expect(
          jsonDecode(prefs.getString('pending_blocks.$ourPubkey')!) as Map,
          contains(targetA),
        );
      },
    );

    test('a settled empty read keeps cached blocks local', () async {
      final prefs = await createPrefs({
        'blocklist_active_pubkey': ourPubkey,
        'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
      });
      final sent = <Event>[];
      stubSigningAndPublishing(
        onPublish: (event) async {
          sent.add(event);
          return accepted(event);
        },
      );
      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);
      await repo.syncBlockListsInBackground(mockClient, mockSigner, ourPubkey);

      expect(await repo.refreshOwnMuteList(), isTrue);
      expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);
      expect(await repo.blockUser(targetB), isTrue);

      expect(
        sent.single.tags,
        equals([
          ['p', targetB],
        ]),
      );
      expect(repo.isBlocked(targetA), isTrue);
      expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), {targetB});
    });

    test('a partial read cannot remove a cached block', () async {
      final prefs = await createPrefs({
        'blocklist_active_pubkey': ourPubkey,
        'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        'blocklist_sync_state.$ourPubkey': knownRelayState([targetA]),
      });
      final earlyEvent = buildOwnMuteList();
      stubMuteRead(events: [earlyEvent], timedOut: true);
      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);
      await repo.syncMuteListsInBackground(mockClient, ourPubkey);

      expect(await repo.refreshOwnMuteList(), isFalse);
      expect(repo.isBlocked(targetA), isTrue);
      expect(repo.hasReconciledOwnListForAccount(ourPubkey), isFalse);

      stubMuteRead(events: [earlyEvent]);
      expect(await repo.refreshOwnMuteList(), isTrue);
      expect(repo.isBlocked(targetA), isFalse);
    });

    test('waits for stored own lists before releasing cached blocks', () async {
      final prefs = await createPrefs({
        'blocklist_active_pubkey': ourPubkey,
        'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
        'blocklist_sync_state.$ourPubkey': knownRelayState([targetA]),
      });
      void Function()? storedStart;
      void Function(StoredEventsEnd)? storedEnd;
      when(
        () => mockClient.subscribe(
          any(),
          relayTypes: RelayType.network,
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      ).thenAnswer((call) {
        storedStart =
            call.namedArguments[#onStoredEventsStart] as void Function();
        storedEnd =
            call.namedArguments[#onStoredEventsEnd]
                as void Function(StoredEventsEnd);
        return ownListStream.stream;
      });
      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);
      await repo.syncMuteListsInBackground(mockClient, ourPubkey);

      // The faster relay still has a copy from before the remote unblock.
      ownListStream.add(buildOwnMuteList(pubkeys: [targetA], createdAt: 1000));
      await pumpEventQueue();
      expect(repo.isBlocked(targetA), isTrue);
      expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);

      // A stored replay can finish even if the relay holding the newer
      // version declined the request. Keep cached blocks out of writes.
      stubMuteRead(timedOut: true);
      storedEnd!(const StoredEventsEnd(deliveredEventCount: 1));
      await pumpEventQueue();
      expect(repo.isBlocked(targetA), isTrue);
      expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);

      final remoteUnblock = buildOwnMuteList();
      stubMuteRead(events: [remoteUnblock]);
      storedStart!();
      ownListStream.add(remoteUnblock);
      // The completion signal can reach the caller before the stream event.
      storedEnd!(const StoredEventsEnd(deliveredEventCount: 2));
      await pumpEventQueue();
      expect(repo.isBlocked(targetA), isFalse);
      expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);

      storedStart!();
      ownListStream.add(buildOwnMuteList(pubkeys: [targetB], createdAt: 3000));
      await pumpEventQueue();
      expect(repo.isMutedByUs(targetB), isTrue);
      expect(repo.hasReconciledOwnListForAccount(ourPubkey), isTrue);
      expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), isEmpty);

      final latest = buildOwnMuteList(createdAt: 4000);
      stubMuteRead(events: [latest]);
      ownListStream.add(latest);
      storedEnd!(const StoredEventsEnd(deliveredEventCount: 4));
      await pumpEventQueue();
      expect(repo.isMutedByUs(targetB), isFalse);
    });

    test(
      'legacy migration cannot treat a cached block as a legacy entry',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
        });
        stubMuteRead(events: [buildOwnMuteList()]);
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        await pumpEventQueue();

        expect(await repo.refreshOwnMuteList(), isTrue);
        expect(repo.isBlocked(targetA), isTrue);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
      },
    );

    test(
      'legacy migration does not re-block an account with a pending unblock',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'pending_unblocks.$ourPubkey': jsonEncode({targetA: 1000}),
          'block_list_migrated_to_mute_list.$ourPubkey': false,
          'block_list_retired.$ourPubkey': false,
        });
        final legacyList = Event(
          ourPubkey,
          30000,
          [
            ['d', 'block'],
            ['p', targetA],
          ],
          '',
          createdAt: 1500,
        )..sig = 'signature';
        when(() => mockClient.queryEvents(any())).thenAnswer((call) async {
          final filters = call.positionalArguments.single as List<Filter>;
          final kinds = filters.first.kinds ?? const <int>[];
          return kinds.contains(30000) ? [legacyList] : <Event>[];
        });
        when(() => mockClient.publishEvent(any())).thenAnswer(
          (call) async =>
              PublishSuccess(event: call.positionalArguments.single as Event),
        );
        stubMuteRead(events: [buildOwnMuteList(createdAt: 1000)]);
        final sent = <Event>[];
        stubSigningAndPublishing(
          onPublish: (event) async {
            sent.add(event);
            return accepted(event);
          },
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        await pumpEventQueue();

        expect(
          prefs.getBool('block_list_migrated_to_mute_list.$ourPubkey'),
          isTrue,
        );
        expect(repo.isBlocked(targetA), isFalse);
        expect(sent.last.tags, isNot(contains(equals(['p', targetA]))));
      },
    );

    test(
      'relay confirmation during a toggle cannot leave the old intent',
      () async {
        final storage = <String, String>{
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_blocks.$ourPubkey': jsonEncode({targetA: 1000}),
        };
        final prefs = _MockPrefs();
        final writeStarted = Completer<void>();
        final completeWrite = Completer<void>();
        when(() => prefs.getString(any())).thenAnswer(
          (call) => storage[call.positionalArguments.single],
        );
        when(() => prefs.getBool(any())).thenReturn(true);
        when(() => prefs.setString(any(), any())).thenAnswer((call) async {
          final key = call.positionalArguments[0] as String;
          final value = call.positionalArguments[1] as String;
          if (key == 'pending_unblocks.$ourPubkey' &&
              !writeStarted.isCompleted) {
            writeStarted.complete();
            await completeWrite.future;
          }
          storage[key] = value;
          return true;
        });

        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );
        final unblocking = repo.unblockUser(targetA);
        await writeStarted.future;

        ownListStream.add(buildOwnMuteList());
        await pumpEventQueue();
        await repo.syncMuteListsInBackground(mockClient, otherAccount);
        completeWrite.complete();
        expect(await unblocking, isFalse);
        await pumpEventQueue();

        storage['blocklist_active_pubkey'] = ourPubkey;
        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), isFalse);
        expect(
          restarted.publishableBlockedPubkeysForAccount(ourPubkey),
          isEmpty,
        );
      },
    );

    test('a rapid reblock remains pending through restart', () async {
      final prefs = await createPrefs();
      stubMuteRead(timedOut: true);
      final repo = ContentBlocklistRepository(prefs: prefs);
      await repo.syncBlockListsInBackground(mockClient, mockSigner, ourPubkey);
      expect(await repo.blockUser(targetA), isFalse);

      final unblocking = repo.unblockUser(targetA);
      final reblocking = repo.blockUser(targetA);
      await Future.wait([unblocking, reblocking]);
      expect(repo.isBlocked(targetA), isTrue);
      repo.dispose();

      final restarted = ContentBlocklistRepository(prefs: prefs);
      addTearDown(restarted.dispose);
      expect(restarted.publishableBlockedPubkeysForAccount(ourPubkey), {
        targetA,
      });
    });

    test(
      'repairing a recovered toggle endures after relay confirmation',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA]),
          'muted_users_list.$ourPubkey': jsonEncode([targetA]),
          'pending_blocks.$ourPubkey': jsonEncode({
            targetA: 1000,
            targetB: 2000,
          }),
          'pending_unblocks.$ourPubkey': jsonEncode({
            targetA: 2000,
            targetB: 1000,
          }),
        });
        final first = ContentBlocklistRepository(prefs: prefs);
        expect(first.isBlocked(targetA), isFalse);
        expect(first.isMutedByUs(targetA), isFalse);
        expect(first.isBlocked(targetB), isTrue);

        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetB]),
          ],
        );
        await first.syncMuteListsInBackground(mockClient, ourPubkey);
        expect(await first.refreshOwnMuteList(), isTrue);
        await pumpEventQueue();
        first.dispose();

        final restarted = ContentBlocklistRepository(prefs: prefs);
        addTearDown(restarted.dispose);
        expect(restarted.isBlocked(targetA), isFalse);
        expect(restarted.isMutedByUs(targetA), isFalse);
        expect(restarted.isBlocked(targetB), isTrue);
      },
    );

    test(
      'a signer that switched accounts cannot send the previous list',
      () async {
        final prefs = await createPrefs();
        stubSigningAndPublishing(author: otherAccount);
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        expect(await repo.blockUser(targetA), isFalse);
        verifyNever(() => mockClient.publishEventAwaitOk(any()));
        expect(
          jsonDecode(prefs.getString('pending_blocks.$ourPubkey')!) as Map,
          contains(targetA),
        );
      },
    );

    for (final delivery in ['live', 'replayed']) {
      test(
        'a newer $delivery list invalidates signing against the old list',
        () async {
          final prefs = await createPrefs();
          final signerHeld = Completer<void>();
          var signing = 0;
          final sent = <Event>[];
          stubSigningAndPublishing(
            createdAt: () => 6000,
            beforeSign: () async {
              if (++signing == 1) await signerHeld.future;
            },
            onPublish: (event) async {
              sent.add(event);
              return accepted(event);
            },
          );

          final repo = ContentBlocklistRepository(prefs: prefs);
          addTearDown(repo.dispose);
          await repo.syncMuteListsInBackground(mockClient, ourPubkey);
          await repo.syncBlockListsInBackground(
            mockClient,
            mockSigner,
            ourPubkey,
          );
          final blocking = repo.blockUser(targetA);
          await pumpEventQueue();
          expect(signing, 1);

          final newer = buildOwnMuteList(
            createdAt: 5000,
            content: 'new-private-list',
          );
          if (delivery == 'replayed') mockClient.startStoredEvents();
          ownListStream.add(newer);
          await pumpEventQueue();
          signerHeld.complete();
          expect(await blocking, isFalse);
          if (delivery == 'replayed') {
            expect(sent, isEmpty);
            stubMuteRead(events: [newer]);
            mockClient.endStoredEvents(
              const StoredEventsEnd(deliveredEventCount: 1),
            );
          }
          await pumpEventQueue();

          expect(sent.single.content, 'new-private-list');
          expect(sent.single.tags, [
            ['p', targetA],
          ]);
        },
      );
    }

    test('a settled read cannot publish over newer replay evidence', () async {
      final prefs = await createPrefs({
        'blocklist_active_pubkey': ourPubkey,
        'blocked_users_list.$ourPubkey': jsonEncode([targetB]),
        'blocklist_sync_state.$ourPubkey': knownRelayState([targetB]),
      });
      final readStarted = Completer<void>();
      final finishRead = Completer<void>();
      final previous = buildOwnMuteList(pubkeys: [targetB], createdAt: 1000);
      final newer = buildOwnMuteList(content: 'replayed');
      when(
        () => mockClient.queryEventsDetailed(
          any(),
          relayTypes: RelayType.network,
          useCache: false,
          requireAllRelaysSettled: true,
        ),
      ).thenAnswer((_) async {
        if (!readStarted.isCompleted) {
          readStarted.complete();
          await finishRead.future;
          return (events: [previous], timedOut: false, noRelays: false);
        }
        return (events: [newer], timedOut: false, noRelays: false);
      });
      final sent = <Event>[];
      stubSigningAndPublishing(
        onPublish: (event) async {
          sent.add(event);
          return accepted(event);
        },
      );

      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);
      await repo.syncMuteListsInBackground(mockClient, ourPubkey);
      await repo.syncBlockListsInBackground(mockClient, mockSigner, ourPubkey);
      final blocking = repo.blockUser(targetA);
      await readStarted.future;
      mockClient.startStoredEvents();
      ownListStream.add(newer);
      await pumpEventQueue();
      finishRead.complete();

      expect(await blocking, isFalse);
      expect(sent, isEmpty);
      expect(repo.publishableBlockedPubkeysForAccount(ourPubkey), {targetA});

      mockClient.endStoredEvents(const StoredEventsEnd(deliveredEventCount: 1));
      await pumpEventQueue();
      expect(sent.single.content, 'replayed');
      expect(sent.single.tags, [
        ['p', targetA],
      ]);
      expect(repo.isBlocked(targetB), isFalse);
    });

    test('a relay rejection leaves the local block pending', () async {
      final prefs = await createPrefs();
      when(() => mockClient.publishEventAwaitOk(any())).thenAnswer((
        call,
      ) async {
        final event = call.positionalArguments.single as Event;
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: const [],
          rejectedBy: const {'wss://relay.test': 'rejected'},
          noResponseFrom: const [],
        );
      });

      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);
      await repo.syncBlockListsInBackground(mockClient, mockSigner, ourPubkey);

      expect(await repo.blockUser(targetA), isFalse);
      expect(repo.isBlocked(targetA), isTrue);
      expect(
        jsonDecode(prefs.getString('pending_blocks.$ourPubkey')!) as Map,
        contains(targetA),
      );
    });

    test(
      'a replacement supersedes a recent event with a backdated signer',
      () async {
        final prefs = await createPrefs();
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final previous = buildOwnMuteList(createdAt: now - 5);
        stubMuteRead(events: [previous]);
        final published = <Event>[];
        stubSigningAndPublishing(
          createdAt: () => now - 30,
          onPublish: (event) async {
            published.add(event);
            return accepted(event);
          },
        );
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        expect(await repo.blockUser(targetA), isTrue);
        expect(published.single.createdAt, greaterThan(previous.createdAt));
      },
    );

    test(
      'refreshOwnMuteList returns false when relay query throws',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
        });
        when(
          () => mockClient.queryEventsDetailed(
            any(),
            relayTypes: any(named: 'relayTypes'),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenThrow(StateError('relay offline'));

        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);

        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        expect(await repo.refreshOwnMuteList(), isFalse);
      },
    );

    test('a failed queued step does not stop later sync work', () async {
      final prefs = await createPrefs({'blocklist_active_pubkey': ourPubkey});
      var authChecks = 0;
      when(() => mockSigner.isAuthenticated).thenAnswer((_) {
        if (authChecks++ == 0) throw StateError('signer torn down');
        return true;
      });
      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);
      await repo.syncBlockListsInBackground(mockClient, mockSigner, ourPubkey);

      await expectLater(repo.blockUser(targetA), throwsStateError);

      expect(await repo.refreshOwnMuteList(), isTrue);
      expect(repo.isBlocked(targetA), isTrue);
    });

    test(
      'a journal write the platform refuses is logged as a failure',
      () async {
        final storage = <String, String>{'blocklist_active_pubkey': ourPubkey};
        final prefs = _MockPrefs();
        when(
          () => prefs.getString(any()),
        ).thenAnswer((call) => storage[call.positionalArguments.single]);
        when(() => prefs.getBool(any())).thenReturn(true);
        when(() => prefs.setString(any(), any())).thenAnswer((call) async {
          final key = call.positionalArguments[0] as String;
          if (key == 'pending_blocks.$ourPubkey') return false;
          storage[key] = call.positionalArguments[1] as String;
          return true;
        });
        stubMuteRead(timedOut: true);
        final startedAt = DateTime.now().toUtc();
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);
        await repo.syncBlockListsInBackground(
          mockClient,
          mockSigner,
          ourPubkey,
        );

        await repo.blockUser(targetA);

        expect(storage, isNot(contains('pending_blocks.$ourPubkey')));
        expect(
          LogCaptureService()
              .getRecentLogs(minLevel: LogLevel.error)
              .where((entry) => !entry.timestamp.isBefore(startedAt))
              .map((entry) => entry.message),
          contains(
            startsWith('Failed to persist blocklist key pending_blocks'),
          ),
        );
      },
    );

    test(
      'publishableBlockedPubkeysForAccount gates stale cache until reconciled',
      () async {
        final prefs = await createPrefs({
          'blocklist_active_pubkey': ourPubkey,
          'blocked_users_list.$ourPubkey': jsonEncode([targetA, targetB]),
          'pending_blocks.$ourPubkey': jsonEncode({targetB: 1000}),
        });

        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);

        // Empty or mismatched account returns empty / false.
        expect(repo.hasReconciledOwnListForAccount(''), isFalse);
        expect(repo.hasReconciledOwnListForAccount(otherAccount), isFalse);
        expect(repo.publishableBlockedPubkeysForAccount(''), isEmpty);
        expect(repo.publishableBlockedPubkeysForAccount(otherAccount), isEmpty);

        // Before own-list reconciliation: only explicit pending block targetB
        // is publishable; cached-only targetA is withheld.
        expect(repo.hasReconciledOwnListForAccount(ourPubkey), isFalse);
        expect(
          repo.publishableBlockedPubkeysForAccount(ourPubkey),
          equals({targetB}),
        );

        // Once a relay event confirms targetA, it joins the pending targetB as
        // publishable and reconciled flips to true.
        stubMuteRead(
          events: [
            buildOwnMuteList(pubkeys: [targetA]),
          ],
        );
        await repo.syncMuteListsInBackground(mockClient, ourPubkey);
        expect(await repo.refreshOwnMuteList(), isTrue);

        expect(repo.hasReconciledOwnListForAccount(ourPubkey), isTrue);
        expect(
          repo.publishableBlockedPubkeysForAccount(ourPubkey),
          equals({targetA, targetB}),
        );
      },
    );
  });
}
