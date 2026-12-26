// ABOUTME: Tests the NIP-51 kind 10003 read-modify-write contract
// ABOUTME: Pins that an unreconciled publish can never truncate the relay list

import 'dart:async';
import 'dart:convert';

import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip04/nip04.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:nostr_sdk/utils/nostr_timestamp.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockBookmarkSigner extends Mock implements BookmarkSigner {}

class _FakeEvent extends Fake implements Event {}

/// A signer whose crypto misbehaves, for the private-item failure paths a
/// real key can never produce.
class _MockNostrSigner extends Mock implements NostrSigner {}

/// SharedPreferences whose writes can be made to throw.
class _MockPrefs extends Mock implements SharedPreferences {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(<String>[]);
    registerFallbackValue(Duration.zero);
  });

  group(BookmarksRepository, () {
    late _MockNostrClient nostrClient;
    late _MockBookmarkSigner signer;
    late SharedPreferences prefs;
    late String pubkey;

    /// A real local signer, so NIP-44 in these tests is the actual crypto
    /// rather than a stub. Using the real signer is what makes the
    /// private-item fixtures genuine NIP-51 payloads.
    late LocalNostrSigner identity;

    /// The tags of the last kind-10003 handed to the signer.
    List<List<String>>? signedTags;
    String? signedContent;
    int? signedCreatedAt;

    Event bookmarkListEvent(
      List<String> eventIds, {
      String content = '',
      int? createdAt,
    }) {
      return Event(
        pubkey,
        10003,
        [
          for (final id in eventIds) ['e', id],
        ],
        content,
        createdAt: createdAt,
      );
    }

    /// A kind-10003 whose `tags` are given verbatim, so a fixture can express
    /// the positions and tag names [bookmarkListEvent] cannot — a NIP-01
    /// author pubkey at index 3, a NIP-10 marker plus pubkey, or NIP-51 list
    /// metadata such as `title`.
    Event bookmarkListEventWithTags(
      List<List<String>> tags, {
      String content = '',
      int? createdAt,
    }) {
      return Event(pubkey, 10003, tags, content, createdAt: createdAt);
    }

    /// Answers a read asked again on new connections, which a full-settlement
    /// read that timed out with relays connected makes (#9335).
    void stubFreshConnections({
      required List<Event> events,
      bool timedOut = false,
      bool noRelays = false,
    }) {
      when(
        () => nostrClient.queryEventsOnFreshConnections(
          any(),
          timeout: any(named: 'timeout'),
          requiredRelays: any(named: 'requiredRelays'),
        ),
      ).thenAnswer(
        (_) async => (events: events, timedOut: timedOut, noRelays: noRelays),
      );
    }

    /// Makes the relay answer a kind-10003 query with [events], in both
    /// reconcile modes, and on new connections too.
    void stubRelay({
      required List<Event> events,
      bool timedOut = false,
      bool noRelays = false,
    }) {
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: events, timedOut: timedOut, noRelays: noRelays),
      );
      stubFreshConnections(
        events: events,
        timedOut: timedOut,
        noRelays: noRelays,
      );
    }

    /// Answers only the reconcile that did (or did not) demand full
    /// settlement, so a test can make the two modes disagree — which is the
    /// only way the write path's choice is observable.
    void stubRelayForSettlementMode({
      required bool fullSettlement,
      required List<Event> events,
      bool timedOut = false,
      bool noRelays = false,
    }) {
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: fullSettlement,
        ),
      ).thenAnswer(
        (_) async => (events: events, timedOut: timedOut, noRelays: noRelays),
      );
      if (fullSettlement) {
        stubFreshConnections(
          events: events,
          timedOut: timedOut,
          noRelays: noRelays,
        );
      }
    }

    /// Puts [eventIds] in the SharedPreferences snapshot a service reads at
    /// construction — the state a device has before it reconciles.
    ///
    /// Deliberately writes the pre-#7137 shape, with the `relay` and `petname`
    /// keys the model no longer has: every device that saved a bookmark on an
    /// older build has a snapshot like this, and it still has to load.
    Future<void> seedCachedBookmarks(List<String> eventIds) async {
      SharedPreferences.setMockInitialValues({
        BookmarksRepository.globalBookmarksStorageKey: jsonEncode([
          for (final id in eventIds)
            {'type': 'e', 'id': id, 'relay': null, 'petname': null},
        ]),
      });
      prefs = await SharedPreferences.getInstance();
    }

    /// Makes every relay refuse the kind-10003 publish.
    void stubPublishRejected() {
      when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer(
        (invocation) async => PublishOutcome(
          eventId: (invocation.positionalArguments.first as Event).id,
          acceptedBy: const [],
          rejectedBy: const {'wss://relay.example': 'blocked: policy'},
          noResponseFrom: const [],
        ),
      );
    }

    BookmarksRepository createService({
      DateTime Function()? now,
      BookmarkVideoAddressResolver? resolveVideoAddresses,
    }) => BookmarksRepository(
      nostrClient: nostrClient,
      signer: signer,
      prefs: prefs,
      now: now ?? DateTime.now,
      resolveVideoAddresses: resolveVideoAddresses,
    );

    /// The `requireAllRelaysSettled` argument of every reconcile query so far,
    /// in call order.
    List<dynamic> capturedSettlementDemands() => verify(
      () => nostrClient.queryEventsDetailed(
        any(),
        useCache: any(named: 'useCache'),
        requireAllRelaysSettled: captureAny(named: 'requireAllRelaysSettled'),
      ),
    ).captured;

    /// A genuine NIP-51 private payload: a stringified tag array, NIP-44
    /// encrypted to the author's own key.
    Future<String> encryptToSelf(List<List<String>> items) async {
      final ciphertext = await identity.nip44Encrypt(pubkey, jsonEncode(items));
      return ciphertext!;
    }

    /// The same payload under the scheme NIP-51 deprecated but still tells
    /// clients to read. Genuine ciphertext, not a `?iv=`-shaped literal: only
    /// a real one exercises the decrypt branch rather than the failure path.
    Future<String> encryptToSelfNip04(List<List<String>> items) async {
      final ciphertext = await identity.encrypt(pubkey, jsonEncode(items));
      return ciphertext!;
    }

    Future<List<List<String>>> decryptToSelf(String ciphertext) async {
      final plaintext = await identity.nip44Decrypt(pubkey, ciphertext);
      return [
        for (final entry in jsonDecode(plaintext!) as List)
          [for (final value in entry as List) value as String],
      ];
    }

    setUp(() async {
      final privateKeyHex = generatePrivateKey();
      pubkey = getPublicKey(privateKeyHex);
      identity = LocalNostrSigner(privateKeyHex);
      nostrClient = _MockNostrClient();
      when(() => nostrClient.configuredRelays).thenReturn(const []);
      when(
        () => nostrClient.relayStatusStream,
      ).thenAnswer((_) => const Stream.empty());
      signer = _MockBookmarkSigner();
      signedTags = null;
      signedContent = null;
      signedCreatedAt = null;

      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();

      when(() => signer.isAuthenticated).thenReturn(true);
      when(() => signer.currentPublicKeyHex).thenReturn(pubkey);
      when(() => signer.currentIdentity).thenReturn(identity);

      // Capture what the service asks to sign, and hand back a real event.
      when(
        () => signer.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        signedTags =
            invocation.namedArguments[#tags] as List<List<String>>? ?? [];
        signedContent = invocation.namedArguments[#content] as String?;
        signedCreatedAt = invocation.namedArguments[#createdAt] as int?;
        return Event(
          pubkey,
          invocation.namedArguments[#kind] as int,
          signedTags!,
          signedContent!,
          createdAt: signedCreatedAt,
        );
      });

      when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer(
        (invocation) async => PublishOutcome(
          eventId: (invocation.positionalArguments.first as Event).id,
          acceptedBy: const ['wss://relay.example'],
          rejectedBy: const {},
          noResponseFrom: const [],
        ),
      );
    });

    List<String> signedEventIds() => (signedTags ?? [])
        .where((tag) => tag.isNotEmpty && tag[0] == 'e')
        .map((tag) => tag[1])
        .toList();

    group('syncGlobalBookmarks', () {
      test('keeps a relay added and removed during the first read in the '
          'required retry set', () async {
        const other = 'wss://other.example';
        const home = 'wss://home.example';
        final changes =
            StreamController<Map<String, RelayConnectionStatus>>.broadcast();
        addTearDown(changes.close);
        when(() => nostrClient.configuredRelays).thenReturn(const [other]);
        when(() => nostrClient.relayStatusStream).thenAnswer(
          (_) => changes.stream,
        );
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer((_) async {
          changes
            ..add({home: RelayConnectionStatus.connected(home)})
            ..add({other: RelayConnectionStatus.connected(other)});
          await pumpEventQueue();
          return (events: <Event>[], timedOut: true, noRelays: false);
        });
        when(
          () => nostrClient.queryEventsOnFreshConnections(
            any(),
            timeout: any(named: 'timeout'),
            requiredRelays: any(named: 'requiredRelays'),
          ),
        ).thenAnswer((invocation) async {
          final required =
              invocation.namedArguments[#requiredRelays] as List<String>;
          // Only the home relay holds the unseen list and cannot answer.
          // Dropping it would let the other's empty answer permit a publish.
          return (
            events: <Event>[],
            timedOut: required.contains(home),
            noRelays: false,
          );
        });

        final synced = await createService().syncGlobalBookmarks(
          requireAuthoritative: true,
        );

        expect(synced, isFalse);
        expect(changes.hasListener, isFalse);
      });

      test('adopts the relay list when the local cache is empty', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['video-a', 'video-b']),
          ],
        );
        final service = createService();

        final synced = await service.syncGlobalBookmarks();

        expect(synced, isTrue);
        expect(
          service.globalBookmarks.map((item) => item.id),
          equals(['video-a', 'video-b']),
        );
      });

      test(
        'does not ask again on new connections when a read that does not '
        'need every relay times out',
        () async {
          stubRelay(
            events: [
              bookmarkListEvent(['video-a']),
            ],
            timedOut: true,
          );
          final service = createService();

          final synced = await service.syncGlobalBookmarks();

          expect(synced, isFalse);
          verifyNever(
            () => nostrClient.queryEventsOnFreshConnections(
              any(),
              timeout: any(named: 'timeout'),
              requiredRelays: any(named: 'requiredRelays'),
            ),
          );
        },
      );

      test('keeps the newest event when the relay returns several', () async {
        final older = Event(
          pubkey,
          10003,
          [
            ['e', 'stale'],
          ],
          '',
          createdAt: 1000,
        );
        final newer = Event(
          pubkey,
          10003,
          [
            ['e', 'fresh'],
          ],
          '',
          createdAt: 2000,
        );
        stubRelay(events: [older, newer]);
        final service = createService();

        await service.syncGlobalBookmarks();

        expect(
          service.globalBookmarks.map((item) => item.id),
          equals(['fresh']),
        );
      });

      test(
        'reports failure and keeps the cache when the query times out',
        () async {
          SharedPreferences.setMockInitialValues({
            BookmarksRepository.globalBookmarksStorageKey: jsonEncode([
              {'type': 'e', 'id': 'cached', 'relay': null, 'petname': null},
            ]),
          });
          prefs = await SharedPreferences.getInstance();
          stubRelay(events: [], timedOut: true);
          final service = createService();

          final synced = await service.syncGlobalBookmarks();

          expect(synced, isFalse);
          expect(
            service.globalBookmarks.map((item) => item.id),
            equals(['cached']),
            reason: 'a timeout must not be read as an empty list',
          );
        },
      );

      test('reports failure when no relay was reachable', () async {
        stubRelay(events: [], noRelays: true);
        final service = createService();

        expect(await service.syncGlobalBookmarks(), isFalse);
      });

      test('accepts an empty answer from a relay that did reply', () async {
        stubRelay(events: []);
        final service = createService();

        expect(await service.syncGlobalBookmarks(), isTrue);
        expect(service.globalBookmarks, isEmpty);
      });

      test(
        'confirms an empty answer against every relay before dropping a '
        'cached list',
        () async {
          await seedCachedBookmarks(['cached']);
          // The fast read finds nothing because a relay stayed mute; the
          // relay that holds the list answers once the query waits for it.
          stubRelayForSettlementMode(fullSettlement: false, events: []);
          stubRelayForSettlementMode(
            fullSettlement: true,
            events: [
              bookmarkListEvent(['cached', 'from-another-device']),
            ],
          );
          final service = createService();

          expect(await service.syncGlobalBookmarks(), isTrue);
          expect(
            service.globalBookmarks.map((item) => item.id),
            equals(['cached', 'from-another-device']),
          );
        },
      );

      test(
        'keeps the cached list when the confirming query cannot settle',
        () async {
          await seedCachedBookmarks(['cached']);
          // Some relay says there is nothing, and the query that would confirm
          // it never settles. Acting on the first answer would drop the list —
          // from memory and from the snapshot Saved falls back to offline.
          stubRelayForSettlementMode(fullSettlement: false, events: []);
          stubRelayForSettlementMode(
            fullSettlement: true,
            events: [],
            timedOut: true,
          );
          final service = createService();

          expect(await service.syncGlobalBookmarks(), isFalse);
          expect(
            service.globalBookmarks.map((item) => item.id),
            equals(['cached']),
            reason: 'an unconfirmed empty answer is not an empty list',
          );
          expect(
            jsonDecode(
              prefs.getString(BookmarksRepository.globalBookmarksStorageKey)!,
            ),
            hasLength(1),
            reason: 'and it must not overwrite the offline snapshot either',
          );
        },
      );

      test(
        'confirms an empty answer on a fresh install, where there is no cache '
        'to protect',
        () async {
          // The filed bug: a reinstall has an empty cache, so gating the
          // confirmation on having something to lose would leave Saved
          // showing "Nothing saved yet" for a user who has bookmarks.
          stubRelayForSettlementMode(fullSettlement: false, events: []);
          stubRelayForSettlementMode(
            fullSettlement: true,
            events: [
              bookmarkListEvent(['from-before-the-reinstall']),
            ],
          );
          final service = createService();

          expect(await service.syncGlobalBookmarks(), isTrue);
          expect(
            service.globalBookmarks.map((item) => item.id),
            equals(['from-before-the-reinstall']),
          );
        },
      );

      test(
        'does not let a cached event stand in for an authoritative read',
        () async {
          stubRelay(events: []);
          final service = createService();

          await service.syncGlobalBookmarks(requireAuthoritative: true);

          verify(
            () => nostrClient.queryEventsDetailed(
              any(),
              useCache: false,
              requireAllRelaysSettled: true,
            ),
          ).called(1);
        },
      );

      test('clears the cache once every relay confirms it is empty', () async {
        await seedCachedBookmarks(['removed-elsewhere']);
        stubRelay(events: []);
        final service = createService();

        expect(await service.syncGlobalBookmarks(), isTrue);
        expect(
          service.globalBookmarks,
          isEmpty,
          reason: 'a bookmark cleared on another device must disappear here',
        );
      });

      test('keeps the fast trade when the relay returns a list', () async {
        // Opening Saved only renders what it finds, so the read keeps the
        // settle window's latency trade. Only a *no list at all* answer is
        // ever confirmed, because that is the one this cannot afford to be
        // wrong about.
        stubRelay(
          events: [
            bookmarkListEvent(['video-a']),
          ],
        );
        final service = createService();

        await service.syncGlobalBookmarks();

        final demandedSettlement = verify(
          () => nostrClient.queryEventsDetailed(
            any(),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: captureAny(
              named: 'requireAllRelaysSettled',
            ),
          ),
        ).captured.single;
        expect(demandedSettlement, isFalse);
      });

      test(
        'reuses a fresh absence confirmation instead of re-paying for it',
        () async {
          // A user who genuinely has no bookmarks must not pay a
          // full-settlement wait every time Saved opens.
          stubRelay(events: []);
          final service = createService();

          await service.syncGlobalBookmarks();
          await service.syncGlobalBookmarks();

          expect(
            capturedSettlementDemands(),
            equals([false, true, false]),
            reason: 'the second read reuses the confirmation from the first',
          );
        },
      );

      test(
        'stops trusting a confirmed absence once the list turns up',
        () async {
          // A list whose items are all private carries no public tags, so it
          // leaves the bookmark list empty while holding another client's
          // ciphertext. A stamp from before it existed must not let a later
          // partial empty answer through unconfirmed and wipe that content.
          final ciphertext = await encryptToSelf([
            ['e', 'their-private-one'],
          ]);
          var clock = DateTime(2026);
          // Contemporaneous with the injected clock: left at the SDK's
          // real-wall-clock default the event sits months ahead of it, a skew
          // no relay would serve and one that would force the publish stamp to
          // cap instead of exercising the ordinary carried-content path
          // (#7629).
          final theirRevisionAt = clock.millisecondsSinceEpoch ~/ 1000;
          final service = createService(now: () => clock);

          stubRelay(events: []);
          await service.syncGlobalBookmarks();

          clock = clock.add(const Duration(minutes: 1));
          stubRelay(
            events: [
              bookmarkListEvent(
                [],
                content: ciphertext,
                createdAt: theirRevisionAt,
              ),
            ],
          );
          await service.syncGlobalBookmarks();

          clock = clock.add(const Duration(minutes: 1));
          stubRelayForSettlementMode(fullSettlement: false, events: []);
          stubRelayForSettlementMode(
            fullSettlement: true,
            events: [],
            timedOut: true,
          );
          expect(await service.syncGlobalBookmarks(), isFalse);

          // The unconfirmed empty must not have reached the content, so a
          // publish still carries the other client's private items.
          stubRelay(
            events: [
              bookmarkListEvent(
                [],
                content: ciphertext,
                createdAt: theirRevisionAt,
              ),
            ],
          );
          await service.addToGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'mine'),
          );
          expect(
            signedContent,
            equals(ciphertext),
            reason: 'a stale absence must not strip private bookmarks',
          );
        },
      );

      test(
        'does not let unconfirmed reads slide the confirmation window',
        () async {
          // Each skipped read must leave the deadline where the confirmation
          // put it. Renewing it here would restore the permanent latch for
          // any session that opens Saved more often than the TTL.
          stubRelay(events: []);
          var clock = DateTime(2026);
          final service = createService(now: () => clock);

          await service.syncGlobalBookmarks();
          clock = clock.add(const Duration(minutes: 4));
          await service.syncGlobalBookmarks();
          clock = clock.add(const Duration(minutes: 4));
          await service.syncGlobalBookmarks();

          expect(
            capturedSettlementDemands(),
            equals([false, true, false, false, true]),
            reason:
                'the third read is past the original deadline, so it '
                're-confirms even though the second read was recent',
          );
        },
      );

      test(
        'confirms absence again once the last confirmation ages out',
        () async {
          // Latching the absence for the life of the service would hide a list
          // created on another device for as long as a relay stays mute.
          stubRelay(events: []);
          var clock = DateTime(2026);
          final service = createService(now: () => clock);

          await service.syncGlobalBookmarks();
          clock = clock.add(
            BookmarksRepository.absenceConfirmationTtl +
                const Duration(seconds: 1),
          );
          await service.syncGlobalBookmarks();

          expect(
            capturedSettlementDemands(),
            equals([false, true, false, true]),
            reason: 'a stale absence is re-confirmed, not believed',
          );
        },
      );

      test(
        'does not start a window on a confirmation that could not settle',
        () async {
          // The window is keyed on a *confirmed* absence, not on having
          // tried. A confirmation that times out establishes nothing, so
          // suppressing the next one would leave the reinstall case resting
          // on an empty answer nobody stood behind — #6627 all over again.
          stubRelayForSettlementMode(fullSettlement: false, events: []);
          stubRelayForSettlementMode(
            fullSettlement: true,
            events: [],
            timedOut: true,
          );
          var clock = DateTime(2026);
          final service = createService(now: () => clock);

          expect(await service.syncGlobalBookmarks(), isFalse);
          clock = clock.add(const Duration(minutes: 1));
          expect(await service.syncGlobalBookmarks(), isFalse);

          expect(
            capturedSettlementDemands(),
            equals([false, true, false, true]),
            reason: 'well inside the TTL, but nothing was ever confirmed',
          );
        },
      );

      test('reports failure when signed out, without throwing', () async {
        when(() => signer.isAuthenticated).thenReturn(false);
        when(() => signer.currentPublicKeyHex).thenReturn(null);
        final service = createService();

        expect(await service.syncGlobalBookmarks(), isFalse);
        verifyNever(
          () => nostrClient.queryEventsDetailed(any()),
        );
      });

      test('asks the relay only for kind 10003 by this author', () async {
        stubRelay(events: []);
        final service = createService();

        await service.syncGlobalBookmarks();

        final filters =
            verify(
                  () => nostrClient.queryEventsDetailed(captureAny()),
                ).captured.single
                as List<Filter>;
        expect(filters, hasLength(1));
        expect(filters.single.kinds, equals([10003]));
        expect(filters.single.authors, equals([pubkey]));
        expect(
          filters.single.limit,
          equals(1),
          reason: 'an unbounded author query costs O(all events the user made)',
        );
      });
    });

    group('addToGlobalBookmarks', () {
      test('preserves bookmarks this device has never seen', () async {
        // The regression this whole change exists for: relay holds a list,
        // local cache is empty (fresh install), user saves one video.
        stubRelay(
          events: [
            bookmarkListEvent(['relay-a', 'relay-b']),
          ],
        );
        final service = createService();

        final added = await service.addToGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'new-one'),
        );

        expect(added, isTrue);
        expect(
          signedEventIds(),
          equals(['relay-a', 'relay-b', 'new-one']),
          reason:
              'kind 10003 is replaceable — publishing only the local '
              'item would delete relay-a and relay-b',
        );
      });

      test('does not publish when the relay could not be reached', () async {
        stubRelay(events: [], timedOut: true);
        final service = createService();

        final added = await service.addToGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'new-one'),
        );

        expect(added, isFalse);
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('reports failure when the relay rejects the publish', () async {
        stubRelay(events: []);
        stubPublishRejected();
        final service = createService();

        expect(
          await service.addToGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'new-one'),
          ),
          isFalse,
        );
      });

      test('reports failure when no relay answered the publish', () async {
        // `OK` never arrived. The frame left the socket, which is all
        // publishEvent would have proved, so gating on that would have told
        // the user their bookmark was saved.
        stubRelay(events: []);
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer(
          (invocation) async => PublishOutcome(
            eventId: (invocation.positionalArguments.first as Event).id,
            acceptedBy: const [],
            rejectedBy: const {},
            noResponseFrom: const ['wss://relay.example'],
          ),
        );
        final service = createService();

        expect(
          await service.addToGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'new-one'),
          ),
          isFalse,
        );
      });

      test('waits for a relay OK rather than a socket handoff', () async {
        stubRelay(events: []);
        final service = createService();

        await service.addToGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'new-one'),
        );

        verify(() => nostrClient.publishEventAwaitOk(any())).called(1);
        verifyNever(() => nostrClient.publishEvent(any()));
      });

      test('reconciles with full settlement before publishing', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['relay-a']),
          ],
        );
        final service = createService();

        await service.addToGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'new-one'),
        );

        verify(
          () => nostrClient.queryEventsDetailed(
            any(),
            useCache: false,
            requireAllRelaysSettled: true,
          ),
        ).called(1);
      });

      test(
        'refuses when a relay never settled, even though another answered '
        'empty',
        () async {
          // The destructive shape this whole change exists to close: the
          // settle window releases the query one second after a fast relay
          // EOSEs with nothing, while the relay actually holding the list is
          // still silent. That answer arrives as timedOut: false, and
          // republishing on it replaces the real list with a one-item one.
          stubRelayForSettlementMode(fullSettlement: false, events: []);
          stubRelayForSettlementMode(
            fullSettlement: true,
            events: [],
            timedOut: true,
          );
          final service = createService();

          final added = await service.addToGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'new-one'),
          );

          expect(added, isFalse);
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test('leaves no phantom bookmark when the publish is refused', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['relay-a']),
          ],
        );
        stubPublishRejected();
        final service = createService();

        final added = await service.addToGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'new-one'),
        );

        expect(added, isFalse);
        expect(
          service.globalBookmarks.map((item) => item.id),
          equals(['relay-a']),
          reason:
              'the item reached no relay, so the device must not show it as '
              'saved until some later sync happens to wipe it',
        );
        expect(
          prefs.getString(BookmarksRepository.globalBookmarksStorageKey) ?? '',
          isNot(contains('new-one')),
          reason: 'an unconfirmed item must not survive a restart either',
        );
      });

      test('persists the new list once a relay accepts it', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['relay-a']),
          ],
        );
        final service = createService();

        final added = await service.addToGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'new-one'),
        );

        expect(added, isTrue);
        expect(
          service.globalBookmarks.map((item) => item.id),
          equals(['relay-a', 'new-one']),
        );
        expect(
          prefs.getString(BookmarksRepository.globalBookmarksStorageKey) ?? '',
          contains('new-one'),
        );
      });

      test('leaves content empty rather than writing prose into it', () async {
        // NIP-51 reserves `content` for the encrypted private item array.
        stubRelay(events: []);
        final service = createService();

        await service.addToGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'new-one'),
        );

        expect(signedContent, isEmpty);
      });

      test(
        'drops the legacy Divine prose instead of republishing it',
        () async {
          // The kind 10003 every user who saved a bookmark on an older build
          // carries: the pre-reconcile code wrote this literal into `content`,
          // where NIP-51 reserves the NIP-44 private-item array. Read verbatim
          // off relay.divine.video from a live account.
          stubRelay(
            events: [bookmarkListEvent([], content: 'Divine global bookmarks')],
          );
          final service = createService();

          await service.addToGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'new-one'),
          );

          expect(
            signedContent,
            isEmpty,
            reason:
                "the carry-through protects another client's ciphertext, but "
                "this literal is Divine's own former output and is not "
                'ciphertext — preserving it republishes the malformed content '
                'forever for exactly the users who already have it',
          );
        },
      );

      test(
        "carries another client's encrypted content through untouched",
        () async {
          final ciphertext = await encryptToSelf([
            ['e', 'their-private-one'],
          ]);
          stubRelay(
            events: [
              bookmarkListEvent(['relay-a'], content: ciphertext),
            ],
          );
          final service = createService();

          await service.addToGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'new-one'),
          );

          expect(
            signedContent,
            equals(ciphertext),
            reason:
                'a public-item write must re-emit the payload byte-for-byte '
                'rather than re-encrypting it',
          );
        },
      );
    });

    group('removeFromGlobalBookmarks', () {
      test('removes only the requested item from the relay list', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['keep-a', 'drop', 'keep-b']),
          ],
        );
        final service = createService();

        final removed = await service.removeFromGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'drop'),
        );

        expect(removed, isTrue);
        expect(signedEventIds(), equals(['keep-a', 'keep-b']));
      });

      test('drops every public copy of a duplicated tag', () async {
        // Nothing stops another client from writing the same `e` tag twice.
        // `List.remove` drops only the first, so the republished list would
        // still carry the video while the sheet reports "Removed" — the same
        // lie the private path already uses `removeWhere` to avoid.
        stubRelay(
          events: [
            bookmarkListEvent(['keep', 'drop', 'drop']),
          ],
        );
        final service = createService();

        final removed = await service.removeFromGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'drop'),
        );

        expect(removed, isTrue);
        expect(signedEventIds(), equals(['keep']));
        expect(
          service.isVideoBookmarkedGlobally('drop'),
          isFalse,
          reason: 'a surviving duplicate makes the reported removal a lie',
        );
      });

      test('does not publish when the relay could not be reached', () async {
        stubRelay(events: [], timedOut: true);
        final service = createService();

        expect(
          await service.removeFromGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'drop'),
          ),
          isFalse,
        );
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('keeps the item when the removal is refused', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['keep', 'drop']),
          ],
        );
        stubPublishRejected();
        final service = createService();

        final removed = await service.removeFromGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'drop'),
        );

        expect(removed, isFalse);
        expect(
          service.globalBookmarks.map((item) => item.id),
          equals(['keep', 'drop']),
          reason:
              'the relay still holds drop, so hiding it locally would make '
              'the device disagree with the list it just failed to change',
        );
      });
    });

    group('toggleVideoInGlobalBookmarks', () {
      test('removes a video bookmarked on another device', () async {
        // Local cache knows nothing, so a pre-read would have said "add".
        stubRelay(
          events: [
            bookmarkListEvent(['elsewhere']),
          ],
        );
        final service = createService();

        final result = await service.toggleVideoInGlobalBookmarks('elsewhere');

        expect(result.succeeded, isTrue);
        expect(result.wasBookmarked, isTrue);
        expect(result.isBookmarked, isFalse);
        expect(signedEventIds(), isEmpty);
      });

      test(
        'adds a video that is on neither the relay nor the device',
        () async {
          stubRelay(
            events: [
              bookmarkListEvent(['other']),
            ],
          );
          final service = createService();

          final result = await service.toggleVideoInGlobalBookmarks('wanted');

          expect(result.succeeded, isTrue);
          expect(result.wasBookmarked, isFalse);
          expect(result.isBookmarked, isTrue);
          expect(signedEventIds(), equals(['other', 'wanted']));
        },
      );

      test('reports failure and no state change when the sync fails', () async {
        stubRelay(events: [], timedOut: true);
        final service = createService();

        final result = await service.toggleVideoInGlobalBookmarks('wanted');

        expect(result.succeeded, isFalse);
        expect(result.isBookmarked, equals(result.wasBookmarked));
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test(
        'reports couldNotReachRelays, not timedOut, when the device is '
        'offline and the query sets both flags',
        () async {
          // An offline device reports noRelays *and* timedOut. Testing
          // timedOut first would route offline to the wrong message, so the
          // precedence is pinned here.
          stubRelay(events: [], timedOut: true, noRelays: true);
          final service = createService();

          final result = await service.toggleVideoInGlobalBookmarks('wanted');

          expect(
            result.failure,
            equals(BookmarkToggleFailure.couldNotReachRelays),
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test('reports timedOut when relays were reachable but silent', () async {
        stubRelay(events: [], timedOut: true);
        final service = createService();

        final result = await service.toggleVideoInGlobalBookmarks('wanted');

        expect(result.failure, equals(BookmarkToggleFailure.timedOut));
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test(
        'reports publishDidNotComplete when the publish is rejected',
        () async {
          stubRelay(events: []);
          stubPublishRejected();
          final service = createService();

          final result = await service.toggleVideoInGlobalBookmarks('wanted');

          expect(result.succeeded, isFalse);
          expect(
            result.failure,
            equals(BookmarkToggleFailure.publishDidNotComplete),
          );
        },
      );

      test('carries no failure reason when the toggle succeeds', () async {
        stubRelay(events: []);
        final service = createService();

        final result = await service.toggleVideoInGlobalBookmarks('wanted');

        expect(result.succeeded, isTrue);
        expect(result.failure, isNull);
      });
    });

    group('setVideoBookmarkedGlobally', () {
      test('Save keeps an existing bookmark from another device', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['wanted']),
          ],
        );
        final service = createService();
        expect(service.isVideoBookmarkedGlobally('wanted'), isFalse);

        final result = await service.setVideoBookmarkedGlobally(
          'wanted',
          bookmarked: true,
        );

        expect(result.succeeded, isTrue);
        expect(service.isVideoBookmarkedGlobally('wanted'), isTrue);
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('Remove stays removed when another device removed it', () async {
        await seedCachedBookmarks(['wanted']);
        stubRelay(events: []);
        final service = createService();
        expect(service.isVideoBookmarkedGlobally('wanted'), isTrue);

        final result = await service.setVideoBookmarkedGlobally(
          'wanted',
          bookmarked: false,
        );

        expect(result.succeeded, isTrue);
        expect(service.isVideoBookmarkedGlobally('wanted'), isFalse);
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });
    });

    // An edit republishes an addressable video under the same coordinate with
    // a new event id, so a bookmark has to name the coordinate (#7135).
    group('addressable videos', () {
      late String author;
      late String coordinate;
      late String otherCoordinate;
      final originalId = '1' * 64;
      final editedId = '2' * 64;
      final unrelatedId = '3' * 64;

      setUp(() {
        author = getPublicKey(generatePrivateKey());
        coordinate = '34236:$author:clip';
        otherCoordinate = '34236:$author:other-clip';
      });

      List<List<String>> itemTags() =>
          (signedTags ?? []).where((tag) => tag[0] != 'client').toList();

      group('toggleVideoInGlobalBookmarks', () {
        test('saves an addressable video as its coordinate', () async {
          stubRelay(events: []);
          final service = createService();

          final result = await service.toggleVideoInGlobalBookmarks(
            originalId,
            addressableId: coordinate,
          );

          expect(result.isBookmarked, isTrue);
          expect(
            itemTags(),
            equals([
              ['a', coordinate],
            ]),
          );
        });

        test('saves a video with no coordinate as its event id', () async {
          stubRelay(events: []);
          final service = createService();

          await service.toggleVideoInGlobalBookmarks(originalId);

          expect(
            itemTags(),
            equals([
              ['e', originalId],
            ]),
          );
        });

        test(
          'removes a video saved by coordinate when its edited version is '
          'toggled',
          () async {
            stubRelay(
              events: [
                bookmarkListEventWithTags([
                  ['a', coordinate],
                  ['e', unrelatedId],
                ]),
              ],
            );
            final service = createService();

            final result = await service.toggleVideoInGlobalBookmarks(
              editedId,
              addressableId: coordinate,
            );

            expect(result.wasBookmarked, isTrue);
            expect(result.isBookmarked, isFalse);
            expect(
              itemTags(),
              equals([
                ['e', unrelatedId],
              ]),
            );
          },
        );

        test(
          'removes every item naming the video, including an event id saved '
          'before the edit',
          () async {
            stubRelay(
              events: [
                bookmarkListEventWithTags([
                  ['e', originalId],
                  ['e', unrelatedId],
                  ['a', coordinate],
                ]),
              ],
            );
            final service = createService(
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            );

            final result = await service.toggleVideoInGlobalBookmarks(
              editedId,
              addressableId: coordinate,
            );

            expect(result.wasBookmarked, isTrue);
            expect(
              itemTags(),
              equals([
                ['e', unrelatedId],
              ]),
            );
          },
        );

        test(
          'removes a private event-id item for an earlier version from the '
          'encrypted array',
          () async {
            stubRelay(
              events: [
                bookmarkListEventWithTags(
                  [
                    ['e', unrelatedId],
                  ],
                  content: await encryptToSelf([
                    ['e', originalId],
                  ]),
                ),
              ],
            );
            final service = createService(
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            );

            final result = await service.toggleVideoInGlobalBookmarks(
              editedId,
              addressableId: coordinate,
            );

            expect(result.wasBookmarked, isTrue);
            expect(result.isBookmarked, isFalse);
            expect(signedContent, isEmpty);
            expect(
              itemTags(),
              equals([
                ['e', unrelatedId],
              ]),
            );
          },
        );

        test(
          'removes every private item naming the video from the encrypted '
          'array, and keeps the others',
          () async {
            stubRelay(
              events: [
                bookmarkListEventWithTags(
                  [],
                  content: await encryptToSelf([
                    ['e', originalId],
                    ['e', unrelatedId],
                    ['a', coordinate],
                  ]),
                ),
              ],
            );
            final service = createService(
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            );

            final result = await service.toggleVideoInGlobalBookmarks(
              editedId,
              addressableId: coordinate,
            );

            expect(result.wasBookmarked, isTrue);
            expect(result.isBookmarked, isFalse);
            expect(itemTags(), isEmpty);
            expect(
              await decryptToSelf(signedContent!),
              equals([
                ['e', unrelatedId],
              ]),
            );
          },
        );
      });

      group('isVideoBookmarkedGlobally', () {
        test('reads an edited video as saved by its coordinate', () async {
          stubRelay(
            events: [
              bookmarkListEventWithTags([
                ['a', coordinate],
              ]),
            ],
          );
          final service = createService();
          await service.syncGlobalBookmarks();

          expect(
            service.isVideoBookmarkedGlobally(
              editedId,
              addressableId: coordinate,
            ),
            isTrue,
          );
          expect(
            service.isVideoBookmarkedGlobally(
              editedId,
              addressableId: otherCoordinate,
            ),
            isFalse,
          );
        });

        test(
          'reads an edited video as saved through an event id saved before '
          'the edit',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId]),
              ],
            );
            final service = createService(
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            );
            await service.syncGlobalBookmarks();

            expect(
              service.isVideoBookmarkedGlobally(
                editedId,
                addressableId: coordinate,
              ),
              isTrue,
            );
            expect(
              service.isVideoBookmarkedGlobally(
                editedId,
                addressableId: otherCoordinate,
              ),
              isFalse,
            );
          },
        );

        test(
          'leaves an event id unmatched when the resolver throws, and still '
          'syncs',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId]),
              ],
            );
            final service = createService(
              resolveVideoAddresses: (ids) async =>
                  throw StateError('relay gone'),
            );

            expect(await service.syncGlobalBookmarks(), isTrue);
            expect(
              service.isVideoBookmarkedGlobally(
                editedId,
                addressableId: coordinate,
              ),
              isFalse,
            );
            expect(service.isVideoBookmarkedGlobally(originalId), isTrue);
          },
        );
      });

      group('syncGlobalBookmarks', () {
        // Every sync, the toggle's included, waits on the resolver, so an id
        // that never resolves — another client's note, a deleted video — must
        // not be asked about on every one.
        test(
          'asks the resolver about each event id once, answered or not',
          () async {
            stubRelay(
              events: [
                bookmarkListEventWithTags([
                  ['e', originalId],
                  ['e', unrelatedId],
                  ['a', coordinate],
                  ['t', 'loops'],
                ]),
              ],
            );
            final asked = <List<String>>[];
            final service = createService(
              resolveVideoAddresses: (ids) async {
                asked.add(ids);
                return {originalId: coordinate};
              },
            );

            await service.syncGlobalBookmarks();
            await service.syncGlobalBookmarks();

            expect(
              asked,
              equals([
                [originalId, unrelatedId],
              ]),
            );
          },
        );

        // One id a relay cannot parse closes the whole `ids` lookup, so
        // another client's malformed item would leave every older version
        // unmatched.
        test('asks the resolver only about well-formed event ids', () async {
          stubRelay(
            events: [
              bookmarkListEvent([
                'not-an-event-id',
                'A' * 64,
                'a' * 63,
                'a' * 65,
                originalId,
              ]),
            ],
          );
          final asked = <List<String>>[];
          final service = createService(
            resolveVideoAddresses: (ids) async {
              asked.add(ids);
              return {originalId: coordinate};
            },
          );

          await service.syncGlobalBookmarks();

          expect(
            asked,
            equals([
              [originalId],
            ]),
          );
        });

        test(
          'asks again about an event id that found nothing, once a while '
          'has passed',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId]),
              ],
            );
            var clock = DateTime.utc(2026, 11, 12, 12);
            final asked = <List<String>>[];
            final service = createService(
              now: () => clock,
              resolveVideoAddresses: (ids) async {
                asked.add(ids);
                // A relay that timed out answers with nothing, not an error.
                return asked.length == 1 ? {} : {originalId: coordinate};
              },
            );

            await service.syncGlobalBookmarks();
            clock = clock.add(
              BookmarksRepository.videoAddressRetryInterval -
                  const Duration(seconds: 1),
            );
            await service.syncGlobalBookmarks();
            expect(asked, hasLength(1));

            clock = clock.add(const Duration(seconds: 1));
            await service.syncGlobalBookmarks();

            expect(asked, hasLength(2));
            expect(
              service.isVideoBookmarkedGlobally(
                editedId,
                addressableId: coordinate,
              ),
              isTrue,
            );
          },
        );

        test('asks again about event ids a failed lookup left out', () async {
          stubRelay(
            events: [
              bookmarkListEvent([originalId]),
            ],
          );
          final asked = <List<String>>[];
          var fail = true;
          final service = createService(
            resolveVideoAddresses: (ids) async {
              asked.add(ids);
              if (fail) throw StateError('relay gone');
              return {originalId: coordinate};
            },
          );

          await service.syncGlobalBookmarks();
          fail = false;
          await service.syncGlobalBookmarks();

          expect(
            asked,
            equals([
              [originalId],
              [originalId],
            ]),
          );
          expect(
            service.isVideoBookmarkedGlobally(
              editedId,
              addressableId: coordinate,
            ),
            isTrue,
          );
        });

        test(
          'resolves event ids when the relay answers with a revision older '
          'than this device holds',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent(
                  [originalId],
                  createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 - 60,
                ),
              ],
            );
            var lookups = 0;
            final service = createService(
              resolveVideoAddresses: (ids) async {
                if (++lookups == 1) throw StateError('relay gone');
                return {originalId: coordinate};
              },
            );
            // The save's own sync fails the lookup, and its publish leaves
            // the relay answering with the revision it replaced.
            final save = await service.toggleVideoInGlobalBookmarks(
              unrelatedId,
            );
            expect(save.succeeded, isTrue);
            expect(
              service.bookmarkedVideoReferences,
              equals([originalId, unrelatedId]),
            );

            await service.syncGlobalBookmarks();

            expect(lookups, equals(2));
            expect(
              service.bookmarkedVideoReferences,
              equals([coordinate, unrelatedId]),
            );
          },
        );
      });

      group('dispose', () {
        // An account switch disposes this instance and clears the unscoped
        // keys for the next account; a sync still waiting on the resolver
        // must not write the previous account's list back into them.
        test(
          'saves nothing to the device once disposed mid-sync',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId]),
              ],
            );
            final lookup = Completer<Map<String, String>>();
            final service = createService(
              resolveVideoAddresses: (ids) => lookup.future,
            );

            final sync = service.syncGlobalBookmarks();
            await pumpEventQueue();
            service.dispose();
            lookup.complete({originalId: coordinate});
            await sync;

            expect(
              prefs.getString(BookmarksRepository.globalBookmarksStorageKey),
              isNull,
            );
            expect(
              prefs.getString(
                BookmarksRepository.globalBookmarksRevisionStorageKey,
              ),
              isNull,
            );
            expect(
              prefs.getString(
                BookmarksRepository.globalBookmarksVideoAddressesStorageKey,
              ),
              isNull,
            );
          },
        );

        test(
          'saves no video coordinates when disposed while the revision is '
          'being written',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId]),
              ],
            );
            final suspendedPrefs = _MockPrefs();
            final revisionWrite = Completer<bool>();
            when(() => suspendedPrefs.getString(any())).thenReturn(null);
            when(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksStorageKey,
                any(),
              ),
            ).thenAnswer((_) async => true);
            when(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksRevisionStorageKey,
                any(),
              ),
            ).thenAnswer((_) => revisionWrite.future);
            when(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksVideoAddressesStorageKey,
                any(),
              ),
            ).thenAnswer((_) async => true);
            final service = BookmarksRepository(
              nostrClient: nostrClient,
              signer: signer,
              prefs: suspendedPrefs,
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            );

            final sync = service.syncGlobalBookmarks();
            await pumpEventQueue();
            service.dispose();
            revisionWrite.complete(true);
            await sync;

            verify(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksRevisionStorageKey,
                any(),
              ),
            ).called(1);
            verifyNever(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksVideoAddressesStorageKey,
                any(),
              ),
            );
          },
        );

        test(
          'saves no video coordinates when suspended while the revision is '
          'being written (#8313)',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId]),
              ],
            );
            final suspendedPrefs = _MockPrefs();
            final revisionWrite = Completer<bool>();
            when(() => suspendedPrefs.getString(any())).thenReturn(null);
            when(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksStorageKey,
                any(),
              ),
            ).thenAnswer((_) async => true);
            when(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksRevisionStorageKey,
                any(),
              ),
            ).thenAnswer((_) => revisionWrite.future);
            when(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksVideoAddressesStorageKey,
                any(),
              ),
            ).thenAnswer((_) async => true);
            final service = BookmarksRepository(
              nostrClient: nostrClient,
              signer: signer,
              prefs: suspendedPrefs,
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            );

            final sync = service.syncGlobalBookmarks();
            await pumpEventQueue();
            service.suspend();
            revisionWrite.complete(true);
            await sync;

            verify(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksRevisionStorageKey,
                any(),
              ),
            ).called(1);
            verifyNever(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksVideoAddressesStorageKey,
                any(),
              ),
            );
          },
        );

        test(
          'saves no revision record when disposed between the two writes',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId]),
              ],
            );
            final suspendedPrefs = _MockPrefs();
            final firstWrite = Completer<bool>();
            when(() => suspendedPrefs.getString(any())).thenReturn(null);
            when(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksStorageKey,
                any(),
              ),
            ).thenAnswer((_) => firstWrite.future);
            when(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksRevisionStorageKey,
                any(),
              ),
            ).thenAnswer((_) async => true);
            final service = BookmarksRepository(
              nostrClient: nostrClient,
              signer: signer,
              prefs: suspendedPrefs,
            );

            final sync = service.syncGlobalBookmarks();
            await pumpEventQueue();
            service.dispose();
            firstWrite.complete(true);
            await sync;

            verifyNever(
              () => suspendedPrefs.setString(
                BookmarksRepository.globalBookmarksRevisionStorageKey,
                any(),
              ),
            );
          },
        );
      });

      group('bookmarkedVideoReferences', () {
        test(
          'names each saved video once, by coordinate when it has one, at '
          'the position of its latest item',
          () async {
            stubRelay(
              events: [
                bookmarkListEventWithTags([
                  ['e', originalId],
                  ['e', unrelatedId],
                  ['a', '30023:$author:article'],
                  ['t', 'loops'],
                  ['a', coordinate],
                  ['a', otherCoordinate],
                  ['a', '34235:$author:wide-clip'],
                ]),
              ],
            );
            final service = createService(
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            );

            await service.syncGlobalBookmarks();

            expect(
              service.bookmarkedVideoReferences,
              equals([
                unrelatedId,
                coordinate,
                otherCoordinate,
                '34235:$author:wide-clip',
              ]),
            );
          },
        );

        test('keeps an event id it could not resolve', () async {
          stubRelay(
            events: [
              bookmarkListEvent([originalId]),
            ],
          );
          final service = createService();

          await service.syncGlobalBookmarks();

          expect(service.bookmarkedVideoReferences, equals([originalId]));
        });

        // The Saved tab fetches event-id references by id, and one a relay
        // cannot parse closes that whole query.
        test(
          'leaves out an event-id item that is not a well-formed id',
          () async {
            stubRelay(
              events: [
                bookmarkListEventWithTags([
                  ['e', 'not-an-event-id'],
                  ['e', 'A' * 64],
                  ['e', originalId],
                  ['a', coordinate],
                ]),
              ],
            );
            final service = createService();
            final announced = <List<String>>[];
            final subscription = service
                .watchBookmarkedVideoReferences()
                .listen(
                  announced.add,
                );
            addTearDown(subscription.cancel);

            await service.syncGlobalBookmarks();
            await pumpEventQueue();

            expect(
              service.bookmarkedVideoReferences,
              equals([originalId, coordinate]),
            );
            expect(
              announced,
              equals([
                [originalId, coordinate],
              ]),
            );
          },
        );

        test('announces the references each time the list changes', () async {
          stubRelay(
            events: [
              bookmarkListEvent([originalId]),
            ],
          );
          final service = createService(
            resolveVideoAddresses: (ids) async => {originalId: coordinate},
          );
          final announced = <List<String>>[];
          final subscription = service.watchBookmarkedVideoReferences().listen(
            announced.add,
          );
          addTearDown(subscription.cancel);

          await service.syncGlobalBookmarks();
          await service.toggleVideoInGlobalBookmarks(
            unrelatedId,
            addressableId: otherCoordinate,
          );
          await pumpEventQueue();

          expect(announced.first, equals([coordinate]));
          expect(announced.last, equals([coordinate, otherCoordinate]));
        });
      });

      // The Saved tab keeps a snapshot in unencrypted storage, so it may only
      // store what this set names (#11180).
      group('publicBookmarkedVideoReferences', () {
        test('leaves out a video saved only privately', () async {
          stubRelay(
            events: [
              bookmarkListEvent(
                [unrelatedId],
                content: await encryptToSelf([
                  ['e', originalId],
                ]),
              ),
            ],
          );
          final service = createService();

          await service.syncGlobalBookmarks();

          expect(
            service.bookmarkedVideoReferences,
            unorderedEquals([unrelatedId, originalId]),
          );
          expect(
            service.publicBookmarkedVideoReferences,
            equals({unrelatedId}),
          );
        });

        test('keeps a video saved both publicly and privately', () async {
          stubRelay(
            events: [
              bookmarkListEvent(
                [originalId],
                content: await encryptToSelf([
                  ['e', originalId],
                ]),
              ),
            ],
          );
          final service = createService();

          await service.syncGlobalBookmarks();

          expect(service.publicBookmarkedVideoReferences, equals({originalId}));
        });

        test(
          'names a public video by the coordinate the list refers to it by',
          () async {
            stubRelay(
              events: [
                bookmarkListEventWithTags(
                  [
                    ['a', coordinate],
                  ],
                  content: await encryptToSelf([
                    ['e', originalId],
                    ['a', otherCoordinate],
                  ]),
                ),
              ],
            );
            final service = createService(
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            );

            await service.syncGlobalBookmarks();

            // The private event id resolves to the public coordinate, so the
            // one reference the list holds for it is public.
            expect(
              service.bookmarkedVideoReferences,
              unorderedEquals([coordinate, otherCoordinate]),
            );
            expect(
              service.publicBookmarkedVideoReferences,
              equals({coordinate}),
            );
          },
        );
      });

      // A lookup a slow relay leaves unanswered finds nothing, so a launch
      // that had to ask again would name an edited video by its old event id.
      group('coordinates kept on the device', () {
        Map<String, dynamic>? storedVideoAddresses() {
          final json = prefs.getString(
            BookmarksRepository.globalBookmarksVideoAddressesStorageKey,
          );
          return json == null ? null : jsonDecode(json) as Map<String, dynamic>;
        }

        test(
          'keeps only the coordinates of event ids still on the public list',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId, unrelatedId], createdAt: 100),
              ],
            );
            final service = createService(
              resolveVideoAddresses: (ids) async => {
                originalId: coordinate,
                unrelatedId: otherCoordinate,
              },
            );
            await service.syncGlobalBookmarks();
            expect(
              storedVideoAddresses(),
              equals({originalId: coordinate, unrelatedId: otherCoordinate}),
            );

            stubRelay(
              events: [
                bookmarkListEvent([unrelatedId], createdAt: 200),
              ],
            );
            await service.syncGlobalBookmarks();

            expect(
              storedVideoAddresses(),
              equals({unrelatedId: otherCoordinate}),
            );
          },
        );

        test(
          'stores nothing once no public event-id item needs a coordinate',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId], createdAt: 100),
              ],
            );
            final service = createService(
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            );
            await service.syncGlobalBookmarks();
            expect(storedVideoAddresses(), equals({originalId: coordinate}));

            stubRelay(
              events: [
                bookmarkListEventWithTags([
                  ['a', coordinate],
                ], createdAt: 200),
              ],
            );
            await service.syncGlobalBookmarks();

            expect(
              prefs.containsKey(
                BookmarksRepository.globalBookmarksVideoAddressesStorageKey,
              ),
              isFalse,
            );
          },
        );

        test('never stores the coordinate of a private item', () async {
          stubRelay(
            events: [
              bookmarkListEventWithTags(
                [
                  ['e', unrelatedId],
                ],
                content: await encryptToSelf([
                  ['e', originalId],
                ]),
              ),
            ],
          );
          final service = createService(
            resolveVideoAddresses: (ids) async => {
              originalId: coordinate,
              unrelatedId: otherCoordinate,
            },
          );

          await service.syncGlobalBookmarks();

          expect(
            service.isVideoBookmarkedGlobally(
              editedId,
              addressableId: coordinate,
            ),
            isTrue,
          );
          expect(
            storedVideoAddresses(),
            equals({unrelatedId: otherCoordinate}),
            reason:
                'SharedPreferences is unencrypted, so storing a private '
                "item's coordinate would disclose that it is bookmarked",
          );
        });

        for (final (shape, stored) in [
          ('not JSON', 'not json at all'),
          ('not a map', jsonEncode([originalId])),
          ('a map with a non-string coordinate', jsonEncode({originalId: 7})),
        ]) {
          test('ignores a stored value that is $shape', () async {
            SharedPreferences.setMockInitialValues({
              BookmarksRepository.globalBookmarksStorageKey: jsonEncode([
                {'type': 'e', 'id': originalId},
              ]),
              BookmarksRepository.globalBookmarksVideoAddressesStorageKey:
                  stored,
            });
            prefs = await SharedPreferences.getInstance();

            final service = createService();

            expect(service.bookmarkedVideoReferences, equals([originalId]));
          });
        }

        test(
          'a new instance names an older event-id item by the coordinate an '
          'earlier sync found, when its own lookup finds nothing',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([originalId]),
              ],
            );
            await createService(
              resolveVideoAddresses: (ids) async => {originalId: coordinate},
            ).syncGlobalBookmarks();

            final asked = <List<String>>[];
            final relaunched = createService(
              resolveVideoAddresses: (ids) async {
                asked.add(ids);
                return {};
              },
            );

            expect(relaunched.bookmarkedVideoReferences, equals([coordinate]));
            await relaunched.syncGlobalBookmarks();
            expect(relaunched.bookmarkedVideoReferences, equals([coordinate]));
            expect(
              relaunched.isVideoBookmarkedGlobally(
                editedId,
                addressableId: coordinate,
              ),
              isTrue,
            );
            expect(asked, isEmpty);
          },
        );

        test(
          'keeps a coordinate found while the relay still answers with the '
          'revision this device replaced',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent(
                  [originalId],
                  createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 - 60,
                ),
              ],
            );
            var lookups = 0;
            final service = createService(
              resolveVideoAddresses: (ids) async {
                if (++lookups == 1) throw StateError('relay gone');
                return {originalId: coordinate};
              },
            );
            final save = await service.toggleVideoInGlobalBookmarks(
              unrelatedId,
            );
            expect(save.succeeded, isTrue);

            await service.syncGlobalBookmarks();
            expect(lookups, equals(2));

            final relaunched = createService(
              resolveVideoAddresses: (ids) async => {},
            );
            expect(
              relaunched.bookmarkedVideoReferences,
              equals([coordinate, unrelatedId]),
            );
          },
        );
      });
    });

    group('concurrent syncs and publishes', () {
      /// A revision published a minute ago — what a relay still answers with
      /// while a newer one from this device has not replaced it yet.
      Event supersededRevision(List<String> eventIds) => bookmarkListEvent(
        eventIds,
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 - 60,
      );

      test('a stale relay answer cannot undo a completed save', () async {
        stubRelay(
          events: [
            supersededRevision(['video-a']),
          ],
        );
        final service = createService();

        final toggle = await service.toggleVideoInGlobalBookmarks('video-b');
        expect(toggle.succeeded, isTrue);
        expect(signedEventIds(), ['video-a', 'video-b']);

        // The relay still answers with the revision the save replaced: `OK`
        // means the new one is queued for storage, not that it is stored. This
        // is the share sheet's display read landing after the toggle.
        await service.syncGlobalBookmarks();

        expect(service.globalBookmarks.map((item) => item.id), [
          'video-a',
          'video-b',
        ]);
        expect(
          (jsonDecode(
                prefs.getString(
                  BookmarksRepository.globalBookmarksStorageKey,
                )!,
              )
              as Map<String, dynamic>)['items'],
          [
            {'type': 'e', 'id': 'video-a'},
            {'type': 'e', 'id': 'video-b'},
          ],
        );
      });

      test(
        'a service built after the save republishes the complete source '
        'shape while the relay is stale',
        () async {
          // A BookmarksRepository built after the one that saved — the next
          // app launch, or, before #7596 gave the app one shared instance,
          // the next share sheet — starts with a blank in-memory watermark.
          // That makes the ordinary save / close / save loop reproduce #7163
          // with no concurrency involved at all.
          final ciphertext = await encryptToSelf([
            ['e', 'private-video'],
          ]);
          final staleRevision = bookmarkListEventWithTags(
            [
              ['title', 'Reading list'],
              ['e', 'video-a', 'wss://relay.example', pubkey],
            ],
            content: ciphertext,
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 - 60,
          );
          stubRelay(events: [staleRevision]);

          final firstSheet = createService();
          expect(
            (await firstSheet.toggleVideoInGlobalBookmarks(
              'video-b',
            )).succeeded,
            isTrue,
          );
          expect(signedContent, ciphertext);

          // The sheet closes and that instance is dropped. The relay still
          // answers with the revision the save replaced, because `OK` means
          // queued for storage, not readable back.
          final secondSheet = createService();
          expect(
            (await secondSheet.toggleVideoInGlobalBookmarks(
              'video-c',
            )).succeeded,
            isTrue,
          );

          expect(
            signedTags,
            [
              ['title', 'Reading list'],
              ['e', 'video-a', 'wss://relay.example', pubkey],
              ['e', 'video-b'],
              ['e', 'video-c'],
            ],
            reason:
                'the cached revision must carry the exact tags it published, '
                'not only the parsed bookmark ids',
          );
          expect(
            signedContent,
            ciphertext,
            reason:
                'the cached revision must also carry the encrypted private '
                'half of the replaceable event',
          );
        },
      );

      test(
        'a legacy cached revision fails closed while the relay is stale',
        () async {
          SharedPreferences.setMockInitialValues({
            BookmarksRepository.globalBookmarksStorageKey: jsonEncode([
              {'type': 'e', 'id': 'cached'},
            ]),
            BookmarksRepository.globalBookmarksRevisionStorageKey: jsonEncode({
              'createdAt': 2000,
              'id': 'cached-revision',
            }),
          });
          prefs = await SharedPreferences.getInstance();
          stubRelay(
            events: [
              bookmarkListEvent(['older'], createdAt: 1000),
            ],
          );
          final service = createService();

          final result = await service.toggleVideoInGlobalBookmarks('new-one');

          expect(result.succeeded, isFalse);
          expect(result.failure, BookmarkToggleFailure.unknown);
          expect(
            signedTags,
            isNull,
            reason:
                'an old cache has bookmark ids but not the complete source '
                'event, so publishing from it would be destructive',
          );
        },
      );

      test(
        'a display read issued before a save cannot land after it',
        () async {
          final staleRead = supersededRevision(['video-a']);
          var relayHeld = staleRead;
          final releaseRead = Completer<void>();
          var queries = 0;

          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              useCache: any(named: 'useCache'),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) async {
            if (++queries == 1) {
              await releaseRead.future;
              return (events: [staleRead], timedOut: false, noRelays: false);
            }
            return (events: [relayHeld], timedOut: false, noRelays: false);
          });
          when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
            invocation,
          ) async {
            final event = invocation.positionalArguments.first as Event;
            relayHeld = event;
            if (!releaseRead.isCompleted) releaseRead.complete();
            return PublishOutcome(
              eventId: event.id,
              acceptedBy: const ['wss://relay.example'],
              rejectedBy: const {},
              noResponseFrom: const [],
            );
          });

          final service = createService();
          final read = service.syncGlobalBookmarks();
          final save = service.toggleVideoInGlobalBookmarks('video-b');

          await Future<void>.delayed(Duration.zero);
          if (queries == 1 && !releaseRead.isCompleted) releaseRead.complete();
          await Future.wait([read, save]);

          expect(service.globalBookmarks.map((item) => item.id), [
            'video-a',
            'video-b',
          ]);
        },
      );

      test('an empty relay answer cannot undo a recent first save', () async {
        final clock = DateTime(2026);
        stubRelay(events: []);
        final service = createService(now: () => clock);

        final first = await service.toggleVideoInGlobalBookmarks('video-b');
        expect(first.succeeded, isTrue);

        final second = await service.toggleVideoInGlobalBookmarks('video-c');
        expect(second.succeeded, isTrue);
        expect(signedEventIds(), ['video-b', 'video-c']);
        expect(service.globalBookmarks.map((item) => item.id), [
          'video-b',
          'video-c',
        ]);
      });

      test(
        'a confirmed absence clears after the local publish grace expires',
        () async {
          var clock = DateTime(2026);
          stubRelay(events: []);
          final service = createService(now: () => clock);

          final result = await service.toggleVideoInGlobalBookmarks('video-b');
          expect(result.succeeded, isTrue);

          clock = clock.add(
            BookmarksRepository.localPublishAbsenceGracePeriod +
                const Duration(seconds: 1),
          );
          expect(
            await service.syncGlobalBookmarks(requireAuthoritative: true),
            isTrue,
          );

          expect(
            service.globalBookmarks,
            isEmpty,
            reason: 'a real delete elsewhere must not be hidden forever',
          );
        },
      );

      test('overlapping toggles do not publish from the same base', () async {
        var relayHeld = supersededRevision(['video-a']);
        final holdFirstPublish = Completer<void>();
        var publishes = 0;

        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async => (events: [relayHeld], timedOut: false, noRelays: false),
        );
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
          invocation,
        ) async {
          final event = invocation.positionalArguments.first as Event;
          // Acknowledging the first publish only after the second toggle has
          // had its chance to read is what an unserialized pair would see.
          if (++publishes == 1) await holdFirstPublish.future;
          relayHeld = event;
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        final service = createService();
        final first = service.toggleVideoInGlobalBookmarks('video-b');
        final second = service.toggleVideoInGlobalBookmarks('video-c');
        // _serialized schedules on a microtask, so completing synchronously
        // here would resolve before the first publish ever awaits it and the
        // hold would gate nothing. Let the queue reach the publish first.
        await pumpEventQueue();
        holdFirstPublish.complete();
        await Future.wait([first, second]);

        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published, hasLength(2));
        expect(
          published.last.tags.map((tag) => tag[1]),
          ['video-a', 'video-b', 'video-c'],
          reason: "the second toggle must build on the first one's result",
        );
      });

      test('keeps the lower id when two revisions share a timestamp', () async {
        final createdAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final one = bookmarkListEvent(['video-a'], createdAt: createdAt);
        final other = bookmarkListEvent(['video-b'], createdAt: createdAt);
        // NIP-01 tells relays to retain the lexically lower id on a tie, so
        // reading the same way keeps this device and the relays agreeing.
        final lower = one.id.compareTo(other.id) < 0 ? one : other;
        final higher = identical(lower, one) ? other : one;
        // The ids are random per run, so the higher one has to go in first: a
        // comparator that returns 0 on the tie leaves the pair in input order,
        // which would otherwise match on about half of runs by luck.
        stubRelay(events: [higher, lower]);
        final service = createService();

        await service.syncGlobalBookmarks();

        expect(service.globalBookmarks.map((item) => item.id), [
          lower.tags.first[1],
        ]);
      });
    });

    group('publish timestamps', () {
      final clock = DateTime.utc(2026);
      final nowSeconds = clock.millisecondsSinceEpoch ~/ 1000;
      final drift = NostrTimestamp.getDriftToleranceForKind(
        BookmarksRepository.globalBookmarksKind,
      );

      test(
        'backdates for relay clock drift when there is nothing to supersede',
        () async {
          stubRelay(events: []);
          final service = createService(now: () => clock);

          expect(
            (await service.toggleVideoInGlobalBookmarks('video-a')).succeeded,
            isTrue,
          );

          expect(signedCreatedAt, nowSeconds - drift);
        },
      );

      test(
        'steps past a revision a non-backdating client left behind',
        () async {
          // NIP-51 interop: a client that stamps exact wall clock leaves the
          // current revision newer than this device's backdated stamp, and the
          // relay keeps the higher created_at.
          final theirs = bookmarkListEvent(
            ['video-a'],
            createdAt: nowSeconds - 5,
          );
          stubRelay(events: [theirs]);
          final service = createService(now: () => clock);

          expect(
            (await service.toggleVideoInGlobalBookmarks('video-b')).succeeded,
            isTrue,
          );

          expect(
            signedCreatedAt,
            theirs.createdAt + 1,
            reason: 'a backdated stamp would lose the relay merge silently',
          );
        },
      );

      test('steps to the cap when it still supersedes the revision', () async {
        // Pins the boundary where the superseding stamp equals the cap: this
        // publish should use the step-past value, not the backdated default.
        final theirs = bookmarkListEvent(
          ['video-a'],
          createdAt: nowSeconds + BookmarksRepository.maxPublishFutureSkew - 1,
        );
        stubRelay(events: [theirs]);
        final service = createService(now: () => clock);

        expect(
          (await service.toggleVideoInGlobalBookmarks('video-b')).succeeded,
          isTrue,
        );

        expect(
          signedCreatedAt,
          nowSeconds + BookmarksRepository.maxPublishFutureSkew,
        );
      });

      test(
        'still publishes, capped, against an implausible revision',
        () async {
          // Milliseconds written as seconds. Refusing here would block every
          // later write on this device until the wall clock caught up — and
          // `_revision` is persisted, so a restart would not clear it. A capped
          // stamp still wins everywhere the bogus revision is absent.
          stubRelay(
            events: [
              bookmarkListEvent(
                ['video-a'],
                createdAt: clock.millisecondsSinceEpoch,
              ),
            ],
          );
          final service = createService(now: () => clock);

          final result = await service.toggleVideoInGlobalBookmarks('video-b');

          expect(result.succeeded, isTrue);
          expect(
            signedCreatedAt,
            nowSeconds + BookmarksRepository.maxPublishFutureSkew,
          );
        },
      );

      test('stays monotonic across two publishes in the same second', () async {
        stubRelay(events: []);
        final service = createService(now: () => clock);

        expect(
          (await service.toggleVideoInGlobalBookmarks('video-a')).succeeded,
          isTrue,
        );
        final first = signedCreatedAt!;

        expect(
          (await service.toggleVideoInGlobalBookmarks('video-b')).succeeded,
          isTrue,
        );

        expect(
          signedCreatedAt,
          greaterThan(first),
          reason: 'the clock has not moved, so the revision has to carry it',
        );
      });
    });

    group('NIP-51 private items', () {
      const privateVideo = 'privately-bookmarked-video';

      test('reads a list whose items are all private', () async {
        stubRelay(
          events: [
            bookmarkListEvent(
              [],
              content: await encryptToSelf([
                ['e', privateVideo],
              ]),
            ),
          ],
        );
        final service = createService();

        await service.syncGlobalBookmarks();

        expect(
          service.isVideoBookmarkedGlobally(privateVideo),
          isTrue,
          reason: 'a private item is still a bookmark',
        );
        expect(
          service.globalBookmarks.map((item) => item.id),
          contains(privateVideo),
          reason: 'Saved must list it, not render an empty state',
        );
      });

      test('merges public and private items without duplicating', () async {
        stubRelay(
          events: [
            bookmarkListEvent(
              ['public-one', 'in-both'],
              content: await encryptToSelf([
                ['e', privateVideo],
                ['e', 'in-both'],
              ]),
            ),
          ],
        );
        final service = createService();

        await service.syncGlobalBookmarks();

        expect(
          service.globalBookmarks.map((item) => item.id),
          equals(['public-one', 'in-both', privateVideo]),
        );
      });

      test(
        'saving a privately-bookmarked video does not publish a public tag',
        () async {
          final ciphertext = await encryptToSelf([
            ['e', privateVideo],
          ]);
          stubRelay(events: [bookmarkListEvent([], content: ciphertext)]);
          final service = createService();

          final result = await service.toggleVideoInGlobalBookmarks(
            privateVideo,
          );

          expect(
            result.wasBookmarked,
            isTrue,
            reason: 'the private item decides the direction',
          );
          expect(
            signedEventIds(),
            isNot(contains(privateVideo)),
            reason:
                'publishing it as a public tag would disclose a bookmark the '
                'user chose to keep private (#7136)',
          );
        },
      );

      test(
        'removing a private item drops it from the encrypted array',
        () async {
          final ciphertext = await encryptToSelf([
            ['e', privateVideo],
            ['e', 'keep-me'],
          ]);
          stubRelay(events: [bookmarkListEvent([], content: ciphertext)]);
          final service = createService();

          final result = await service.toggleVideoInGlobalBookmarks(
            privateVideo,
          );

          expect(result.succeeded, isTrue);
          expect(result.isBookmarked, isFalse);
          expect(
            await decryptToSelf(signedContent!),
            equals([
              ['e', 'keep-me'],
            ]),
            reason:
                'leaving it in `content` would make the reported removal a lie '
                'for every conforming client (#7136)',
          );
          expect(
            service.isVideoBookmarkedGlobally(privateVideo),
            isFalse,
            reason: 'and the local read must agree with what was published',
          );
        },
      );

      test('counts an item held in both halves once', () async {
        const inBoth = 'in-both';
        stubRelay(
          events: [
            bookmarkListEvent(
              [inBoth],
              content: await encryptToSelf([
                ['e', inBoth],
              ]),
            ),
          ],
        );
        final service = createService();

        await service.syncGlobalBookmarks();

        expect(
          service.globalBookmarks,
          hasLength(1),
          reason:
              'one bookmarked video, so summing the two halves would report '
              'two - the count the sync log reads from',
        );
      });

      test('removing an item held in both halves drops both copies', () async {
        const inBoth = 'in-both';
        stubRelay(
          events: [
            bookmarkListEvent(
              [inBoth],
              content: await encryptToSelf([
                ['e', inBoth],
              ]),
            ),
          ],
        );
        final service = createService();

        final result = await service.toggleVideoInGlobalBookmarks(inBoth);

        expect(result.succeeded, isTrue);
        expect(result.isBookmarked, isFalse);
        expect(
          signedEventIds(),
          isNot(contains(inBoth)),
          reason:
              'a surviving public tag makes the reported removal a lie - the '
              'pre-fix leak (#7136) is what puts an item in both halves',
        );
        expect(
          service.isVideoBookmarkedGlobally(inBoth),
          isFalse,
          reason: 'and the local read must agree with what was published',
        );
      });

      test(
        'a racing sync never blanks the private items it is re-reading',
        () async {
          stubRelay(
            events: [
              bookmarkListEvent(
                [],
                content: await encryptToSelf([
                  ['e', privateVideo],
                ]),
              ),
            ],
          );
          final service = createService();
          await service.syncGlobalBookmarks();

          // Syncs are not serialized (#7163), so a second one re-reads the
          // list while the share sheet is still asking whether this video is
          // saved. Sample that question across the whole re-read rather than
          // at one instant, since the window is only as wide as the decrypt.
          var settled = false;
          final racing = service.syncGlobalBookmarks().whenComplete(
            () => settled = true,
          );
          var everReadUnsaved = false;
          var sampledToCompletion = false;
          for (var i = 0; i < 1000; i++) {
            if (settled) {
              sampledToCompletion = true;
              break;
            }
            everReadUnsaved |= !service.isVideoBookmarkedGlobally(privateVideo);
            await Future<void>.value();
          }
          await racing;

          expect(
            sampledToCompletion,
            isTrue,
            reason:
                'the loop has to outlast the sync, or the assertion below '
                'passes without ever having sampled the window - which is the '
                'inert shape this test replaced',
          );
          expect(
            everReadUnsaved,
            isFalse,
            reason:
                'clearing the private items before the decrypt await makes a '
                'saved video read as unsaved mid-sync, and a save taken in '
                'that window publishes it as a public tag (#7136)',
          );
        },
      );

      test('a removal rewrites only the entry it removes', () async {
        stubRelay(
          events: [
            bookmarkListEvent(
              [],
              content: await encryptToSelf([
                ['title', 'Reading list'],
                ['e', privateVideo],
                ['e', 'keep-me', 'wss://relay.example', 'a petname', 'extra'],
              ]),
            ),
          ],
        );
        final service = createService();

        await service.toggleVideoInGlobalBookmarks(privateVideo);

        expect(
          await decryptToSelf(signedContent!),
          equals([
            ['title', 'Reading list'],
            ['e', 'keep-me', 'wss://relay.example', 'a petname', 'extra'],
          ]),
          reason:
              're-encrypting from parsed items would drop another client tag '
              'this one does not model, and truncate the fifth position - '
              'losses the byte-for-byte carry-through could never cause',
        );
      });

      test('clears content once the last private item is removed', () async {
        stubRelay(
          events: [
            bookmarkListEvent(
              [],
              content: await encryptToSelf([
                ['e', privateVideo],
              ]),
            ),
          ],
        );
        final service = createService();

        await service.toggleVideoInGlobalBookmarks(privateVideo);

        expect(
          signedContent,
          isEmpty,
          reason: 'an empty private array carries no payload at all',
        );
      });

      test('refuses a private tag carrying a non-string value', () async {
        // Dropping the offending value instead would shift every position
        // after it: `['e', id, null, petname]` re-encrypts as
        // `['e', id, petname]`, promoting the label to the relay hint. The
        // verbatim carry-through exists precisely to make losses like that
        // impossible, so a payload this client cannot represent is unreadable.
        stubRelay(
          events: [
            bookmarkListEvent(
              [],
              content: (await identity.nip44Encrypt(
                pubkey,
                jsonEncode([
                  ['e', privateVideo, null, 'a petname'],
                ]),
              ))!,
            ),
          ],
        );
        final service = createService();

        final result = await service.toggleVideoInGlobalBookmarks('wanted');

        expect(
          result.failure,
          equals(BookmarkToggleFailure.privateItemsUnreadable),
        );
        expect(signedTags, isNull, reason: 'nothing may be published');
      });

      test('never writes private items into SharedPreferences', () async {
        stubRelay(
          events: [
            bookmarkListEvent(
              ['public-one'],
              content: await encryptToSelf([
                ['e', privateVideo],
              ]),
            ),
          ],
        );
        final service = createService();

        await service.syncGlobalBookmarks();

        expect(
          prefs.getString(BookmarksRepository.globalBookmarksStorageKey),
          allOf(contains('public-one'), isNot(contains(privateVideo))),
          reason:
              'SharedPreferences is unencrypted, so caching private items '
              'would move them into plaintext local storage',
        );
      });

      // #11181: a fresh instance whose read fails holds only what the device
      // kept, which never includes the private items in plaintext.
      group('when a fresh instance cannot read the list', () {
        /// Reads a mixed list on an earlier instance, so the record the next
        /// instance loads is the one production code wrote.
        Future<void> keepMixedListOnDevice() async {
          stubRelay(
            events: [
              bookmarkListEvent(
                ['public-one'],
                content: await encryptToSelf([
                  ['e', privateVideo],
                ]),
              ),
            ],
          );
          final earlier = createService();
          expect(await earlier.syncGlobalBookmarks(), isTrue);
          earlier.dispose();
        }

        test('still lists the private items the device kept', () async {
          await keepMixedListOnDevice();
          stubRelay(events: [], timedOut: true);
          final service = createService();

          expect(await service.syncGlobalBookmarks(), isFalse);

          expect(
            service.globalBookmarks.map((item) => item.id),
            equals(['public-one', privateVideo]),
          );
          expect(service.isVideoBookmarkedGlobally(privateVideo), isTrue);
          expect(service.hasUnreadablePrivateItems, isFalse);
        });

        test('still lists them when no relay can be reached', () async {
          await keepMixedListOnDevice();
          stubRelay(events: [], noRelays: true);
          final service = createService();

          expect(await service.syncGlobalBookmarks(), isFalse);

          expect(
            service.globalBookmarks.map((item) => item.id),
            equals(['public-one', privateVideo]),
          );
        });

        test('reports them unreadable when they cannot be decrypted', () async {
          await keepMixedListOnDevice();
          final broken = _MockNostrSigner();
          when(
            () => broken.nip44Decrypt(any(), any()),
          ).thenAnswer((_) async => null);
          when(() => signer.currentIdentity).thenReturn(broken);
          stubRelay(events: [], timedOut: true);
          final service = createService();

          expect(await service.syncGlobalBookmarks(), isFalse);

          expect(service.hasUnreadablePrivateItems, isTrue);
          expect(
            service.globalBookmarks.map((item) => item.id),
            equals(['public-one']),
          );
        });

        test('tries the decrypt once per instance', () async {
          await keepMixedListOnDevice();
          final broken = _MockNostrSigner();
          when(
            () => broken.nip44Decrypt(any(), any()),
          ).thenAnswer((_) async => null);
          when(() => signer.currentIdentity).thenReturn(broken);
          stubRelay(events: [], timedOut: true);
          final service = createService();

          await service.syncGlobalBookmarks();
          await service.syncGlobalBookmarks();

          verify(() => broken.nip44Decrypt(any(), any())).called(1);
        });

        test('leaves them alone when signed out', () async {
          await keepMixedListOnDevice();
          when(() => signer.isAuthenticated).thenReturn(false);
          when(() => signer.currentPublicKeyHex).thenReturn(null);
          when(() => signer.currentIdentity).thenReturn(null);
          final service = createService();

          expect(await service.syncGlobalBookmarks(), isFalse);

          expect(service.hasUnreadablePrivateItems, isFalse);
        });

        test('lists them when the read finishes', () async {
          await keepMixedListOnDevice();
          final service = createService();

          expect(await service.syncGlobalBookmarks(), isTrue);

          expect(
            service.globalBookmarks.map((item) => item.id),
            equals(['public-one', privateVideo]),
          );
        });

        test(
          'an instance that already read them keeps them on a failed read',
          () async {
            await keepMixedListOnDevice();
            final service = createService();
            expect(await service.syncGlobalBookmarks(), isTrue);
            stubRelay(events: [], timedOut: true);

            expect(await service.syncGlobalBookmarks(), isFalse);

            expect(
              service.globalBookmarks.map((item) => item.id),
              equals(['public-one', privateVideo]),
            );
          },
        );
      });

      group('deprecated NIP-04 payloads', () {
        test('reads private items written under NIP-04', () async {
          stubRelay(
            events: [
              bookmarkListEvent(
                [],
                content: await encryptToSelfNip04([
                  ['e', privateVideo],
                ]),
              ),
            ],
          );
          final service = createService();

          await service.syncGlobalBookmarks();

          expect(service.hasUnreadablePrivateItems, isFalse);
          expect(
            service.globalBookmarks.map((item) => item.id),
            contains(privateVideo),
          );
        });

        test('toggles a list whose private items are NIP-04', () async {
          // The list this unblocks: before, every mutation was refused and the
          // user could never save or unsave again.
          stubRelay(
            events: [
              bookmarkListEvent(
                [],
                content: await encryptToSelfNip04([
                  ['e', privateVideo],
                ]),
              ),
            ],
          );
          final service = createService();

          final result = await service.toggleVideoInGlobalBookmarks('wanted');

          expect(result.succeeded, isTrue);
          expect(result.failure, isNull);
          expect(signedEventIds(), contains('wanted'));
        });

        test(
          're-encrypts the array as NIP-44 when an item is removed',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent(
                  [],
                  content: await encryptToSelfNip04([
                    ['e', privateVideo],
                    ['e', 'kept-private'],
                  ]),
                ),
              ],
            );
            final service = createService();

            final result = await service.toggleVideoInGlobalBookmarks(
              privateVideo,
            );

            expect(result.succeeded, isTrue);
            expect(
              NIP04.isEncrypted(signedContent!),
              isFalse,
              reason: 'a rewrite upgrades the array off the deprecated scheme',
            );
            expect(
              await decryptToSelf(signedContent!),
              equals([
                ['e', 'kept-private'],
              ]),
              reason: 'only the removed entry is dropped',
            );
          },
        );
      });

      group('unreadable content', () {
        test('refuses to publish when the signer cannot decrypt', () async {
          // Content encrypted to a different identity: real ciphertext this
          // signer will never read.
          final strangerKey = generatePrivateKey();
          final stranger = LocalNostrSigner(strangerKey);
          final foreign = await stranger.nip44Encrypt(
            getPublicKey(strangerKey),
            jsonEncode([
              ['e', privateVideo],
            ]),
          );
          stubRelay(events: [bookmarkListEvent([], content: foreign!)]);
          final service = createService();

          final result = await service.toggleVideoInGlobalBookmarks('wanted');

          expect(result.succeeded, isFalse);
          expect(
            result.failure,
            equals(BookmarkToggleFailure.privateItemsUnreadable),
          );
          expect(signedTags, isNull);
        });

        test(
          'refuses to publish when the plaintext is not a tag array',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent(
                  [],
                  content: (await identity.nip44Encrypt(pubkey, 'not json'))!,
                ),
              ],
            );
            final service = createService();

            final result = await service.toggleVideoInGlobalBookmarks('wanted');

            expect(result.succeeded, isFalse);
            expect(
              result.failure,
              equals(BookmarkToggleFailure.privateItemsUnreadable),
            );
            expect(signedTags, isNull);
          },
        );

        test(
          'reports the blind spot so callers can stay indeterminate',
          () async {
            // Carries the `iv` marker but is not decryptable under either
            // scheme, so it stays a blind spot rather than reading as empty.
            stubRelay(
              events: [
                bookmarkListEvent([], content: 'c29tZQ==?iv=aXY='),
              ],
            );
            final service = createService();

            await service.syncGlobalBookmarks();

            expect(service.hasUnreadablePrivateItems, isTrue);
          },
        );

        test('stays false for a list Divine can read end to end', () async {
          stubRelay(
            events: [
              bookmarkListEvent(
                [],
                content: await encryptToSelf([
                  ['e', privateVideo],
                ]),
              ),
            ],
          );
          final service = createService();

          await service.syncGlobalBookmarks();

          expect(service.hasUnreadablePrivateItems, isFalse);
        });

        test('reads the list again when the signer answers a retry', () async {
          // A remote signer (Keycast RPC, a NIP-46 bunker) can fail one
          // decrypt and answer the next. The UI promises a retry can work, so
          // the refusal must not outlive the failure that caused it.
          stubRelay(
            events: [
              bookmarkListEvent(
                [],
                content: await encryptToSelf([
                  ['e', privateVideo],
                ]),
              ),
            ],
          );
          final flaky = _MockNostrSigner();
          var decryptAttempts = 0;
          when(() => flaky.nip44Decrypt(any(), any())).thenAnswer((call) {
            decryptAttempts++;
            if (decryptAttempts == 1) {
              throw TimeoutException('signer did not answer');
            }
            return identity.nip44Decrypt(
              call.positionalArguments[0] as String,
              call.positionalArguments[1] as String,
            );
          });
          when(() => flaky.nip44Encrypt(any(), any())).thenAnswer(
            (call) => identity.nip44Encrypt(
              call.positionalArguments[0] as String,
              call.positionalArguments[1] as String,
            ),
          );
          when(() => signer.currentIdentity).thenReturn(flaky);
          final service = createService();

          final refused = await service.toggleVideoInGlobalBookmarks('wanted');
          expect(
            refused.failure,
            equals(BookmarkToggleFailure.privateItemsUnreadable),
          );
          expect(signedTags, isNull, reason: 'the refusal publishes nothing');

          final retried = await service.toggleVideoInGlobalBookmarks('wanted');

          expect(retried.succeeded, isTrue);
          expect(retried.failure, isNull);
          expect(signedEventIds(), contains('wanted'));
          expect(
            await decryptToSelf(signedContent!),
            equals([
              ['e', privateVideo],
            ]),
            reason: 'the private item read on the retry is carried through',
          );
        });
      });
    });

    group('tags this client does not model', () {
      // NIP-51 defines a bookmark item as at most three positions, but NIP-01
      // puts the author pubkey at `e[3]` and NIP-10 puts a marker there with
      // the pubkey at `e[4]`. Rebuilding `tags` from parsed items drops
      // whatever the model does not represent — the whole tag when its name is
      // outside e/a/t/r (#7134), and every position past the fourth (#7137).
      // The private half already carries its array verbatim for exactly this
      // reason; these pin the public half to the same contract.

      const foreignPubkey =
          '5e70f2977a6121f3d0d9e9b1c0e6d0b8a1c2d3e4f5061728394a5b6c7d8e9f01';

      test('keeps a NIP-10 marker and author pubkey on a five-position '
          'e tag', () async {
        final carried = [
          'e',
          'keep-me',
          'wss://relay.example',
          '',
          foreignPubkey,
        ];
        stubRelay(
          events: [
            bookmarkListEventWithTags([
              ['e', 'already-saved'],
              carried,
            ]),
          ],
        );
        final service = createService();

        await service.toggleVideoInGlobalBookmarks('newly-saved');

        expect(
          signedTags,
          contains(orderedEquals(carried)),
          reason:
              'index 4 is the NIP-10 author pubkey and index 3 its marker; '
              'rebuilding from a four-position model drops the pubkey and '
              're-emits the empty marker as a trailing position',
        );
      });

      // Passes before the fix as well as after: the four-position shape is the
      // one the old model happened to round-trip, by reading index 3 into a
      // field it called `petname`. It is pinned because removing that field is
      // part of the fix, and 3.66% of production item tags are this shape.
      test('keeps a NIP-01 author pubkey on a four-position e tag', () async {
        final carried = ['e', 'keep-me', 'wss://relay.example', foreignPubkey];
        stubRelay(
          events: [
            bookmarkListEventWithTags([carried]),
          ],
        );
        final service = createService();

        await service.toggleVideoInGlobalBookmarks('newly-saved');

        expect(signedTags, contains(orderedEquals(carried)));
      });

      test('keeps list metadata and tags outside e/a/t/r', () async {
        final metadata = [
          ['title', 'Reading list'],
          ['alt', 'A NIP-51 bookmark list'],
          ['p', foreignPubkey, 'wss://relay.example'],
          ['client', 'Primal Web'],
        ];
        stubRelay(
          events: [
            bookmarkListEventWithTags([
              ...metadata,
              ['e', 'already-saved'],
            ]),
          ],
        );
        final service = createService();

        await service.toggleVideoInGlobalBookmarks('newly-saved');

        for (final tag in metadata) {
          expect(
            signedTags,
            contains(orderedEquals(tag)),
            reason: 'a ${tag.first} tag is not ours to delete',
          );
        }
      });

      test('mints a minimal tag for a newly added bookmark', () async {
        stubRelay(
          events: [
            bookmarkListEventWithTags([
              ['title', 'Reading list'],
            ]),
          ],
        );
        final service = createService();

        await service.toggleVideoInGlobalBookmarks('newly-saved');

        expect(
          signedTags,
          equals([
            ['title', 'Reading list'],
            ['e', 'newly-saved'],
          ]),
          reason:
              'a bookmark this device is adding has no source tag to preserve, '
              'so it is written as the two positions NIP-51 requires',
        );
      });

      test('removes one item without touching its neighbours', () async {
        final keep = ['e', 'keep-me', 'wss://relay.example', foreignPubkey];
        stubRelay(
          events: [
            bookmarkListEventWithTags([
              ['title', 'Reading list'],
              keep,
              ['e', 'drop-me', 'wss://relay.example'],
            ]),
          ],
        );
        final service = createService();

        await service.toggleVideoInGlobalBookmarks('drop-me');

        expect(
          signedTags,
          equals([
            ['title', 'Reading list'],
            keep,
          ]),
        );
      });

      test('keeps every source tag for a duplicated item', () async {
        // Duplicate tags can carry different metadata. An unrelated addition
        // must not choose one writer's shape and destroy the other; removing
        // the bookmark still removes every source tag through `removeWhere`.
        stubRelay(
          events: [
            bookmarkListEventWithTags([
              ['e', 'twice'],
              ['e', 'twice', 'wss://relay.example', foreignPubkey],
            ]),
          ],
        );
        final service = createService();

        await service.toggleVideoInGlobalBookmarks('newly-saved');

        expect(
          signedTags,
          equals([
            ['e', 'twice'],
            ['e', 'twice', 'wss://relay.example', foreignPubkey],
            ['e', 'newly-saved'],
          ]),
        );
      });

      test('keeps a single-element tag', () async {
        // NIP-70's `["-"]` has no second position, so a rule that only looks
        // at tag[1] would either drop it or throw on it.
        stubRelay(
          events: [
            bookmarkListEventWithTags([
              ['-'],
              ['e', 'already-saved'],
            ]),
          ],
        );
        final service = createService();

        await service.toggleVideoInGlobalBookmarks('newly-saved');

        expect(signedTags, contains(orderedEquals(['-'])));
      });

      // Passes before the fix too, trivially: there is nothing carried yet to
      // forget. It guards the one site the compiler cannot — clearing the
      // carried array alongside the items when a list is confirmed absent.
      test('forgets the carried tags once the relay confirms the list is '
          'gone', () async {
        stubRelay(
          events: [
            bookmarkListEventWithTags([
              ['title', 'Reading list'],
              ['e', 'already-saved'],
            ]),
          ],
        );
        final service = createService();
        await service.syncGlobalBookmarks();

        // The list is authoritatively absent now — a sign-out and a fresh
        // account reach this state. Republishing the previous identity's tags
        // would write one account's list under another's key.
        stubRelay(events: []);

        await service.toggleVideoInGlobalBookmarks('newly-saved');

        expect(
          signedTags,
          equals([
            ['e', 'newly-saved'],
          ]),
        );
      });
    });

    test(
      'private retry on older relay answer announces recovered items',
      () async {
        final privateId = 'c' * 64;
        final ciphertext = await encryptToSelf([
          ['e', privateId],
        ]);
        final current = bookmarkListEvent(
          [],
          content: ciphertext,
          createdAt: 200,
        );
        final older = bookmarkListEvent([], createdAt: 100);
        final broken = _MockNostrSigner();
        when(
          () => broken.nip44Decrypt(any(), any()),
        ).thenAnswer((_) async => null);
        when(() => signer.currentIdentity).thenReturn(broken);
        stubRelay(events: [current]);
        final service = createService();
        final emissions = <List<String>>[];
        final subscription = service.watchGlobalBookmarks().listen(
          (items) => emissions.add(items.map((i) => i.id).toList()),
        );
        addTearDown(() async {
          await subscription.cancel();
          service.dispose();
        });
        await service.syncGlobalBookmarks();
        await pumpEventQueue();
        expect(service.hasUnreadablePrivateItems, isTrue);
        expect(emissions, [isEmpty]);
        when(() => signer.currentIdentity).thenReturn(identity);
        stubRelay(events: [older]);
        await service.syncGlobalBookmarks();
        await pumpEventQueue();
        expect(service.globalBookmarks.map((i) => i.id), contains(privateId));
        expect(
          emissions.last,
          contains(privateId),
          reason: 'recovered private items must reach the subscribed grid',
        );
      },
    );
    group('watchGlobalBookmarks', () {
      /// Collects what the stream announces, as lists of ids.
      List<List<String>> recordChanges(BookmarksRepository service) {
        final changes = <List<String>>[];
        final subscription = service.watchGlobalBookmarks().listen(
          (items) => changes.add([for (final item in items) item.id]),
        );
        addTearDown(subscription.cancel);
        return changes;
      }

      test('announces the list a sync adopted', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['video-a', 'video-b']),
          ],
        );
        final service = createService();
        final changes = recordChanges(service);

        await service.syncGlobalBookmarks();
        await pumpEventQueue();

        expect(
          changes,
          equals([
            ['video-a', 'video-b'],
          ]),
        );
      });

      test('announces a save once the relay accepted it', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['video-a']),
          ],
        );
        final service = createService();
        final changes = recordChanges(service);

        final added = await service.addToGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'new-one'),
        );
        await pumpEventQueue();

        expect(added, isTrue);
        // The reconcile that precedes every publish announces first, then the
        // publish itself — which is the one a listener is waiting for.
        expect(
          changes,
          equals([
            ['video-a'],
            ['video-a', 'new-one'],
          ]),
        );
      });

      test('does not announce a save the relay rejected', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['video-a']),
          ],
        );
        stubPublishRejected();
        final service = createService();
        final changes = recordChanges(service);

        final added = await service.addToGlobalBookmarks(
          const BookmarkItem(type: 'e', id: 'new-one'),
        );
        await pumpEventQueue();

        expect(added, isFalse);
        expect(
          changes,
          equals([
            ['video-a'],
          ]),
          reason: 'only the reconcile landed; the list never gained new-one',
        );
      });

      test('closes on dispose and lets a sync in flight finish', () async {
        final relayAnswer =
            Completer<({List<Event> events, bool timedOut, bool noRelays})>();
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer((_) => relayAnswer.future);
        final service = createService();
        final closed = expectLater(service.watchGlobalBookmarks(), emitsDone);

        final sync = service.syncGlobalBookmarks();
        service.dispose();
        relayAnswer.complete((
          events: [
            bookmarkListEvent(['video-a']),
          ],
          timedOut: false,
          noRelays: false,
        ));

        // The account switch that disposes the instance does not cancel the
        // read it interrupted, so that read must not announce into a closed
        // stream.
        expect(await sync, isTrue);
        expect(
          service.globalBookmarks.map((item) => item.id),
          equals(['video-a']),
        );
        await closed;
      });
    });

    group('error paths', () {
      /// Syncs a list holding one private item, then swaps in a signer whose
      /// crypto misbehaves. Removal must be refused rather than publishing a
      /// private section this client cannot vouch for.
      Future<BookmarksRepository> serviceWithPrivateItemAnd(
        NostrSigner broken,
      ) async {
        stubRelay(
          events: [
            bookmarkListEvent(
              [],
              // Two entries, so removing one leaves a non-empty array to
              // re-encrypt. Emptying it entirely returns '' before the signer
              // is ever asked, and the failure path would never run.
              content: await encryptToSelf([
                ['e', 'held-privately'],
                ['e', 'also-private'],
              ]),
            ),
          ],
        );
        final service = createService();
        await service.syncGlobalBookmarks();
        when(() => signer.currentIdentity).thenReturn(broken);
        return service;
      }

      test(
        'an unreadable private section is reported, not guessed at',
        () async {
          final broken = _MockNostrSigner();
          when(
            () => broken.nip44Decrypt(any(), any()),
          ).thenAnswer((_) async => null);
          stubRelay(
            events: [
              bookmarkListEvent(
                [],
                content: await encryptToSelf([
                  ['e', 'held-privately'],
                ]),
              ),
            ],
          );
          when(() => signer.currentIdentity).thenReturn(broken);
          final service = createService();

          await service.syncGlobalBookmarks();

          expect(service.hasUnreadablePrivateItems, isTrue);
        },
      );

      test('a signer returning no ciphertext blocks the publish', () async {
        final broken = _MockNostrSigner();
        when(
          () => broken.nip44Encrypt(any(), any()),
        ).thenAnswer((_) async => '');
        final service = await serviceWithPrivateItemAnd(broken);

        expect(
          await service.removeFromGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'held-privately'),
            alreadyReconciled: true,
          ),
          isFalse,
        );
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('ciphertext that does not read back blocks the publish', () async {
        final broken = _MockNostrSigner();
        when(
          () => broken.nip44Encrypt(any(), any()),
        ).thenAnswer((_) async => 'looks-like-ciphertext');
        when(
          () => broken.nip44Decrypt(any(), any()),
        ).thenAnswer((_) async => 'something else entirely');
        final service = await serviceWithPrivateItemAnd(broken);

        expect(
          await service.removeFromGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'held-privately'),
            alreadyReconciled: true,
          ),
          isFalse,
          reason: 'publishing it would strand the private items unreadable',
        );
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('a throwing encrypt blocks the publish', () async {
        final broken = _MockNostrSigner();
        when(
          () => broken.nip44Encrypt(any(), any()),
        ).thenThrow(StateError('crypto exploded'));
        final service = await serviceWithPrivateItemAnd(broken);

        expect(
          await service.removeFromGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'held-privately'),
            alreadyReconciled: true,
          ),
          isFalse,
        );
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('a failed reconcile is reported and does not throw', () async {
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenThrow(StateError('relay exploded'));
        final service = createService();

        expect(await service.syncGlobalBookmarks(), isFalse);
      });

      test(
        'a throw before the reconcile rejects only that operation, and the '
        'queue keeps running',
        () async {
          stubRelay(events: []);
          final service = createService();
          when(() => signer.currentPublicKeyHex).thenThrow(
            StateError('signer exploded'),
          );

          await expectLater(
            service.syncGlobalBookmarks(),
            throwsA(isA<StateError>()),
          );

          // The queue future must not have been rejected with it, or every
          // later operation would be stranded behind this one.
          when(() => signer.currentPublicKeyHex).thenReturn(pubkey);
          expect(await service.syncGlobalBookmarks(), isTrue);
        },
      );

      test(
        'adding is refused when the private section is unreadable',
        () async {
          final strangerKey = generatePrivateKey();
          final stranger = LocalNostrSigner(strangerKey);
          final foreign = await stranger.nip44Encrypt(
            getPublicKey(strangerKey),
            jsonEncode([
              ['e', 'held-privately'],
            ]),
          );
          stubRelay(events: [bookmarkListEvent([], content: foreign!)]);
          final service = createService();
          await service.syncGlobalBookmarks();

          expect(
            await service.addToGlobalBookmarks(
              const BookmarkItem(type: 'e', id: 'new-one'),
            ),
            isFalse,
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test('adding an item already present publishes nothing', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['already-there']),
          ],
        );
        final service = createService();
        await service.syncGlobalBookmarks();

        expect(
          await service.addToGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'already-there'),
          ),
          isTrue,
        );
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test(
        'a throw while adding is swallowed and reported as failure',
        () async {
          stubRelay(events: []);
          final service = createService();
          when(() => signer.currentPublicKeyHex).thenThrow(
            StateError('signer exploded'),
          );

          expect(
            await service.addToGlobalBookmarks(
              const BookmarkItem(type: 'e', id: 'anything'),
            ),
            isFalse,
          );
        },
      );

      test(
        'removing is refused when the private section is unreadable',
        () async {
          final strangerKey = generatePrivateKey();
          final stranger = LocalNostrSigner(strangerKey);
          final foreign = await stranger.nip44Encrypt(
            getPublicKey(strangerKey),
            jsonEncode([
              ['e', 'held-privately'],
            ]),
          );
          stubRelay(
            events: [
              bookmarkListEvent(['public-one'], content: foreign!),
            ],
          );
          final service = createService();
          await service.syncGlobalBookmarks();

          expect(
            await service.removeFromGlobalBookmarks(
              const BookmarkItem(type: 'e', id: 'public-one'),
            ),
            isFalse,
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test('removing an item that is not there publishes nothing', () async {
        stubRelay(
          events: [
            bookmarkListEvent(['kept']),
          ],
        );
        final service = createService();
        await service.syncGlobalBookmarks();

        expect(
          await service.removeFromGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'never-saved'),
          ),
          isFalse,
        );
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test(
        'a throw while removing is swallowed and reported as failure',
        () async {
          stubRelay(events: []);
          final service = createService();
          when(() => signer.currentPublicKeyHex).thenThrow(
            StateError('signer exploded'),
          );

          expect(
            await service.removeFromGlobalBookmarks(
              const BookmarkItem(type: 'e', id: 'anything'),
            ),
            isFalse,
          );
        },
      );

      test(
        'publishing is refused when the signer is not authenticated',
        () async {
          final service = createService();
          when(() => signer.isAuthenticated).thenReturn(false);

          expect(
            await service.addToGlobalBookmarks(
              const BookmarkItem(type: 'e', id: 'anything'),
              alreadyReconciled: true,
            ),
            isFalse,
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test('a throw while publishing is reported as failure', () async {
        final service = createService();
        when(
          () => signer.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenThrow(StateError('signing exploded'));

        expect(
          await service.addToGlobalBookmarks(
            const BookmarkItem(type: 'e', id: 'anything'),
            alreadyReconciled: true,
          ),
          isFalse,
        );
      });

      test('a corrupt cached snapshot loads as an empty list', () async {
        SharedPreferences.setMockInitialValues({
          BookmarksRepository.globalBookmarksStorageKey: 'not json at all',
        });
        prefs = await SharedPreferences.getInstance();

        final service = createService();

        expect(service.globalBookmarks, isEmpty);
      });

      test(
        'a corrupt cached revision is dropped rather than fatal',
        () async {
          SharedPreferences.setMockInitialValues({
            BookmarksRepository.globalBookmarksRevisionStorageKey:
                '{"createdAt":"not an int"}',
          });
          prefs = await SharedPreferences.getInstance();
          stubRelay(events: []);

          final service = createService();

          expect(await service.syncGlobalBookmarks(), isTrue);
        },
      );

      test(
        'a cached revision with malformed source tags is dropped',
        () async {
          SharedPreferences.setMockInitialValues({
            BookmarksRepository.globalBookmarksRevisionStorageKey: jsonEncode({
              'createdAt': 1000,
              'id': 'cached-revision',
              'publicTags': [
                ['e', null],
              ],
              'content': '',
            }),
          });
          prefs = await SharedPreferences.getInstance();
          stubRelay(events: []);

          final service = createService();

          expect(await service.syncGlobalBookmarks(), isTrue);
        },
      );

      test(
        'a failing SharedPreferences write does not fail the publish',
        () async {
          final failingPrefs = _MockPrefs();
          when(() => failingPrefs.getString(any())).thenReturn(null);
          when(
            () => failingPrefs.setString(any(), any()),
          ).thenThrow(StateError('disk full'));
          when(
            () => failingPrefs.remove(any()),
          ).thenThrow(StateError('disk full'));
          final service = BookmarksRepository(
            nostrClient: nostrClient,
            signer: signer,
            prefs: failingPrefs,
          );

          expect(
            await service.addToGlobalBookmarks(
              const BookmarkItem(type: 'e', id: 'anything'),
              alreadyReconciled: true,
            ),
            isTrue,
            reason: 'the relay accepted it; only the local cache write failed',
          );
        },
      );
    });

    // An account switch keeps the outgoing account's repository alive until
    // the switch commits, after the incoming sign-in has cleared the
    // device-wide keys. Nothing it finishes in between may land in them, and
    // a repository never adopts another account's snapshot (#8313).
    group('account switch (#8313)', () {
      const relayItemId =
          'b831300000000000000000000000000000000000000000000000000000000001';
      const relayItem = BookmarkItem(type: 'e', id: relayItemId);

      Map<String, dynamic> savedJson(String key) =>
          jsonDecode(prefs.getString(key)!) as Map<String, dynamic>;

      group('suspend', () {
        test(
          'keeps a sync that settles while suspended off the device',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([relayItemId]),
              ],
            );
            final service = createService()..suspend();

            expect(await service.syncGlobalBookmarks(), isTrue);

            expect(service.globalBookmarks, equals([relayItem]));
            expect(
              prefs.getString(BookmarksRepository.globalBookmarksStorageKey),
              isNull,
            );
            expect(
              prefs.getString(
                BookmarksRepository.globalBookmarksRevisionStorageKey,
              ),
              isNull,
            );
          },
        );

        test('saves to the device again once resumed', () async {
          stubRelay(
            events: [
              bookmarkListEvent([relayItemId]),
            ],
          );
          final service = createService()..suspend();
          await service.syncGlobalBookmarks();

          service.resume();
          await service.syncGlobalBookmarks();

          expect(createService().globalBookmarks, equals([relayItem]));
        });
      });

      group('owner stamp', () {
        test(
          'stamps the saved snapshot and revision with their account',
          () async {
            stubRelay(
              events: [
                bookmarkListEvent([relayItemId]),
              ],
            );

            await createService().syncGlobalBookmarks();

            expect(
              savedJson(BookmarksRepository.globalBookmarksStorageKey)['owner'],
              equals(pubkey),
            );
            expect(
              savedJson(
                BookmarksRepository.globalBookmarksRevisionStorageKey,
              )['owner'],
              equals(pubkey),
            );
          },
        );

        test('loads the snapshot it saved for its own account', () async {
          stubRelay(
            events: [
              bookmarkListEvent([relayItemId]),
            ],
          );
          await createService().syncGlobalBookmarks();

          expect(createService().globalBookmarks, equals([relayItem]));
        });

        test(
          "ignores another account's snapshot and revision, so its own older "
          'list is adopted rather than treated as stale',
          () async {
            final otherPubkey = getPublicKey(generatePrivateKey());
            SharedPreferences.setMockInitialValues({
              BookmarksRepository.globalBookmarksStorageKey: jsonEncode({
                'owner': otherPubkey,
                'items': [
                  {'type': 'e', 'id': 'c' * 64},
                ],
              }),
              BookmarksRepository.globalBookmarksRevisionStorageKey: jsonEncode(
                {
                  'owner': otherPubkey,
                  'createdAt': 2000000000,
                  'id': 'f' * 64,
                  'publicTags': [
                    ['e', 'c' * 64],
                  ],
                  'content': '',
                },
              ),
            });
            prefs = await SharedPreferences.getInstance();
            stubRelay(
              events: [
                bookmarkListEvent([relayItemId], createdAt: 1000000000),
              ],
            );
            final service = createService();

            expect(service.globalBookmarks, isEmpty);
            expect(await service.syncGlobalBookmarks(), isTrue);
            expect(service.globalBookmarks, equals([relayItem]));
          },
        );

        test(
          'does not save a list read for an account that is no longer '
          'signed in',
          () async {
            final answer =
                Completer<
                  ({List<Event> events, bool timedOut, bool noRelays})
                >();
            when(
              () => nostrClient.queryEventsDetailed(
                any(),
                useCache: any(named: 'useCache'),
                requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              ),
            ).thenAnswer((_) => answer.future);
            final service = createService();
            final sync = service.syncGlobalBookmarks();
            await pumpEventQueue();

            when(
              () => signer.currentPublicKeyHex,
            ).thenReturn(getPublicKey(generatePrivateKey()));
            answer.complete((
              events: [
                bookmarkListEvent([relayItemId]),
              ],
              timedOut: false,
              noRelays: false,
            ));

            expect(await sync, isTrue);
            expect(service.globalBookmarks, equals([relayItem]));
            expect(
              prefs.getString(BookmarksRepository.globalBookmarksStorageKey),
              isNull,
            );
          },
        );
      });
    });
  });
}
