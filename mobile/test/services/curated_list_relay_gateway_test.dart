// ABOUTME: Unit tests for CuratedListRelayGateway, the curated-list relay edge
// ABOUTME: Covers owned-list reads, NIP-44 sealing, unsealing, and redaction

import 'dart:async';
import 'dart:convert';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/curated_list_relay_gateway.dart';
import 'package:openvine/services/curated_lists/curated_list_publisher.dart';
import 'package:openvine/services/curated_lists/curated_list_recovery_journal.dart';
import 'package:openvine/services/curated_lists/curated_list_relay_snapshot_reader.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/curated_list_publish_stubs.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

const _ownerPubkey =
    'a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2';
const _strangerPubkey =
    'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';
const _videoEventId =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _plaintextEventId =
    '2222222222222222222222222222222222222222222222222222222222222222';

CuratedList _list({bool isPublic = false}) => CuratedList(
  id: 'list-1',
  name: 'My Vines',
  videoEventIds: const [_videoEventId],
  isPublic: isPublic,
  pubkey: _ownerPubkey,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

Event _event({
  required String content,
  required String pubkey,
  List<List<String>> tags = const [
    ['d', 'list-1'],
  ],
}) => Event.fromJson({
  'id': _plaintextEventId,
  'pubkey': pubkey,
  'created_at': 1786000000,
  'kind': 30005,
  'tags': tags,
  'content': content,
  'sig': 'test_signature',
});

void main() {
  group(CuratedListRelayGateway, () {
    late CuratedListRelayGateway gateway;
    late _MockNostrClient mockNostr;
    late _MockAuthService mockAuth;
    late MockNostrSigner mockSigner;

    setUp(() {
      mockNostr = _MockNostrClient();
      mockAuth = _MockAuthService();
      mockSigner = stubListSigner(mockNostr, _ownerPubkey);
      when(() => mockAuth.isAuthenticated).thenReturn(true);
      when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownerPubkey);
      gateway = CuratedListRelayGateway(
        nostrService: mockNostr,
        authService: mockAuth,
      );
    });

    group('readOwnedLists', () {
      setUpAll(() => registerFallbackValue(<Filter>[]));

      test('completes normally with the events received when the relay '
          'stream closes after EOSE', () async {
        final relay = StreamController<Event>();
        void Function()? completeRead;
        when(
          () => mockNostr.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          completeRead = invocation.namedArguments[#onEose] as void Function()?;
          return relay.stream;
        });
        final event = _event(content: '', pubkey: _ownerPubkey);

        final read = gateway.readOwnedLists(
          _ownerPubkey,
          timeout: const Duration(hours: 1),
          cancelled: Completer<void>().future,
        );
        relay.add(event);
        await pumpEventQueue();
        expect(completeRead, isNotNull);
        completeRead!();
        await relay.close();

        final result = await read;
        expect(result.completedNormally, isTrue);
        expect(result.events, [same(event)]);
      });

      test(
        'bare stream teardown does not authorize completed relay reads',
        () async {
          final relay = StreamController<Event>();
          when(
            () => mockNostr.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer((_) => relay.stream);
          final read = gateway.readOwnedLists(
            _ownerPubkey,
            timeout: const Duration(hours: 1),
            cancelled: Completer<void>().future,
          );
          await relay.close();

          expect((await read).completedNormally, isFalse);
          expect(relay.hasListener, isFalse);
        },
      );

      test('reports an incomplete read and stops listening when the '
          'timeout fires first', () {
        fakeAsync((async) {
          final relay = StreamController<Event>();
          when(
            () => mockNostr.subscribe(
              any(),
              closeOnEose: true,
              onEose: any(named: 'onEose'),
            ),
          ).thenAnswer((_) => relay.stream);
          final event = _event(content: '', pubkey: _ownerPubkey);
          ({List<Event> events, bool completedNormally})? result;

          unawaited(
            gateway
                .readOwnedLists(
                  _ownerPubkey,
                  timeout: const Duration(seconds: 10),
                  cancelled: Completer<void>().future,
                )
                .then((r) => result = r),
          );
          async.flushMicrotasks();
          relay.add(event);
          async
            ..elapse(const Duration(seconds: 10))
            ..flushMicrotasks();

          expect(result?.completedNormally, isFalse);
          expect(result?.events, [same(event)]);
          expect(relay.hasListener, isFalse);
        });
      });

      test('ends as incomplete as soon as it is cancelled', () async {
        final relay = StreamController<Event>();
        when(
          () => mockNostr.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((_) => relay.stream);
        final cancel = Completer<void>();

        final read = gateway.readOwnedLists(
          _ownerPubkey,
          timeout: const Duration(hours: 1),
          cancelled: cancel.future,
        );
        await pumpEventQueue();
        cancel.complete();

        final result = await read;
        expect(result.completedNormally, isFalse);
        expect(relay.hasListener, isFalse);
      });
    });

    group('readOwnedListForMutation', () {
      void answer(Future<CurrentVersionRead> Function() read) => when(
        () => mockNostr.readCurrentVersion(
          kind: 30005,
          pubkey: _ownerPubkey,
          dTag: 'list-1',
          timeout: const Duration(seconds: 10),
        ),
      ).thenAnswer((_) => read());

      Future<CuratedListRelaySnapshot> readList({Future<void>? cancelled}) =>
          gateway.readOwnedListForMutation(
            _ownerPubkey,
            'list-1',
            timeout: const Duration(seconds: 10),
            cancelled: cancelled ?? Completer<void>().future,
          );

      test('carries the version every relay agreed is current', () async {
        final current = _event(content: '', pubkey: _ownerPubkey);
        answer(() async => CurrentVersionFound(current));

        final snapshot = await readList();

        expect(snapshot.completedNormally, isTrue);
        expect(snapshot.events, [same(current)]);
      });

      test('is complete and empty when no relay holds the list', () async {
        answer(() async => const CurrentVersionAbsent());

        final snapshot = await readList();

        expect(snapshot.completedNormally, isTrue);
        expect(snapshot.events, isEmpty);
      });

      test('is incomplete and names the relay that did not answer', () async {
        answer(
          () async => const CurrentVersionFailed(
            noRelay: false,
            answeredRelays: ['wss://relay.divine.video'],
            unansweredRelays: ['wss://silent.example'],
          ),
        );

        final snapshot = await readList();

        expect(snapshot.completedNormally, isFalse);
        expect(snapshot.events, isEmpty);
        expect(
          snapshot.relayGap,
          const RelaysUnanswered(['wss://silent.example']),
        );
      });

      test("says so when it was Divine's own relay", () async {
        answer(
          () async => const CurrentVersionFailed(
            noRelay: false,
            answeredRelays: ['wss://other.example'],
            unansweredRelays: ['wss://relay.divine.video'],
          ),
        );

        final snapshot = await readList();

        expect(snapshot.relayGap, const DefaultRelayUnanswered());
      });

      test('ends as incomplete as soon as it is cancelled', () async {
        final current = _event(content: '', pubkey: _ownerPubkey);
        final relays = Completer<CurrentVersionRead>();
        answer(() => relays.future);
        final cancel = Completer<void>();

        final read = readList(cancelled: cancel.future);
        await pumpEventQueue();
        cancel.complete();
        final snapshot = await read;
        relays.complete(CurrentVersionFound(current));

        expect(snapshot.completedNormally, isFalse);
        expect(snapshot.events, isEmpty);
      });
    });

    group('sealItemTags', () {
      test('seals the item tags to the owner', () async {
        final sealed = await gateway.sealItemTags(_list());

        expect(sealed, isNotNull);
        expect(jsonDecode(unsealForTest(sealed!)!), [
          ['e', _videoEventId],
        ]);
      });

      test('refuses when the signer is a different account', () async {
        // Publishing here would encrypt the items to a key the owner cannot
        // read, and the list would be unrecoverable on their own devices.
        when(mockSigner.getPublicKey).thenAnswer((_) async => _strangerPubkey);

        expect(await gateway.sealItemTags(_list()), isNull);
      });

      test('refuses while signed out', () async {
        when(() => mockAuth.isAuthenticated).thenReturn(false);

        expect(await gateway.sealItemTags(_list()), isNull);
      });
    });

    group('ownership across signing and publication', () {
      late SharedPreferences prefs;
      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        prefs = await SharedPreferences.getInstance();
        when(
          () => mockAuth.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer(
          (invocation) async => _event(
            content: invocation.namedArguments[#content] as String,
            pubkey: _ownerPubkey,
            tags: invocation.namedArguments[#tags] as List<List<String>>,
          ),
        );
        when(() => mockNostr.publishEvent(any())).thenAnswer(
          (invocation) async => PublishSuccess(
            event: invocation.positionalArguments.single as Event,
          ),
        );
        when(() => mockNostr.publishEventAwaitOk(any())).thenAnswer(
          (invocation) async => acceptedOutcome(
            invocation.positionalArguments.single as Event,
          ),
        );
      });

      Future<bool> publish(
        CuratedList source, {
        bool confirmed = false,
        bool Function(CuratedList)? authorized,
        bool Function()? sessionCurrent,
        void Function()? afterPersist,
        void Function()? afterRecoveryBarrier,
        void Function(CuratedList, Event)? onAccepted,
      }) {
        var stored = source;
        return CuratedListPublisher(
          client: mockNostr,
          gateway: gateway,
          publishClock: CuratedListPublishClock(),
          findList: (coordinate) =>
              stored.authorScopedId == coordinate ? stored : null,
          persistList: (current, replacement) async {
            if (stored != current) return false;
            stored = replacement;
            afterPersist?.call();
            return true;
          },
          recoveryJournal: CuratedListRecoveryJournal(
            prefs: prefs,
            runCurrent: (operation) async {
              final result = await operation();
              afterRecoveryBarrier?.call();
              return result;
            },
          ),
          isCurrentSession: sessionCurrent ?? () => true,
          isPublicationAuthorized: authorized ?? (_) => true,
          onPublicationAccepted: onAccepted,
        ).publish(source, confirmed: confirmed);
      }

      group('positive publication authority', () {
        test('missing authority refuses before signing or dispatch', () async {
          expect(await publish(_list(), authorized: (_) => false), isFalse);
          verifyNever(
            () => mockAuth.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          );
          verifyNever(() => mockNostr.publishEvent(any()));
          verifyNever(() => mockNostr.publishEventAwaitOk(any()));
        });

        test('authority retired during signing cannot dispatch', () async {
          var authorized = true;
          when(
            () => mockAuth.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).thenAnswer((invocation) async {
            authorized = false;
            return _event(
              content: invocation.namedArguments[#content] as String,
              pubkey: _ownerPubkey,
              tags: invocation.namedArguments[#tags] as List<List<String>>,
            );
          });
          expect(
            await publish(_list(), authorized: (_) => authorized),
            isFalse,
          );
          verifyNever(() => mockNostr.publishEvent(any()));
          verifyNever(() => mockNostr.publishEventAwaitOk(any()));
        });

        test('authority retired during persistence cannot dispatch', () async {
          var authorized = true;
          expect(
            await publish(
              _list(),
              authorized: (_) => authorized,
              afterPersist: () => authorized = false,
            ),
            isFalse,
          );
          verifyNever(() => mockNostr.publishEvent(any()));
          verifyNever(() => mockNostr.publishEventAwaitOk(any()));
        });

        test('authority retired across ticket cannot dispatch', () async {
          var authorized = true;
          final source = _list(isPublic: true).copyWith(
            pendingVisibility: CuratedListVisibility.fromList(
              _list(),
              relayAccepted: true,
            ),
          );
          expect(
            await publish(
              source,
              authorized: (_) => authorized,
              afterRecoveryBarrier: () => authorized = false,
            ),
            isFalse,
          );
          verifyNever(() => mockNostr.publishEvent(any()));
          verifyNever(() => mockNostr.publishEventAwaitOk(any()));
        });

        test(
          'unconfirmed dispatch never advances acknowledged authority',
          () async {
            var acknowledged = false;
            expect(
              await publish(_list(), onAccepted: (_, _) => acknowledged = true),
              isTrue,
            );
            expect(acknowledged, isFalse);
            verify(() => mockNostr.publishEvent(any())).called(1);
          },
        );

        test(
          'current confirmed acceptance advances exact target once',
          () async {
            final acceptedTargets = <CuratedList>[];
            final acceptedEvents = <Event>[];
            final source = _list();
            expect(
              await publish(
                source,
                confirmed: true,
                onAccepted: (target, event) {
                  acceptedTargets.add(target);
                  acceptedEvents.add(event);
                },
              ),
              isTrue,
            );
            expect(acceptedTargets, [source]);
            expect(acceptedEvents.single.pubkey, _ownerPubkey);
            verify(() => mockNostr.publishEventAwaitOk(any())).called(1);
          },
        );

        test(
          'retired dispatched ACK keeps recovery without granting authority',
          () async {
            var current = true;
            var acknowledged = false;
            when(() => mockNostr.publishEventAwaitOk(any())).thenAnswer(
              (invocation) async {
                current = false;
                return acceptedOutcome(
                  invocation.positionalArguments.single as Event,
                );
              },
            );
            final source = _list(isPublic: true).copyWith(
              pendingVisibility: CuratedListVisibility.fromList(
                _list(),
                relayAccepted: true,
              ),
            );
            expect(
              await publish(
                source,
                confirmed: true,
                sessionCurrent: () => current,
                onAccepted: (_, _) => acknowledged = true,
              ),
              isFalse,
            );
            expect(acknowledged, isFalse);
            final journal = CuratedListRecoveryJournal(
              prefs: prefs,
              runCurrent: (operation) => operation(),
            );
            expect(
              journal
                  .record(_ownerPubkey, source.id)
                  ?.visibility
                  ?.relayAccepted,
              isTrue,
            );
            verify(() => mockNostr.publishEventAwaitOk(any())).called(1);
          },
        );

        test(
          'newer revision during dispatch keeps ACK without committing stale target',
          () async {
            var authorized = true;
            var persisted = 0;
            var acknowledged = false;
            when(() => mockNostr.publishEventAwaitOk(any())).thenAnswer(
              (invocation) async {
                authorized = false;
                return acceptedOutcome(
                  invocation.positionalArguments.single as Event,
                );
              },
            );
            final source = _list(isPublic: true).copyWith(
              pendingVisibility: CuratedListVisibility.fromList(
                _list(),
                relayAccepted: true,
              ),
            );
            expect(
              await publish(
                source,
                confirmed: true,
                authorized: (_) => authorized,
                afterPersist: () => persisted += 1,
                onAccepted: (_, _) => acknowledged = true,
              ),
              isFalse,
            );
            expect(persisted, 1);
            expect(acknowledged, isFalse);
            final journal = CuratedListRecoveryJournal(
              prefs: prefs,
              runCurrent: (operation) => operation(),
            );
            expect(
              journal
                  .record(_ownerPubkey, source.id)
                  ?.visibility
                  ?.relayAccepted,
              isTrue,
            );
            verify(() => mockNostr.publishEventAwaitOk(any())).called(1);
          },
        );
      });

      test('signs a public list without a description with empty '
          'content', () async {
        final event = await gateway.signList(
          _list(isPublic: true),
          ownerPubkey: _ownerPubkey,
          createdAt: () => 1786000000,
        );

        expect(event, isNotNull);
        expect(event!.content, isEmpty);
      });

      test(
        'signs a public list with empty content and keeps description in tags',
        () async {
          final event = await gateway.signList(
            _list(isPublic: true).copyWith(description: 'Best of 2025'),
            ownerPubkey: _ownerPubkey,
            createdAt: () => 1786000000,
          );

          expect(event, isNotNull);
          expect(event!.content, isEmpty);
          expect(
            event.tags,
            contains(equals(['description', 'Best of 2025'])),
          );
        },
      );

      for (final isPublic in [false, true]) {
        test(
          'rejects foreign ${isPublic ? 'public' : 'private'} record before signing or sealing',
          () async {
            final foreign = _list(
              isPublic: isPublic,
            ).copyWith(pubkey: _strangerPubkey);
            expect(
              await gateway.signList(
                foreign,
                ownerPubkey: _ownerPubkey,
                createdAt: () => 1786000000,
              ),
              isNull,
            );
            expect(await publish(foreign), isFalse);
            verifyNever(
              () => mockAuth.createAndSignEvent(
                kind: any(named: 'kind'),
                content: any(named: 'content'),
                tags: any(named: 'tags'),
                createdAt: any(named: 'createdAt'),
              ),
            );
            verifyNever(mockSigner.getPublicKey);
            verifyNever(() => mockSigner.nip44Encrypt(any(), any()));
            verifyNever(() => mockNostr.publishEvent(any()));
            verifyNever(() => mockNostr.publishEventAwaitOk(any()));
          },
        );
        for (final confirmed in [false, true]) {
          test(
            'rejects wrong signed author for ${isPublic ? 'public' : 'private'} ${confirmed ? 'confirmed' : 'queued'} publication',
            () async {
              when(
                () => mockAuth.createAndSignEvent(
                  kind: any(named: 'kind'),
                  content: any(named: 'content'),
                  tags: any(named: 'tags'),
                  createdAt: any(named: 'createdAt'),
                ),
              ).thenAnswer(
                (_) async => _event(content: '', pubkey: _strangerPubkey),
              );
              expect(
                await publish(
                  _list(isPublic: isPublic),
                  confirmed: confirmed,
                ),
                isFalse,
              );
              verifyNever(() => mockNostr.publishEvent(any()));
              verifyNever(() => mockNostr.publishEventAwaitOk(any()));
            },
          );
        }
        test(
          'refuses ${isPublic ? 'public' : 'private'} dispatch if account changes while signing',
          () async {
            final signed = Completer<Event?>();
            when(
              () => mockAuth.createAndSignEvent(
                kind: any(named: 'kind'),
                content: any(named: 'content'),
                tags: any(named: 'tags'),
                createdAt: any(named: 'createdAt'),
              ),
            ).thenAnswer((_) => signed.future);
            final pending = publish(_list(isPublic: isPublic));
            await pumpEventQueue();
            when(
              () => mockAuth.currentPublicKeyHex,
            ).thenReturn(_strangerPubkey);
            signed.complete(_event(content: '', pubkey: _ownerPubkey));
            expect(await pending, isFalse);
            verifyNever(() => mockNostr.publishEvent(any()));
            verifyNever(() => mockNostr.publishEventAwaitOk(any()));
          },
        );
      }
      test('refuses dispatch after lease retirement during signing', () async {
        var active = true;
        gateway = CuratedListRelayGateway(
          nostrService: mockNostr,
          authService: mockAuth,
          isCurrentSession: () => active,
        );
        final signed = Completer<Event?>();
        when(
          () => mockAuth.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer((_) => signed.future);
        final pending = publish(_list(isPublic: true));
        await pumpEventQueue();
        active = false;
        signed.complete(_event(content: '', pubkey: _ownerPubkey));
        expect(await pending, isFalse);
        verifyNever(() => mockNostr.publishEvent(any()));
        verifyNever(() => mockNostr.publishEventAwaitOk(any()));
      });
      for (final confirmed in [false, true]) {
        test(
          'matching signed owner reaches ${confirmed ? 'confirmed' : 'queued'} dispatch',
          () async {
            expect(
              await publish(_list(isPublic: true), confirmed: confirmed),
              isTrue,
            );
            if (confirmed) {
              verify(() => mockNostr.publishEventAwaitOk(any())).called(1);
              verifyNever(() => mockNostr.publishEvent(any()));
            } else {
              verify(() => mockNostr.publishEvent(any())).called(1);
              verifyNever(() => mockNostr.publishEventAwaitOk(any()));
            }
          },
        );
      }
      test(
        'private sealing refuses a foreign owner before signer access',
        () async {
          expect(
            await gateway.sealItemTags(
              _list().copyWith(pubkey: _strangerPubkey),
            ),
            isNull,
          );
          verifyNever(mockSigner.getPublicKey);
          verifyNever(() => mockSigner.nip44Encrypt(any(), any()));
        },
      );
    });

    group('unsealItemTags', () {
      test('malformed decrypted JSON never enters support logs', () async {
        const privatePayload = '[PRIVATE_ITEM_PAYLOAD_INVALID_JSON';
        final logs = LogCaptureService();
        await logs.clearAllLogs();
        when(
          () => mockSigner.nip44Decrypt(any(), any()),
        ).thenAnswer((_) async => privatePayload);
        final result = await gateway.unsealItemTags(
          _event(content: sealForTest(privatePayload), pubkey: _ownerPubkey),
        );
        expect(result.status, UnsealItemTagsStatus.failed);
        final captured = await logs.getAllLogsAsText();
        expect(captured.join('\n'), contains('FormatException'));
        expect(captured.join('\n'), isNot(contains(privatePayload)));
      });

      test('recovers the tags it sealed', () async {
        final sealed = await gateway.sealItemTags(_list());

        final unsealed = await gateway.unsealItemTags(
          _event(content: sealed!, pubkey: _ownerPubkey),
        );

        expect(unsealed.status, UnsealItemTagsStatus.unsealed);
        expect(unsealed.tags, [
          ['e', _videoEventId],
        ]);
      });

      test('reports a public list as not sealed', () async {
        final unsealed = await gateway.unsealItemTags(
          _event(
            content: 'A public description',
            pubkey: _ownerPubkey,
            tags: const [
              ['d', 'list-1'],
              ['e', _videoEventId],
            ],
          ),
        );

        expect(unsealed.status, UnsealItemTagsStatus.notSealed);
      });

      test(
        'reports public item tags as not sealed even with sealed content',
        () async {
          final sealed = await gateway.sealItemTags(_list());

          final unsealed = await gateway.unsealItemTags(
            _event(
              content: sealed!,
              pubkey: _ownerPubkey,
              tags: const [
                ['d', 'list-1'],
                ['e', _videoEventId],
              ],
            ),
          );

          expect(unsealed.status, UnsealItemTagsStatus.notSealed);
          verifyNever(() => mockSigner.nip44Decrypt(any(), any()));
        },
      );

      test('fails rather than exposing another account sealed list', () async {
        final sealed = await gateway.sealItemTags(_list());

        // Only our own lists are encrypted to us. Reporting notSealed would
        // call this a public list, when it is a private one we cannot read.
        final unsealed = await gateway.unsealItemTags(
          _event(content: sealed!, pubkey: _strangerPubkey),
        );

        expect(unsealed.status, UnsealItemTagsStatus.failed);
      });
    });

    group('redactPlaintextListEvent', () {
      setUp(() {
        when(
          () => mockAuth.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer(
          (i) async => Event(
            _ownerPubkey,
            i.namedArguments[#kind] as int,
            i.namedArguments[#tags] as List<List<String>>,
            i.namedArguments[#content] as String,
          ),
        );
        when(() => mockNostr.publishEventAwaitOk(any())).thenAnswer(
          (i) async => acceptedOutcome(i.positionalArguments.single as Event),
        );
      });

      test('targets the event id and not the coordinate', () async {
        await gateway.redactPlaintextListEvent(_plaintextEventId);

        final redaction =
            verify(
                  () => mockNostr.publishEventAwaitOk(captureAny()),
                ).captured.single
                as Event;
        expect(redaction.kind, EventKind.eventDeletion);
        expect(redaction.tags, contains(equals(['e', _plaintextEventId])));
        expect(redaction.tags, contains(equals(['k', '30005'])));
        // An `a` tag would take every version of the coordinate with it,
        // including the sealed replacement the flip just published.
        expect(
          redaction.tags.any(
            (dynamic tag) =>
                (tag as List<dynamic>).isNotEmpty && tag.first == 'a',
          ),
          isFalse,
        );
      });

      test('does not throw when the signer refuses', () async {
        when(
          () => mockAuth.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer((_) async => null);

        await expectLater(
          gateway.redactPlaintextListEvent(_plaintextEventId),
          completes,
        );
        verifyNever(() => mockNostr.publishEventAwaitOk(any()));
      });
    });

    group('publishListDeletion', () {
      Event deletion({String pubkey = _ownerPubkey}) => Event(
        pubkey,
        EventKind.eventDeletion,
        [
          ['a', '30005:$pubkey:list-1'],
          ['k', '30005'],
        ],
        'Deleted curated list list-1',
      );

      void stubSigning(Future<Event?> Function() sign) {
        when(
          () => mockAuth.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) => sign());
      }

      test('publishes the deletion once a relay accepts it', () async {
        final signed = deletion();
        stubSigning(() async => signed);
        when(
          () => mockNostr.publishEventAwaitOk(any()),
        ).thenAnswer((_) async => acceptedOutcome(signed));

        expect(
          await gateway.publishListDeletion(
            'list-1',
            ownerPubkey: _ownerPubkey,
          ),
          isTrue,
        );
        verify(() => mockNostr.publishEventAwaitOk(signed)).called(1);
      });

      test('reports failure when no relay accepts the deletion', () async {
        final signed = deletion();
        stubSigning(() async => signed);
        when(
          () => mockNostr.publishEventAwaitOk(any()),
        ).thenAnswer((_) async => rejectedOutcome(signed));

        expect(
          await gateway.publishListDeletion(
            'list-1',
            ownerPubkey: _ownerPubkey,
          ),
          isFalse,
        );
      });

      test('refuses another account without signing', () async {
        stubSigning(() async => deletion());

        expect(
          await gateway.publishListDeletion(
            'list-1',
            ownerPubkey: _strangerPubkey,
          ),
          isFalse,
        );
        verifyNever(
          () => mockAuth.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        );
      });

      test('drops a deletion when the account changed while signing', () async {
        var active = _ownerPubkey;
        when(() => mockAuth.currentPublicKeyHex).thenAnswer((_) => active);
        stubSigning(() async {
          active = _strangerPubkey;
          return deletion();
        });

        expect(
          await gateway.publishListDeletion(
            'list-1',
            ownerPubkey: _ownerPubkey,
          ),
          isFalse,
        );
        verifyNever(() => mockNostr.publishEventAwaitOk(any()));
      });

      test('drops a deletion signed by another account', () async {
        stubSigning(() async => deletion(pubkey: _strangerPubkey));

        expect(
          await gateway.publishListDeletion(
            'list-1',
            ownerPubkey: _ownerPubkey,
          ),
          isFalse,
        );
        verifyNever(() => mockNostr.publishEventAwaitOk(any()));
      });
    });
  });
}
