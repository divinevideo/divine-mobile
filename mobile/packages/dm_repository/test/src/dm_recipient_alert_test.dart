// ABOUTME: Once a recipient wrap is delivered and the Divine relay ACKed it,
// ABOUTME: the sender asks that relay to alert a ticket holder, once per wrap.

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show DmFileMetadata, NIP17SendResult;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/nip59/gift_wrap_batch_wrap.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/isolate_decrypt_signer.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:unified_logger/unified_logger.dart';

import 'support/secret_key_scan.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

class _HeldReceivedTicketDao extends DmPushTicketsDao {
  _HeldReceivedTicketDao(super.attachedDatabase);

  final reading = Completer<void>();
  final release = Completer<void>();

  @override
  Future<String?> newestTicketForService({
    required String ownerPubkey,
    required String peerPubkey,
    required DmPushTicketDirection direction,
    required String? notifyUrl,
  }) async {
    final value = await super.newestTicketForService(
      ownerPubkey: ownerPubkey,
      peerPubkey: peerPubkey,
      direction: direction,
      notifyUrl: notifyUrl,
    );
    if (direction == DmPushTicketDirection.received) {
      reading.complete();
      await release.future;
    }
    return value;
  }
}

/// An alert store whose reads, once [gate] is set, return what they read
/// only after the gate opens: a settle that read a request stays stale.
class _GatedNotifyRequestsDao extends DmNotifyRequestsDao {
  _GatedNotifyRequestsDao(super.attachedDatabase);

  Completer<void>? gate;
  int? holdRead;
  final reading = Completer<void>();

  /// Once set, an attempt is reserved but reported only after it opens.
  Completer<void>? reserveGate;

  /// Runs once a request is stored, before the store answers.
  void Function()? onKeep;

  /// Runs once a request is marked delivered, before the store answers.
  void Function()? onMarkDelivered;

  /// The statements the repository asked for, by method, in order.
  final calls = <String>[];

  @override
  Future<DmNotifyRequestRow?> find(String ownerPubkey, String wrapId) async {
    calls.add('find');
    final row = await super.find(ownerPubkey, wrapId);
    if (holdRead == null ||
        calls.where((c) => c == 'find').length == holdRead) {
      if (!reading.isCompleted) reading.complete();
      await gate?.future;
    }
    return row;
  }

  @override
  Future<int?> reserveAttempt(
    String ownerPubkey,
    String wrapId, {
    required int maxAttempts,
    bool Function()? isCurrent,
  }) async {
    calls.add('reserveAttempt');
    final attempt = await super.reserveAttempt(
      ownerPubkey,
      wrapId,
      maxAttempts: maxAttempts,
      isCurrent: isCurrent,
    );
    await reserveGate?.future;
    return attempt;
  }

  @override
  Future<void> keep({
    required String ownerPubkey,
    required String wrapId,
    required String? outgoingId,
    required String requestBody,
    required String proofJson,
    required int expiresAt,
    bool acked = false,
    int? ackWatchUntil,
  }) async {
    calls.add('keep');
    await super.keep(
      ownerPubkey: ownerPubkey,
      wrapId: wrapId,
      outgoingId: outgoingId,
      requestBody: requestBody,
      proofJson: proofJson,
      expiresAt: expiresAt,
      acked: acked,
      ackWatchUntil: ackWatchUntil,
    );
    onKeep?.call();
  }

  @override
  Future<bool> markDelivered(String ownerPubkey, String wrapId) async {
    calls.add('markDelivered');
    final marked = await super.markDelivered(ownerPubkey, wrapId);
    onMarkDelivered?.call();
    return marked;
  }

  @override
  Future<bool> markAcked(String ownerPubkey, String wrapId) {
    calls.add('markAcked');
    return super.markAcked(ownerPubkey, wrapId);
  }

  @override
  Future<void> remove(String ownerPubkey, String wrapId) {
    calls.add('remove');
    return super.remove(ownerPubkey, wrapId);
  }

  @override
  Future<bool> discardUnacked(
    String ownerPubkey,
    String wrapId, {
    int? nowSeconds,
  }) {
    calls.add('discardUnacked');
    return super.discardUnacked(ownerPubkey, wrapId, nowSeconds: nowSeconds);
  }

  @override
  Future<int> discardKeptFor(Iterable<String> outgoingIds) {
    calls.add('discardKept');
    return super.discardKeptFor(outgoingIds);
  }

  @override
  Future<List<DmNotifyRequestRow>> deliveredFor(String ownerPubkey) {
    calls.add('deliveredFor');
    return super.deliveredFor(ownerPubkey);
  }

  @override
  Future<int> clearAllForUser(String ownerPubkey) {
    calls.add('clearAllForUser');
    return super.clearAllForUser(ownerPubkey);
  }
}

/// A ticket store whose reads of received tickets throw what [fail] throws.
class _FailingReceivedTicketsDao extends DmPushTicketsDao {
  _FailingReceivedTicketsDao(super.attachedDatabase, this.fail);

  final Never Function() fail;

  @override
  Future<String?> newestTicketForService({
    required String ownerPubkey,
    required String peerPubkey,
    required DmPushTicketDirection direction,
    required String? notifyUrl,
  }) {
    if (direction == DmPushTicketDirection.received) fail();
    return super.newestTicketForService(
      ownerPubkey: ownerPubkey,
      peerPubkey: peerPubkey,
      direction: direction,
      notifyUrl: notifyUrl,
    );
  }
}

/// An alert store that cannot keep a request: [keep] throws what [fail]
/// throws.
class _FailingKeepNotifyRequestsDao extends DmNotifyRequestsDao {
  _FailingKeepNotifyRequestsDao(super.attachedDatabase, this.fail);

  final Never Function() fail;

  @override
  Future<void> keep({
    required String ownerPubkey,
    required String wrapId,
    required String? outgoingId,
    required String requestBody,
    required String proofJson,
    required int expiresAt,
    bool acked = false,
    int? ackWatchUntil,
  }) async => fail();
}

/// An outgoing-DM store whose finalizing writes fail on demand, rolling back
/// the transaction that records a delivery.
class _FailingFinalizeDao extends OutgoingDmsDao {
  _FailingFinalizeDao(super.attachedDatabase);

  bool failFinalize = false;

  @override
  Future<int> deleteById(String id) {
    if (failFinalize) throw StateError('finalize failed');
    return super.deleteById(id);
  }

  @override
  Future<bool> markRecipientWrapStatus({
    required String id,
    required OutgoingWrapStatus status,
    String? eventId,
    String? lastError,
  }) {
    if (failFinalize && status == OutgoingWrapStatus.sent) {
      throw StateError('finalize failed');
    }
    return super.markRecipientWrapStatus(
      id: id,
      status: status,
      lastError: lastError,
      eventId: eventId,
    );
  }
}

/// A local key signer whose wraps are built by the gift-wrap build worker,
/// run inline here rather than in a real isolate.
class _IsolateSigner extends LocalNostrSigner implements IsolateDecryptSigner {
  _IsolateSigner(this._key) : super(_key);

  final String _key;

  @override
  bool get canDecryptInIsolate => true;

  @override
  T withPrivateKeyHex<T>(T Function(String hex) operation) => operation(_key);
}

/// A Keycast-style signer: it builds every gift wrap on its backend, where
/// the wraps' ephemeral keys stay, and signs a wrap's alert proof with that
/// key when asked, as keycast's `sign_notify_proof` does.
class _KeycastStyleSigner extends LocalNostrSigner
    implements GiftWrapBatchWrapper {
  _KeycastStyleSigner(super._privateKey, {this.signsProofs = true});

  final taggedRumors = <bool>[];
  final sentIds = <String>[];
  void Function()? onBatch;

  /// False for a backend that predates alert proofs.
  final bool signsProofs;

  /// Every proof the backend returned, as returned.
  final proofs = <Map<String, dynamic>>[];

  @override
  Future<List<GiftWrapSlot>?> nip17WrapBatch(
    Map<String, dynamic> rumor,
    List<String> recipientPubkeys, {
    Map<String, GiftWrapNotifyTarget> notify = const {},
  }) async {
    final inner = Event.fromJson(rumor);
    taggedRumors.add(DmPushTickets.ticketIn(inner) != null);
    sentIds.add(inner.id);
    onBatch?.call();
    return [for (final recipient in recipientPubkeys) _slot(recipient, notify)];
  }

  GiftWrapSlot _slot(
    String recipient,
    Map<String, GiftWrapNotifyTarget> notify,
  ) {
    final key = generatePrivateKey();
    final wrap = Event(getPublicKey(key), EventKind.giftWrap, [
      ['p', recipient],
    ], 'ciphertext')..sign(key);
    final target = notify[recipient];
    if (target == null || !signsProofs) {
      return GiftWrapSlot.success(wrap.toJson());
    }
    final body = '{"wrapId":"${wrap.id}","ticket":"${target.ticket}"}';
    final proof = (Event(getPublicKey(key), EventKind.httpAuth, [
      ['u', target.url],
      ['method', 'POST'],
      ['payload', sha256.convert(utf8.encode(body)).toString()],
    ], '')..sign(key)).toJson();
    proofs.add(proof);
    return GiftWrapSlot.success(wrap.toJson(), notifyProof: proof);
  }
}

class _FallbackSigner extends _KeycastStyleSigner {
  _FallbackSigner(super._privateKey);
  int individualSignatures = 0;

  @override
  Future<List<GiftWrapSlot>?> nip17WrapBatch(
    Map<String, dynamic> rumor,
    List<String> recipientPubkeys, {
    Map<String, GiftWrapNotifyTarget> notify = const {},
  }) async {
    onBatch?.call();
    return null;
  }

  @override
  Future<Event?> signEvent(Event event) {
    individualSignatures++;
    return super.signEvent(event);
  }
}

class _GatedSigner extends _KeycastStyleSigner {
  _GatedSigner(super._privateKey);

  final readingKey = Completer<void>();
  final releaseKey = Completer<void>();

  @override
  Future<String?> getPublicKey() async {
    if (!readingKey.isCompleted) readingKey.complete();
    await releaseKey.future;
    return super.getPublicKey();
  }
}

/// The real message service, recording what each send asks of the
/// recipient's alert: the request to sign and the relay whose `OK` it needs.
class _AlertRecordingMessageService extends NIP17MessageService {
  _AlertRecordingMessageService({
    required super.signer,
    required super.senderPublicKey,
    required super.nostrService,
    super.sendPolicy,
    super.isOffline,
    super.isolateGiftWrapBatchBuilder,
  });

  final asked = <({DmNotifySpec? notify, String? notifyRelayUrl})>[];

  @override
  Future<NIP17SendResult> sendRumor({
    required Event rumorEvent,
    required String recipientPubkey,
    List<String>? targetRelays,
    List<String>? selfWrapTargetRelays,
    bool awaitRecipientOk = false,
    bool selfWrapOnSoftUnconfirmed = true,
    Duration? recipientWrapBuildTimeout = DmBatchSendBudget.recipientWrapBuild,
    Duration? selfWrapBuildTimeout = DmSendBudget.selfWrapBuild,
    void Function(Event? prebuiltSelfWrap)? onSelfWrapDue,
    Event? recipientWrap,
    FutureOr<NIP17SendResult?> Function()? publishRefusal,
    NIP17SendResult? Function()? sessionRefusal,
    NIP17SendResult? Function()? grantRefusal,
    void Function()? onRecipientAccepted,
    bool Function()? canNotify,
    DmNotifySpec? recipientNotify,
    DmNotifyRequest? recipientWrapNotifyRequest,
    String? notifyRelayUrl,
    void Function(DmNotifyRequest request, Future<bool> divineAck)?
    onRecipientNotify,
  }) {
    asked.add((notify: recipientNotify, notifyRelayUrl: notifyRelayUrl));
    return super.sendRumor(
      rumorEvent: rumorEvent,
      recipientPubkey: recipientPubkey,
      targetRelays: targetRelays,
      selfWrapTargetRelays: selfWrapTargetRelays,
      awaitRecipientOk: awaitRecipientOk,
      selfWrapOnSoftUnconfirmed: selfWrapOnSoftUnconfirmed,
      recipientWrapBuildTimeout: recipientWrapBuildTimeout,
      selfWrapBuildTimeout: selfWrapBuildTimeout,
      onSelfWrapDue: onSelfWrapDue,
      recipientWrap: recipientWrap,
      publishRefusal: publishRefusal,
      sessionRefusal: sessionRefusal,
      grantRefusal: grantRefusal,
      onRecipientAccepted: onRecipientAccepted,
      canNotify: canNotify,
      recipientNotify: recipientNotify,
      recipientWrapNotifyRequest: recipientWrapNotifyRequest,
      notifyRelayUrl: notifyRelayUrl,
      onRecipientNotify: onRecipientNotify,
    );
  }
}

/// A ticket store recording each read of a ticket for an alert request.
class _RecordingPushTickets extends DmPushTickets {
  _RecordingPushTickets({
    required super.dao,
    required super.conversationsDao,
    required super.outgoingDmsDao,
    required super.hiddenPeers,
    required super.mayIssue,
    super.notifyUrl,
  });

  /// The peers whose ticket was read for an alert request, in order.
  final notifyLookups = <String>[];

  @override
  Future<String?> receivedForNotify(String owner, String peer, Uri url) {
    notifyLookups.add(peer);
    return super.receivedForNotify(owner, peer, url);
  }
}

typedef _Request = ({Uri url, String body, String authorization});

class _FakeNotifyClient implements DmNotifyClient {
  final requests = <_Request>[];
  final _changes = StreamController<void>.broadcast();
  DmNotifyOutcome outcome = DmNotifyOutcome.accepted;

  /// When set, every request waits for it: the process "dies" mid-request.
  Completer<DmNotifyOutcome>? hold;

  /// When set, every request throws it, breaking the client's contract.
  Exception? throwsException;

  /// When set, every request throws it: a programming error.
  Error? throwsError;

  @override
  Future<DmNotifyOutcome> send({
    required Uri url,
    required String body,
    required String authorization,
  }) async {
    requests.add((url: url, body: body, authorization: authorization));
    _changes.add(null);
    final exception = throwsException;
    if (exception != null) throw exception;
    final error = throwsError;
    if (error != null) throw error;
    return hold?.future ?? outcome;
  }

  Future<void> untilRequests(int count) async {
    while (requests.length < count) {
      await _changes.stream.first.timeout(const Duration(seconds: 5));
    }
  }
}

const _ownerKey =
    '5426e5b8b4b0e2a1f5e8d3c7a9b2f4e6d8c0a2b4f6e8d0c2a4b6f8e0d2c4a6b8';
const _peerKey =
    '6a1f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3';
const _secondPeerKey =
    '1f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3c4';
const _otherOwnerKey =
    '2f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3c5';

const _divineRelay = 'wss://relay.divine.video';
const _otherRelay = 'wss://relay.example.com';
final Uri _notifyUrl = Uri.parse('https://relay.divine.video/api/dm/notify');

/// How the relays answer a recipient wrap.
enum _Relay {
  /// The notify relay stores it.
  divineAccepts,

  /// No relay answers in time.
  staysSilent,

  /// The notify relay refuses it for good.
  divineRefuses,

  /// Only a third-party relay stores it; the notify relay stays silent.
  otherOnly,
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  group('DmRepository recipient alerts', () {
    final owner = getPublicKey(_ownerKey);
    final peer = getPublicKey(_peerKey);
    final secondPeer = getPublicKey(_secondPeerKey);
    final peerTicket = '7' * 64;
    final secondPeerTicket = '8' * 64;

    late AppDatabase db;
    late _FailingFinalizeDao outgoingDao;
    late DmNotifyRequestsDao requests;
    late List<({String wrapId, String relayUrl, Duration within})> watches;
    late Completer<bool>? holdDivineAck;
    late List<({Object error, String site})> reported;
    late DmNotifyStatus? alertStatus;
    late List<Completer<bool>>? ackGates;
    late _GatedNotifyRequestsDao? gatedRequests;
    const on = DmNotifyStatus.enabled;
    const off = DmNotifyStatus.disabled;
    late _MockNostrClient nostrClient;
    late _FakeNotifyClient notifyClient;
    late List<Event> published;
    late _Relay relay;
    late bool alertsOn;
    late bool inboxUnreadable;
    late bool selfCopiesPublish;
    late Completer<void>? holdRecipientPublish;
    late Completer<void> recipientPublishStarted;
    late DmPushTickets tickets;
    late DmRepository repository;

    /// The repositories [buildRepository] made in this test on the real clock,
    /// stopped in [tearDown] so no alert timer outlives the database.
    late List<DmRepository> built;

    List<Event> wrapsTo(String pubkey) => [
      for (final event in published)
        if (event.kind == EventKind.giftWrap &&
            event.tags.any(
              (tag) => tag.length >= 2 && tag[0] == 'p' && tag[1] == pubkey,
            ))
          event,
    ];

    NIP17MessageService messageServiceFor(String key) => NIP17MessageService(
      signer: _IsolateSigner(key),
      senderPublicKey: getPublicKey(key),
      nostrService: nostrClient,
      sendPolicy: (_) async => DmSendPolicyDecision.allowed,
      isOffline: () async => false,
      isolateGiftWrapBatchBuilder: buildGiftWrapBatch,
    );

    /// A repository on this test's database.
    ///
    /// Pass [onFakeClock] when building inside `testWidgets` or `fakeAsync`:
    /// [tearDown] then leaves the repository alone. Its timers run only while
    /// that clock is driven, so none outlives the test, and once the test has
    /// ended its stop can wait forever on work only that clock could finish.
    DmRepository buildRepository({
      bool withNotify = true,
      _FakeNotifyClient? client,
      NIP17MessageService? messageService,
      Uri? notifyUrl,
      DateTime Function() alertNow = DateTime.now,
      List<Duration> retryDelays = const [Duration.zero, Duration.zero],
      bool onFakeClock = false,
    }) {
      // Bound to this test's list, not read through the shared variable: alert
      // work a finished test left running fails on its closed database, and
      // must not count among the next test's reports.
      final testReports = reported;
      final made = DmRepository(
        nostrClient: nostrClient,
        messageService: messageService ?? messageServiceFor(_ownerKey),
        directMessagesDao: DirectMessagesDao(db),
        conversationsDao: ConversationsDao(db),
        outgoingDmsDao: outgoingDao,
        userPubkey: owner,
        signer: _IsolateSigner(_ownerKey),
        pushTickets: tickets,
        notifyRequestsDao: gatedRequests ?? requests,
        errorReporter: (error, stackTrace, {required site}) =>
            testReports.add((error: error, site: site)),
        notify: withNotify
            ? DmNotifyConfig(
                client: client ?? notifyClient,
                url: notifyUrl ?? _notifyUrl,
                relayUrl: _divineRelay,
                status: () => alertStatus ?? (alertsOn ? on : off),
              )
            : null,
        alertRetryDelays: retryDelays,
        alertNow: alertNow,
      );
      if (!onFakeClock) built.add(made);
      return made;
    }

    Future<void> receiveTicket(
      String from,
      String ticket, {
      int updatedAt = 1700000000,
    }) => db.dmPushTicketsDao.store(
      ownerPubkey: owner,
      peerPubkey: from,
      direction: DmPushTicketDirection.received,
      ticket: ticket,
      updatedAt: updatedAt,
      notifyUrl: _notifyUrl.toString(),
    );

    /// Lets detached alert work that was going to run, run.
    Future<void> settle() => pumpEventQueue(times: 200);

    /// Starts capturing log lines for this test; [loggedLines] reads them.
    /// The capture is process-wide, so it is cleared again afterwards.
    Future<void> captureLogs() async {
      await LogCaptureService().clearAllLogs();
      addTearDown(LogCaptureService().clearAllLogs);
    }

    /// The messages logged since [captureLogs].
    List<String> loggedLines() => [
      for (final entry in LogCaptureService().getRecentLogs()) entry.message,
    ];

    /// Stores the request an earlier session left for a wrap to [peer]:
    /// delivered, ACKed by the notify relay, and never posted. [expiresAt]
    /// replaces the expiry its proof gives it.
    Future<Event> leftUnsentRequest({int? expiresAt}) async {
      final wrapKey = generatePrivateKey();
      final wrap = Event(getPublicKey(wrapKey), EventKind.giftWrap, [
        ['p', peer],
      ], 'ciphertext')..sign(wrapKey);
      final proof = dmNotifyProofTemplate(
        giftWrap: wrap,
        spec: DmNotifySpec(
          url: _notifyUrl.toString(),
          recipientPubkey: peer,
          ticket: peerTicket,
        ),
      )..sign(wrapKey);
      final request = DmNotifyRequest.signed(
        wrap: wrap,
        proof: proof,
        body: dmNotifyBody(wrapId: wrap.id, ticket: peerTicket),
      );
      await requests.keep(
        ownerPubkey: owner,
        wrapId: wrap.id,
        outgoingId: null,
        requestBody: request.body,
        proofJson: request.proofJson,
        expiresAt: expiresAt ?? request.expiresAt,
        acked: true,
      );
      await requests.markDelivered(owner, wrap.id);
      return wrap;
    }

    setUp(() async {
      db = AppDatabase.test(NativeDatabase.memory());
      outgoingDao = _FailingFinalizeDao(db);
      requests = db.dmNotifyRequestsDao;
      watches = [];
      holdDivineAck = null;
      reported = [];
      built = [];
      alertStatus = null;
      ackGates = null;
      gatedRequests = null;
      nostrClient = _MockNostrClient();
      notifyClient = _FakeNotifyClient();
      published = [];
      relay = _Relay.divineAccepts;
      alertsOn = true;
      inboxUnreadable = false;
      selfCopiesPublish = true;
      holdRecipientPublish = null;
      recipientPublishStarted = Completer<void>();
      tickets = DmPushTickets(
        notifyUrl: _notifyUrl,
        dao: db.dmPushTicketsDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: db.outgoingDmsDao,
        hiddenPeers: (_) => const {},
        mayIssue: (_) async => true,
      );

      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(
        () => nostrClient.configuredRelays,
      ).thenReturn(const [_divineRelay, _otherRelay]);
      when(() => nostrClient.isRelayAllowed(any())).thenReturn(true);
      // The Divine relay's own OK, watched apart from the publish outcome.
      when(
        () => nostrClient.watchRelayAcceptance(
          any(),
          relayUrl: any(named: 'relayUrl'),
          within: any(named: 'within'),
        ),
      ).thenAnswer((invocation) async {
        watches.add((
          wrapId: invocation.positionalArguments.first as String,
          relayUrl: invocation.namedArguments[#relayUrl] as String,
          within: invocation.namedArguments[#within] as Duration,
        ));
        final gates = ackGates;
        if (gates != null) {
          final gate = Completer<bool>();
          gates.add(gate);
          return gate.future;
        }
        final held = holdDivineAck;
        if (held != null) return held.future;
        return relay == _Relay.divineAccepts;
      });
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          tempRelays: any(named: 'tempRelays'),
          relayTypes: any(named: 'relayTypes'),
          sendAfterAuth: any(named: 'sendAfterAuth'),
          useCache: any(named: 'useCache'),
          useQueryPool: any(named: 'useQueryPool'),
          timeout: any(named: 'timeout'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          acceptRelayClosedWhenOthersAnswered: any(
            named: 'acceptRelayClosedWhenOthersAnswered',
          ),
          silentRelayTimeout: any(named: 'silentRelayTimeout'),
        ),
      ).thenAnswer(
        (_) async => (
          events: const <Event>[],
          timedOut: false,
          noRelays: inboxUnreadable,
        ),
      );
      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          diagnosticTag: any(named: 'diagnosticTag'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        if (!recipientPublishStarted.isCompleted) {
          recipientPublishStarted.complete();
        }
        await holdRecipientPublish?.future;
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: switch (relay) {
            _Relay.divineAccepts => const [_divineRelay],
            _Relay.otherOnly => const [_otherRelay],
            _ => const <String>[],
          },
          rejectedBy: relay == _Relay.divineRefuses
              ? const {_divineRelay: 'invalid: created_at too old'}
              : const <String, String>{},
          noResponseFrom: switch (relay) {
            _Relay.staysSilent => const [_divineRelay],
            _Relay.otherOnly => const [_divineRelay],
            _ => const <String>[],
          },
        );
      });
      when(
        () => nostrClient.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        if (!selfCopiesPublish) return const PublishFailed();
        return PublishSuccess(event: event);
      });

      repository = buildRepository();
    });

    tearDown(() async {
      // Stopping cancels the alert retries and ACK deadlines, which would
      // otherwise fire into the closed database after the test.
      for (final made in built) {
        await made.stopListening();
      }
      await db.close();
    });

    /// Checks [request] is the one for [wrap] and [ticket]: the exact
    /// canonical body, and a NIP-98 proof signed by the wrap's own ephemeral
    /// key that binds the method, URL and the SHA-256 of that body.
    void expectRequestFor(_Request request, Event wrap, String ticket) {
      expect(request.url, equals(_notifyUrl));
      expect(
        request.body,
        equals('{"wrapId":"${wrap.id}","ticket":"$ticket"}'),
      );
      expect(request.authorization, startsWith('Nostr '));
      final proof = Event.fromJson(
        jsonDecode(
              utf8.decode(base64Decode(request.authorization.substring(6))),
            )
            as Map<String, dynamic>,
      );
      expect(proof.kind, equals(EventKind.httpAuth));
      expect(proof.pubkey, equals(wrap.pubkey));
      expect(proof.isValid && proof.isSigned, isTrue);
      expect(
        proof.tags,
        equals([
          ['u', _notifyUrl.toString()],
          ['method', 'POST'],
          ['payload', sha256.convert(utf8.encode(request.body)).toString()],
        ]),
      );
    }

    group('one-to-one sends', () {
      test('asks once for a contact who gave a ticket, after the notify '
          'relay stores the wrap', () async {
        await receiveTicket(peer, peerTicket);

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, hasLength(1));
        final wrap = wrapsTo(peer).single;
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
        expect(watches.single.wrapId, equals(wrap.id));
        expect(watches.single.relayUrl, equals(_divineRelay));
        expect(watches.single.within, equals(dmNotifyAckWindow));
        expect(
          await requests.find(owner, wrap.id),
          isNull,
          reason: 'a request the relay took is cleared',
        );
      });

      test('asks nothing of a recipient who gave no ticket', () async {
        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      test('asks nothing when only a third-party relay stored the wrap, '
          'though the notify relay was sent it', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.otherOnly;

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
        expect(
          (await requests.find(owner, wrapsTo(peer).single.id))?.divineAcked,
          isFalse,
          reason: 'another instance may ACK until the stored watch expires',
        );
      });

      test('asks once when the Divine relay ACKs after a faster relay '
          'settled the send, within the watch', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.otherOnly;
        holdDivineAck = Completer<bool>();

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();
        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
        final wrap = wrapsTo(peer).single;
        final waiting = await requests.find(owner, wrap.id);
        expect(waiting!.delivered, isTrue);
        expect(waiting.divineAcked, isFalse);

        holdDivineAck!.complete(true);
        await notifyClient.untilRequests(1);
        await settle();

        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
      });

      test('asks nothing for a send held on an unreadable inbox', () async {
        await receiveTicket(peer, peerTicket);
        inboxUnreadable = true;

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isFalse);
        expect(result.retryablePending, isTrue);
        expect(notifyClient.requests, isEmpty);
        expect(await requests.find(owner, wrapsTo(peer).single.id), isNull);
      });

      test('asks nothing while the switch is off, and signs no proof for '
          'the wrap', () async {
        await receiveTicket(peer, peerTicket);
        alertsOn = false;
        relay = _Relay.staysSilent;

        final unconfirmed = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        final row = await outgoingDao.getById(unconfirmed.queuedRumorId!);
        expect(row!.unconfirmedRecipientWrapJson, isNotNull);
        expect(await requests.find(owner, wrapsTo(peer).single.id), isNull);
        expect(watches, isEmpty);

        relay = _Relay.divineAccepts;
        final delivered = await repository.recoverFullSend(
          rumorId: unconfirmed.queuedRumorId!,
        );
        await settle();

        expect(delivered.success, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      test('asks once when the relay refuses the request: a refusal is '
          'never retried', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.outcome = DmNotifyOutcome.rejected;

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, hasLength(1));
      });

      test('asks nothing without notify wiring', () async {
        await receiveTicket(peer, peerTicket);
        repository = buildRepository(withNotify: false);

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      test('a message to the sender itself asks nothing', () async {
        // Messaging yourself is allowed (#11769), but never alerts.
        final result = await repository.sendMessage(
          recipientPubkey: owner,
          content: 'note to self',
        );
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      test('a file message asks too', () async {
        await receiveTicket(peer, peerTicket);

        final result = await repository.sendFileMessage(
          recipientPubkey: peer,
          fileUrl: 'https://blossom.example/file',
          fileMetadata: const DmFileMetadata(
            fileType: 'image/jpeg',
            encryptionAlgorithm: 'aes-gcm',
            decryptionKey: 'key',
            decryptionNonce: 'nonce',
            fileHash: 'hash',
          ),
        );
        await notifyClient.untilRequests(1);

        expect(result.success, isTrue);
        expectRequestFor(
          notifyClient.requests.single,
          wrapsTo(peer).single,
          peerTicket,
        );
      });

      test('the message stays delivered when the notify service is down, '
          'within a bounded number of attempts', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.outcome = DmNotifyOutcome.retryable;

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(3);
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, hasLength(3));
        expect(
          notifyClient.requests.map((request) => request.body).toSet(),
          hasLength(1),
          reason: 'every attempt sends the same bytes',
        );
        expect(await outgoingDao.getById(result.rumorEventId!), isNull);
        expect(await requests.find(owner, wrapsTo(peer).single.id), isNull);
      });

      test('asks nothing when the account switches before the delivery is '
          'recorded', () async {
        await receiveTicket(peer, peerTicket);
        holdRecipientPublish = Completer<void>();

        final sending = repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await recipientPublishStarted.future;
        repository.setCredentials(
          userPubkey: getPublicKey(_otherOwnerKey),
          signer: _IsolateSigner(_otherOwnerKey),
          messageService: messageServiceFor(_otherOwnerKey),
        );
        holdRecipientPublish!.complete();
        await sending;
        await settle();

        expect(wrapsTo(peer), hasLength(1));
        expect(notifyClient.requests, isEmpty);
      });

      test('asks nothing when the send was deleted before its delivery was '
          'recorded', () async {
        await receiveTicket(peer, peerTicket);
        holdRecipientPublish = Completer<void>();

        final sending = repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await recipientPublishStarted.future;
        final rowId = (await outgoingDao.getAllForOwner(owner)).single.id;
        expect(await repository.cancelOutgoingSend(rumorId: rowId), isTrue);
        holdRecipientPublish!.complete();
        await sending;
        await settle();

        expect(notifyClient.requests, isEmpty);
        expect(await outgoingDao.getById(rowId), isNull);
        final kept = await requests.find(owner, wrapsTo(peer).single.id);
        expect(kept?.wrapId, isNull);
      });
    });

    group('with DM alerts off', () {
      late _RecordingPushTickets recordingTickets;
      late _AlertRecordingMessageService service;

      setUp(() async {
        recordingTickets = _RecordingPushTickets(
          notifyUrl: _notifyUrl,
          dao: db.dmPushTicketsDao,
          conversationsDao: db.conversationsDao,
          outgoingDmsDao: db.outgoingDmsDao,
          hiddenPeers: (_) => const {},
          mayIssue: (_) async => true,
        );
        tickets = recordingTickets;
        service = _AlertRecordingMessageService(
          signer: _IsolateSigner(_ownerKey),
          senderPublicKey: owner,
          nostrService: nostrClient,
          sendPolicy: (_) async => DmSendPolicyDecision.allowed,
          isOffline: () async => false,
          isolateGiftWrapBatchBuilder: buildGiftWrapBatch,
        );
        repository = buildRepository(messageService: service);
        await receiveTicket(peer, peerTicket);
        alertsOn = false;
      });

      /// Checks no send asked for an alert, so no proof was signed and no
      /// ticket left this device, and that no ticket was read for one.
      void expectNoAlertAsked() {
        expect(service.asked, isNotEmpty, reason: 'precondition: it sent');
        for (final send in service.asked) {
          expect(send.notify, isNull);
          expect(send.notifyRelayUrl, isNull);
        }
        expect(recordingTickets.notifyLookups, isEmpty);
      }

      /// Turns alerts on and checks [send] then asks for the alert, so the
      /// recording above can see one, and posts it.
      Future<void> expectAlertAskedWith(
        Future<NIP17SendResult> Function() send,
      ) async {
        alertsOn = true;
        service.asked.clear();

        expect((await send()).success, isTrue);
        await notifyClient.untilRequests(1);
        await settle();

        expect(service.asked.single.notify?.recipientPubkey, equals(peer));
        expect(service.asked.single.notifyRelayUrl, equals(_divineRelay));
        expect(recordingTickets.notifyLookups, equals([peer]));
      }

      test('a message asks the message service for no alert and reads no '
          'ticket for one', () async {
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );

        expect(sent.success, isTrue);
        expectNoAlertAsked();
        await expectAlertAskedWith(
          () => repository.sendMessage(recipientPubkey: peer, content: 'again'),
        );
      });

      test('a file asks the message service for no alert and reads no ticket '
          'for one', () async {
        Future<NIP17SendResult> sendFile(String url) =>
            repository.sendFileMessage(
              recipientPubkey: peer,
              fileUrl: url,
              fileMetadata: const DmFileMetadata(
                fileType: 'image/jpeg',
                encryptionAlgorithm: 'aes-gcm',
                decryptionKey: 'key',
                decryptionNonce: 'nonce',
                fileHash: 'hash',
              ),
            );

        expect(
          (await sendFile('https://blossom.example/first')).success,
          isTrue,
        );
        expectNoAlertAsked();
        await expectAlertAskedWith(
          () => sendFile('https://blossom.example/second'),
        );
      });
    });

    group('wraps a signer backend builds', () {
      NIP17MessageService keycastService(_KeycastStyleSigner signer) =>
          NIP17MessageService(
            signer: signer,
            senderPublicKey: owner,
            nostrService: nostrClient,
            sendPolicy: (_) async => DmSendPolicyDecision.allowed,
            isOffline: () async => false,
          );

      test(
        'closing the grant during transport parks the exact queued rumor',
        () async {
          final entered = Completer<bool Function()?>();
          final release = Completer<void>();
          when(
            () => nostrClient.publishEventAwaitOk(
              any(),
              targetRelays: any(named: 'targetRelays'),
              timeout: any(named: 'timeout'),
              diagnosticTag: any(named: 'diagnosticTag'),
              canPublish: any(named: 'canPublish'),
            ),
          ).thenAnswer((call) async {
            final permission =
                call.namedArguments[#canPublish] as bool Function()?;
            entered.complete(permission);
            await release.future;
            final wrap = call.positionalArguments.single as Event;
            if (permission?.call() != false) published.add(wrap);
            return PublishOutcome(
              eventId: wrap.id,
              acceptedBy: const [],
              rejectedBy: const {},
              noResponseFrom: const [],
            );
          });
          final queued = await repository.enqueueSend(
            recipientPubkey: peer,
            content: 'originating rumor',
          );
          final id = queued.queuedRumorId!;
          final row = (await outgoingDao.getById(id))!;
          expect(
            DmPushTickets.ticketIn(
              Event.fromJson(
                jsonDecode(row.rumorEventJson) as Map<String, dynamic>,
              ),
            ),
            isNotNull,
          );
          final sending = repository.recoverFullSend(rumorId: id);
          final permission = await entered.future;
          expect(permission?.call(), isTrue);
          expect(await tickets.revokePeer(owner, peer), 1);
          expect(permission?.call(), isFalse);
          release.complete();
          final outcome = await sending;
          expect(outcome.success, isFalse);
          expect(wrapsTo(peer), isEmpty);
          final retained = await outgoingDao.getById(id);
          expect(retained?.rumorEventJson == row.rumorEventJson, isTrue);
        },
      );

      for (final atPublish in [false, true]) {
        test('a revoked issued ticket stops a tagged DM before '
            '${atPublish ? 'relay publish' : 'batch signing'}', () async {
          final hidden = <String>{};
          tickets = DmPushTickets(
            notifyUrl: _notifyUrl,
            dao: db.dmPushTicketsDao,
            conversationsDao: db.conversationsDao,
            outgoingDmsDao: db.outgoingDmsDao,
            hiddenPeers: (_) => hidden,
            mayIssue: (_) async => true,
          );
          final signer = _GatedSigner(_ownerKey);
          repository = buildRepository(messageService: keycastService(signer));
          final queued = await repository.enqueueSend(
            recipientPubkey: peer,
            content: 'hello',
          );
          final id = queued.queuedRumorId!;
          final row = (await outgoingDao.getById(id))!;
          final rumor = Event.fromJson(
            jsonDecode(row.rumorEventJson) as Map<String, dynamic>,
          );
          expect(DmPushTickets.ticketIn(rumor) != null, isTrue);
          final send = repository.recoverFullSend(rumorId: id);
          await signer.readingKey.future;
          if (atPublish) {
            signer.onBatch = () => hidden.add(peer);
          } else {
            expect(await tickets.revokePeer(owner, peer), 1);
          }
          signer.releaseKey.complete();
          expect((await send).success, isFalse);
          expect(signer.taggedRumors, atPublish ? [true] : isEmpty);
          expect(wrapsTo(peer), isEmpty);
          expect(notifyClient.requests.length, 0);
          expect(
            (await outgoingDao.getById(id))?.rumorEventJson,
            row.rumorEventJson,
          );
        });
      }

      for (final duringBuild in [true, false]) {
        test('a changed DM policy stops a tagged send before '
            '${duringBuild ? 'publishing' : 'signing'}', () async {
          var allowed = true;
          final signer = _GatedSigner(_ownerKey);
          repository = buildRepository(
            messageService: NIP17MessageService(
              signer: signer,
              senderPublicKey: owner,
              nostrService: nostrClient,
              sendPolicy: (_) async => allowed
                  ? DmSendPolicyDecision.allowed
                  : DmSendPolicyDecision.terminallyBlockedRetain,
              isOffline: () async => false,
            ),
          );
          final sending = repository.sendMessage(
            recipientPubkey: peer,
            content: 'hello',
          );
          await signer.readingKey.future;
          if (duringBuild) {
            signer.onBatch = () => allowed = false;
          } else {
            allowed = false;
          }
          signer.releaseKey.complete();
          expect((await sending).blocked, isTrue);
          expect(signer.taggedRumors, duringBuild ? [true] : isEmpty);
          expect(wrapsTo(peer), isEmpty);
        });
      }

      test(
        'a policy refusal during batch signing prevents fallback signing',
        () async {
          var allowed = true;
          final signer = _FallbackSigner(_ownerKey)
            ..onBatch = () => allowed = false;
          repository = buildRepository(
            messageService: NIP17MessageService(
              signer: signer,
              senderPublicKey: owner,
              nostrService: nostrClient,
              sendPolicy: (_) async => allowed
                  ? DmSendPolicyDecision.allowed
                  : DmSendPolicyDecision.terminallyBlockedRetain,
              isOffline: () async => false,
            ),
          );
          final sent = await repository.sendMessage(
            recipientPubkey: peer,
            content: 'hello',
          );
          expect(allowed, isFalse);
          expect(sent.blocked, isTrue);
          expect(signer.individualSignatures, 0);
          expect(wrapsTo(peer), isEmpty);
        },
      );

      test('a prebuilt wrap cannot replay a revoked grant', () async {
        final signer = _KeycastStyleSigner(_ownerKey);
        repository = buildRepository(messageService: keycastService(signer));
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        final id = first.queuedRumorId!;
        final queued = (await outgoingDao.getById(id))!;
        expect(queued.unconfirmedRecipientWrapJson, isNotNull);
        expect(signer.taggedRumors, [true]);
        expect(wrapsTo(peer), hasLength(1));

        expect(await tickets.revokePeer(owner, peer), 1);
        relay = _Relay.divineAccepts;
        final retried = await repository.recoverFullSend(rumorId: id);
        expect(retried.blocked, isTrue);
        expect(signer.sentIds, [id]);
        expect(wrapsTo(peer), hasLength(1));
        expect(
          (await outgoingDao.getById(id))?.rumorEventJson,
          queued.rumorEventJson,
        );
      });

      test('a committed grant keeps its ID with issuance off and suppresses '
          'a fresh proof', () async {
        var enabled = true;
        tickets = DmPushTickets(
          notifyUrl: _notifyUrl,
          dao: db.dmPushTicketsDao,
          conversationsDao: db.conversationsDao,
          outgoingDmsDao: db.outgoingDmsDao,
          hiddenPeers: (_) => const {},
          mayIssue: (_) async => enabled,
        );
        await receiveTicket(peer, peerTicket);
        final signer = _KeycastStyleSigner(_ownerKey);
        repository = buildRepository(messageService: keycastService(signer));
        final queued = await repository.enqueueSend(
          recipientPubkey: peer,
          content: 'hello',
        );
        final id = queued.queuedRumorId!;
        enabled = false;
        expect((await repository.recoverFullSend(rumorId: id)).success, isTrue);
        expect(signer.taggedRumors, [true]);
        expect(signer.sentIds, [id]);
        expect(signer.proofs.length, 0);
        expect(notifyClient.requests.length, 0);
      });

      for (final duringLookup in [true, false]) {
        final lookup = duringLookup ? 'ticket' : 'signer';
        test('withdrawing alert consent during $lookup '
            'lookup still delivers without requesting a proof', () async {
          await receiveTicket(peer, peerTicket);
          final held = _HeldReceivedTicketDao(db);
          tickets = DmPushTickets(
            notifyUrl: _notifyUrl,
            dao: duringLookup ? held : db.dmPushTicketsDao,
            conversationsDao: db.conversationsDao,
            outgoingDmsDao: db.outgoingDmsDao,
            hiddenPeers: (_) => const {},
            mayIssue: (_) async => true,
          );
          final signer = _GatedSigner(_ownerKey);
          repository = buildRepository(messageService: keycastService(signer));
          final sending = repository.sendMessage(
            recipientPubkey: peer,
            content: 'hello',
          );
          await (duringLookup ? held.reading : signer.readingKey).future;
          alertStatus = off;
          held.release.complete();
          signer.releaseKey.complete();
          expect((await sending).success, isTrue);
          expect(wrapsTo(peer), hasLength(1));
          expect(signer.proofs.length, 0);
          expect(notifyClient.requests.length, 0);
        });
      }

      for (final binding in [null, 'https://other.example/notify']) {
        test('a ${binding == null ? 'legacy' : 'different endpoint'} ticket '
            'never reaches the proof signer', () async {
          await db.dmPushTicketsDao.store(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.received,
            ticket: peerTicket,
            updatedAt: 1700000000,
            notifyUrl: binding,
          );
          final signer = _KeycastStyleSigner(_ownerKey);
          repository = buildRepository(messageService: keycastService(signer));
          final sent = await repository.sendMessage(
            recipientPubkey: peer,
            content: 'hello',
          );

          expect(sent.success, isTrue);
          expect(signer.proofs.length, 0);
          expect(notifyClient.requests.length, 0);
        });
      }

      test('an account switch during signer lookup builds no proof', () async {
        await receiveTicket(peer, peerTicket);
        final signer = _GatedSigner(_ownerKey);
        repository = buildRepository(messageService: keycastService(signer));
        final sending = repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await signer.readingKey.future;
        repository.setCredentials(
          userPubkey: getPublicKey(_otherOwnerKey),
          signer: _IsolateSigner(_otherOwnerKey),
          messageService: messageServiceFor(_otherOwnerKey),
        );
        signer.releaseKey.complete();
        await sending;

        expect(signer.proofs.length, 0);
        expect(published, isEmpty);
      });

      test('the proof the backend signed is asked with, exactly as a '
          'locally signed one', () async {
        await receiveTicket(peer, peerTicket);
        final signer = _KeycastStyleSigner(_ownerKey);
        repository = buildRepository(messageService: keycastService(signer));

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(result.success, isTrue);
        final wrap = wrapsTo(peer).single;
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
        final signed = jsonEncode(signer.proofs.single);
        expect(
          notifyClient.requests.single.authorization,
          equals('Nostr ${base64Encode(utf8.encode(signed))}'),
          reason: 'the bytes the backend signed, not a rebuilt proof',
        );
        expect(await requests.find(owner, wrap.id), isNull);
      });

      test('an unconfirmed wrap keeps the backend proof, and sends it once '
          'that wrap is stored', () async {
        await receiveTicket(peer, peerTicket);
        final signer = _KeycastStyleSigner(_ownerKey);
        repository = buildRepository(messageService: keycastService(signer));
        relay = _Relay.staysSilent;

        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(first.retryablePending, isTrue, reason: 'precondition: soft');
        final wrap = wrapsTo(peer).single;
        final kept = (await requests.find(owner, wrap.id))!;
        expect(kept.proofJson, equals(jsonEncode(signer.proofs.single)));
        expect(
          kept.requestBody,
          equals('{"wrapId":"${wrap.id}","ticket":"$peerTicket"}'),
        );

        relay = _Relay.divineAccepts;
        final retried = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(retried.success, isTrue);
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
      });

      test('an older backend that signs no proof still delivers the message '
          'and asks nothing', () async {
        await receiveTicket(peer, peerTicket);
        repository = buildRepository(
          messageService: keycastService(
            _KeycastStyleSigner(_ownerKey, signsProofs: false),
          ),
        );

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isTrue);
        expect(wrapsTo(peer), hasLength(1));
        expect(notifyClient.requests, isEmpty);
      });
    });

    group('kept wraps and recovery', () {
      test('an unconfirmed wrap keeps its proof, and sending that same wrap '
          'again asks exactly once', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();
        expect(first.retryablePending, isTrue, reason: 'precondition: soft');
        expect(notifyClient.requests, isEmpty);
        final wrap = wrapsTo(peer).single;
        final kept = await requests.find(owner, wrap.id);
        expect(kept!.delivered, isFalse);
        final proof = Event.fromJson(
          jsonDecode(kept.proofJson) as Map<String, dynamic>,
        );
        expect(proof.pubkey, equals(wrap.pubkey));

        relay = _Relay.divineAccepts;
        final retried = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(retried.success, isTrue);
        expect(wrapsTo(peer).map((e) => e.id).toSet(), equals({wrap.id}));
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
      });

      test('a kept wrap sent again asks with the exact bytes it was built '
          'with, after the recipient gave a newer ticket', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await receiveTicket(peer, '9' * 64, updatedAt: 1800000000);

        relay = _Relay.divineAccepts;
        final retried = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(retried.success, isTrue);
        expect(wrapsTo(peer), hasLength(2), reason: 'the same wrap, twice');
        final wrap = wrapsTo(peer).first;
        expect(wrapsTo(peer).toSet().map((e) => e.id), equals({wrap.id}));
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
      });

      test('a replacement wrap built on recovery gets its own proof and its '
          'own request', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.divineRefuses;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();
        expect(first.success, isFalse, reason: 'precondition: refused');
        final refusedWrap = wrapsTo(peer).single;

        relay = _Relay.divineAccepts;
        final recovered = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        expect(recovered.success, isTrue);
        await notifyClient.untilRequests(1);
        await settle();

        final replacement = wrapsTo(peer).last;
        expect(replacement.id, isNot(equals(refusedWrap.id)));
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, replacement, peerTicket);
      });

      test('the kept request holds the ticket and the proof but no secret '
          'key, and is cleared once the relay takes it', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        final wrap = wrapsTo(peer).single;
        final queued = await outgoingDao.getById(first.queuedRumorId!);
        final kept = (await requests.find(owner, wrap.id))!;
        for (final value in [
          queued!.rumorEventJson,
          queued.unconfirmedRecipientWrapJson!,
          kept.requestBody,
          kept.proofJson,
        ]) {
          expect(value, isNot(contains(_ownerKey)));
          expect(
            holdsSecretKeyOf(value, wrap.pubkey),
            isFalse,
            reason: "the wrap's ephemeral key signed the proof",
          );
        }
        expect(
          holdsSecretKeyOf('"$_ownerKey"', owner),
          isTrue,
          reason: 'the scan finds a key it is shown',
        );
        expect(
          queued.unconfirmedRecipientWrapJson,
          isNot(contains(peerTicket)),
        );
        expect(
          kept.requestBody,
          equals('{"wrapId":"${wrap.id}","ticket":"$peerTicket"}'),
        );
        expect(kept.proofJson, isNot(contains(peerTicket)));
        expect(
          (jsonDecode(kept.proofJson) as Map).keys,
          unorderedEquals([
            'id',
            'pubkey',
            'created_at',
            'kind',
            'tags',
            'content',
            'sig',
          ]),
          reason: 'a signed event and nothing beside it: no ephemeral key',
        );
        expect(kept.outgoingId, equals(first.queuedRumorId));

        relay = _Relay.divineAccepts;
        selfCopiesPublish = false;
        final recovered = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        expect(recovered.success, isTrue);
        await notifyClient.untilRequests(1);
        await settle();

        expect(await requests.find(owner, wrap.id), isNull);
      });

      test('a recovery whose finalizing transaction rolls back asks nothing, '
          'and the retry that records it asks once', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        final wrap = wrapsTo(peer).single;

        relay = _Relay.divineAccepts;
        outgoingDao.failFinalize = true;
        final rolledBackResult = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        await settle();

        expect(
          rolledBackResult.success,
          isTrue,
          reason: 'the wire copy landed',
        );
        expect(notifyClient.requests, isEmpty);
        final rolledBack = (await requests.find(owner, wrap.id))!;
        expect(rolledBack.delivered, isFalse);
        expect(rolledBack.divineAcked, isTrue);

        outgoingDao.failFinalize = false;
        final retried = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(retried.success, isTrue);
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
      });

      test("a kept wrap's request is dropped when a relay refuses that wrap "
          'for good', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        final wrap = wrapsTo(peer).single;
        expect(await requests.find(owner, wrap.id), isNotNull);

        relay = _Relay.divineRefuses;
        final refused = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        await settle();

        expect(refused.success, isFalse);
        expect(wrapsTo(peer).last.id, equals(wrap.id));
        expect(await requests.find(owner, wrap.id), isNull);
        expect(notifyClient.requests, isEmpty);
      });
    });

    group('late ACK races', () {
      test('a settle that read the request before its late ACK landed does '
          'not discard it', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.otherOnly;
        holdDivineAck = Completer<bool>();
        final gated = gatedRequests = _GatedNotifyRequestsDao(db);
        repository = buildRepository();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(sent.success, isTrue);
        await settle();
        final wrap = wrapsTo(peer).single;
        // The ACK lands in the last moment of the watch, when its stored
        // deadline has already passed.
        await (db.update(db.dmNotifyRequests)..where(
              (t) => t.ownerPubkey.equals(owner) & t.wrapId.equals(wrap.id),
            ))
            .write(const DmNotifyRequestsCompanion(ackWatchUntil: Value(1)));

        // A settle reads the request as not ACKed and holds that read while
        // the ACK lands and is recorded.
        gated.gate = Completer<void>();
        unawaited(repository.resumeRecipientAlerts());
        await settle();
        holdDivineAck!.complete(true);
        await settle();
        expect((await requests.find(owner, wrap.id))!.divineAcked, isTrue);

        final gate = gated.gate!;
        gated.gate = null;
        gate.complete();
        await notifyClient.untilRequests(1);
        await settle();

        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
      });

      test(
        'a shorter watch in another repository preserves the later ACK',
        () async {
          await receiveTicket(peer, peerTicket);
          ackGates = [];
          relay = _Relay.staysSilent;
          final first = await repository.sendMessage(
            recipientPubkey: peer,
            content: 'hello',
          );
          expect(first.retryablePending, isTrue);
          final wrap = wrapsTo(peer).single;
          relay = _Relay.otherOnly;
          final later = buildRepository(
            alertNow: () => DateTime.now().add(const Duration(seconds: 5)),
          );
          final retried = await later.recoverFullSend(
            rumorId: first.queuedRumorId!,
          );
          expect(retried.success, isTrue);
          expect(ackGates, hasLength(2));
          ackGates![0].complete(false);
          await settle();
          expect((await requests.find(owner, wrap.id))?.delivered, isTrue);
          ackGates![1].complete(true);
          await notifyClient.untilRequests(1);
          expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
          await settle();
          expect(await requests.find(owner, wrap.id), isNull);
          await later.stopListening();
        },
      );

      test('an earlier watch of the same wrap ending without an ACK does not '
          'discard a request a later watch may still confirm', () async {
        await receiveTicket(peer, peerTicket);
        ackGates = [];
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(first.retryablePending, isTrue);
        final wrap = wrapsTo(peer).single;

        relay = _Relay.otherOnly;
        final retried = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        expect(retried.success, isTrue);
        await settle();
        expect(ackGates, hasLength(2), reason: 'two watches of one wrap');

        ackGates![0].complete(false);
        await settle();
        expect(await requests.find(owner, wrap.id), isNotNull);

        ackGates![1].complete(true);
        await notifyClient.untilRequests(1);
        await settle();

        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
      });
    });

    group('file sends a session leaves', () {
      Future<NIP17SendResult> sendFile(DmRepository from) =>
          from.sendFileMessage(
            recipientPubkey: peer,
            fileUrl: 'https://blossom.example/file',
            fileMetadata: const DmFileMetadata(
              fileType: 'image/jpeg',
              encryptionAlgorithm: 'aes-gcm',
              decryptionKey: 'key',
              decryptionNonce: 'nonce',
              fileHash: 'hash',
            ),
          );

      test(
        'a retained file grant cannot publish in another environment',
        () async {
          const meta = DmFileMetadata(
            fileType: 'image/jpeg',
            encryptionAlgorithm: 'aes-gcm',
            decryptionKey: 'key',
            decryptionNonce: 'nonce',
            fileHash: 'hash',
          );
          late Event original;
          relay = _Relay.staysSilent;
          final first = await repository.sendFileMessage(
            recipientPubkey: peer,
            fileUrl: 'https://blossom.example/file',
            fileMetadata: meta,
            onRumorCreated: (r) => original = r,
          );
          expect(first.success, isFalse);
          expect(DmPushTickets.ticketIn(original), isNotNull);
          final originalBytes = jsonEncode(original.toJson());
          final count = wrapsTo(peer).length;
          expect(count, 1);
          final endpoint = Uri.parse('https://alternate.example/notify');
          tickets = DmPushTickets(
            notifyUrl: endpoint,
            dao: db.dmPushTicketsDao,
            conversationsDao: db.conversationsDao,
            outgoingDmsDao: db.outgoingDmsDao,
            hiddenPeers: (_) => const {},
            mayIssue: (_) async => false,
          );
          final other = buildRepository(notifyUrl: endpoint);
          relay = _Relay.divineAccepts;
          final result = await other.sendFileMessage(
            recipientPubkey: peer,
            fileUrl: original.content,
            fileMetadata: meta,
            rumor: original,
          );
          expect(result.blocked, isTrue);
          expect(wrapsTo(peer), hasLength(count));
          expect(jsonEncode(original.toJson()) == originalBytes, isTrue);
          await other.stopListening();
        },
      );

      test('an account switch as the request is stored leaves no request, '
          'and the send reports the switch', () async {
        await receiveTicket(peer, peerTicket);
        final storing = gatedRequests = _GatedNotifyRequestsDao(db);
        final sending = buildRepository();
        storing.onKeep = () => sending.setCredentials(
          userPubkey: getPublicKey(_otherOwnerKey),
          signer: _IsolateSigner(_otherOwnerKey),
          messageService: messageServiceFor(_otherOwnerKey),
        );

        final result = await sendFile(sending);
        await settle();

        expect(storing.calls, contains('keep'));
        expect(result.success, isFalse);
        expect(notifyClient.requests, isEmpty);
        expect(await requests.find(owner, wrapsTo(peer).single.id), isNull);
      });

      test('a stop as the delivery is recorded leaves no request, and the '
          'send reports the delivery its self-copy brings back', () async {
        await receiveTicket(peer, peerTicket);
        final recording = gatedRequests = _GatedNotifyRequestsDao(db);
        final sending = buildRepository();
        recording.onMarkDelivered = () => unawaited(sending.stopListening());

        final result = await sendFile(sending);
        await settle();

        expect(recording.calls, contains('markDelivered'));
        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
        expect(await requests.find(owner, wrapsTo(peer).single.id), isNull);
      });
    });

    group('cancelled sends', () {
      test('cancelling a queued send drops its kept request', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        final wrap = wrapsTo(peer).single;
        expect(await requests.find(owner, wrap.id), isNotNull);

        expect(
          await repository.cancelOutgoingSend(rumorId: first.queuedRumorId!),
          isTrue,
        );

        expect(await requests.find(owner, wrap.id), isNull);
      });

      test("a queued send's request is dropped with its row after an account "
          'switch, under the account that sent it', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        final wrap = wrapsTo(peer).single;
        repository.setCredentials(
          userPubkey: getPublicKey(_otherOwnerKey),
          signer: _IsolateSigner(_otherOwnerKey),
          messageService: messageServiceFor(_otherOwnerKey),
        );

        await outgoingDao.deleteById(first.queuedRumorId!);

        expect(await requests.find(owner, wrap.id), isNull);
      });
    });

    group('failures', () {
      test('a programming error is reported as a bare type, never with the '
          'ticket', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.throwsError = StateError('broke on $peerTicket');

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(result.success, isTrue);
        await notifyClient.untilRequests(1);
        await settle();

        expect(reported, hasLength(1));
        expect(
          reported.single.site,
          equals(DmRepositoryReportableSites.recipientAlertUnexpectedFailure),
        );
        expect(reported.single.error, isA<StateError>());
        expect(reported.single.error.toString(), isNot(contains(peerTicket)));
      });

      test('an ordinary failure is not reported', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.throwsException = Exception('socket closed');

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(result.success, isTrue);
        expect(reported, isEmpty);
      });

      test("a recipient's ticket that cannot be read costs the alert, never "
          'the message, and is reported as a bare type', () async {
        await receiveTicket(peer, peerTicket);
        tickets = DmPushTickets(
          notifyUrl: _notifyUrl,
          dao: _FailingReceivedTicketsDao(
            db,
            () => throw StateError('corrupt row $peerTicket'),
          ),
          conversationsDao: db.conversationsDao,
          outgoingDmsDao: db.outgoingDmsDao,
          hiddenPeers: (_) => const {},
          mayIssue: (_) async => true,
        );
        repository = buildRepository();

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isTrue);
        expect(wrapsTo(peer), hasLength(1));
        expect(notifyClient.requests, isEmpty);
        expect(reported, hasLength(1));
        expect(
          reported.single.site,
          equals(DmRepositoryReportableSites.pushTicketReadUnexpectedFailure),
        );
        expect(reported.single.error.toString(), isNot(contains(peerTicket)));
      });

      test('an alert the store cannot keep costs the alert, never the '
          'message', () async {
        await receiveTicket(peer, peerTicket);
        requests = _FailingKeepNotifyRequestsDao(
          db,
          () => throw StateError('constraint failed on $peerTicket'),
        );
        repository = buildRepository();

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isTrue);
        expect(wrapsTo(peer), hasLength(1));
        expect(notifyClient.requests, isEmpty);
        expect(reported, hasLength(1));
        expect(
          reported.single.site,
          equals(DmRepositoryReportableSites.recipientAlertUnexpectedFailure),
        );
        expect(reported.single.error.toString(), isNot(contains(peerTicket)));
      });
    });

    group('after a restart', () {
      final restoredWrap = 'd' * 64;

      Future<void> storeAwaitingAck(int deadline) async {
        await requests.keep(
          ownerPubkey: owner,
          wrapId: restoredWrap,
          outgoingId: null,
          requestBody: '{}',
          proofJson: '{}',
          expiresAt: deadline + 100,
          ackWatchUntil: deadline,
        );
        await requests.markDelivered(owner, restoredWrap);
      }

      testWidgets('a restored unacked request is discarded at its deadline '
          'without another resume', (tester) async {
        final now = tester.binding.clock.now;
        await tester.pump(const Duration(milliseconds: 250));
        final deadline = now().millisecondsSinceEpoch ~/ 1000 + 5;
        await storeAwaitingAck(deadline);
        final observed = gatedRequests = _GatedNotifyRequestsDao(db);
        final restarted = buildRepository(alertNow: now, onFakeClock: true);
        await restarted.resumeRecipientAlerts();
        await restarted.resumeRecipientAlerts();
        final remaining = DateTime.fromMillisecondsSinceEpoch(
          deadline * 1000,
        ).difference(now());
        await tester.pump(remaining - const Duration(milliseconds: 1));
        expect((await requests.find(owner, restoredWrap))?.delivered, isTrue);
        await tester.pump(const Duration(milliseconds: 1));
        expect((await requests.find(owner, restoredWrap))?.delivered, isNull);
        expect(notifyClient.requests, isEmpty);
        expect(observed.calls.where((c) => c == 'find'), hasLength(3));
      });

      testWidgets(
        'a renewed watch between read and delete reschedules expiry',
        (tester) async {
          final now = tester.binding.clock.now;
          final first = now().millisecondsSinceEpoch ~/ 1000 + 5;
          await storeAwaitingAck(first);
          final held = gatedRequests = _GatedNotifyRequestsDao(db)
            ..holdRead = 2
            ..gate = Completer<void>();
          await buildRepository(
            alertNow: now,
            onFakeClock: true,
          ).resumeRecipientAlerts();
          await tester.pump(const Duration(seconds: 5));
          expect(held.reading.isCompleted, isTrue);
          await storeAwaitingAck(first + 5);
          held.gate!.complete();
          await tester.pump();
          expect(held.calls, contains('discardUnacked'));
          expect(
            (await requests.find(owner, restoredWrap))?.ackWatchUntil,
            first + 5,
          );
          await tester.pump(const Duration(seconds: 5));
          expect(await requests.find(owner, restoredWrap), isNull);
        },
      );

      testWidgets('an ACK recorded during the deadline read preserves the '
          'delivered request', (tester) async {
        final now = tester.binding.clock.now;
        final deadline = now().millisecondsSinceEpoch ~/ 1000 + 5;
        await storeAwaitingAck(deadline);
        final held = gatedRequests = _GatedNotifyRequestsDao(db)
          ..holdRead = 2
          ..gate = Completer<void>();
        // Hold off posting so the acknowledged row can be inspected.
        alertStatus = DmNotifyStatus.unknown;
        await buildRepository(
          alertNow: now,
          onFakeClock: true,
        ).resumeRecipientAlerts();
        await tester.pump(const Duration(seconds: 5));
        expect(held.reading.isCompleted, isTrue);
        expect(await requests.markAcked(owner, restoredWrap), isTrue);
        held.gate!.complete();
        await tester.pump();
        expect(held.calls, contains('discardUnacked'));
        expect((await requests.find(owner, restoredWrap))?.divineAcked, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      for (final switchOwner in [false, true]) {
        final end = switchOwner ? 'switching accounts' : 'stopping listening';
        for (final duringRead in [false, true]) {
          final timing = duringRead ? 'during' : 'before';
          testWidgets('$end $timing the deadline read preserves the row', (
            tester,
          ) async {
            final now = tester.binding.clock.now;
            final deadline = now().millisecondsSinceEpoch ~/ 1000 + 5;
            await storeAwaitingAck(deadline);
            final observed = gatedRequests = _GatedNotifyRequestsDao(db)
              ..holdRead = 2
              ..gate = Completer<void>();
            final restarted = buildRepository(alertNow: now, onFakeClock: true);
            await restarted.resumeRecipientAlerts();
            if (duringRead) {
              await tester.pump(const Duration(seconds: 5));
              expect(observed.reading.isCompleted, isTrue);
            }
            if (switchOwner) {
              restarted.setCredentials(
                userPubkey: getPublicKey(_otherOwnerKey),
                signer: _IsolateSigner(_otherOwnerKey),
                messageService: messageServiceFor(_otherOwnerKey),
              );
            } else {
              await restarted.stopListening();
            }
            observed.gate!.complete();
            await tester.pump(const Duration(seconds: 5));
            expect(observed.reading.isCompleted, duringRead);
            expect(observed.calls, isNot(contains('discardUnacked')));
            expect(
              (await requests.find(owner, restoredWrap))?.divineAcked,
              isFalse,
            );
            expect(notifyClient.requests, isEmpty);
          });
        }
      }

      for (final read in [2, 3]) {
        for (final replacementStatus in [on, off]) {
          test(
            'switching accounts during alert read $read with '
            '${replacementStatus.name} replacement preserves the old request',
            () async {
              await receiveTicket(peer, peerTicket);
              notifyClient.hold = Completer<DmNotifyOutcome>();
              final sent = await repository.sendMessage(
                recipientPubkey: peer,
                content: 'hello',
              );
              expect(sent.success, isTrue);
              await notifyClient.untilRequests(1);
              final wrap = wrapsTo(peer).single.id;
              expect((await requests.find(owner, wrap))?.attempts, 1);
              final held = _GatedNotifyRequestsDao(db)
                ..holdRead = read
                ..gate = Completer<void>();
              gatedRequests = held;
              final client = _FakeNotifyClient();
              final resumed = buildRepository(client: client);
              final retry = resumed.resumeRecipientAlerts();
              await held.reading.future;
              resumed.setCredentials(
                userPubkey: getPublicKey(_otherOwnerKey),
                signer: _IsolateSigner(_otherOwnerKey),
                messageService: messageServiceFor(_otherOwnerKey),
              );
              alertStatus = replacementStatus;
              held.gate!.complete();
              await retry;
              expect((await requests.find(owner, wrap))?.attempts, 1);
              expect(client.requests.length, 0);
            },
          );
        }
      }

      test(
        'a restart cannot post after the final attempt was reserved',
        () async {
          await receiveTicket(peer, peerTicket);
          notifyClient.hold = Completer<DmNotifyOutcome>();
          repository = buildRepository(retryDelays: const []);
          final sent = await repository.sendMessage(
            recipientPubkey: peer,
            content: 'hello',
          );
          expect(sent.success, isTrue);
          await notifyClient.untilRequests(1);

          final restarted = _FakeNotifyClient();
          await buildRepository(
            client: restarted,
            retryDelays: const [],
          ).resumeRecipientAlerts();

          expect(restarted.requests.length, 0);
          expect(await requests.find(owner, wrapsTo(peer).single.id), isNull);
        },
      );

      test('concurrent resumes can claim the last attempt only once', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.hold = Completer<DmNotifyOutcome>();
        const delays = [Duration.zero];
        repository = buildRepository(retryDelays: delays);
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(sent.success, isTrue);
        await notifyClient.untilRequests(1);

        final winner = _FakeNotifyClient()..hold = Completer<DmNotifyOutcome>();
        final last = buildRepository(
          client: winner,
          retryDelays: delays,
        ).resumeRecipientAlerts();
        await winner.untilRequests(1);
        final competing = _FakeNotifyClient();
        await buildRepository(
          client: competing,
          retryDelays: delays,
        ).resumeRecipientAlerts();
        winner.hold!.complete(DmNotifyOutcome.retryable);
        await last;

        expect(winner.requests.length, 1);
        expect(competing.requests.length, 0);
        expect(await requests.find(owner, wrapsTo(peer).single.id), isNull);
      });

      test('a request finalized and ACKed before the process died is sent '
          'with its stored bytes', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.hold = Completer<DmNotifyOutcome>();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(sent.rumorEventId, isNotNull);
        await notifyClient.untilRequests(1);
        final interrupted = notifyClient.requests.single;

        final restartedClient = _FakeNotifyClient();
        final restarted = buildRepository(client: restartedClient);
        await restarted.resumeRecipientAlerts();
        await restartedClient.untilRequests(1);
        await settle();

        final resent = restartedClient.requests.single;
        expect(resent.body, equals(interrupted.body));
        expect(resent.authorization, equals(interrupted.authorization));
        expectRequestFor(resent, wrapsTo(peer).single, peerTicket);
        expect(await requests.find(owner, wrapsTo(peer).single.id), isNull);
      });

      test('keeps a request for the environment that signed it', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.hold = Completer<DmNotifyOutcome>();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(sent.success, isTrue);
        await notifyClient.untilRequests(1);
        final wrap = wrapsTo(peer).single;
        final beforeSwitch = await requests.find(owner, wrap.id);

        final otherClient = _FakeNotifyClient();
        final otherEnvironment = buildRepository(
          client: otherClient,
          notifyUrl: Uri.parse('https://relay.example.org/api/dm/notify'),
        );
        await otherEnvironment.resumeRecipientAlerts();

        expect(otherClient.requests, hasLength(0));
        expect(await requests.find(owner, wrap.id), beforeSwitch);

        final originalClient = _FakeNotifyClient();
        await buildRepository(client: originalClient).resumeRecipientAlerts();

        expectRequestFor(originalClient.requests.single, wrap, peerTicket);
        expect(await requests.find(owner, wrap.id), isNull);
      });

      test('a request delivered while its ACK was still awaited is '
          'discarded: that evidence died with the process', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.otherOnly;
        holdDivineAck = Completer<bool>();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(sent.rumorEventId, isNotNull);
        await settle();
        final wrap = wrapsTo(peer).single;
        final stored = (await requests.find(owner, wrap.id))!;
        expect(stored.delivered, isTrue);
        // The process died long enough ago for every watch to have ended.
        await (db.update(db.dmNotifyRequests)..where(
              (t) => t.ownerPubkey.equals(owner) & t.wrapId.equals(wrap.id),
            ))
            .write(const DmNotifyRequestsCompanion(ackWatchUntil: Value(1)));

        final restartedClient = _FakeNotifyClient();
        final restarted = buildRepository(client: restartedClient);
        await restarted.resumeRecipientAlerts();
        await settle();

        expect(restartedClient.requests, isEmpty);
        expect(await requests.find(owner, wrap.id), isNull);
      });

      test('a new instance does not discard a request whose watch is still '
          'live in the old one', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.otherOnly;
        holdDivineAck = Completer<bool>();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(sent.success, isTrue);
        await settle();
        final wrap = wrapsTo(peer).single;

        final rebuilt = buildRepository(client: _FakeNotifyClient());
        await rebuilt.resumeRecipientAlerts();
        await settle();
        expect(await requests.find(owner, wrap.id), isNotNull);

        holdDivineAck!.complete(true);
        await notifyClient.untilRequests(1);
        await settle();

        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
        await rebuilt.stopListening();
      });

      test('an ACK the old instance records after it stopped is asked for by '
          'the new one once that watch has ended', () {
        fakeAsync((async) {
          unawaited(receiveTicket(peer, peerTicket));
          relay = _Relay.otherOnly;
          holdDivineAck = Completer<bool>();
          final stopped = buildRepository(onFakeClock: true);
          NIP17SendResult? sent;
          unawaited(
            stopped
                .sendMessage(recipientPubkey: peer, content: 'hello')
                .then((result) => sent = result),
          );
          async.flushMicrotasks();
          expect(sent?.success, isTrue);
          unawaited(stopped.stopListening());

          final resumedClient = _FakeNotifyClient();
          final resumed = buildRepository(
            client: resumedClient,
            onFakeClock: true,
          );
          unawaited(resumed.resumeRecipientAlerts());
          async.flushMicrotasks();
          // The stopped instance's watch still records the ACK, but posts
          // nothing: it is no longer the account's session.
          holdDivineAck!.complete(true);
          async.flushMicrotasks();
          expect(notifyClient.requests, isEmpty);

          async.elapse(dmNotifyAckWindow + const Duration(seconds: 2));

          expect(resumedClient.requests, hasLength(1));
          expectRequestFor(
            resumedClient.requests.single,
            wrapsTo(peer).single,
            peerTicket,
          );
          unawaited(resumed.stopListening());
          async.flushMicrotasks();
        });
      });

      test('an instance stopped while it reads a delivered request leaves no '
          'wait for the other ACK watch behind', () {
        fakeAsync((async) {
          unawaited(receiveTicket(peer, peerTicket));
          relay = _Relay.otherOnly;
          holdDivineAck = Completer<bool>();
          NIP17SendResult? sent;
          unawaited(
            buildRepository(onFakeClock: true)
                .sendMessage(recipientPubkey: peer, content: 'hello')
                .then((result) => sent = result),
          );
          async.flushMicrotasks();
          expect(sent?.success, isTrue);

          final reading = gatedRequests = _GatedNotifyRequestsDao(db)
            ..gate = Completer<void>();
          final stopped = buildRepository(
            client: _FakeNotifyClient(),
            onFakeClock: true,
          );
          unawaited(stopped.resumeRecipientAlerts());
          async.flushMicrotasks();
          expect(reading.calls, equals(['deliveredFor', 'find']));
          final pendingBefore = async.pendingTimers.toSet();

          unawaited(stopped.stopListening());
          reading.gate!.complete();
          async.flushMicrotasks();

          expect(
            async.pendingTimers.where(
              (timer) => !pendingBefore.contains(timer),
            ),
            isEmpty,
          );
        });
      });

      test('with alerts off a session clears the alert store once, and its '
          'sends never touch it', () async {
        // A request an earlier session, with alerts on, left behind.
        await receiveTicket(peer, peerTicket);
        notifyClient.hold = Completer<DmNotifyOutcome>();
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(first.success, isTrue);
        await notifyClient.untilRequests(1);
        final leftover = wrapsTo(peer).single;
        expect(await requests.find(owner, leftover.id), isNotNull);

        alertsOn = false;
        final counting = gatedRequests = _GatedNotifyRequestsDao(db);
        final quiet = buildRepository(client: _FakeNotifyClient());
        await quiet.resumeRecipientAlerts();
        expect(counting.calls, equals(['clearAllForUser']));
        expect(await requests.find(owner, leftover.id), isNull);

        final sent = await quiet.sendMessage(
          recipientPubkey: peer,
          content: 'again',
        );
        await settle();

        expect(sent.success, isTrue);
        expect(counting.calls, equals(['clearAllForUser']));
      });

      test('with alerts on a send does touch the alert store', () async {
        await receiveTicket(peer, peerTicket);
        final counting = gatedRequests = _GatedNotifyRequestsDao(db);
        final loud = buildRepository();
        await loud.resumeRecipientAlerts();

        final sent = await loud.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(sent.success, isTrue);
        await notifyClient.untilRequests(1);
        await settle();

        expect(counting.calls, contains('markDelivered'));
      });

      test('a request waits, unsent and kept, while alerts are not known '
          'yet, and goes once they are on', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.hold = Completer<DmNotifyOutcome>();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(sent.success, isTrue);
        await notifyClient.untilRequests(1);
        final wrap = wrapsTo(peer).single;
        alertStatus = DmNotifyStatus.unknown;

        final waitingClient = _FakeNotifyClient();
        final waiting = buildRepository(client: waitingClient);
        await waiting.resumeRecipientAlerts();
        await settle();
        expect(waitingClient.requests, isEmpty);
        expect(await requests.find(owner, wrap.id), isNotNull);

        alertStatus = DmNotifyStatus.enabled;
        final readyClient = _FakeNotifyClient();
        final ready = buildRepository(client: readyClient);
        await ready.resumeRecipientAlerts();
        await readyClient.untilRequests(1);
        await settle();

        expectRequestFor(readyClient.requests.single, wrap, peerTicket);
        expect(await requests.find(owner, wrap.id), isNull);
      });

      test(
        'replay drops a mispaired proof before reserving or posting',
        () async {
          final key = generatePrivateKey();
          final wrap = Event(getPublicKey(key), EventKind.giftWrap, [], '');
          final proof = dmNotifyProofTemplate(
            giftWrap: wrap,
            spec: DmNotifySpec(
              recipientPubkey: peer,
              ticket: peerTicket,
              url: _notifyUrl.toString(),
            ),
          )..sign(key);
          await requests.keep(
            ownerPubkey: owner,
            wrapId: wrap.id,
            outgoingId: null,
            requestBody: dmNotifyBody(wrapId: wrap.id, ticket: '8' * 64),
            proofJson: jsonEncode(proof.toJson()),
            expiresAt: proof.createdAt + dmNotifyRequestLifetime.inSeconds,
            acked: true,
          );
          await requests.markDelivered(owner, wrap.id);
          await db.customStatement(
            'CREATE TEMP TABLE attempt_log (attempt INTEGER)',
          );
          await db.customStatement(
            'CREATE TEMP TRIGGER log_reservations AFTER UPDATE OF attempts ON '
            'dm_notify_requests BEGIN INSERT INTO attempt_log '
            'VALUES (NEW.attempts); END',
          );

          await repository.resumeRecipientAlerts();
          await settle();

          expect(
            await db.customSelect('SELECT attempt FROM attempt_log').get(),
            isEmpty,
          );
          expect(notifyClient.requests.length, 0);
          expect(await requests.find(owner, wrap.id), isNull);
        },
      );

      test('an expired request is dropped unsent', () async {
        final wrap = await leftUnsentRequest(expiresAt: 1);

        await repository.resumeRecipientAlerts();
        await settle();

        expect(notifyClient.requests, isEmpty);
        expect(await requests.find(owner, wrap.id), isNull);
      });

      test('an unreadable stored request is dropped unsent, and the log says '
          'so without its ticket', () async {
        await captureLogs();
        final wrapId = 'e' * 64;
        final inAnHour = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
        await requests.keep(
          ownerPubkey: owner,
          wrapId: wrapId,
          outgoingId: null,
          requestBody: dmNotifyBody(wrapId: wrapId, ticket: peerTicket),
          proofJson: '{}',
          expiresAt: inAnHour,
          acked: true,
        );
        await requests.markDelivered(owner, wrapId);

        await repository.resumeRecipientAlerts();
        await settle();

        expect(notifyClient.requests, isEmpty);
        expect(await requests.find(owner, wrapId), isNull);
        expect(
          loggedLines(),
          contains('DM alert dropped unsent: its stored request is unreadable'),
        );
        expect(loggedLines().join('\n'), isNot(contains(peerTicket)));
      });

      test('a request whose attempts are used up is dropped unsent, and the '
          'log says so', () async {
        await captureLogs();
        const delays = [Duration.zero];
        const attempts = 2;
        final wrap = await leftUnsentRequest();
        // An earlier session reserved every attempt and posted nothing.
        await (db.update(db.dmNotifyRequests)..where(
              (t) => t.ownerPubkey.equals(owner) & t.wrapId.equals(wrap.id),
            ))
            .write(const DmNotifyRequestsCompanion(attempts: Value(attempts)));

        await buildRepository(retryDelays: delays).resumeRecipientAlerts();
        await settle();

        expect(notifyClient.requests, isEmpty);
        expect(await requests.find(owner, wrap.id), isNull);
        expect(
          loggedLines(),
          contains(
            'DM alert dropped unsent: its $attempts attempts are used up',
          ),
        );
      });

      test('alerts switched off while an attempt is reserved drop the request '
          'unsent, and the log says so', () async {
        await captureLogs();
        final wrap = await leftUnsentRequest();
        final reserving = Completer<void>();
        gatedRequests = _GatedNotifyRequestsDao(db)..reserveGate = reserving;
        final resumed = buildRepository().resumeRecipientAlerts();
        await settle();
        expect((await requests.find(owner, wrap.id))?.attempts, equals(1));

        alertsOn = false;
        reserving.complete();
        await resumed;
        await settle();

        expect(notifyClient.requests, isEmpty);
        expect(await requests.find(owner, wrap.id), isNull);
        expect(
          loggedLines(),
          contains(
            'DM alert dropped unsent: alerts went off before it was posted',
          ),
        );
      });

      test('a stored request is dropped unsent once alerts are off, as for '
          'a protected minor', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.hold = Completer<DmNotifyOutcome>();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        expect(sent.rumorEventId, isNotNull);
        await notifyClient.untilRequests(1);
        alertsOn = false;

        final restartedClient = _FakeNotifyClient();
        final restarted = buildRepository(client: restartedClient);
        await restarted.resumeRecipientAlerts();
        await settle();

        expect(restartedClient.requests, isEmpty);
        expect(await requests.find(owner, wrapsTo(peer).single.id), isNull);
      });

      test('a request being read when the account switches is left to its '
          'own account, whatever the next account allows', () async {
        final wrap = await leftUnsentRequest();
        final gate = Completer<void>();
        final reading = gatedRequests = _GatedNotifyRequestsDao(db)
          ..gate = gate;
        final switching = buildRepository();
        final resumed = switching.resumeRecipientAlerts();
        await settle();
        expect(reading.calls, equals(['deliveredFor', 'find']));

        switching.setCredentials(
          userPubkey: getPublicKey(_otherOwnerKey),
          signer: _IsolateSigner(_otherOwnerKey),
          messageService: messageServiceFor(_otherOwnerKey),
        );
        // The alert switch is app-wide: it now answers for the next account.
        alertsOn = false;
        gate.complete();
        await resumed;
        await settle();

        expect(notifyClient.requests, isEmpty);
        expect(await requests.find(owner, wrap.id), isNotNull);
      });
    });

    group('listening', () {
      /// The live REQs the repository opened, oldest first.
      late List<StreamController<Event>> liveReqs;

      setUp(() {
        liveReqs = [];
        when(
          () => nostrClient.subscribe(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            tempRelays: any(named: 'tempRelays'),
            onStoredEventsStart: any(named: 'onStoredEventsStart'),
            onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
          ),
        ).thenAnswer((_) {
          final req = StreamController<Event>();
          liveReqs.add(req);
          return req.stream;
        });
        when(() => nostrClient.unsubscribe(any())).thenAnswer((_) async {});
      });

      tearDown(() => repository.stopListening());

      test('starting to listen sends the request an earlier session left, '
          'with no new message', () async {
        final wrap = await leftUnsentRequest();

        await repository.startListening();
        await notifyClient.untilRequests(1);
        await settle();

        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
        expect(await requests.find(owner, wrap.id), isNull);
        expect(published, isEmpty, reason: 'no message was sent');
      });

      test('reconnects while a retry is scheduled leave the request to that '
          'retry, spending one attempt', () {
        fakeAsync((async) {
          Event? wrap;
          unawaited(leftUnsentRequest().then((stored) => wrap = stored));
          async.flushMicrotasks();
          expect(wrap, isNotNull);
          notifyClient.outcome = DmNotifyOutcome.retryable;
          final counting = gatedRequests = _GatedNotifyRequestsDao(db);
          final flaky = buildRepository(
            onFakeClock: true,
            retryDelays: const [Duration(seconds: 5), Duration(seconds: 30)],
          );

          unawaited(flaky.startListening());
          async.flushMicrotasks();
          expect(notifyClient.requests, hasLength(1));

          // The connection drops twice inside the first retry's wait.
          for (var drop = 0; drop < 2; drop++) {
            unawaited(liveReqs.last.close());
            async.elapse(const Duration(seconds: 2));
          }

          expect(
            counting.calls.where((call) => call == 'deliveredFor'),
            hasLength(3),
            reason: 'precondition: the start and both reconnects resumed',
          );
          expect(notifyClient.requests, hasLength(1));
          DmNotifyRequestRow? row;
          unawaited(
            requests.find(owner, wrap!.id).then((found) => row = found),
          );
          async.flushMicrotasks();
          expect(row!.attempts, equals(1));

          // Only the retry scheduled after the first attempt falls due.
          async.elapse(const Duration(seconds: 1));
          expect(notifyClient.requests, hasLength(2));

          unawaited(flaky.stopListening());
          async.flushMicrotasks();
        });
      });
    });

    group('group sends', () {
      test('asks for each member who gave a ticket, and only them', () async {
        await receiveTicket(peer, peerTicket);
        final thirdPeer = getPublicKey(generatePrivateKey());

        final results = await repository.sendGroupMessage(
          recipientPubkeys: [peer, thirdPeer],
          content: 'hello room',
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(results.every((r) => r.success), isTrue);
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(
          notifyClient.requests.single,
          wrapsTo(peer).single,
          peerTicket,
        );
      });

      test('asks once per member when every member gave a ticket', () async {
        await receiveTicket(peer, peerTicket);
        await receiveTicket(secondPeer, secondPeerTicket);

        final results = await repository.sendGroupMessage(
          recipientPubkeys: [peer, secondPeer],
          content: 'hello room',
        );
        expect(results.every((r) => r.success), isTrue);
        await notifyClient.untilRequests(2);
        await settle();

        expect(notifyClient.requests, hasLength(2));
        final bodies = notifyClient.requests.map((r) => r.body).toSet();
        final peerWrap = wrapsTo(peer).single.id;
        final secondWrap = wrapsTo(secondPeer).single.id;
        expect(
          bodies,
          equals({
            '{"wrapId":"$peerWrap","ticket":"$peerTicket"}',
            '{"wrapId":"$secondWrap","ticket":"$secondPeerTicket"}',
          }),
        );
      });
    });

    group('other rumors', () {
      test('deleting a message for everyone asks nothing', () async {
        await receiveTicket(peer, peerTicket);
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(1);
        await settle();

        await repository.deleteMessageForEveryone(sent.rumorEventId!);
        await settle();

        expect(
          wrapsTo(peer).length,
          greaterThan(1),
          reason: 'precondition: the deletion was wrapped to the recipient',
        );
        expect(notifyClient.requests, hasLength(1));
      });
    });
  });
}
