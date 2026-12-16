// ABOUTME: Real-crypto tests for sending typing signals (#11819): one wrap to
// ABOUTME: the person's allowlisted inbox relay, at most every 30 s, unstored.

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart' hide Filter;
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/relay/relay_type.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockMessageService extends Mock implements NIP17MessageService {}

class _FakeEvent extends Fake implements Event {}

/// Counts the round trips a signal costs the signer; can refuse to sign the
/// seal, can run [whileSealing] while the seal is being encrypted, and can
/// hold the encryption at [sealGate] until the test opens it.
class _CountingSigner implements NostrSigner {
  _CountingSigner(String secret) : _inner = LocalNostrSigner(secret);

  final LocalNostrSigner _inner;
  int encrypts = 0;
  int signs = 0;
  bool refusesToSign = false;
  Error? encryptError;
  Completer<String?>? encryptHeld;
  Completer<void>? sealGate;
  final sealReached = Completer<void>();
  void Function()? whileSealing;

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) {
    encrypts++;
    final error = encryptError;
    if (error != null) throw error;
    final held = encryptHeld;
    if (held != null) return held.future;
    final gate = sealGate;
    if (gate != null) {
      if (!sealReached.isCompleted) sealReached.complete();
      return gate.future.then((_) => _inner.nip44Encrypt(pubkey, plaintext));
    }
    whileSealing?.call();
    return _inner.nip44Encrypt(pubkey, plaintext);
  }

  @override
  Future<Event?> signEvent(Event event) async {
    signs++;
    if (refusesToSign) return null;
    return _inner.signEvent(event);
  }

  @override
  Future<String?> getPublicKey() => _inner.getPublicKey();

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) =>
      _inner.nip44Decrypt(pubkey, ciphertext);

  @override
  Future<Map<dynamic, dynamic>?> getRelays() => _inner.getRelays();

  @override
  Future<String?> encrypt(String pubkey, String plaintext) =>
      _inner.encrypt(pubkey, plaintext);

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) =>
      _inner.decrypt(pubkey, ciphertext);

  @override
  void close() => _inner.close();
}

/// Counts how often the person's newest stored message starts being watched,
/// and can hold the first answer.
class _CountingMessagesDao extends DirectMessagesDao {
  _CountingMessagesDao(super.attachedDatabase, this.onWatch);

  final Future<void> Function() onWatch;

  @override
  Stream<DirectMessageRow?> watchNewestMessageFromSender({
    required String conversationId,
    required String senderPubkey,
    required String ownerPubkey,
    required Set<int> kinds,
  }) async* {
    await onWatch();
    yield* super.watchNewestMessageFromSender(
      conversationId: conversationId,
      senderPubkey: senderPubkey,
      ownerPubkey: ownerPubkey,
      kinds: kinds,
    );
  }
}

/// Records every alert request instead of sending it.
class _RecordingNotifyClient implements DmNotifyClient {
  final requests = <Uri>[];

  @override
  Future<DmNotifyOutcome> send({
    required Uri url,
    required String body,
    required String authorization,
  }) async {
    requests.add(url);
    return DmNotifyOutcome.accepted;
  }
}

/// One `publishEvent` call the repository made.
typedef _Publish = ({
  Event event,
  List<String>? relays,
  bool Function()? canPublish,
});

// Throwaway test-only keys; they sign nothing outside this file.
final String _ownerSecret = '1' * 64;
final String _peerSecret = '3' * 64;
final String _otherSecret = '4' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _peer = getPublicKey(_peerSecret);
final String _other = getPublicKey(_otherSecret);

const _divineRelay = 'wss://relay.divine.example';
const _otherRelay = 'wss://inbox.example';
const _localRelay = 'ws://localhost:47777';
const _writeRelay = 'wss://write.example';
const _indexerRelay = 'wss://indexer.example';
final Uri _notifyUrl = Uri.parse('https://relay.divine.example/api/dm/notify');

final DateTime _start = DateTime.utc(2027);

int _seconds(DateTime at) => at.millisecondsSinceEpoch ~/ 1000;

final List<List<String>> _markerTags = [
  ['p', _owner],
  ['signals', 'typing'],
];

DmWrapAudience _audience({
  Set<String> followed = const {},
  Set<String> hidden = const {},
}) => (hidden: hidden, followed: followed, supportPubkey: null);

Never _noRelay(String url) => throw UnimplementedError('no relay: $url');

/// Opens [wrap] as the person it is addressed to.
Future<Map<String, dynamic>> _openAsPeer(Event wrap) async {
  final opened = await GiftWrapUtil.openGiftWrap(
    Nostr(LocalNostrSigner(_peerSecret), [], _noRelay),
    wrap,
  );
  expect(opened, isNotNull, reason: 'the wrap opens with their key');
  return opened!.rumorJson;
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
  });

  group(DmRepository, () {
    group('sendTypingSignal', () {
      late AppDatabase db;
      late SharedPreferences prefs;
      late _MockNostrClient client;
      late _MockMessageService messageService;
      late _CountingSigner signer;
      late BehaviorSubject<DmWrapAudience?> audience;
      late BehaviorSubject<bool> appActive;
      late int audienceListens;
      late void Function()? onAudienceListen;
      late int storedReads;
      late Completer<void>? storedReadHeld;
      late Completer<void> storedReadReached;
      late DateTime now;
      late Duration monotonic;
      late bool sendEnabled;
      late bool sharesTyping;
      late bool restricted;
      late Set<String> officials;
      late bool hiddenFromDms;
      late List<String>? peerInbox;
      late bool peerInboxUnreadable;
      late Error? peerInboxError;
      late bool peerInboxOffFilter;
      late bool peerAdvertisesWriteRelay;
      late Set<String> lockedOut;
      late int inboxLookups;
      late List<({List<String>? targets, List<int>? types})> peerLookupRoutes;
      late Completer<void> firstLookupReached;
      late Completer<void>? firstLookupHeld;
      late Map<int, ({Completer<void> reached, Completer<void> release})>
      lookupHolds;
      late NIP17SendResult? sendPolicyRefusal;
      late List<_Publish> published;
      late FutureOr<PublishResult> Function(_Publish publish)? relayAnswer;
      late _RecordingNotifyClient notifyClient;

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        prefs = await SharedPreferences.getInstance();
        db = AppDatabase.test(NativeDatabase.memory());
        client = _MockNostrClient();
        messageService = _MockMessageService();
        signer = _CountingSigner(_ownerSecret);
        audience = BehaviorSubject.seeded(_audience(followed: {_peer}));
        appActive = BehaviorSubject.seeded(true, sync: true);
        audienceListens = 0;
        onAudienceListen = null;
        storedReads = 0;
        storedReadHeld = null;
        storedReadReached = Completer<void>();
        now = _start;
        monotonic = Duration.zero;
        sendEnabled = true;
        sharesTyping = true;
        restricted = false;
        officials = {};
        hiddenFromDms = false;
        peerInbox = [_otherRelay, _divineRelay];
        peerInboxUnreadable = false;
        peerInboxError = null;
        peerInboxOffFilter = false;
        peerAdvertisesWriteRelay = false;
        lockedOut = {};
        inboxLookups = 0;
        peerLookupRoutes = [];
        firstLookupReached = Completer<void>();
        firstLookupHeld = null;
        lookupHolds = {};
        sendPolicyRefusal = null;
        published = [];
        relayAnswer = null;
        notifyClient = _RecordingNotifyClient();
      });

      tearDown(() async {
        await appActive.close();
        await audience.close();
        await db.close();
      });

      /// The person's kind-10050, listing [relays].
      Event inboxList(List<String> relays) => Event(
        _peer,
        EventKind.dmRelaysList,
        [
          for (final relay in relays) ['relay', relay],
        ],
        '',
        createdAt: _seconds(_start) - 3600,
      );

      void stubClient() {
        when(() => client.connectedRelayCount).thenReturn(1);
        when(() => client.configuredRelayCount).thenReturn(1);
        when(() => client.configuredRelays).thenReturn(const [_divineRelay]);
        when(
          () => client.isRelayAllowed(any()),
        ).thenAnswer(
          (call) => !lockedOut.contains(call.positionalArguments[0]),
        );
        when(() => client.unsubscribe(any())).thenAnswer((_) async {});
        when(
          () => client.queryEventsDetailed(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            useCache: any(named: 'useCache'),
            tempRelays: any(named: 'tempRelays'),
            relayTypes: any(named: 'relayTypes'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            acceptRelayClosedWhenOthersAnswered: any(
              named: 'acceptRelayClosedWhenOthersAnswered',
            ),
            timeout: any(named: 'timeout'),
            silentRelayTimeout: any(named: 'silentRelayTimeout'),
          ),
        ).thenAnswer((call) async {
          final filters = call.positionalArguments.first as List<Filter>;
          final tempRelays = call.namedArguments[#tempRelays] as List<String>?;
          if (tempRelays?.contains(_writeRelay) ?? false) {
            // Their write relays never settle.
            return (events: const <Event>[], timedOut: true, noRelays: false);
          }
          final asksPeer = filters.any(
            (filter) => filter.authors?.contains(_peer) ?? false,
          );
          if (!asksPeer) {
            return (events: const <Event>[], timedOut: false, noRelays: false);
          }
          inboxLookups++;
          final lookupNumber = inboxLookups;
          peerLookupRoutes.add((
            targets: tempRelays,
            types: call.namedArguments[#relayTypes] as List<int>?,
          ));
          final error = peerInboxError;
          if (error != null) throw error;
          final held = firstLookupHeld;
          if (lookupNumber == 1 && held != null) {
            firstLookupReached.complete();
            await held.future;
          }
          final hold = lookupHolds[lookupNumber];
          if (hold != null) {
            hold.reached.complete();
            await hold.release.future;
          }
          if (peerInboxOffFilter) {
            // A list by someone else, which the lookup must ignore.
            return (
              events: [
                Event(_other, EventKind.dmRelaysList, [
                  ['relay', _divineRelay],
                ], ''),
              ],
              timedOut: false,
              noRelays: false,
            );
          }
          if (peerAdvertisesWriteRelay) {
            // No inbox list, only their NIP-65 list naming a write relay.
            return (
              events: [
                Event(_peer, EventKind.relayListMetadata, [
                  ['r', _writeRelay],
                ], ''),
              ],
              timedOut: false,
              noRelays: false,
            );
          }
          final relays = peerInbox;
          return (
            events: [if (relays != null) inboxList(relays)],
            timedOut: peerInboxUnreadable,
            noRelays: false,
          );
        });
        when(
          () => client.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((call) async {
          final publish = (
            event: call.positionalArguments.first as Event,
            relays: call.namedArguments[#targetRelays] as List<String>?,
            canPublish: call.namedArguments[#canPublish] as bool Function()?,
          );
          published.add(publish);
          final answer = relayAnswer;
          if (answer != null) return answer(publish);
          // As the relay pool does: a frame goes out only while its gate
          // allows it.
          return (publish.canPublish?.call() ?? true)
              ? PublishSuccess(event: publish.event)
              : const PublishFailed();
        });
      }

      void stubMessageService() {
        when(
          () => messageService.preSendRefusal(any()),
        ).thenAnswer((_) async => sendPolicyRefusal);
        when(
          () => messageService.canSendTo(any()),
        ).thenAnswer((_) async => true);
      }

      DmRepository repository({
        bool withAlerts = false,
        bool withSwitch = true,
        bool withDeviceMonotonicClock = false,
        NostrSigner? withSigner,
        Set<String> allowlist = const {_divineRelay},
        List<String> lookupRelays = const [],
      }) {
        stubClient();
        stubMessageService();
        final messagesDao = _CountingMessagesDao(db, () async {
          storedReads++;
          final held = storedReadHeld;
          if (held == null) return;
          if (!storedReadReached.isCompleted) storedReadReached.complete();
          await held.future;
        });
        final conversationsDao = ConversationsDao(db);
        final outgoingDao = OutgoingDmsDao(db);
        final repo = DmRepository(
          nostrClient: client,
          messageService: messageService,
          directMessagesDao: messagesDao,
          conversationsDao: conversationsDao,
          pendingGiftWrapsDao: PendingGiftWrapsDao(db),
          processedGiftWrapsDao: ProcessedGiftWrapsDao(db),
          removedConversationsDao: RemovedConversationsDao(db),
          outgoingDmsDao: outgoingDao,
          // Counts who listens: a chat's eligibility is read by listening.
          watchWrapAudience: (_) => Rx.defer(() {
            audienceListens++;
            onAudienceListen?.call();
            return audience.stream;
          }, reusable: true),
          watchTypingActive: () => appActive.stream,
          isDmRecipientHidden: (_, recipient) =>
              recipient.toLowerCase() == _peer && hiddenFromDms,
          reactionsRepository: DmReactionsRepository(
            reactionsDao: DmReactionsDao(db),
            conversationsDao: conversationsDao,
            directMessagesDao: messagesDao,
            userPubkey: _owner,
          ),
          syncState: DmSyncState(prefs),
          userPubkey: _owner,
          signer: withSigner ?? signer,
          typingPolicy: DmTypingPolicy(
            sharesTyping: (owner) => owner == _owner && sharesTyping,
            isOfficialAccount: officials.contains,
            isRestricted: () => restricted,
          ),
          isTypingSendEnabled: withSwitch ? () => sendEnabled : null,
          typingRelayAllowlist: allowlist,
          dmInboxLookupRelays: lookupRelays,
          typingNow: () => now,
          typingMonotonicClock: withDeviceMonotonicClock
              ? null
              : () => monotonic,
          pushTickets: withAlerts
              ? DmPushTickets(
                  notifyUrl: _notifyUrl,
                  dao: db.dmPushTicketsDao,
                  conversationsDao: conversationsDao,
                  outgoingDmsDao: outgoingDao,
                  hiddenPeers: (_) => const {},
                  mayIssue: (_) async => true,
                )
              : null,
          notifyRequestsDao: withAlerts ? db.dmNotifyRequestsDao : null,
          notify: withAlerts
              ? DmNotifyConfig(
                  client: notifyClient,
                  url: _notifyUrl,
                  relayUrl: _divineRelay,
                  status: () => DmNotifyStatus.enabled,
                )
              : null,
        );
        addTearDown(repo.stopListening);
        return repo;
      }

      /// Stores the person's newest message in the chat, carrying [tags].
      Future<void> peerWrites({List<List<String>>? tags}) =>
          DirectMessagesDao(db).insertMessage(
            id: 'peer-message',
            conversationId: DmRepository.computeConversationId([
              _owner,
              _peer,
            ]),
            senderPubkey: _peer,
            content: 'hi',
            createdAt: _seconds(_start) - 60,
            giftWrapId: 'peer-wrap',
            tagsJson: jsonEncode(tags ?? _markerTags),
            ownerPubkey: _owner,
          );

      /// Starts capturing log lines for this test.
      Future<void> captureLogs() async {
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
      }

      /// The lines logged since [captureLogs], with any error text.
      List<String> loggedLines() => [
        for (final entry in LogCaptureService().getRecentLogs())
          '${entry.message} ${entry.error ?? ''}',
      ];

      Future<DmTypingSendOutcome> signal(
        DmRepository repo, {
        String? peer,
      }) => repo.sendTypingSignal(peerPubkey: peer ?? _peer);

      /// Makes the next 1:1 text message dated [createdAt]: the recipient's
      /// relay accepts it once [whileSending] is done, and the sender's own
      /// copy that follows takes until [whileOwnCopy] is done.
      void stubMessageAt(
        int createdAt, {
        Future<void> Function()? whileSending,
        Future<void> Function()? whileOwnCopy,
      }) {
        when(
          () => messageService.buildRumor(
            recipientPubkey: any(named: 'recipientPubkey'),
            content: any(named: 'content'),
            eventKind: any(named: 'eventKind'),
            additionalTags: any(named: 'additionalTags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer(
          (call) => Event(
            _owner,
            EventKind.privateDirectMessage,
            [
              ['p', _peer],
              ...call.namedArguments[#additionalTags] as List<List<String>>,
            ],
            call.namedArguments[#content] as String,
            createdAt: createdAt,
          ),
        );
        when(
          () => messageService.sendRumor(
            rumorEvent: any(named: 'rumorEvent'),
            recipientPubkey: any(named: 'recipientPubkey'),
            targetRelays: any(named: 'targetRelays'),
            selfWrapTargetRelays: any(named: 'selfWrapTargetRelays'),
            awaitRecipientOk: any(named: 'awaitRecipientOk'),
            selfWrapOnSoftUnconfirmed: any(named: 'selfWrapOnSoftUnconfirmed'),
            recipientWrapBuildTimeout: any(named: 'recipientWrapBuildTimeout'),
            selfWrapBuildTimeout: any(named: 'selfWrapBuildTimeout'),
            onSelfWrapDue: any(named: 'onSelfWrapDue'),
            recipientWrap: any(named: 'recipientWrap'),
            publishRefusal: any(named: 'publishRefusal'),
            sessionRefusal: any(named: 'sessionRefusal'),
            grantRefusal: any(named: 'grantRefusal'),
            onRecipientAccepted: any(named: 'onRecipientAccepted'),
            canNotify: any(named: 'canNotify'),
            recipientNotify: any(named: 'recipientNotify'),
            recipientWrapNotifyRequest: any(
              named: 'recipientWrapNotifyRequest',
            ),
            notifyRelayUrl: any(named: 'notifyRelayUrl'),
            onRecipientNotify: any(named: 'onRecipientNotify'),
          ),
        ).thenAnswer((call) async {
          await whileSending?.call();
          (call.namedArguments[#onRecipientAccepted] as void Function()?)
              ?.call();
          await whileOwnCopy?.call();
          return NIP17SendResult.success(
            rumorEventId: (call.namedArguments[#rumorEvent] as Event).id,
            messageEventId: 'e' * 64,
            recipientPubkey: _peer,
          );
        });
      }

      /// Sends a 1:1 text message dated [createdAt], as [stubMessageAt] makes
      /// it go out.
      Future<void> sendMessageAt(
        DmRepository repo,
        int createdAt, {
        Future<void> Function()? whileSending,
        Future<void> Function()? whileOwnCopy,
        bool expectSent = true,
      }) async {
        stubMessageAt(
          createdAt,
          whileSending: whileSending,
          whileOwnCopy: whileOwnCopy,
        );
        final result = await repo.sendMessage(
          recipientPubkey: _peer,
          content: 'see you',
        );
        if (expectSent) {
          expect(result.success, isTrue, reason: 'a relay took the message');
        }
      }

      /// Sends a 1:1 file message dated [createdAt], as [stubMessageAt] makes a
      /// text message go out.
      Future<void> sendFileAt(
        DmRepository repo,
        int createdAt, {
        Future<void> Function()? whileSending,
        Future<void> Function()? whileOwnCopy,
        bool expectSent = true,
      }) async {
        when(
          () => messageService.sendPrivateMessage(
            recipientPubkey: any(named: 'recipientPubkey'),
            content: any(named: 'content'),
            eventKind: any(named: 'eventKind'),
            additionalTags: any(named: 'additionalTags'),
            createdAt: any(named: 'createdAt'),
            targetRelays: any(named: 'targetRelays'),
            selfWrapTargetRelays: any(named: 'selfWrapTargetRelays'),
            awaitRecipientOk: any(named: 'awaitRecipientOk'),
            selfWrapOnSoftUnconfirmed: any(named: 'selfWrapOnSoftUnconfirmed'),
            publishRefusal: any(named: 'publishRefusal'),
            sessionRefusal: any(named: 'sessionRefusal'),
            grantRefusal: any(named: 'grantRefusal'),
            onRecipientAccepted: any(named: 'onRecipientAccepted'),
            canNotify: any(named: 'canNotify'),
            recipientNotify: any(named: 'recipientNotify'),
            notifyRelayUrl: any(named: 'notifyRelayUrl'),
            onRecipientNotify: any(named: 'onRecipientNotify'),
          ),
        ).thenAnswer((call) async {
          await whileSending?.call();
          (call.namedArguments[#onRecipientAccepted] as void Function()?)
              ?.call();
          await whileOwnCopy?.call();
          return NIP17SendResult.success(
            rumorEventId: 'f' * 64,
            messageEventId: 'e' * 64,
            recipientPubkey: _peer,
          );
        });
        final result = await repo.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: 'https://media.example/clip',
          fileMetadata: const DmFileMetadata(
            fileType: 'video/mp4',
            encryptionAlgorithm: 'aes-gcm',
            decryptionKey: 'key',
            decryptionNonce: 'nonce',
            fileHash: 'hash',
          ),
          createdAt: createdAt,
        );
        if (expectSent) {
          expect(result.success, isTrue, reason: 'a relay took the file');
        }
      }

      group('sending', () {
        test("publishes one kind-21059 wrap to the person's allowlisted "
            'inbox relay only', () async {
          await peerWrites();
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.sent);

          final publish = published.single;
          expect(publish.relays, equals([_divineRelay]));
          expect(publish.event.kind, EventKind.ephemeralGiftWrap);
          expect(publish.event.createdAt, _seconds(now));
          expect(
            publish.event.tags,
            equals([
              ['p', _peer],
            ]),
          );
          final rumor = await _openAsPeer(publish.event);
          expect(rumor['kind'], dmTypingRumorKind);
          expect(rumor['pubkey'], _owner);
          expect(rumor['content'], isEmpty);
          expect(
            rumor['tags'],
            equals([
              ['p', _peer],
            ]),
          );
          expect(rumor['created_at'], _seconds(now));
        });

        test('sends while the newest own message is 59 seconds ahead, dated '
            'a second after it', () async {
          await peerWrites();
          final repo = repository();
          final at = _seconds(now);
          await sendMessageAt(repo, at + 59);

          expect(await signal(repo), DmTypingSendOutcome.sent);

          final rumor = await _openAsPeer(published.single.event);
          expect(rumor['created_at'], at + 60);
        });

        test('addresses the wrap to the person in lower case', () async {
          await peerWrites();
          final repo = repository();

          expect(
            await signal(repo, peer: _peer.toUpperCase()),
            DmTypingSendOutcome.sent,
          );

          expect(
            published.single.event.tags,
            equals([
              ['p', _peer],
            ]),
          );
        });

        test('publishes nothing p-tagged to the account', () async {
          await peerWrites();
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.sent);

          expect(published, hasLength(1));
          for (final publish in published) {
            expect(
              publish.event.tags.where(
                (tag) => tag.length > 1 && tag[0] == 'p' && tag[1] == _owner,
              ),
              isEmpty,
            );
          }
          verifyNever(
            () => client.publishEventAwaitOk(
              any(),
              targetRelays: any(named: 'targetRelays'),
              timeout: any(named: 'timeout'),
              diagnosticTag: any(named: 'diagnosticTag'),
              canPublish: any(named: 'canPublish'),
            ),
          );
        });

        test('writes no outgoing row, ledger row or pending wrap', () async {
          await peerWrites();
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.sent);

          final rows = await db.customSelect('''
SELECT (SELECT COUNT(*) FROM outgoing_dms)
  + (SELECT COUNT(*) FROM processed_gift_wraps)
  + (SELECT COUNT(*) FROM pending_gift_wraps) AS written,
  (SELECT COUNT(*) FROM direct_messages) AS messages
''').getSingle();
          expect(rows.read<int>('written'), 0);
          expect(rows.read<int>('messages'), 1, reason: 'their message only');
        });

        test('asks for no alert', () async {
          await peerWrites();
          await db.dmPushTicketsDao.store(
            ownerPubkey: _owner,
            peerPubkey: _peer,
            direction: DmPushTicketDirection.received,
            ticket: '7' * 64,
            updatedAt: _seconds(_start) - 60,
            notifyUrl: _notifyUrl.toString(),
          );
          final repo = repository(withAlerts: true);

          expect(await signal(repo), DmTypingSendOutcome.sent);
          await pumpEventQueue();

          expect(notifyClient.requests, isEmpty);
          final rows = await db
              .customSelect('SELECT COUNT(*) AS c FROM dm_notify_requests')
              .getSingle();
          expect(rows.read<int>('c'), 0);
        });

        test('logs no public key or wrap id', () async {
          await peerWrites();
          final repo = repository();
          await captureLogs();

          expect(await signal(repo), DmTypingSendOutcome.sent);

          final wrap = published.single.event;
          final logged = loggedLines();
          for (final secret in [_owner, _peer, wrap.id, wrap.pubkey]) {
            expect(logged.where((line) => line.contains(secret)), isEmpty);
          }
        });

        test('logs nothing naming the person when their inbox cannot be '
            'read', () async {
          await peerWrites();
          peerInbox = null;
          peerInboxUnreadable = true;
          final repo = repository();
          await captureLogs();

          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);

          expect(inboxLookups, 1, reason: 'their inbox was asked for');
          expect(loggedLines().where((line) => line.contains(_peer)), isEmpty);
        });

        test('logs nothing naming the person when their inbox lists only '
            'relays this device refuses', () async {
          await peerWrites();
          peerInbox = ['wss://192.168.1.20', 'ws://localhost:9999'];
          final repo = repository();
          await captureLogs();

          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);

          expect(inboxLookups, 1, reason: 'their inbox was asked for');
          expect(loggedLines().where((line) => line.contains(_peer)), isEmpty);
        });

        test('logs nothing naming the person when their inbox lookup '
            'fails', () async {
          await peerWrites();
          // The error names them, as a relay layer's error can.
          peerInboxError = StateError('relay pool closed reading $_peer');
          final repo = repository();
          await captureLogs();

          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);

          final logged = loggedLines();
          expect(
            logged.where((line) => line.contains('StateError')),
            isNotEmpty,
            reason: 'the failure is still logged',
          );
          expect(logged.where((line) => line.contains(_peer)), isEmpty);
        });

        test('logs nothing naming the person when a relay answers for '
            'someone else', () async {
          await peerWrites();
          peerInboxOffFilter = true;
          final repo = repository();
          await captureLogs();

          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);

          expect(inboxLookups, 1, reason: 'their inbox was asked for');
          expect(loggedLines().where((line) => line.contains(_peer)), isEmpty);
        });

        test('logs nothing naming the person when their inbox lookup runs '
            'out of time', () async {
          await peerWrites();
          final budget = DmRepository.inboxResolutionBudget;
          addTearDown(() => DmRepository.inboxResolutionBudget = budget);
          DmRepository.inboxResolutionBudget = const Duration(milliseconds: 20);
          firstLookupHeld = Completer<void>();
          final repo = repository();
          await captureLogs();

          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);

          expect(firstLookupReached.isCompleted, isTrue);
          expect(loggedLines().where((line) => line.contains(_peer)), isEmpty);
        });

        test(
          'asks only the allowlisted relay when finding the inbox',
          () async {
            await peerWrites();
            final repo = repository(lookupRelays: const [_indexerRelay]);

            expect(await signal(repo), DmTypingSendOutcome.sent);
            expect(peerLookupRoutes, hasLength(1));
            expect(peerLookupRoutes.single.targets, [_divineRelay]);
            expect(peerLookupRoutes.single.types, [RelayType.temp]);
          },
        );

        test(
          'does not follow the peer’s write relays when no inbox is found',
          () async {
            await peerWrites();
            peerAdvertisesWriteRelay = true;
            final repo = repository(lookupRelays: const [_indexerRelay]);

            expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);
            expect(peerLookupRoutes, hasLength(1));
            expect(peerLookupRoutes.single.targets, [_divineRelay]);
            expect(peerLookupRoutes.single.types, [RelayType.temp]);
            expect(published, isEmpty);
          },
        );

        test(
          'leaves the DM send lookup logging an inbox it cannot read',
          () async {
            peerInbox = null;
            peerInboxUnreadable = true;
            final repo = repository();
            await captureLogs();

            final inbox = await repo.resolveDmInboxRelaysDetailed(_peer);

            expect(inbox.state, DmInboxResolution.unreadable);
            expect(
              loggedLines().where((line) => line.contains(_peer)),
              isNotEmpty,
            );
          },
        );

        test('sends to an allowlisted relay on a local host that the person '
            'lists', () async {
          await peerWrites();
          peerInbox = [_localRelay];
          final repo = repository(allowlist: const {_localRelay});

          expect(await signal(repo), DmTypingSendOutcome.sent);

          expect(published.single.relays, equals([_localRelay]));
        });

        test('leaves the DM send lookup refusing that local relay', () async {
          peerInbox = [_localRelay];
          final repo = repository(allowlist: const {_localRelay});

          final inbox = await repo.resolveDmInboxRelaysDetailed(_peer);

          expect(inbox.state, DmInboxResolution.unreadable);
          expect(inbox.relays, isNull);
        });

        test('never dials a local or private relay the person lists that is '
            'not allowlisted', () async {
          await peerWrites();
          peerInbox = [
            'ws://127.0.0.1:9999',
            _localRelay,
            'wss://192.168.1.20',
          ];
          final repo = repository(allowlist: const {_localRelay});

          expect(await signal(repo), DmTypingSendOutcome.sent);

          expect(published.single.relays, equals([_localRelay]));
        });
      });

      group('sends nothing', () {
        Future<void> expectNothingSent(
          DmTypingSendOutcome expected, {
          String? peer,
        }) async {
          final repo = repository();

          expect(await signal(repo, peer: peer), expected);

          expect(published, isEmpty);
        }

        test('while sending typing is switched off, before asking the '
            'signer anything', () async {
          await peerWrites();
          sendEnabled = false;
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.sendDisabled);

          expect(published, isEmpty);
          expect(signer.encrypts, 0);
          expect(signer.signs, 0);
          expect(inboxLookups, 0);
          // Nothing was spent: switched on, the same moment sends at once.
          sendEnabled = true;
          expect(await signal(repo), DmTypingSendOutcome.sent);
        });

        test('unless the app supplies the switch', () async {
          await peerWrites();
          final repo = repository(withSwitch: false);

          expect(await signal(repo), DmTypingSendOutcome.sendDisabled);

          expect(published, isEmpty);
          expect(signer.encrypts, 0);
          expect(inboxLookups, 0);
        });

        test('while typing is not shared, without watching the chat', () async {
          await peerWrites();
          sharesTyping = false;
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.notEligible);

          expect(published, isEmpty);
          expect(audienceListens, 0, reason: 'nothing was listened to');
          // Shared, the same keystroke watches the chat and signals.
          sharesTyping = true;
          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(audienceListens, 1);
        });

        test('from a restricted account, without watching the chat', () async {
          await peerWrites();
          restricted = true;
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.notEligible);

          expect(published, isEmpty);
          expect(audienceListens, 0, reason: 'nothing was listened to');
          restricted = false;
          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(audienceListens, 1);
        });

        test('in a message request', () async {
          await peerWrites();
          audience.add(_audience());
          await expectNothingSent(DmTypingSendOutcome.notEligible);
        });

        test('to a person hidden from DMs', () async {
          await peerWrites();
          audience.add(_audience(followed: {_peer}, hidden: {_peer}));
          await expectNothingSent(DmTypingSendOutcome.notEligible);
        });

        test('while who is hidden is not known yet', () async {
          await peerWrites();
          audience.add(null);
          await expectNothingSent(DmTypingSendOutcome.notEligible);
        });

        test('to an official account', () async {
          await peerWrites();
          officials = {_peer};
          await expectNothingSent(DmTypingSendOutcome.notEligible);
        });

        test('to the account itself', () async {
          await peerWrites();
          await expectNothingSent(
            DmTypingSendOutcome.notEligible,
            peer: _owner,
          );
        });

        test('when their newest message has no marker', () async {
          await peerWrites(
            tags: [
              ['p', _owner],
            ],
          );
          await expectNothingSent(DmTypingSendOutcome.peerDoesNotShare);
        });

        test('when their newest message has two signals tags', () async {
          await peerWrites(
            tags: [
              ..._markerTags,
              ['signals', 'typing'],
            ],
          );
          await expectNothingSent(DmTypingSendOutcome.peerDoesNotShare);
        });

        test('when their signals tag lists nine values', () async {
          await peerWrites(
            tags: [
              ['p', _owner],
              ['signals', 'typing', 'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
            ],
          );
          await expectNothingSent(DmTypingSendOutcome.peerDoesNotShare);
        });

        test('when they advertise no inbox', () async {
          await peerWrites();
          peerInbox = null;
          await expectNothingSent(DmTypingSendOutcome.noQualifyingRelay);
        });

        test('when their inbox cannot be read', () async {
          await peerWrites();
          peerInbox = null;
          peerInboxUnreadable = true;
          await expectNothingSent(DmTypingSendOutcome.noQualifyingRelay);
        });

        test('when none of their inbox relays is on the allowlist', () async {
          await peerWrites();
          peerInbox = [_otherRelay];
          await expectNothingSent(DmTypingSendOutcome.noQualifyingRelay);
        });

        test("when this build's relay lock refuses the allowlisted relay, "
            'rather than falling back to the pool', () async {
          await peerWrites();
          lockedOut = {_divineRelay};
          await expectNothingSent(DmTypingSendOutcome.noQualifyingRelay);
          expect(peerLookupRoutes, isEmpty);
        });

        test('when the send policy refuses them, before asking the '
            'signer anything', () async {
          await peerWrites();
          sendPolicyRefusal = const NIP17SendResult.blocked(
            'blocked: recipient not permitted by send policy',
          );
          await expectNothingSent(DmTypingSendOutcome.refused);
          expect(signer.encrypts, 0);
        });

        test('when the send policy check fails, logging only the error '
            'type', () async {
          await peerWrites();
          final repo = repository();
          // The error names them, as a policy lookup's error can.
          when(
            () => messageService.preSendRefusal(any()),
          ).thenThrow(StateError('policy unavailable for $_peer'));
          await captureLogs();

          expect(await signal(repo), DmTypingSendOutcome.refused);

          expect(published, isEmpty);
          expect(signer.encrypts, 0);
          final logged = loggedLines();
          expect(
            logged.where((line) => line.contains('StateError')),
            isNotEmpty,
            reason: 'the failure is still logged',
          );
          expect(logged.where((line) => line.contains(_peer)), isEmpty);
        });

        test('to a person hidden from DMs, before asking the send policy or '
            'the signer anything', () async {
          await peerWrites();
          hiddenFromDms = true;
          await expectNothingSent(DmTypingSendOutcome.refused);
          verifyNever(() => messageService.preSendRefusal(any()));
          expect(signer.encrypts, 0);
        });

        test(
          'when they are hidden from DMs while the signal is sealed',
          () async {
            await peerWrites();
            signer.whileSealing = () => hiddenFromDms = true;
            await expectNothingSent(DmTypingSendOutcome.refused);
            expect(signer.encrypts, 1, reason: 'it was sealed, then held back');
          },
        );

        test('while the newest own message is more than 59 seconds '
            'ahead', () async {
          await peerWrites();
          final repo = repository();
          final at = _seconds(now);
          await sendMessageAt(repo, at + 60);

          expect(await signal(repo), DmTypingSendOutcome.ownMessageInFuture);
          expect(published, isEmpty);

          // One second on, that message is 59 seconds ahead. The signal goes
          // out at once: the refusal took no 30-second slot.
          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.sent);
          final rumor = await _openAsPeer(published.single.event);
          expect(rumor['created_at'], at + 61);
        });
      });

      group('timing', () {
        test('sends at most one signal per 30 seconds', () async {
          await peerWrites();
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.sent);
          now = now.add(const Duration(seconds: 29));
          expect(await signal(repo), DmTypingSendOutcome.throttled);
          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.sent);

          expect(published, hasLength(2));
        });

        test(
          'spaces writes by 30 seconds even when the first is delayed',
          () async {
            await peerWrites();
            final repo = repository();
            relayAnswer = (publish) {
              now = now.add(const Duration(seconds: 20));
              expect(publish.canPublish!(), isTrue);
              return PublishSuccess(event: publish.event);
            };

            expect(await signal(repo), DmTypingSendOutcome.sent);
            relayAnswer = null;
            now = _start.add(const Duration(seconds: 30));
            expect(await signal(repo), DmTypingSendOutcome.throttled);
            now = _start.add(const Duration(seconds: 50));
            expect(await signal(repo), DmTypingSendOutcome.sent);
            expect(published, hasLength(2));
          },
        );

        test('a sent message lets the next keystroke signal at once, dated '
            'after it', () async {
          await peerWrites();
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.sent);
          now = now.add(const Duration(seconds: 5));
          final at = _seconds(now);

          await sendMessageAt(repo, at);

          expect(await signal(repo), DmTypingSendOutcome.sent);
          final rumor = await _openAsPeer(published.last.event);
          expect(rumor['created_at'], at + 1);
        });

        test('a sent file message lets the next keystroke signal at once, '
            'dated after it', () async {
          await peerWrites();
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.sent);
          now = now.add(const Duration(seconds: 5));
          final at = _seconds(now);

          await sendFileAt(repo, at);

          expect(await signal(repo), DmTypingSendOutcome.sent);
          final rumor = await _openAsPeer(published.last.event);
          expect(rumor['created_at'], at + 1);
        });

        test('a signal raised before a message is not sent after it', () async {
          await peerWrites();
          final held = firstLookupHeld = Completer<void>();
          final repo = repository();
          final raised = signal(repo);
          // The keystroke's signal is still looking up their inbox.
          await firstLookupReached.future;

          await sendMessageAt(repo, _seconds(now));
          held.complete();

          expect(await raised, DmTypingSendOutcome.dropped);
          expect(published, isEmpty);
          // It took no slot either: the keystroke after the message signals.
          expect(await signal(repo), DmTypingSendOutcome.sent);
        });

        group('a message going out', () {
          late Completer<void> messageReached;
          late Completer<void> finishMessage;
          Future<Object?>? sending;

          setUp(() {
            messageReached = Completer<void>();
            finishMessage = Completer<void>();
            sending = null;
          });

          /// The relay publish of the message waits for [finishMessage].
          Future<void> publishUntilFinished() async {
            messageReached.complete();
            await finishMessage.future;
          }

          /// Starts a message with [send] and waits until it is going out.
          Future<void> startMessage(Future<Object?> Function() send) async {
            sending = send();
            // Runs before the repository stops, which would end the send.
            addTearDown(() async {
              if (!finishMessage.isCompleted) finishMessage.complete();
              await sending;
            });
            await messageReached.future;
          }

          /// Raises a signal that waits in its seal, starts a message with
          /// [send] and, once that message is going out, lets the seal finish.
          Future<DmTypingSendOutcome> sealWhileMessageGoesOut(
            DmRepository repo,
            Future<Object?> Function() send,
          ) async {
            final gate = signer.sealGate = Completer<void>();
            final raised = signal(repo);
            await signer.sealReached.future;
            await startMessage(send);
            gate.complete();
            return raised;
          }

          /// Queues a 1:1 message of [kind] to the person, dated [at].
          Future<String> enqueueOfKind(int kind, int at) async {
            final rumor = Event(
              _owner,
              kind,
              [
                ['p', _peer],
              ],
              'queued',
              createdAt: at,
            );
            await OutgoingDmsDao(db).enqueue(
              OutgoingDm(
                id: rumor.id,
                conversationId: DmRepository.computeConversationId([
                  _owner,
                  _peer,
                ]),
                recipientPubkey: _peer,
                content: 'queued',
                createdAt: at,
                rumorEventJson: jsonEncode(rumor.toJson()),
                messageKind: kind,
                recipientWrapStatus: OutgoingWrapStatus.pending,
                selfWrapStatus: OutgoingWrapStatus.pending,
                queuedAt: _start,
                ownerPubkey: _owner,
              ),
            );
            return rumor.id;
          }

          /// Retries the queued message [rumorId], whose publish waits.
          Future<NIP17SendResult> recoverWhilePublishing(
            DmRepository repo,
            String rumorId,
            int at,
          ) {
            stubMessageAt(at, whileSending: publishUntilFinished);
            return repo.recoverFullSend(rumorId: rumorId);
          }

          Future<NIP17SendResult> enqueueAndRecover(
            DmRepository repo,
            int at,
          ) async {
            stubMessageAt(at, whileSending: publishUntilFinished);
            final queued = await repo.enqueueSend(
              recipientPubkey: _peer,
              content: 'see you',
            );
            return repo.recoverFullSend(rumorId: queued.queuedRumorId!);
          }

          test('drops a signal being sealed when a message starts going '
              'out, before its own copy is published', () async {
            await peerWrites();
            final repo = repository();

            final outcome = await sealWhileMessageGoesOut(
              repo,
              () => sendMessageAt(
                repo,
                _seconds(now),
                whileSending: publishUntilFinished,
              ),
            );

            expect(outcome, DmTypingSendOutcome.dropped);
            expect(published, isEmpty);
          });

          test('drops a signal being sealed when a file message starts going '
              'out, before its own copy is published', () async {
            await peerWrites();
            final repo = repository();

            final outcome = await sealWhileMessageGoesOut(
              repo,
              () => sendFileAt(
                repo,
                _seconds(now),
                whileSending: publishUntilFinished,
              ),
            );

            expect(outcome, DmTypingSendOutcome.dropped);
            expect(published, isEmpty);
          });

          test('drops a signal being sealed when the retry sweep starts a '
              'message', () async {
            await peerWrites();
            final repo = repository();

            final outcome = await sealWhileMessageGoesOut(
              repo,
              () => enqueueAndRecover(repo, _seconds(now)),
            );

            expect(outcome, DmTypingSendOutcome.dropped);
            expect(published, isEmpty);
          });

          test('keeps a signal still looking up their inbox from being '
              'replaced while the message goes out', () async {
            await peerWrites();
            final held = firstLookupHeld = Completer<void>();
            final repo = repository();
            final raised = signal(repo);
            // It has not taken the slot yet.
            await firstLookupReached.future;

            await startMessage(
              () => sendMessageAt(
                repo,
                _seconds(now),
                whileSending: publishUntilFinished,
              ),
            );

            expect(await signal(repo), DmTypingSendOutcome.throttled);
            held.complete();
            expect(await raised, DmTypingSendOutcome.dropped);
          });

          test('keeps the slot of the dropped signal until a relay accepts '
              'the message', () async {
            await peerWrites();
            final repo = repository();
            await sealWhileMessageGoesOut(
              repo,
              () => sendMessageAt(
                repo,
                _seconds(now),
                whileSending: publishUntilFinished,
              ),
            );

            expect(await signal(repo), DmTypingSendOutcome.throttled);
          });

          test('lets the next keystroke signal at once, dated after the '
              'message, once a relay accepts it', () async {
            await peerWrites();
            final repo = repository();
            final at = _seconds(now);
            await sealWhileMessageGoesOut(
              repo,
              () => sendMessageAt(repo, at, whileSending: publishUntilFinished),
            );

            finishMessage.complete();
            await sending;

            expect(await signal(repo), DmTypingSendOutcome.sent);
            expect(published, hasLength(1), reason: 'the keystroke only');
            final rumor = await _openAsPeer(published.single.event);
            expect(rumor['created_at'], at + 1);
          });

          test('drops a signal being sealed when the retry sweep starts a '
              'file message', () async {
            await peerWrites();
            final repo = repository();
            final id = await enqueueOfKind(
              EventKind.fileMessage,
              _seconds(now),
            );

            final outcome = await sealWhileMessageGoesOut(
              repo,
              () => recoverWhilePublishing(repo, id, _seconds(now)),
            );

            expect(outcome, DmTypingSendOutcome.dropped);
            expect(published, isEmpty);
          });

          test('does not drop a signal being sealed when the retry sweep '
              'starts a message of another kind', () async {
            await peerWrites();
            final repo = repository();
            final id = await enqueueOfKind(EventKind.reaction, _seconds(now));

            final outcome = await sealWhileMessageGoesOut(
              repo,
              () => recoverWhilePublishing(repo, id, _seconds(now)),
            );

            expect(outcome, DmTypingSendOutcome.sent);
          });

          test('refuses the socket write of a signal once a message starts '
              'going out', () async {
            await peerWrites();
            final repo = repository();
            bool? writable;
            relayAnswer = (publish) async {
              await startMessage(
                () => sendMessageAt(
                  repo,
                  _seconds(now),
                  whileSending: publishUntilFinished,
                ),
              );
              writable = publish.canPublish!();
              return const PublishFailed();
            };

            expect(await signal(repo), DmTypingSendOutcome.dropped);

            expect(writable, isFalse);
          });

          test('spaces the next signal from the write when a message starts '
              'while the relay confirms it, until a relay accepts the '
              'message', () async {
            await peerWrites();
            final repo = repository();
            bool? writable;
            relayAnswer = (publish) async {
              writable = publish.canPublish!();
              now = now.add(const Duration(seconds: 29));
              await startMessage(
                () => sendMessageAt(
                  repo,
                  _seconds(now),
                  whileSending: publishUntilFinished,
                ),
              );
              return PublishSuccess(event: publish.event);
            };

            expect(await signal(repo), DmTypingSendOutcome.sent);
            relayAnswer = null;
            expect(writable, isTrue, reason: 'written before the message');

            // 31 s after the signal began, 2 s after its write.
            now = now.add(const Duration(seconds: 2));
            expect(await signal(repo), DmTypingSendOutcome.throttled);

            finishMessage.complete();
            await sending;
            expect(await signal(repo), DmTypingSendOutcome.sent);
          });

          test('does not take the slot again when a relay accepts a message '
              'while it confirms the write', () async {
            await peerWrites();
            final repo = repository();
            relayAnswer = (publish) async {
              await startMessage(
                () => sendMessageAt(
                  repo,
                  _seconds(now),
                  whileSending: publishUntilFinished,
                ),
              );
              finishMessage.complete();
              await sending;
              return PublishSuccess(event: publish.event);
            };

            expect(await signal(repo), DmTypingSendOutcome.sent);
            relayAnswer = null;

            expect(await signal(repo), DmTypingSendOutcome.sent);
          });

          test('does not drop a signal being sealed when the retry sweep '
              'starts a group message', () async {
            await peerWrites();
            final repo = repository();
            final at = _seconds(now);
            final rumor = Event(
              _owner,
              EventKind.privateDirectMessage,
              [
                ['p', _peer],
                ['p', _other],
              ],
              'hi all',
              createdAt: at,
            );
            await OutgoingDmsDao(db).enqueue(
              OutgoingDm(
                id: rumor.id,
                conversationId: DmRepository.computeConversationId([
                  _owner,
                  _peer,
                  _other,
                ]),
                recipientPubkey: _peer,
                content: 'hi all',
                createdAt: at,
                rumorEventJson: jsonEncode(rumor.toJson()),
                recipientWrapStatus: OutgoingWrapStatus.pending,
                selfWrapStatus: OutgoingWrapStatus.pending,
                queuedAt: _start,
                ownerPubkey: _owner,
              ),
            );

            final outcome = await sealWhileMessageGoesOut(repo, () {
              stubMessageAt(at, whileSending: publishUntilFinished);
              return repo.recoverFullSend(rumorId: rumor.id);
            });

            expect(outcome, DmTypingSendOutcome.sent);
          });

          group("while the message's own copy publishes", () {
            late Completer<void> ownCopyReached;
            late Completer<void> finishOwnCopy;

            setUp(() {
              ownCopyReached = Completer<void>();
              finishOwnCopy = Completer<void>();
            });

            /// The recipient's relay has accepted the message; its own copy
            /// waits for [finishOwnCopy].
            Future<void> holdOwnCopy() async {
              ownCopyReached.complete();
              await finishOwnCopy.future;
            }

            /// Starts a message with [send] and waits until its own copy is
            /// publishing.
            Future<void> startMessageHoldingOwnCopy(
              Future<Object?> Function() send,
            ) async {
              sending = send();
              addTearDown(() async {
                if (!finishOwnCopy.isCompleted) finishOwnCopy.complete();
                await sending;
              });
              await ownCopyReached.future;
            }

            Future<Object?> textMessage(DmRepository repo, int at) =>
                sendMessageAt(repo, at, whileOwnCopy: holdOwnCopy);

            Future<Object?> fileMessage(DmRepository repo, int at) =>
                sendFileAt(repo, at, whileOwnCopy: holdOwnCopy);

            Future<Object?> retriedMessage(DmRepository repo, int at) async {
              stubMessageAt(at, whileOwnCopy: holdOwnCopy);
              final queued = await repo.enqueueSend(
                recipientPubkey: _peer,
                content: 'see you',
              );
              return repo.recoverFullSend(rumorId: queued.queuedRumorId!);
            }

            /// A signal took the slot, then [send] goes out and its own copy
            /// is publishing: the next keystroke signals, dated after it.
            Future<void> expectSlotFreedBy(
              Future<Object?> Function(DmRepository repo, int at) send,
            ) async {
              await peerWrites();
              final repo = repository();
              expect(await signal(repo), DmTypingSendOutcome.sent);
              now = now.add(const Duration(seconds: 5));
              final at = _seconds(now);

              await startMessageHoldingOwnCopy(() => send(repo, at));

              expect(await signal(repo), DmTypingSendOutcome.sent);
              final rumor = await _openAsPeer(published.last.event);
              expect(rumor['created_at'], at + 1);
            }

            test('frees the slot of an earlier signal once their relay '
                'accepts a message, dated after it', () async {
              await expectSlotFreedBy(textMessage);
            });

            test('frees the slot of an earlier signal once their relay '
                'accepts a file message, dated after it', () async {
              await expectSlotFreedBy(fileMessage);
            });

            test(
              'frees the slot of an earlier signal once their relay '
              'accepts a message the retry sweep sends, dated after it',
              () async {
                await expectSlotFreedBy(retriedMessage);
              },
            );

            test('dates a first signal after the message even before its '
                'own copy is published', () async {
              await peerWrites();
              final repo = repository();
              final at = _seconds(now);

              await startMessageHoldingOwnCopy(() => textMessage(repo, at));

              expect(await signal(repo), DmTypingSendOutcome.sent);
              final rumor = await _openAsPeer(published.single.event);
              expect(rumor['created_at'], at + 1);
            });

            test('does not drop a signal raised while the own copy '
                'publishes once the message is done', () async {
              await peerWrites();
              final repo = repository();
              final at = _seconds(now);
              await startMessageHoldingOwnCopy(() => textMessage(repo, at));
              final gate = signer.sealGate = Completer<void>();
              final raised = signal(repo);
              await signer.sealReached.future;

              finishOwnCopy.complete();
              await sending;
              gate.complete();

              expect(await raised, DmTypingSendOutcome.sent);
              expect(published, hasLength(1));
            });

            test('does not drop a signal raised while the own copy of a file '
                'message publishes once it is done', () async {
              await peerWrites();
              final repo = repository();
              final at = _seconds(now);
              await startMessageHoldingOwnCopy(() => fileMessage(repo, at));
              final gate = signer.sealGate = Completer<void>();
              final raised = signal(repo);
              await signer.sealReached.future;

              finishOwnCopy.complete();
              await sending;
              gate.complete();

              expect(await raised, DmTypingSendOutcome.sent);
              expect(published, hasLength(1));
            });

            /// Ends the session this message belongs to and starts a new one
            /// for the same account, which sends its own signal.
            Future<void> startNewSessionWithSignal(DmRepository repo) async {
              repo
                ..setCredentials(
                  userPubkey: _other,
                  signer: LocalNostrSigner(_otherSecret),
                  messageService: messageService,
                )
                ..setCredentials(
                  userPubkey: _owner,
                  signer: signer,
                  messageService: messageService,
                );
              expect(await signal(repo), DmTypingSendOutcome.sent);
            }

            for (final (kind, send)
                in <
                  (
                    String,
                    Future<Object?> Function(DmRepository repo, int at),
                  )
                >[
                  (
                    'message',
                    (repo, at) => sendMessageAt(
                      repo,
                      at,
                      whileSending: () => startNewSessionWithSignal(repo),
                      expectSent: false,
                    ),
                  ),
                  (
                    'file message',
                    (repo, at) => sendFileAt(
                      repo,
                      at,
                      whileSending: () => startNewSessionWithSignal(repo),
                      expectSent: false,
                    ),
                  ),
                  (
                    'message the retry sweep sends',
                    (repo, at) async {
                      stubMessageAt(
                        at,
                        whileSending: () => startNewSessionWithSignal(repo),
                      );
                      final queued = await repo.enqueueSend(
                        recipientPubkey: _peer,
                        content: 'see you',
                      );
                      return repo.recoverFullSend(
                        rumorId: queued.queuedRumorId!,
                      );
                    },
                  ),
                ]) {
              test('leaves a newer session alone when a $kind belongs to an '
                  'older one', () async {
                await peerWrites();
                final repo = repository();

                await send(repo, _seconds(now));

                expect(await signal(repo), DmTypingSendOutcome.throttled);
              });
            }

            test('keeps the slot when the retry sweep sends a message of '
                'another kind', () async {
              await peerWrites();
              final repo = repository();
              expect(await signal(repo), DmTypingSendOutcome.sent);
              final id = await enqueueOfKind(EventKind.reaction, _seconds(now));
              stubMessageAt(_seconds(now), whileOwnCopy: holdOwnCopy);

              await startMessageHoldingOwnCopy(
                () => repo.recoverFullSend(rumorId: id),
              );

              expect(await signal(repo), DmTypingSendOutcome.throttled);
            });
          });
        });

        group('a superseded signal', () {
          test('does not keep the next keystroke from signalling at once '
              'after a relay accepts the message', () async {
            await peerWrites();
            final repo = repository();
            final gate = signer.sealGate = Completer<void>();
            final superseded = signal(repo);
            await signer.sealReached.future;
            final at = _seconds(now);
            await sendMessageAt(repo, at);
            // The next keystroke seals without waiting on the stuck seal.
            signer.sealGate = null;

            expect(await signal(repo), DmTypingSendOutcome.sent);
            gate.complete();

            expect(await superseded, DmTypingSendOutcome.dropped);
            expect(published, hasLength(1), reason: 'the keystroke only');
            final rumor = await _openAsPeer(published.single.event);
            expect(rumor['created_at'], at + 1);
          });

          test('does not release the signal that replaced it when it '
              'unwinds', () async {
            await peerWrites();
            final supersededLookup = firstLookupHeld = Completer<void>();
            // The message's own inbox lookup is the second.
            final replacementLookup = lookupHolds[3] = (
              reached: Completer<void>(),
              release: Completer<void>(),
            );
            final repo = repository();
            final superseded = signal(repo);
            await firstLookupReached.future;
            await sendMessageAt(repo, _seconds(now));
            final replacement = signal(repo);
            await Future.any([replacementLookup.reached.future, replacement]);
            expect(
              replacementLookup.reached.isCompleted,
              isTrue,
              reason: 'the keystroke starts a new signal at once',
            );

            supersededLookup.complete();
            expect(await superseded, DmTypingSendOutcome.dropped);

            expect(await signal(repo), DmTypingSendOutcome.throttled);
            replacementLookup.release.complete();
            expect(await replacement, DmTypingSendOutcome.sent);
            expect(published, hasLength(1), reason: 'the replacement only');
          });

          test('does not restart the slot of the signal that replaced it '
              'when its write is confirmed late', () async {
            await peerWrites();
            final repo = repository();
            final writing = Completer<void>();
            final confirmWrite = Completer<void>();
            relayAnswer = (publish) async {
              if (published.length == 1) {
                writing.complete();
                await confirmWrite.future;
              }
              return PublishSuccess(event: publish.event);
            };
            final superseded = signal(repo);
            await writing.future;
            await sendMessageAt(repo, _seconds(now));
            expect(await signal(repo), DmTypingSendOutcome.sent);

            now = now.add(const Duration(seconds: 10));
            confirmWrite.complete();
            expect(await superseded, DmTypingSendOutcome.sent);

            // 30 s after the replacement went out, 20 s after the late
            // confirmation.
            now = _start.add(const Duration(seconds: 30));
            expect(await signal(repo), DmTypingSendOutcome.sent);
            expect(published, hasLength(3));
          });

          test('does not lower the date the next signal follows when its '
              'write is confirmed late', () async {
            await peerWrites();
            final repo = repository();
            final writing = Completer<void>();
            final confirmWrite = Completer<void>();
            relayAnswer = (publish) async {
              if (published.length == 1) {
                writing.complete();
                await confirmWrite.future;
              }
              return PublishSuccess(event: publish.event);
            };
            final superseded = signal(repo);
            await writing.future;
            // The replacement is dated after a message 40 s ahead, well past
            // the superseded signal's own date.
            final at = _seconds(now) + 40;
            await sendMessageAt(repo, at);
            expect(await signal(repo), DmTypingSendOutcome.sent);
            confirmWrite.complete();
            expect(await superseded, DmTypingSendOutcome.sent);

            now = _start.add(const Duration(seconds: 30));
            expect(await signal(repo), DmTypingSendOutcome.sent);

            final dates = [
              for (final publish in published)
                (await _openAsPeer(publish.event))['created_at'],
            ];
            expect(dates, [_seconds(_start), at + 1, at + 2]);
          });

          test('does not replace a newer inbox lookup when its own lookup '
              'returns late', () async {
            await peerWrites();
            final staleLookup = firstLookupHeld = Completer<void>();
            final repo = repository();
            final superseded = signal(repo);
            await firstLookupReached.future;
            await sendMessageAt(repo, _seconds(now));
            now = now.add(const Duration(seconds: 5));
            expect(await signal(repo), DmTypingSendOutcome.sent);

            // The superseded lookup, asked first, now finds no inbox.
            peerInbox = null;
            staleLookup.complete();
            expect(
              await superseded,
              DmTypingSendOutcome.noQualifyingRelay,
            );

            now = _start.add(const Duration(seconds: 40));
            expect(await signal(repo), DmTypingSendOutcome.sent);
          });
        });

        for (final (stopped, stop) in <(String, void Function())>[
          ('sending typing is switched off', () => sendEnabled = false),
          ('typing stops being shared', () => sharesTyping = false),
          ('the account becomes restricted', () => restricted = true),
        ]) {
          test('publishes nothing when $stopped during the inbox '
              'lookup', () async {
            await peerWrites();
            final held = firstLookupHeld = Completer<void>();
            final repo = repository();
            final raised = signal(repo);
            // The chat was eligible when the keystroke's signal started.
            await firstLookupReached.future;

            stop();
            held.complete();

            expect(await raised, DmTypingSendOutcome.dropped);
            expect(published, isEmpty);
            expect(signer.encrypts, 0);
          });
        }

        test('sends one signal at a time to a person', () async {
          await peerWrites();
          final held = firstLookupHeld = Completer<void>();
          final repo = repository();
          final first = signal(repo);
          await firstLookupReached.future;

          expect(await signal(repo), DmTypingSendOutcome.throttled);
          held.complete();

          expect(await first, DmTypingSendOutcome.sent);
          expect(published, hasLength(1));
        });

        test(
          'drops a signal the signer has not sealed when its 30 s run out',
          () async {
            await peerWrites();
            final repo = repository();
            signer.encryptHeld = Completer<String?>();
            when(() => messageService.preSendRefusal(any())).thenAnswer((
              _,
            ) async {
              // Leaves the seal a tenth of a second of its 30.
              now = now.add(const Duration(seconds: 29, milliseconds: 900));
              return null;
            });

            expect(await signal(repo), DmTypingSendOutcome.dropped);
            expect(published, isEmpty);

            // Nothing still waits on that signer: once the slot is free, the
            // next keystroke signals.
            signer.encryptHeld = null;
            stubMessageService();
            now = now.add(const Duration(milliseconds: 100));
            expect(await signal(repo), DmTypingSendOutcome.sent);
          },
          timeout: const Timeout(Duration(seconds: 15)),
        );

        test('a signer failure spends the 30 s slot', () async {
          await peerWrites();
          final repo = repository();
          signer.refusesToSign = true;

          expect(await signal(repo), DmTypingSendOutcome.signerFailed);
          expect(published, isEmpty);

          signer.refusesToSign = false;
          now = now.add(const Duration(seconds: 29));
          expect(await signal(repo), DmTypingSendOutcome.throttled);
          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.sent);
        });

        test('a signer that throws spends the 30 s slot, logging only the '
            'error type', () async {
          await peerWrites();
          final repo = repository();
          // The error names them, as a signer's error can.
          signer.encryptError = StateError('signer offline sealing for $_peer');
          await captureLogs();

          expect(await signal(repo), DmTypingSendOutcome.signerFailed);
          expect(published, isEmpty);
          final logged = loggedLines();
          expect(
            logged.where((line) => line.contains('StateError')),
            isNotEmpty,
            reason: 'the failure is still logged',
          );
          expect(logged.where((line) => line.contains(_peer)), isEmpty);

          signer.encryptError = null;
          now = now.add(const Duration(seconds: 29));
          expect(await signal(repo), DmTypingSendOutcome.throttled);
        });

        test("a signer holding another account's key seals nothing", () async {
          await peerWrites();
          final other = _CountingSigner(_otherSecret);
          final repo = repository(withSigner: other);

          expect(await signal(repo), DmTypingSendOutcome.signerFailed);

          expect(other.encrypts, 0);
          expect(published, isEmpty);
        });

        test('a wrap no relay takes spends the 30 s slot', () async {
          await peerWrites();
          final repo = repository();
          relayAnswer = (_) => const PublishFailed();

          expect(await signal(repo), DmTypingSendOutcome.refused);
          expect(published, hasLength(1));

          relayAnswer = null;
          now = now.add(const Duration(seconds: 29));
          expect(await signal(repo), DmTypingSendOutcome.throttled);
          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.sent);
        });

        test('a clock set back restarts the 30 s, and the next signal is '
            'still dated after the last', () async {
          await peerWrites();
          final repo = repository();
          final first = _seconds(now);
          expect(await signal(repo), DmTypingSendOutcome.sent);

          now = now.subtract(const Duration(seconds: 40));
          expect(await signal(repo), DmTypingSendOutcome.throttled);
          now = now.add(const Duration(seconds: 30));
          expect(await signal(repo), DmTypingSendOutcome.sent);

          final rumor = await _openAsPeer(published.last.event);
          expect(rumor['created_at'], first + 1);
        });

        test('a clock set back still caches the fresh inbox lookup', () async {
          await peerWrites();
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(inboxLookups, 1);

          // 80 s before the stored lookup, which is not so far back that the
          // next signal would be dated too far ahead.
          now = _start.subtract(const Duration(seconds: 80));
          expect(await signal(repo), DmTypingSendOutcome.throttled);
          now = now.add(const Duration(seconds: 30));
          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(inboxLookups, 2, reason: 'the stored lookup is in the future');

          now = now.add(const Duration(seconds: 30));
          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(inboxLookups, 2, reason: 'the fresh lookup was kept');
        });

        test('drops a signal that could not be written within 30 s', () async {
          await peerWrites();
          final repo = repository();
          bool? writableAt30;
          bool? writableAt31;
          // The relay holds the frame, for a reconnect or an AUTH, and asks
          // the gate again when it can finally write it.
          relayAnswer = (publish) {
            now = now.add(const Duration(seconds: 30));
            writableAt30 = publish.canPublish!();
            now = now.add(const Duration(seconds: 1));
            writableAt31 = publish.canPublish!();
            return writableAt31!
                ? PublishSuccess(event: publish.event)
                : const PublishFailed();
          };

          expect(await signal(repo), DmTypingSendOutcome.dropped);

          expect(writableAt30, isTrue);
          expect(writableAt31, isFalse);
        });

        test(
          'times the 30 s by the device clock when none is given',
          () async {
            // Default wiring only: the real stopwatch barely advances here.
            await peerWrites();
            final repo = repository(withDeviceMonotonicClock: true);

            expect(await signal(repo), DmTypingSendOutcome.sent);
          },
        );

        group('a clock set back during the attempt', () {
          /// 31 s really pass while the clock is set back 40 s: by the clock
          /// the attempt has not even begun.
          void passThirtyOneSecondsWithClockSetBack() {
            monotonic = const Duration(seconds: 31);
            now = _start.subtract(const Duration(seconds: 40));
          }

          /// A message the account sent 59 s ahead of the clock makes the
          /// signal dated 60 s ahead, the most a receiver takes.
          Future<DmRepository> repositoryWithSignalDatedSixtyAhead() async {
            await peerWrites();
            final repo = repository();
            await sendMessageAt(repo, _seconds(now) + 59);
            return repo;
          }

          void setClockBackOneSecond() {
            now = _start.subtract(const Duration(seconds: 1));
          }

          test('does not seal for longer than the 30 s', () async {
            await peerWrites();
            final repo = repository();
            signer.whileSealing = passThirtyOneSecondsWithClockSetBack;

            expect(await signal(repo), DmTypingSendOutcome.dropped);

            expect(signer.encrypts, 1, reason: 'the seal was under way');
            expect(published, isEmpty);
          });

          test(
            'stops waiting on a signer once the 30 s are over',
            () async {
              await peerWrites();
              final repo = repository();
              signer.encryptHeld = Completer<String?>();
              when(() => messageService.preSendRefusal(any())).thenAnswer((
                _,
              ) async {
                // Leaves the seal a tenth of a second of its 30.
                monotonic = const Duration(seconds: 29, milliseconds: 900);
                now = _start.subtract(const Duration(seconds: 40));
                return null;
              });

              expect(await signal(repo), DmTypingSendOutcome.dropped);
              expect(published, isEmpty);
            },
            timeout: const Timeout(Duration(seconds: 15)),
          );

          test('does not write after the 30 s', () async {
            await peerWrites();
            final repo = repository();
            bool? writable;
            relayAnswer = (publish) {
              passThirtyOneSecondsWithClockSetBack();
              writable = publish.canPublish!();
              return writable!
                  ? PublishSuccess(event: publish.event)
                  : const PublishFailed();
            };

            expect(await signal(repo), DmTypingSendOutcome.dropped);

            expect(writable, isFalse);
          });

          test('offers the relay no signal that is then dated more than 60 s '
              'ahead of the clock', () async {
            final repo = await repositoryWithSignalDatedSixtyAhead();
            signer.whileSealing = setClockBackOneSecond;

            expect(await signal(repo), DmTypingSendOutcome.dropped);

            expect(signer.encrypts, 1, reason: 'the seal was under way');
            expect(published, isEmpty);
          });

          test('refuses the socket write of a signal that is then dated more '
              'than 60 s ahead of the clock', () async {
            final repo = await repositoryWithSignalDatedSixtyAhead();
            bool? writable;
            relayAnswer = (publish) {
              setClockBackOneSecond();
              writable = publish.canPublish!();
              return writable!
                  ? PublishSuccess(event: publish.event)
                  : const PublishFailed();
            };

            expect(await signal(repo), DmTypingSendOutcome.dropped);

            expect(writable, isFalse);
          });

          test('still writes a signal that is dated within 60 s of the '
              'clock', () async {
            await peerWrites();
            final repo = repository();
            signer.whileSealing = () {
              monotonic = const Duration(seconds: 20);
              now = _start.subtract(const Duration(seconds: 40));
            };

            expect(await signal(repo), DmTypingSendOutcome.sent);

            expect(published, hasLength(1));
          });
        });

        test('publishes nothing when the session changes mid-send', () async {
          await peerWrites();
          final repo = repository();
          signer.whileSealing = () => repo.setCredentials(
            userPubkey: _other,
            signer: LocalNostrSigner(_otherSecret),
            messageService: _MockMessageService(),
          );

          expect(await signal(repo), DmTypingSendOutcome.dropped);

          expect(signer.encrypts, 1, reason: 'the seal was under way');
          expect(published, isEmpty);
        });

        test(
          'drops a signal when the app backgrounds during the inbox read',
          () async {
            await peerWrites();
            final held = firstLookupHeld = Completer<void>();
            final repo = repository();
            final raised = signal(repo);
            await firstLookupReached.future;

            appActive.add(false);
            held.complete();

            expect(await raised, DmTypingSendOutcome.dropped);
            expect(published, isEmpty);
            expect(signer.encrypts, 0);
          },
        );

        test(
          'refuses the socket write if the peer was hidden after sealing',
          () async {
            await peerWrites();
            final repo = repository();
            bool? writable;
            relayAnswer = (publish) {
              hiddenFromDms = true;
              writable = publish.canPublish!();
              return const PublishFailed();
            };

            expect(await signal(repo), DmTypingSendOutcome.refused);
            expect(writable, isFalse);
          },
        );

        test('refuses the socket write when the peer sends a newer unmarked '
            'message', () async {
          await peerWrites();
          final repo = repository();
          bool? writable;
          relayAnswer = (publish) async {
            await db.directMessagesDao.insertMessage(
              id: 'newer-peer-message',
              conversationId: DmRepository.computeConversationId([
                _owner,
                _peer,
              ]),
              senderPubkey: _peer,
              content: 'hi again',
              createdAt: _seconds(now),
              giftWrapId: 'newer-peer-wrap',
              ownerPubkey: _owner,
            );
            await pumpEventQueue();
            writable = publish.canPublish!();
            return const PublishFailed();
          };

          expect(await signal(repo), DmTypingSendOutcome.dropped);
          expect(writable, isFalse);
        });

        test('the relay write is refused once the account signs out', () async {
          await peerWrites();
          final repo = repository();
          bool? writable;
          relayAnswer = (publish) {
            unawaited(repo.stopListening());
            writable = publish.canPublish!();
            return const PublishFailed();
          };

          expect(await signal(repo), DmTypingSendOutcome.dropped);

          expect(published, hasLength(1));
          expect(writable, isFalse);
        });

        test('the relay write is dropped when the composer closes', () async {
          await peerWrites();
          final repo = repository();
          var composerOpen = true;
          bool? writable;
          relayAnswer = (publish) {
            composerOpen = false;
            writable = publish.canPublish!();
            return const PublishFailed();
          };

          final result = await repo.sendTypingSignal(
            peerPubkey: _peer,
            canContinue: () => composerOpen,
          );

          expect(result, DmTypingSendOutcome.dropped);
          expect(writable, isFalse);
        });

        test("looks the person's inbox up once for signals 30 seconds "
            'apart', () async {
          await peerWrites();
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.sent);
          now = now.add(const Duration(seconds: 30));
          expect(await signal(repo), DmTypingSendOutcome.sent);

          expect(inboxLookups, 1);
        });

        test('a message the retry sweep delivers lets the next keystroke '
            'signal at once, dated after it', () async {
          await peerWrites();
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.sent);
          now = now.add(const Duration(seconds: 5));
          final at = _seconds(now);
          stubMessageAt(at);
          final queued = await repo.enqueueSend(
            recipientPubkey: _peer,
            content: 'see you',
          );
          // Queued is not sent: no relay has taken it yet.
          expect(await signal(repo), DmTypingSendOutcome.throttled);

          final delivered = await repo.recoverFullSend(
            rumorId: queued.queuedRumorId!,
          );
          expect(delivered.success, isTrue, reason: 'a relay took it');

          expect(await signal(repo), DmTypingSendOutcome.sent);
          final rumor = await _openAsPeer(published.last.event);
          expect(rumor['created_at'], at + 1);
        });

        test('a group message the retry sweep delivers does not restart '
            'it', () async {
          await peerWrites();
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.sent);
          now = now.add(const Duration(seconds: 5));
          final at = _seconds(now);
          stubMessageAt(at);
          final rumor = Event(
            _owner,
            EventKind.privateDirectMessage,
            [
              ['p', _peer],
              ['p', _other],
            ],
            'hi all',
            createdAt: at,
          );
          await OutgoingDmsDao(db).enqueue(
            OutgoingDm(
              id: rumor.id,
              conversationId: DmRepository.computeConversationId([
                _owner,
                _peer,
                _other,
              ]),
              recipientPubkey: _peer,
              content: 'hi all',
              createdAt: at,
              rumorEventJson: jsonEncode(rumor.toJson()),
              recipientWrapStatus: OutgoingWrapStatus.pending,
              selfWrapStatus: OutgoingWrapStatus.pending,
              queuedAt: _start,
              ownerPubkey: _owner,
            ),
          );

          final delivered = await repo.recoverFullSend(rumorId: rumor.id);
          expect(delivered.success, isTrue, reason: 'a relay took it');

          expect(await signal(repo), DmTypingSendOutcome.throttled);
        });

        test('remembers for ten minutes that the person advertises no '
            'inbox', () async {
          await peerWrites();
          peerInbox = null;
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);
          // Literal, so the test fails if the constant drifts from 10 minutes.
          now = now.add(const Duration(minutes: 10, seconds: -1));
          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);
          expect(inboxLookups, 1, reason: 'still remembered');

          // A message clears the 30 s answer just given, not the inbox.
          await sendMessageAt(repo, _seconds(now));
          final lookupsBefore = inboxLookups;
          peerInbox = [_divineRelay];
          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(inboxLookups, lookupsBefore + 1);
        });

        test("looks the person's inbox up again 30 seconds after it could "
            'not be read', () async {
          await peerWrites();
          peerInbox = null;
          peerInboxUnreadable = true;
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);
          peerInbox = [_divineRelay];
          peerInboxUnreadable = false;
          now = now.add(const Duration(seconds: 29));
          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);
          expect(inboxLookups, 1, reason: 'still remembered');

          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(inboxLookups, 2);
        });

        test("looks the person's inbox up again after ten minutes", () async {
          await peerWrites();
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.sent);
          now = now.add(dmTypingInboxMemory);
          expect(await signal(repo), DmTypingSendOutcome.sent);

          expect(inboxLookups, 2);
        });

        test('a new session starts with no slot and no remembered '
            'inbox', () async {
          await peerWrites();
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.sent);

          repo
            ..setCredentials(
              userPubkey: _other,
              signer: LocalNostrSigner(_otherSecret),
              messageService: messageService,
            )
            ..setCredentials(
              userPubkey: _owner,
              signer: signer,
              messageService: messageService,
            );

          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(inboxLookups, 2, reason: 'the lookup was not kept either');
        });
      });

      group('remembered answers', () {
        final noMarker = [
          ['p', _owner],
        ];

        /// Starts a message to the person and waits until it is going out;
        /// it finishes when the test ends.
        Future<void> holdMessageGoingOut(DmRepository repo) async {
          final messageReached = Completer<void>();
          final finishMessage = Completer<void>();
          stubMessageAt(
            _seconds(now),
            whileSending: () async {
              messageReached.complete();
              await finishMessage.future;
            },
          );
          final sending = repo.sendMessage(
            recipientPubkey: _peer,
            content: 'see you',
          );
          addTearDown(() async {
            if (!finishMessage.isCompleted) finishMessage.complete();
            await sending;
          });
          await messageReached.future;
        }

        test('remembers that the person does not share for 30 '
            'seconds', () async {
          await peerWrites(tags: noMarker);
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, 1);
          expect(audienceListens, 1);

          now = now.add(const Duration(seconds: 29));
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, 1, reason: 'answered without reading');
          expect(audienceListens, 1, reason: 'answered without listening');

          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, 2, reason: 'checked again after 30 seconds');
        });

        test('remembers a chat that is not eligible for 30 seconds', () async {
          await peerWrites();
          audience.add(_audience());
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.notEligible);
          expect(audienceListens, 1);
          expect(storedReads, 1);

          // Accepted now, yet the earlier answer stands until it expires.
          audience.add(_audience(followed: {_peer}));
          now = now.add(const Duration(seconds: 29));
          expect(await signal(repo), DmTypingSendOutcome.notEligible);
          expect(audienceListens, 1, reason: 'answered without listening');
          expect(storedReads, 1, reason: 'answered without reading');

          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(audienceListens, 2, reason: 'checked again after 30 seconds');
        });

        test('remembers that no relay qualifies for 30 seconds', () async {
          await peerWrites();
          peerInbox = null;
          peerInboxUnreadable = true;
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);
          expect(inboxLookups, 1);
          expect(storedReads, 1);

          peerInbox = [_divineRelay];
          peerInboxUnreadable = false;
          now = now.add(const Duration(seconds: 29));
          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);
          expect(storedReads, 1, reason: 'answered without reading');

          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.sent);
          expect(inboxLookups, 2, reason: 'checked again after 30 seconds');
          expect(storedReads, 2);
        });

        test('a sent message clears a remembered answer', () async {
          await peerWrites(tags: noMarker);
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);

          await sendMessageAt(repo, _seconds(now));
          final readsBefore = storedReads;

          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, readsBefore + 1, reason: 'checked at once');
        });

        test('a message sent while the checks run is not overwritten by '
            'their answer', () async {
          await peerWrites(tags: noMarker);
          final held = storedReadHeld = Completer<void>();
          final repo = repository();
          final raised = signal(repo);
          // The keystroke's checks are still reading their messages.
          await storedReadReached.future;

          await sendMessageAt(repo, _seconds(now));
          held.complete();

          expect(await raised, DmTypingSendOutcome.peerDoesNotShare);
          final readsBefore = storedReads;
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, readsBefore + 1, reason: 'checked at once');
        });

        test('a message going out while the checks run is not overwritten '
            'by their answer', () async {
          await peerWrites(tags: noMarker);
          final held = storedReadHeld = Completer<void>();
          final repo = repository();
          final raised = signal(repo);
          await storedReadReached.future;

          await holdMessageGoingOut(repo);
          held.complete();

          expect(await raised, DmTypingSendOutcome.peerDoesNotShare);
          final readsBefore = storedReads;
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, readsBefore + 1, reason: 'checked at once');
        });

        test('a message that starts going out does not clear a remembered '
            'answer', () async {
          await peerWrites(tags: noMarker);
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          final readsBefore = storedReads;

          await holdMessageGoingOut(repo);

          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, readsBefore, reason: 'answered without reading');
        });

        test('a message sent while their inbox is looked up does not leave '
            'a remembered answer', () async {
          await peerWrites();
          peerInbox = null;
          final held = firstLookupHeld = Completer<void>();
          final repo = repository();
          final raised = signal(repo);
          await firstLookupReached.future;

          await sendMessageAt(repo, _seconds(now));
          held.complete();

          expect(await raised, DmTypingSendOutcome.noQualifyingRelay);
          final readsBefore = storedReads;
          expect(await signal(repo), DmTypingSendOutcome.noQualifyingRelay);
          expect(storedReads, readsBefore + 1, reason: 'checked at once');
        });

        test('a late pass of a check a message superseded does not forget '
            'the answer a newer check remembered', () async {
          await peerWrites(tags: noMarker);
          final held = storedReadHeld = Completer<void>();
          final repo = repository();
          final superseded = signal(repo);
          await storedReadReached.future;

          await sendMessageAt(repo, _seconds(now));
          storedReadHeld = null;
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, 2, reason: 'the first keystroke and this one');

          // The first keystroke's read lands late, and finds a marker.
          await DirectMessagesDao(db).insertMessage(
            id: 'peer-message-with-marker',
            conversationId: DmRepository.computeConversationId([
              _owner,
              _peer,
            ]),
            senderPubkey: _peer,
            content: 'hi again',
            createdAt: _seconds(_start) - 30,
            giftWrapId: 'peer-wrap-with-marker',
            tagsJson: jsonEncode(_markerTags),
            ownerPubkey: _owner,
          );
          held.complete();
          expect(await superseded, DmTypingSendOutcome.dropped);

          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, 2, reason: 'answered without reading');
        });

        test('a clock set back restarts the remembered answer', () async {
          await peerWrites(tags: noMarker);
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);

          now = now.subtract(const Duration(hours: 1));
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, 1, reason: 'still remembered');

          now = now.add(const Duration(seconds: 29));
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, 1, reason: 'still remembered');

          now = now.add(const Duration(seconds: 1));
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, 2, reason: '30 seconds after the set-back');
        });

        test('a passed check forgets an expired answer a clock set back '
            'would revive', () async {
          await peerWrites();
          audience.add(_audience());
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.notEligible);

          audience.add(_audience(followed: {_peer}));
          now = now.add(const Duration(seconds: 31));
          expect(await signal(repo), DmTypingSendOutcome.sent);

          // Before the old answer was given, and not so far back that the
          // next signal would be dated too far ahead.
          now = _start.subtract(const Duration(seconds: 40));
          expect(await signal(repo), DmTypingSendOutcome.throttled);
          now = now.add(const Duration(seconds: 30));
          expect(await signal(repo), DmTypingSendOutcome.sent);
        });

        test('a new session forgets remembered answers', () async {
          await peerWrites(tags: noMarker);
          final repo = repository();
          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);

          repo
            ..setCredentials(
              userPubkey: _other,
              signer: LocalNostrSigner(_otherSecret),
              messageService: messageService,
            )
            ..setCredentials(
              userPubkey: _owner,
              signer: signer,
              messageService: messageService,
            );

          expect(await signal(repo), DmTypingSendOutcome.peerDoesNotShare);
          expect(storedReads, 2, reason: 'read again in the new session');
        });

        test('turning sharing on is not delayed', () async {
          await peerWrites();
          sharesTyping = false;
          final repo = repository();

          expect(await signal(repo), DmTypingSendOutcome.notEligible);

          sharesTyping = true;
          expect(await signal(repo), DmTypingSendOutcome.sent);
        });

        group('an answer about the app or the account', () {
          test(
            'is not remembered when the app is not in the foreground',
            () async {
              await peerWrites();
              appActive.add(false);
              final repo = repository();

              expect(await signal(repo), DmTypingSendOutcome.notEligible);
              expect(audienceListens, 1);

              appActive.add(true);
              expect(await signal(repo), DmTypingSendOutcome.sent);
              expect(audienceListens, 2, reason: 'read again, not remembered');
            },
          );

          test('is not remembered when the chat is closed as well', () async {
            await peerWrites();
            audience.add(_audience());
            appActive.add(false);
            final repo = repository();

            expect(await signal(repo), DmTypingSendOutcome.notEligible);

            appActive.add(true);
            audience.add(_audience(followed: {_peer}));
            expect(await signal(repo), DmTypingSendOutcome.sent);
          });

          test('is not remembered when sharing turns off as the chat is '
              'read', () async {
            await peerWrites();
            final repo = repository();
            onAudienceListen = () => sharesTyping = false;

            expect(await signal(repo), DmTypingSendOutcome.notEligible);

            onAudienceListen = null;
            sharesTyping = true;
            expect(await signal(repo), DmTypingSendOutcome.sent);
          });

          test('is not remembered when the account becomes restricted as '
              'the chat is read', () async {
            await peerWrites();
            final repo = repository();
            onAudienceListen = () => restricted = true;

            expect(await signal(repo), DmTypingSendOutcome.notEligible);

            onAudienceListen = null;
            restricted = false;
            expect(await signal(repo), DmTypingSendOutcome.sent);
          });
        });
      });
    });
  });
}
