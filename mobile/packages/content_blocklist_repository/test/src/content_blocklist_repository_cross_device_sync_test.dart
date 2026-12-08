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

    test(
      'startup confirmation waits for migration ownership before '
      'retiring edits',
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
        var networkEvent = buildOwnMuteList(pubkeys: [targetA]);
        when(
          () => mockClient.readCurrentVersion(kind: 10000, pubkey: ourPubkey),
        ).thenAnswer((_) async => CurrentVersionFound(networkEvent));
        stubSigningAndPublishing(
          onPublish: (event) async {
            networkEvent = event;
            return accepted(event);
          },
        );
        when(() => mockClient.publishEvent(any())).thenAnswer(
          (c) async => PublishSuccess(event: c.positionalArguments[0] as Event),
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
        final unblocking = repo.unblockUser(targetA);
        await pumpEventQueue();
        expect(repo.isBlocked(targetA), isFalse);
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
        expect(await unblocking, isTrue);
        await pumpEventQueue();
        expect(pendingDuringDiscovery, contains(targetA));
        expect(
          repo.isBlocked(targetA),
          isFalse,
          reason:
              'the delayed legacy read must not re-journal a published unblock',
        );
      },
    );

    for (final path in ['refresh', 'migration']) {
      test(
        'a newer live list invalidates $path while migration '
        'completion persists',
        () async {
          final storage = <String, Object>{
            'blocklist_active_pubkey': ourPubkey,
            'blocked_users_list.$ourPubkey': jsonEncode([targetB]),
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
            completionStarted.complete();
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
      'and drops them without republishing once a relay event omits them',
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

        // Once relay delivers a conclusive kind-10000 without targetA, drop it.
        stubMuteRead(events: [buildOwnMuteList(createdAt: 5000)]);
        expect(await repo.refreshOwnMuteList(), isTrue);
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
      expect(repo.isMutedByUs(targetB), isFalse);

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
        expect(repo.isBlocked(targetA), isFalse);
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
