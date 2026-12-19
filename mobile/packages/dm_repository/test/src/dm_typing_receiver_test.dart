// ABOUTME: Real-crypto tests for receiving ephemeral typing signals: the
// ABOUTME: kind-21059 REQ opens only for an eligible chat and stores nothing.

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart' hide Filter;
import 'package:dm_repository/dm_repository.dart';
import 'package:dm_repository/src/dm_typing_receiver.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip44/nip44_v2.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import 'support/live_dm_reads.dart';

class _MockNip17MessageService extends Mock implements NIP17MessageService {}

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    stubQuietLiveDeletions(this);
  }
}

/// Records every NIP-44 layer it is asked to open.
class _CountingSigner implements NostrSigner {
  _CountingSigner(this._inner);

  final LocalNostrSigner _inner;
  final List<String> _opened = [];

  int timesOpened(Event wrap) => _opened.where((c) => c == wrap.content).length;

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) {
    _opened.add(ciphertext);
    return _inner.nip44Decrypt(pubkey, ciphertext);
  }

  @override
  Future<String?> getPublicKey() => _inner.getPublicKey();

  @override
  Future<Event?> signEvent(Event event) => _inner.signEvent(event);

  @override
  Future<Map<dynamic, dynamic>?> getRelays() => _inner.getRelays();

  @override
  Future<String?> encrypt(String pubkey, String plaintext) =>
      _inner.encrypt(pubkey, plaintext);

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) =>
      _inner.decrypt(pubkey, ciphertext);

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) =>
      _inner.nip44Encrypt(pubkey, plaintext);

  @override
  void close() => _inner.close();
}

/// Verifies on the calling isolate and counts, so the tests stay on the event
/// loop and can see that the repository's verifier was used.
class _InlineVerifyWorker implements DmVerifyWorker {
  int verified = 0;

  @override
  Future<bool> verifyPart(Event event) async {
    verified++;
    return verifyGiftWrapPart(event);
  }

  @override
  void close() {}
}

/// One typing REQ the repository opened.
class _TypingReq {
  _TypingReq(this.filter, this.subscriptionId, this.tempRelays) {
    controller = StreamController<Event>.broadcast(
      onCancel: () => cancelled = true,
    );
  }

  final Filter filter;
  final String? subscriptionId;
  final List<String>? tempRelays;
  late final StreamController<Event> controller;
  bool cancelled = false;
}

// Throwaway test-only keys; they sign nothing outside this file.
final String _ownerSecret = '1' * 64;
final String _peerSecret = '3' * 64;
final String _carolSecret = '4' * 64;
final String _daveSecret = '5' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _peer = getPublicKey(_peerSecret);
final String _carol = getPublicKey(_carolSecret);
final String _dave = getPublicKey(_daveSecret);

const _inboxRelay = 'wss://inbox.example';
const _settleTimeout = Duration(seconds: 20);

final Matcher _isTypingRead = isA<List<Filter>>().having(
  (filters) => filters.single.kinds,
  'kinds',
  equals([EventKind.ephemeralGiftWrap]),
);

int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

DmWrapAudience _audience({
  Set<String> followed = const {},
  Set<String> hidden = const {},
}) => (hidden: hidden, followed: followed, supportPubkey: null);

/// A real NIP-59 wrap to [recipient], the owner unless given. [rumorAuthor]
/// claims a rumor author other than the seal signer; [wrapKind] overrides the
/// ephemeral kind. [wrappedAt] dates the seal and the wrap, which NIP-59 lets
/// a sender backdate; it defaults to the rumor's [createdAt].
Future<Event> _wrap({
  required int createdAt,
  int? wrappedAt,
  String sealSecret = '',
  String? rumorAuthor,
  int rumorKind = dmTypingRumorKind,
  List<List<String>>? tags,
  int wrapKind = EventKind.ephemeralGiftWrap,
  String? recipient,
}) async {
  final to = recipient ?? _owner;
  final secret = sealSecret.isEmpty ? _peerSecret : sealSecret;
  final sealer = getPublicKey(secret);
  final rumor = Event(
    rumorAuthor ?? sealer,
    rumorKind,
    tags ??
        [
          ['p', to],
        ],
    '',
    createdAt: createdAt,
  );
  final seal = Event(
    sealer,
    EventKind.sealEventKind,
    [],
    await NIP44V2.encrypt(
      jsonEncode(rumor.toJson()..remove('sig')),
      NIP44V2.shareSecret(secret, to),
    ),
    createdAt: wrappedAt ?? createdAt,
  )..sign(secret);
  final ephemeral = generatePrivateKey();
  return Event(
    getPublicKey(ephemeral),
    wrapKind,
    [
      ['p', to],
    ],
    await NIP44V2.encrypt(
      jsonEncode(seal.toJson()),
      NIP44V2.shareSecret(ephemeral, to),
    ),
    createdAt: wrappedAt ?? createdAt,
  )..sign(ephemeral);
}

void main() {
  group(DmRepository, () {
    group('watchTypingSignals', () {
      late AppDatabase db;
      late SharedPreferences prefs;
      late _MockNostrClient client;
      late List<_TypingReq> typingReqs;
      late List<List<Filter>> otherReqs;
      late BehaviorSubject<DmWrapAudience?> audience;
      late _CountingSigner signer;
      late _InlineVerifyWorker verifier;
      late bool sharesTyping;
      late bool restricted;
      late Set<String> officials;
      late List<Event> ownInboxList;

      setUpAll(() {
        registerFallbackValue(Duration.zero);
      });

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        prefs = await SharedPreferences.getInstance();
        db = AppDatabase.test(NativeDatabase.memory());
        typingReqs = [];
        otherReqs = [];
        audience = BehaviorSubject.seeded(_audience(followed: {_peer}));
        signer = _CountingSigner(LocalNostrSigner(_ownerSecret));
        verifier = _InlineVerifyWorker();
        sharesTyping = true;
        restricted = false;
        officials = {};
        ownInboxList = [];
        client = _MockNostrClient();
      });

      tearDown(() async {
        await audience.close();
        await db.close();
      });

      void stubClient() {
        when(() => client.connectedRelayCount).thenReturn(1);
        when(() => client.configuredRelayCount).thenReturn(1);
        when(() => client.configuredRelays).thenReturn(const ['wss://r']);
        when(
          () => client.queryEvents(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => const <Event>[]);
        when(
          () => client.queryEventsDetailed(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            useCache: any(named: 'useCache'),
            tempRelays: any(named: 'tempRelays'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            acceptRelayClosedWhenOthersAnswered: any(
              named: 'acceptRelayClosedWhenOthersAnswered',
            ),
            timeout: any(named: 'timeout'),
            silentRelayTimeout: any(named: 'silentRelayTimeout'),
          ),
        ).thenAnswer(
          (_) async => (events: ownInboxList, timedOut: false, noRelays: false),
        );
        when(() => client.unsubscribe(any())).thenAnswer((_) async {});
        when(
          () => client.subscribe(
            any(that: _isTypingRead),
            subscriptionId: any(named: 'subscriptionId'),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
            onStoredEventsStart: any(named: 'onStoredEventsStart'),
            onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
          ),
        ).thenAnswer((invocation) {
          final id = invocation.namedArguments[#subscriptionId] as String?;
          // Like NostrClient.subscribe: an id already open shares its stream,
          // and the REQ closes once its last listener cancels.
          final open = typingReqs.where(
            (req) => req.subscriptionId == id && !req.cancelled,
          );
          if (open.isNotEmpty) return open.first.controller.stream;
          final req = _TypingReq(
            (invocation.positionalArguments.first as List<Filter>).single,
            id,
            invocation.namedArguments[#tempRelays] as List<String>?,
          );
          typingReqs.add(req);
          return req.controller.stream;
        });
        when(
          () => client.subscribe(
            any(that: isLiveDmRead),
            subscriptionId: any(named: 'subscriptionId'),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
            onStoredEventsStart: any(named: 'onStoredEventsStart'),
            onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
          ),
        ).thenAnswer((invocation) {
          otherReqs.add(
            (invocation.positionalArguments.first as List).cast<Filter>(),
          );
          return StreamController<Event>().stream;
        });
      }

      DmRepository repository({bool withSigner = true}) {
        stubClient();
        final messagesDao = DirectMessagesDao(db);
        final conversationsDao = ConversationsDao(db);
        final repo = DmRepository(
          nostrClient: client,
          directMessagesDao: messagesDao,
          conversationsDao: conversationsDao,
          pendingGiftWrapsDao: PendingGiftWrapsDao(db),
          processedGiftWrapsDao: ProcessedGiftWrapsDao(db),
          removedConversationsDao: RemovedConversationsDao(db),
          outgoingDmsDao: OutgoingDmsDao(db),
          watchWrapAudience: (_) => audience.stream,
          reactionsRepository: DmReactionsRepository(
            reactionsDao: DmReactionsDao(db),
            conversationsDao: conversationsDao,
            directMessagesDao: messagesDao,
            userPubkey: _owner,
          ),
          syncState: DmSyncState(prefs),
          userPubkey: _owner,
          signer: withSigner ? signer : null,
          verifyIsolateSpawner: () async => verifier,
          typingPolicy: DmTypingPolicy(
            sharesTyping: (owner) =>
                (owner == _owner || owner == _dave) && sharesTyping,
            isOfficialAccount: officials.contains,
            isRestricted: () => restricted,
          ),
        );
        addTearDown(repo.stopListening);
        return repo;
      }

      /// Listens to [peer]'s typing signals and collects accepted timestamps.
      List<int> listen(DmRepository repo, {String? peer}) {
        final received = <int>[];
        final subscription = repo
            .watchTypingSignals(peerPubkey: peer ?? _peer)
            .whereType<int>()
            .listen(received.add);
        addTearDown(subscription.cancel);
        return received;
      }

      Future<void> waitFor(bool Function() condition) async {
        final deadline = DateTime.now().add(_settleTimeout);
        while (!condition()) {
          if (DateTime.now().isAfter(deadline)) fail('condition never held');
          await pumpEventQueue();
        }
      }

      /// Sends [wrap] on the open REQ and lets it be handled.
      Future<void> deliver(Event wrap) async {
        typingReqs.last.controller.add(wrap);
        await pumpEventQueue();
      }

      /// Delivers a valid signal stamped [at] and waits until it is emitted:
      /// the positive control for every test that expects nothing before it.
      Future<void> deliverAccepted(List<int> received, int at) async {
        typingReqs.last.controller.add(await _wrap(createdAt: at));
        await waitFor(() => received.contains(at));
      }

      group('accepted signals', () {
        test('emits the created_at of a signal from the peer, read through '
            'its own kind-21059 REQ', () async {
          final repo = repository();
          final received = listen(repo);
          await waitFor(() => typingReqs.isNotEmpty);

          final at = _now() - 5;
          await deliverAccepted(received, at);

          expect(received, equals([at]));
          final req = typingReqs.single;
          expect(req.filter.kinds, equals([EventKind.ephemeralGiftWrap]));
          expect(req.filter.p, equals([_owner]));
          expect(req.subscriptionId, dmTypingSubscriptionId(_owner));
          expect(verifier.verified, equals(2));
        });

        // A relay applies `since` to the wrap's own created_at, which NIP-59
        // lets a sender backdate, so a filter would drop that sender's
        // signals. Freshness is the rumor's created_at alone.
        test('asks for wraps without a since, and accepts a fresh signal in a '
            'wrap and seal dated two days back', () async {
          final received = listen(repository());
          await waitFor(() => typingReqs.isNotEmpty);
          expect(typingReqs.single.filter.since, isNull);

          final at = _now() - 5;
          typingReqs.last.controller.add(
            await _wrap(createdAt: at, wrappedAt: at - 2 * 86400),
          );
          await waitFor(() => received.contains(at));

          expect(received, equals([at]));
        });

        test('opens for an unfollowed peer the owner has sent to', () async {
          audience.add(_audience());
          final peers = DmRepository.computeConversationId([_owner, _peer]);
          await ConversationsDao(db).upsertConversation(
            id: peers,
            participantPubkeys: jsonEncode([_owner, _peer]..sort()),
            isGroup: false,
            createdAt: _now(),
            currentUserHasSent: true,
            ownerPubkey: _owner,
          );
          final received = listen(repository());
          await waitFor(() => typingReqs.isNotEmpty);

          await deliverAccepted(received, _now() - 5);

          expect(received, hasLength(1));
        });

        test("asks the owner's own inbox relays", () async {
          ownInboxList = [
            Event(
              _owner,
              EventKind.dmRelaysList,
              [
                ['relay', _inboxRelay],
              ],
              '',
              createdAt: _now() - 60,
            ),
          ];
          listen(repository());
          await waitFor(() => typingReqs.isNotEmpty);

          expect(typingReqs.single.tempRelays, equals([_inboxRelay]));
        });

        test(
          'accepts a newer signal and drops one that is not newer',
          () async {
            final repo = repository();
            final received = listen(repo);
            await waitFor(() => typingReqs.isNotEmpty);
            final first = _now() - 20;
            await deliverAccepted(received, first);

            final stale = await _wrap(createdAt: first);
            await deliver(stale);
            await deliverAccepted(received, first + 10);

            expect(signer.timesOpened(stale), equals(1));
            expect(received, equals([first, first + 10]));
          },
        );

        test('drops a signal that arrives while another is handled', () async {
          final received = listen(repository());
          await waitFor(() => typingReqs.isNotEmpty);
          final first = _now() - 20;
          final busy = await _wrap(createdAt: first + 5);

          typingReqs.last.controller
            ..add(await _wrap(createdAt: first))
            ..add(busy);
          await waitFor(() => received.contains(first));
          await pumpEventQueue();
          await deliverAccepted(received, first + 10);

          expect(signer.timesOpened(busy), equals(0));
          expect(received, equals([first, first + 10]));
        });

        test('leaves no message row, ledger entry or pending wrap', () async {
          final received = listen(repository());
          await waitFor(() => typingReqs.isNotEmpty);

          await deliverAccepted(received, _now() - 5);

          final rows = await db.customSelect('''
SELECT (SELECT COUNT(*) FROM direct_messages)
  + (SELECT COUNT(*) FROM processed_gift_wraps)
  + (SELECT COUNT(*) FROM pending_gift_wraps) AS c
''').getSingle();
          expect(rows.read<int>('c'), equals(0));
        });

        test('the live DM REQ still asks for kinds 1059 and 4 only', () async {
          final repo = repository();
          await repo.startListening();
          final received = listen(repo);
          await waitFor(() => typingReqs.isNotEmpty && otherReqs.isNotEmpty);
          await deliverAccepted(received, _now() - 5);

          expect(
            otherReqs.single.single.kinds,
            equals([EventKind.giftWrap, EventKind.directMessage]),
          );
          expect(
            typingReqs.single.filter.kinds,
            equals([EventKind.ephemeralGiftWrap]),
          );
        });
      });

      group('across listens', () {
        /// Accepts a signal, closes the chat and opens it again. Returns the
        /// accepted wrap and the signals the reopened chat receives.
        Future<(Event, List<int>)> acceptThenReopen(DmRepository repo) async {
          final first = <int>[];
          final firstWindow = repo
              .watchTypingSignals(peerPubkey: _peer)
              .whereType<int>()
              .listen(first.add);
          await waitFor(() => typingReqs.isNotEmpty);
          final at = _now() - 30;
          final wrap = await _wrap(createdAt: at);
          typingReqs.last.controller.add(wrap);
          await waitFor(() => first.contains(at));
          await firstWindow.cancel();

          final reopened = listen(repo);
          await waitFor(() => typingReqs.length == 2);
          return (wrap, reopened);
        }

        test('a wrap resent after the chat reopens is not opened or shown '
            'again', () async {
          final (wrap, received) = await acceptThenReopen(repository());

          await deliver(wrap);
          final later = _now() - 5;
          await deliverAccepted(received, later);

          expect(signer.timesOpened(wrap), equals(1));
          expect(received, equals([later]));
        });

        test('a signal wrapped again after the chat reopens is not shown '
            'again', () async {
          final (wrap, received) = await acceptThenReopen(repository());
          final again = await _wrap(createdAt: wrap.createdAt);
          expect(again.id, isNot(wrap.id));

          await deliver(again);
          final later = _now() - 5;
          await deliverAccepted(received, later);

          expect(signer.timesOpened(again), equals(1));
          expect(received, equals([later]));
        });

        test('two listeners of one chat both see a signal', () async {
          final repo = repository();
          final first = listen(repo);
          final second = listen(repo);
          await waitFor(() => typingReqs.isNotEmpty);
          await pumpEventQueue();
          final at = _now() - 5;

          typingReqs.single.controller.add(await _wrap(createdAt: at));
          await waitFor(() => first.contains(at) && second.contains(at));

          expect(first, equals([at]));
          expect(second, equals([at]));
        });

        test('another account signing in starts from nothing', () async {
          final repo = repository();
          final received = listen(repo);
          await waitFor(() => typingReqs.isNotEmpty);
          final at = _now() - 30;
          await deliverAccepted(received, at);

          repo.setCredentials(
            userPubkey: _dave,
            signer: LocalNostrSigner(_daveSecret),
            messageService: _MockNip17MessageService(),
          );
          await waitFor(
            () =>
                typingReqs.last.subscriptionId == dmTypingSubscriptionId(_dave),
          );
          // The same moment the peer typed for the first account.
          typingReqs.last.controller.add(
            await _wrap(createdAt: at, recipient: _dave),
          );
          await waitFor(() => received.length == 2);

          expect(received, equals([at, at]));
        });
      });

      group('rejected signals', () {
        Future<void> expectRejected(
          Future<Event> Function(int now) bad, {
          bool opened = true,
        }) async {
          final received = listen(repository());
          await waitFor(() => typingReqs.isNotEmpty);
          final wrap = await bad(_now());

          await deliver(wrap);
          final control = _now() - 1;
          await deliverAccepted(received, control);

          expect(received, equals([control]));
          expect(signer.timesOpened(wrap), equals(opened ? 1 : 0));
        }

        test('a rumor whose author is not the seal signer', () {
          return expectRejected(
            (now) => _wrap(createdAt: now - 5, rumorAuthor: _carol),
          );
        });

        test('a rumor claiming the peer under a third party seal', () {
          return expectRejected(
            (now) => _wrap(
              createdAt: now - 5,
              sealSecret: _carolSecret,
              rumorAuthor: _peer,
            ),
          );
        });

        test('a rumor of another kind', () {
          return expectRejected(
            (now) => _wrap(
              createdAt: now - 5,
              rumorKind: EventKind.privateDirectMessage,
            ),
          );
        });

        test('a rumor that names someone besides the owner', () {
          return expectRejected(
            (now) => _wrap(
              createdAt: now - 5,
              tags: [
                ['p', _owner],
                ['p', _carol],
              ],
            ),
          );
        });

        test('a signal older than a minute', () {
          return expectRejected((now) => _wrap(createdAt: now - 90));
        });

        test('a rumor dated two days back in a fresh wrap', () {
          return expectRejected(
            (now) => _wrap(createdAt: now - 2 * 86400, wrappedAt: now),
          );
        });

        test('a signal more than a minute in the future', () {
          return expectRejected((now) => _wrap(createdAt: now + 120));
        });

        test(
          'drops another sender’s signal without logging its metadata',
          () async {
            await LogCaptureService().clearAllLogs();
            final otherWrap = await _wrap(
              createdAt: _now() - 5,
              sealSecret: _carolSecret,
            );
            await expectRejected((_) async => otherWrap);

            final messages = LogCaptureService().getRecentLogs().map(
              (entry) => entry.message,
            );
            expect(messages, isNot(contains(contains(otherWrap.id))));
            expect(messages, isNot(contains(contains(_carol))));
          },
        );

        test('drops a wrap it cannot open without logging its id', () async {
          await LogCaptureService().clearAllLogs();
          // Wrapped for Carol, so the owner's key cannot open it.
          final unreadable = await _wrap(
            createdAt: _now() - 5,
            recipient: _carol,
          );
          await expectRejected((_) async => unreadable);

          final messages = LogCaptureService().getRecentLogs().map(
            (entry) => entry.message,
          );
          expect(messages, isNot(contains(contains(unreadable.id))));
        });

        test('a wrap whose signature does not verify, without opening it', () {
          return expectRejected((now) async {
            final wrap = await _wrap(createdAt: now - 5);
            final other = await _wrap(createdAt: now - 6);
            return Event.fromJson({...wrap.toJson(), 'content': other.content});
          }, opened: false);
        });

        test('a wrap that is not kind 21059, without opening it', () {
          return expectRejected(
            (now) => _wrap(createdAt: now - 5, wrapKind: EventKind.giftWrap),
            opened: false,
          );
        });
      });

      group('no REQ', () {
        /// Asserts no typing REQ opened, then applies [allow] and expects one:
        /// the control that the window was the only thing keeping it shut.
        Future<void> expectShutUntil(void Function() allow) async {
          final received = listen(repository());
          await pumpEventQueue();
          expect(typingReqs, isEmpty);

          allow();
          await waitFor(() => typingReqs.isNotEmpty);
          await deliverAccepted(received, _now() - 5);
          expect(received, hasLength(1));
        }

        test('for a message request', () {
          audience.add(_audience());
          return expectShutUntil(
            () => audience.add(_audience(followed: {_peer})),
          );
        });

        // The peer's own message creates the conversation row, so the gate
        // must read whether the owner has sent, not whether a row exists.
        test('for a message request that has a conversation row', () async {
          audience.add(_audience());
          await ConversationsDao(db).upsertConversation(
            id: DmRepository.computeConversationId([_owner, _peer]),
            participantPubkeys: jsonEncode([_owner, _peer]..sort()),
            isGroup: false,
            createdAt: _now(),
            ownerPubkey: _owner,
          );
          return expectShutUntil(
            () => audience.add(_audience(followed: {_peer})),
          );
        });

        test('while the peer is blocked or muted', () {
          audience.add(_audience(followed: {_peer}, hidden: {_peer}));
          return expectShutUntil(
            () => audience.add(_audience(followed: {_peer})),
          );
        });

        test('while the audience is unknown', () {
          audience.add(null);
          return expectShutUntil(
            () => audience.add(_audience(followed: {_peer})),
          );
        });

        test('for an official peer', () {
          officials = {_peer};
          return expectShutUntil(() {
            officials.clear();
            audience.add(_audience(followed: {_peer}));
          });
        });

        test('for a restricted account', () {
          restricted = true;
          return expectShutUntil(() {
            restricted = false;
            audience.add(_audience(followed: {_peer}));
          });
        });

        test('while sharing typing is off', () {
          sharesTyping = false;
          return expectShutUntil(() {
            sharesTyping = true;
            audience.add(_audience(followed: {_peer}));
          });
        });

        test('until the account has a signer', () async {
          final repo = repository(withSigner: false);
          final received = listen(repo);
          await pumpEventQueue();
          expect(typingReqs, isEmpty);

          repo.setCredentials(
            userPubkey: _owner,
            signer: signer,
            messageService: _MockNip17MessageService(),
          );
          await waitFor(() => typingReqs.isNotEmpty);
          await deliverAccepted(received, _now() - 5);
          expect(received, hasLength(1));
        });

        test('for a note to self', () async {
          audience.add(_audience(followed: {_owner, _peer}));
          final repo = repository();
          listen(repo, peer: _owner);
          await pumpEventQueue();
          expect(typingReqs, isEmpty);

          final received = listen(repo);
          await waitFor(() => typingReqs.isNotEmpty);
          await deliverAccepted(received, _now() - 5);
          expect(
            typingReqs.single.subscriptionId,
            dmTypingSubscriptionId(_owner),
          );
        });
      });

      group('closing', () {
        test('closes the REQ and emits a clear when the peer becomes '
            'hidden or unfollowed', () async {
          final events = <int?>[];
          final subscription = repository()
              .watchTypingSignals(peerPubkey: _peer)
              .listen(events.add);
          addTearDown(subscription.cancel);
          await waitFor(() => typingReqs.isNotEmpty);
          final at = _now() - 5;
          typingReqs.last.controller.add(await _wrap(createdAt: at));
          await waitFor(() => events.contains(at));
          expect(typingReqs.single.cancelled, isFalse);

          audience.add(_audience(followed: {_peer}, hidden: {_peer}));
          await waitFor(() => events.last == null);

          expect(typingReqs.single.cancelled, isTrue);
          expect(events, equals([at, null]));
        });

        test(
          'closes the REQ synchronously and emits a clear when watchActive '
          'turns false',
          () async {
            final active = BehaviorSubject<bool>.seeded(true, sync: true);
            addTearDown(active.close);
            stubClient();
            final messagesDao = DirectMessagesDao(db);
            final conversationsDao = ConversationsDao(db);
            final repo = DmRepository(
              nostrClient: client,
              directMessagesDao: messagesDao,
              conversationsDao: conversationsDao,
              pendingGiftWrapsDao: PendingGiftWrapsDao(db),
              processedGiftWrapsDao: ProcessedGiftWrapsDao(db),
              removedConversationsDao: RemovedConversationsDao(db),
              outgoingDmsDao: OutgoingDmsDao(db),
              watchWrapAudience: (_) => audience.stream,
              watchTypingActive: () => active.stream,
              reactionsRepository: DmReactionsRepository(
                reactionsDao: DmReactionsDao(db),
                conversationsDao: conversationsDao,
                directMessagesDao: messagesDao,
                userPubkey: _owner,
              ),
              syncState: DmSyncState(prefs),
              userPubkey: _owner,
              signer: signer,
              verifyIsolateSpawner: () async => verifier,
              typingPolicy: DmTypingPolicy(
                sharesTyping: (owner) => owner == _owner && sharesTyping,
                isOfficialAccount: officials.contains,
                isRestricted: () => restricted,
              ),
            );
            addTearDown(repo.stopListening);

            final events = <int?>[];
            final subscription = repo
                .watchTypingSignals(peerPubkey: _peer)
                .listen(events.add);
            addTearDown(subscription.cancel);
            await waitFor(() => typingReqs.isNotEmpty);
            final at = _now() - 5;
            typingReqs.last.controller.add(await _wrap(createdAt: at));
            await waitFor(() => events.contains(at));
            expect(typingReqs.single.cancelled, isFalse);

            // Synchronous transition (as on desktop `hidden`, before frames
            // stop): the relay subscription cancels before any async pump.
            active.add(false);
            expect(typingReqs.single.cancelled, isTrue);
            await waitFor(() => events.last == null);
            expect(events, equals([at, null]));

            // Returning to active opens a fresh REQ.
            active.add(true);
            await waitFor(() => typingReqs.length == 2);
            expect(typingReqs.last.cancelled, isFalse);
          },
        );

        test('a refused REQ is logged, not passed to the chat', () async {
          await LogCaptureService().clearAllLogs();
          final errors = <Object>[];
          final received = <int>[];
          final subscription = repository()
              .watchTypingSignals(peerPubkey: _peer)
              .whereType<int>()
              .listen(received.add, onError: errors.add);
          addTearDown(subscription.cancel);
          await waitFor(() => typingReqs.isNotEmpty);

          await deliverAccepted(received, _now() - 10);
          await (typingReqs.single.controller..addError(
                const RelaySubscriptionRefusedException('auth-required'),
              ))
              .close();
          await pumpEventQueue();

          expect(errors, isEmpty);
          expect(typingReqs, hasLength(1));
          // The REQ is the account's, shared by its chats: the line names
          // the account and not the chat that heard the refusal.
          final warnings = LogCaptureService()
              .getRecentLogs()
              .map((entry) => entry.message)
              .where((message) => message.contains('Typing signal read'));
          expect(warnings, hasLength(1));
          expect(warnings.single, contains(_owner));
          expect(warnings.single, isNot(contains(_peer)));
          expect(warnings.single, isNot(contains('auth-required')));

          // Loss and restoration of eligibility can open a fresh REQ.
          audience.add(_audience(hidden: {_peer}));
          await pumpEventQueue();
          audience.add(_audience(followed: {_peer}));
          await waitFor(() => typingReqs.length == 2);
          await deliverAccepted(received, _now() - 1);
          expect(received, hasLength(2));
        });

        test('one chat closing leaves another chat open', () async {
          audience.add(_audience(followed: {_peer, _carol}));
          final repo = repository();
          final fromPeer = <int>[];
          final fromCarol = <int>[];
          final peerWindow = repo
              .watchTypingSignals(peerPubkey: _peer)
              .whereType<int>()
              .listen(fromPeer.add);
          addTearDown(peerWindow.cancel);
          final carolWindow = repo
              .watchTypingSignals(peerPubkey: _carol)
              .whereType<int>()
              .listen(fromCarol.add);
          addTearDown(carolWindow.cancel);
          await waitFor(() => typingReqs.isNotEmpty);
          await pumpEventQueue();

          // Both chats read through one REQ, so its id names neither peer.
          expect(typingReqs, hasLength(1));
          final req = typingReqs.single;

          final peerAt = _now() - 20;
          req.controller.add(await _wrap(createdAt: peerAt));
          await waitFor(() => fromPeer.contains(peerAt));
          final carolAt = _now() - 10;
          req.controller.add(
            await _wrap(createdAt: carolAt, sealSecret: _carolSecret),
          );
          await waitFor(() => fromCarol.contains(carolAt));
          expect(fromPeer, equals([peerAt]));
          expect(fromCarol, equals([carolAt]));

          await peerWindow.cancel();
          expect(req.cancelled, isFalse);
          final laterAt = _now() - 5;
          req.controller.add(
            await _wrap(createdAt: laterAt, sealSecret: _carolSecret),
          );
          await waitFor(() => fromCarol.contains(laterAt));
          expect(fromPeer, equals([peerAt]));

          await carolWindow.cancel();
          expect(req.cancelled, isTrue);
        });

        test('closes the REQ when the chat stops listening', () async {
          final repo = repository();
          final subscription = repo
              .watchTypingSignals(peerPubkey: _peer)
              .listen((_) {});
          await waitFor(() => typingReqs.isNotEmpty);
          expect(typingReqs.single.cancelled, isFalse);

          await subscription.cancel();

          expect(typingReqs.single.cancelled, isTrue);
        });
      });
    });
  });

  group(DmTypingReceiver, () {
    group('opening wraps', () {
      late _MockNostrClient client;
      late StreamController<Event> wraps;
      late _CountingSigner signer;
      late int now;

      setUp(() {
        client = _MockNostrClient();
        wraps = StreamController<Event>.broadcast();
        signer = _CountingSigner(LocalNostrSigner(_ownerSecret));
        now = _now();
        when(
          () => client.subscribe(
            any(that: _isTypingRead),
            subscriptionId: any(named: 'subscriptionId'),
            tempRelays: any(named: 'tempRelays'),
          ),
        ).thenAnswer((_) => wraps.stream);
      });

      tearDown(() => wraps.close());

      /// A receiver on a clock the test moves.
      DmTypingReceiver newReceiver() => DmTypingReceiver(
        nostrClient: client,
        policy: DmTypingPolicy(
          sharesTyping: (_) => true,
          isOfficialAccount: (_) => false,
          isRestricted: () => false,
        ),
        watchSession: () => Stream.value((owner: _owner, signer: signer)),
        watchHasSent: (_, _) => Stream.value(true),
        watchAudience: (_) => Stream.value(_audience(followed: {_peer})),
        inboxRelays: () async => null,
        verifyPart: () async => null,
        nowSeconds: () => now,
      );

      /// Listens to the peer's typing signals on [receiver], a new one unless
      /// given.
      Future<List<int>> listen({DmTypingReceiver? receiver}) async {
        final received = <int>[];
        final subscription = (receiver ?? newReceiver())
            .watch(peerPubkey: _peer)
            .whereType<int>()
            .listen(received.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();
        expect(wraps.hasListener, isTrue);
        return received;
      }

      /// Pumps until [done], failing with [what] if it never is.
      Future<void> pumpUntil(bool Function() done, String what) async {
        final deadline = DateTime.now().add(_settleTimeout);
        while (!done()) {
          if (DateTime.now().isAfter(deadline)) fail(what);
          await pumpEventQueue();
        }
      }

      /// Sends [wrap] and lets it be handled.
      Future<void> deliver(Event wrap) async {
        wraps.add(wrap);
        await pumpEventQueue();
      }

      /// Sends a valid signal stamped [at] and waits until it is shown.
      Future<Event> deliverShown(List<int> received, int at) async {
        final wrap = await _wrap(createdAt: at);
        wraps.add(wrap);
        await pumpUntil(() => received.contains(at), '$at was never shown');
        return wrap;
      }

      /// Shows one signal, closes the chat and opens it again [later] seconds
      /// on. Returns the shown wrap and what the reopened chat receives.
      Future<(Event, List<int>)> showThenReopenAfter(int later) async {
        final receiver = newReceiver();
        final first = <int>[];
        final firstListen = receiver
            .watch(peerPubkey: _peer)
            .whereType<int>()
            .listen(first.add);
        await pumpEventQueue();
        final wrap = await deliverShown(first, now - 5);
        await firstListen.cancel();

        now += later;
        return (wrap, await listen(receiver: receiver));
      }

      test('opens three wraps at once, then one more every two '
          'seconds', () async {
        final received = await listen();
        final base = now - 30;
        for (var i = 0; i < dmTypingDecryptBurst; i++) {
          await deliverShown(received, base + i);
        }

        final overBudget = await _wrap(createdAt: base + 10);
        await deliver(overBudget);
        now += dmTypingDecryptRefill.inSeconds - 1;
        final stillOver = await _wrap(createdAt: base + 11);
        await deliver(stillOver);
        expect(signer.timesOpened(overBudget), equals(0));
        expect(signer.timesOpened(stillOver), equals(0));

        // The budget refilled by one: a genuine signal is shown again.
        now += 1;
        await deliverShown(received, base + 12);
        final afterRefill = await _wrap(createdAt: base + 13);
        await deliver(afterRefill);

        expect(signer.timesOpened(afterRefill), equals(0));
        expect(received, equals([base, base + 1, base + 2, base + 12]));
      });

      test('keeps refilling when the clock is set back', () async {
        final received = await listen();
        final start = now;
        for (var i = 0; i < dmTypingDecryptBurst; i++) {
          await deliverShown(received, start - 30 + i);
        }

        now = start - 10 + dmTypingDecryptRefill.inSeconds;
        final early = await _wrap(createdAt: start - 25);
        await deliver(early);
        expect(signer.timesOpened(early), equals(0));

        // Two seconds after the clock went back, one more wrap is opened.
        now += dmTypingDecryptRefill.inSeconds;
        await deliverShown(received, start - 20);
      });

      test('opens a wrap delivered again only once, and the repeats spend '
          'no budget', () async {
        final received = await listen();
        final wrap = await deliverShown(received, now - 30);

        for (var i = 0; i < dmTypingDecryptBurst; i++) {
          await deliver(wrap);
        }
        expect(signer.timesOpened(wrap), equals(1));

        // The two opens left in the burst are still there.
        await deliverShown(received, now - 20);
        await deliverShown(received, now - 10);
        expect(received, equals([now - 30, now - 20, now - 10]));
      });

      // A relay that keeps ephemeral events replays them to every new REQ.
      test('does not open again a wrap replayed to a chat reopened five '
          'minutes later', () async {
        final (wrap, received) = await showThenReopenAfter(300);

        await deliver(wrap);
        // The next signal is opened and shown, so the replay was handled.
        final fresh = await deliverShown(received, now - 5);

        expect(signer.timesOpened(wrap), equals(1));
        expect(signer.timesOpened(fresh), equals(1));
        expect(received, equals([now - 5]));
      });

      test('opens a replayed wrap again when the chat is reopened more '
          'than five minutes later', () async {
        final (wrap, _) = await showThenReopenAfter(301);

        wraps.add(wrap);
        await pumpUntil(
          () => signer.timesOpened(wrap) > 1,
          'the wrap was not opened again',
        );

        expect(signer.timesOpened(wrap), equals(2));
      });

      test(
        'caps the decrypt budget at dmTypingDecryptBurst after long idle time',
        () async {
          final received = await listen();
          // Advance far enough that uncapped refill would earn > burst tokens.
          now += 600;
          final base = now - 20;
          for (var i = 0; i < dmTypingDecryptBurst; i++) {
            await deliverShown(received, base + i);
          }
          final overBurst = await _wrap(createdAt: base + 10);
          await deliver(overBurst);
          expect(signer.timesOpened(overBurst), equals(0));
        },
      );

      test('keeps signal memory isolated per peer', () async {
        final receiver = DmTypingReceiver(
          nostrClient: client,
          policy: DmTypingPolicy(
            sharesTyping: (_) => true,
            isOfficialAccount: (_) => false,
            isRestricted: () => false,
          ),
          watchSession: () => Stream.value((owner: _owner, signer: signer)),
          watchHasSent: (_, _) => Stream.value(true),
          watchAudience: (_) =>
              Stream.value(_audience(followed: {_peer, _carol})),
          inboxRelays: () async => null,
          verifyPart: () async => null,
          nowSeconds: () => now,
        );
        final fromPeer = <int>[];
        final subPeer = receiver
            .watch(peerPubkey: _peer)
            .whereType<int>()
            .listen(fromPeer.add);
        addTearDown(subPeer.cancel);
        await pumpEventQueue();

        final peerAt = now - 5;
        wraps.add(await _wrap(createdAt: peerAt));
        await pumpUntil(
          () => fromPeer.contains(peerAt),
          'peer signal was never shown',
        );

        // A chat copies what the receiver remembers when it opens, so Carol's
        // opens only now: one memory for every peer would turn her older
        // signal away as not newer than the peer's.
        final fromCarol = <int>[];
        final subCarol = receiver
            .watch(peerPubkey: _carol)
            .whereType<int>()
            .listen(fromCarol.add);
        addTearDown(subCarol.cancel);
        await pumpEventQueue();
        final carolAt = peerAt - 10;
        wraps.add(await _wrap(createdAt: carolAt, sealSecret: _carolSecret));
        await pumpUntil(
          () => fromCarol.contains(carolAt),
          'carol signal was never shown',
        );
        expect(fromCarol, equals([carolAt]));
      });

      // A peer whose clock runs ahead dates signals in this device's future,
      // while a stored message's time never passes this device's clock.
      test("emits a signal dated ahead of this device at this device's "
          'time', () async {
        final received = await listen();

        wraps.add(await _wrap(createdAt: now + 30));
        await pumpUntil(() => received.isNotEmpty, 'the signal never showed');

        expect(received, equals([now]));
      });

      test("judges a later signal against the earlier one's own time, not "
          'the time it was emitted at', () async {
        final received = await listen();
        final start = now;
        wraps.add(await _wrap(createdAt: start + 30));
        await pumpUntil(() => received.isNotEmpty, 'the signal never showed');

        // Dated after the time the first was emitted at, before its own time.
        final older = await _wrap(createdAt: start + 20);
        await deliver(older);
        // A later clock gives the next signal a time of its own to wait for.
        now = start + 5;
        wraps.add(await _wrap(createdAt: start + 40));
        await pumpUntil(
          () => received.contains(start + 5),
          'the newer signal never showed',
        );

        expect(signer.timesOpened(older), equals(1));
        expect(received, equals([start, start + 5]));
      });
    });

    group('watchEligibility', () {
      late BehaviorSubject<DmTypingSession?> session;
      late BehaviorSubject<bool> hasSent;
      late BehaviorSubject<DmWrapAudience?> audience;
      late BehaviorSubject<bool> active;
      late bool sharesTyping;
      late bool restricted;
      late Set<String> officials;

      setUp(() {
        session = BehaviorSubject.seeded((
          owner: _owner,
          signer: LocalNostrSigner(_ownerSecret),
        ));
        hasSent = BehaviorSubject.seeded(false);
        audience = BehaviorSubject.seeded(_audience(followed: {_peer}));
        active = BehaviorSubject.seeded(true);
        sharesTyping = true;
        restricted = false;
        officials = {};
      });

      tearDown(() async {
        await session.close();
        await hasSent.close();
        await audience.close();
        await active.close();
      });

      DmTypingReceiver newReceiver() => DmTypingReceiver(
        nostrClient: _MockNostrClient(),
        policy: DmTypingPolicy(
          sharesTyping: (_) => sharesTyping,
          isOfficialAccount: officials.contains,
          isRestricted: () => restricted,
        ),
        watchSession: () => session.stream,
        watchHasSent: (_, _) => hasSent.stream,
        watchAudience: (_) => audience.stream,
        inboxRelays: () async => null,
        verifyPart: () async => null,
        watchActive: () => active.stream,
      );

      Future<DmTypingEligibility> answer({String? peer}) =>
          newReceiver().watchEligibility(peerPubkey: peer ?? _peer).first;

      group('eligible', () {
        test('for a followed person', () async {
          expect(await answer(), DmTypingEligibility.eligible);
        });

        test('for an unfollowed person the account has sent to', () async {
          audience.add(_audience());
          hasSent.add(true);

          expect(await answer(), DmTypingEligibility.eligible);
        });
      });

      group('chatClosed', () {
        test('for a message request', () async {
          audience.add(_audience());

          expect(await answer(), DmTypingEligibility.chatClosed);
        });

        test('for a person hidden from DMs', () async {
          audience.add(_audience(followed: {_peer}, hidden: {_peer}));

          expect(await answer(), DmTypingEligibility.chatClosed);
        });

        test('while who is hidden is not known yet', () async {
          audience.add(null);

          expect(await answer(), DmTypingEligibility.chatClosed);
        });

        test('for an official account', () async {
          officials = {_peer};

          expect(await answer(), DmTypingEligibility.chatClosed);
        });
      });

      group('unavailable', () {
        test('while the app is not in the foreground', () async {
          active.add(false);

          expect(await answer(), DmTypingEligibility.unavailable);
        });

        test('while the account does not share typing', () async {
          sharesTyping = false;

          expect(await answer(), DmTypingEligibility.unavailable);
        });

        test('for a restricted account', () async {
          restricted = true;

          expect(await answer(), DmTypingEligibility.unavailable);
        });

        test('without a session', () async {
          session.add(null);

          expect(await answer(), DmTypingEligibility.unavailable);
        });

        test('for a note to self', () async {
          expect(await answer(peer: _owner), DmTypingEligibility.unavailable);
        });

        group('even when the chat is closed as well', () {
          final closures = <String, void Function()>{
            'a message request': () => audience.add(_audience()),
            'a hidden person': () =>
                audience.add(_audience(followed: {_peer}, hidden: {_peer})),
            'an unknown audience': () => audience.add(null),
            'an official account': () => officials = {_peer},
          };
          final refusals = <String, void Function()>{
            'the app is not in the foreground': () => active.add(false),
            'the account does not share typing': () => sharesTyping = false,
            'the account is restricted': () => restricted = true,
          };

          for (final closure in closures.entries) {
            for (final refusal in refusals.entries) {
              test('${closure.key} and ${refusal.key}', () async {
                closure.value();
                expect(await answer(), DmTypingEligibility.chatClosed);

                refusal.value();
                expect(await answer(), DmTypingEligibility.unavailable);
              });
            }
          }
        });
      });

      test('emits again as the answer changes, and only then', () async {
        final seen = <DmTypingEligibility>[];
        final subscription = newReceiver()
            .watchEligibility(peerPubkey: _peer)
            .listen(seen.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();

        active.add(false);
        await pumpEventQueue();
        audience.add(null);
        await pumpEventQueue();
        active.add(true);
        await pumpEventQueue();
        audience.add(_audience(followed: {_peer}, hidden: {_peer}));
        await pumpEventQueue();
        audience.add(_audience(followed: {_peer}));
        await pumpEventQueue();
        session.add(null);
        await pumpEventQueue();

        expect(seen, [
          DmTypingEligibility.eligible,
          DmTypingEligibility.unavailable,
          DmTypingEligibility.chatClosed,
          DmTypingEligibility.eligible,
          DmTypingEligibility.unavailable,
        ]);
      });
    });
  });
}
