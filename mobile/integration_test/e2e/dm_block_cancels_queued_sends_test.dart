// ABOUTME: E2E regression for #8353 and #8665: a DM message or reaction queued
// ABOUTME: to a pubkey before the viewer blocks it is never delivered to that
// ABOUTME: pubkey afterwards, while queued retractions still go through.
// ABOUTME: Drives a real DmRepository, DmReactionsRepository,
// ABOUTME: ContentBlocklistRepository and both retry sweeps over real sockets.
// ABOUTME: Requires: NO Docker stack — every dependency here is local.

@Tags(['service'])
library;

import 'dart:async';
import 'dart:convert';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip59/dm_push_ticket_hash.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/relay/relay_base.dart';
import 'package:nostr_sdk/relay/relay_status.dart';
import 'package:nostr_sdk/relay/web_socket_connection_manager.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/services/crash_reporting_service.dart';
import 'package:openvine/services/dm_reaction_retry_service.dart';
import 'package:openvine/services/outgoing_dm_retry_service.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../helpers/fake_relay.dart';

class _MockCrashReportingService extends Mock
    implements CrashReportingService {}

class _RedirectFactory implements WebSocketChannelFactory {
  _RedirectFactory(this.port);

  final int port;

  @override
  WebSocketChannel create(Uri uri) => WebSocketChannel.connect(
    Uri.parse('ws://127.0.0.1:$port${uri.path}'),
  );
}

/// What the relay does with a gift wrap addressed to the peer.
enum _PeerWraps { accept, refuse, neverConfirm }

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const senderKey =
      '7777777777777777777777777777777777777777777777777777777777777777';
  // The peer publishes no kind-10050, so its inbox resolves `absent` and the
  // pool is where it reads: a pool OK is delivery.
  const peerKey =
      '8888888888888888888888888888888888888888888888888888888888888888';
  final senderPubkey = getPublicKey(senderKey);
  final peerPubkey = getPublicKey(peerKey);
  final conversationId = DmRepository.computeConversationId([
    senderPubkey,
    peerPubkey,
  ]);
  const targetMessageId =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

  bool isWrapTo(Map<dynamic, dynamic> event, String pubkey) {
    if (event['kind'] != EventKind.giftWrap) return false;
    final tags = event['tags'];
    return tags is List &&
        tags.any(
          (tag) =>
              tag is List &&
              tag.length >= 2 &&
              tag[0] == 'p' &&
              tag[1] == pubkey,
        );
  }

  /// Gift wraps addressed to [pubkey] the relay was handed from frame [from].
  int wrapsTo(FakeRelay relay, String pubkey, {int from = 0}) => relay
      .receivedFrames
      .skip(from)
      .where(
        (frame) =>
            frame.length >= 2 &&
            frame[0] == 'EVENT' &&
            frame[1] is Map &&
            isWrapTo(frame[1] as Map, pubkey),
      )
      .length;

  Future<bool> waitFor(
    Future<bool> Function() predicate, {
    Duration budget = const Duration(seconds: 20),
  }) async {
    final deadline = DateTime.now().add(budget);
    while (DateTime.now().isBefore(deadline)) {
      if (await predicate()) return true;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return predicate();
  }

  /// A clock far enough ahead that every backoff and min-age guard has passed.
  DateTime later() => DateTime.now().add(const Duration(hours: 1));

  Future<
    ({
      FakeRelay relay,
      DmRepository repository,
      DmReactionsRepository reactions,
      ContentBlocklistRepository blocklist,
      OutgoingDmRetryService messageSweep,
      DmReactionRetryService reactionSweep,
      AppDatabase db,
      void Function(_PeerWraps) setPeerWraps,
    })
  >
  buildStack() async {
    var peerWraps = _PeerWraps.accept;
    final relay = await FakeRelay.start(
      okFor: (event) {
        if (!isWrapTo(event, peerPubkey)) return null;
        return switch (peerWraps) {
          _PeerWraps.accept => null,
          _PeerWraps.refuse => const FakeOk.refuse('error: try again later'),
          _PeerWraps.neverConfirm => const FakeOk.accept(
            delay: Duration(minutes: 10),
          ),
        };
      },
    );
    addTearDown(relay.stop);

    final factory = _RedirectFactory(relay.port);
    final signer = LocalNostrSigner(senderKey);
    RelayBase gen(String url) =>
        RelayBase(url, RelayStatus(url), channelFactory: factory);
    final nostr = Nostr(signer, [], gen, channelFactory: factory);
    final relayManager = RelayManager(
      config: RelayManagerConfig(
        defaultRelayUrl: relay.url,
        storage: InMemoryRelayStorage(),
      ),
      relayPool: nostr.relayPool,
    );
    final client = NostrClient.forTesting(
      nostr: nostr,
      relayManager: relayManager,
    );

    final db = AppDatabase.test(NativeDatabase.memory());
    addTearDown(db.close);

    // Wired as contentBlocklistRepositoryProvider wires it.
    final blocklist = ContentBlocklistRepository(
      knownIssuedHashes: (owner, peer) async => {
        for (final row in await db.dmPushTicketsDao.issuedTo(
          ownerPubkey: owner,
          peerPubkey: peer,
        ))
          dmPushTicketHash(row.ticket),
      },
      onDmPeersHidden: (owner, peers, through, knownHashes) =>
          applyDmPeersHidden(
            db,
            owner: owner,
            peers: peers,
            through: through,
            knownHashes: knownHashes,
          ),
    );

    final messageService = NIP17MessageService(
      signer: signer,
      senderPublicKey: senderPubkey,
      nostrService: client,
    );
    final repository = DmRepository(
      nostrClient: client,
      directMessagesDao: db.directMessagesDao,
      conversationsDao: db.conversationsDao,
      outgoingDmsDao: db.outgoingDmsDao,
      userPubkey: senderPubkey,
      signer: signer,
      messageService: messageService,
      // Wired as dmRepositoryProvider wires it.
      isDmRecipientHidden: blocklist.isHiddenFromDmsForAccount,
    );
    addTearDown(repository.stopListening);

    final reactions =
        DmReactionsRepository(
          reactionsDao: db.dmReactionsDao,
          conversationsDao: db.conversationsDao,
          directMessagesDao: db.directMessagesDao,
          isDmRecipientHidden: blocklist.isHiddenFromDmsForAccount,
        )..setCredentials(
          userPubkey: senderPubkey,
          messageService: messageService,
        );
    reactions.setDmInboxRelayResolver(repository.resolveDmInboxRelaysDetailed);

    addTearDown(nostr.relayPool.removeAll);
    await client.initialize();
    await blocklist.syncMuteListsInBackground(client, senderPubkey);

    await db.conversationsDao.upsertConversation(
      id: conversationId,
      participantPubkeys: jsonEncode([senderPubkey, peerPubkey]),
      isGroup: false,
      createdAt: 1700000000,
      ownerPubkey: senderPubkey,
    );

    final messageSweep = OutgoingDmRetryService(
      dmRepository: repository,
      outgoingDmsDao: db.outgoingDmsDao,
      userPubkey: senderPubkey,
      appForegroundStream: const Stream<bool>.empty(),
      isOffline: () async => false,
      now: later,
    );
    addTearDown(messageSweep.dispose);
    final reactionSweep = DmReactionRetryService(
      reactionsRepository: reactions,
      appForegroundStream: const Stream<bool>.empty(),
      crashReporting: _MockCrashReportingService(),
      isOffline: () async => false,
      now: later,
    );
    addTearDown(reactionSweep.dispose);

    return (
      relay: relay,
      repository: repository,
      reactions: reactions,
      blocklist: blocklist,
      messageSweep: messageSweep,
      reactionSweep: reactionSweep,
      db: db,
      setPeerWraps: (_PeerWraps value) => peerWraps = value,
    );
  }

  Future<void> blockPeer(ContentBlocklistRepository blocklist) async {
    await blocklist.blockUser(peerPubkey, ourPubkey: senderPubkey);
    expect(blocklist.isBlocked(peerPubkey), isTrue);
    expect(blocklist.shouldFilterFromDms(peerPubkey), isTrue);
  }

  /// Sends a 1:1 message the relay refuses, leaving a retryable failed row.
  Future<String> queueFailedMessage(
    ({
      FakeRelay relay,
      DmRepository repository,
      DmReactionsRepository reactions,
      ContentBlocklistRepository blocklist,
      OutgoingDmRetryService messageSweep,
      DmReactionRetryService reactionSweep,
      AppDatabase db,
      void Function(_PeerWraps) setPeerWraps,
    })
    stack,
  ) async {
    stack.setPeerWraps(_PeerWraps.refuse);
    final sent = await stack.repository.sendMessage(
      recipientPubkey: peerPubkey,
      content: 'queued before the block',
    );
    expect(sent, isA<NIP17SendFailure>());
    final rumorId = (sent as NIP17SendFailure).queuedRumorId!;
    final row = await stack.db.outgoingDmsDao.getById(rumorId);
    expect(row, isNotNull);
    expect(row!.recipientWrapStatus, OutgoingWrapStatus.failed);
    expect(row.retryCount, lessThan(const OutgoingDmRetryConfig().maxRetries));
    return rumorId;
  }

  group('#8353 queued 1:1 messages to a pubkey the viewer then blocks', () {
    testWidgets(
      'a failed message is not delivered to the blocked pubkey, and its own '
      'copy still lands',
      (tester) async {
        final stack = await buildStack();
        final rumorId = await queueFailedMessage(stack);

        await blockPeer(stack.blocklist);
        stack.setPeerWraps(_PeerWraps.accept);
        final mark = stack.relay.receivedFrames.length;
        await stack.messageSweep.sweep();

        // The own copy is frame-accept, not OK-confirmed, so the relay can
        // record it after the sweep returns. It goes out after any recipient
        // attempt, so once it is here the peer's count is final.
        expect(
          await waitFor(
            () async => wrapsTo(stack.relay, senderPubkey, from: mark) > 0,
          ),
          isTrue,
          reason: "the sender's own copy still publishes",
        );
        expect(
          wrapsTo(stack.relay, peerPubkey, from: mark),
          equals(0),
          reason: 'nothing is delivered to a pubkey after the block (#7047)',
        );
        expect(
          await stack.db.directMessagesDao.getMessageById(
            rumorId,
            ownerPubkey: senderPubkey,
          ),
          isNotNull,
          reason: "the message stays in the sender's history",
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    testWidgets(
      'control: without a block the same sweep delivers the failed message',
      (tester) async {
        final stack = await buildStack();
        await queueFailedMessage(stack);

        stack.setPeerWraps(_PeerWraps.accept);
        final mark = stack.relay.receivedFrames.length;
        await stack.messageSweep.sweep();

        expect(wrapsTo(stack.relay, peerPubkey, from: mark), greaterThan(0));
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    testWidgets(
      'control: after Stop trying the sweep hands the relay no wrap for the '
      'peer, so the probe can see none',
      (tester) async {
        final stack = await buildStack();
        final rumorId = await queueFailedMessage(stack);

        expect(
          await stack.repository.cancelOutgoingSend(rumorId: rumorId),
          isTrue,
        );
        stack.setPeerWraps(_PeerWraps.accept);
        final mark = stack.relay.receivedFrames.length;
        await stack.messageSweep.sweep();

        expect(wrapsTo(stack.relay, peerPubkey, from: mark), equals(0));
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    testWidgets(
      'an unconfirmed (pending) message is not re-sent to the blocked pubkey',
      (tester) async {
        final stack = await buildStack();
        stack.setPeerWraps(_PeerWraps.neverConfirm);
        final sent = await stack.repository.sendMessage(
          recipientPubkey: peerPubkey,
          content: 'unconfirmed before the block',
        );
        expect(sent, isA<NIP17SendFailure>());
        final failure = sent as NIP17SendFailure;
        expect(failure.retryablePending, isTrue);
        final row = await stack.db.outgoingDmsDao.getById(
          failure.queuedRumorId!,
        );
        expect(row!.recipientWrapStatus, OutgoingWrapStatus.pending);

        await blockPeer(stack.blocklist);
        stack.setPeerWraps(_PeerWraps.accept);
        final mark = stack.relay.receivedFrames.length;
        await stack.messageSweep.sweep();

        expect(
          wrapsTo(stack.relay, peerPubkey, from: mark),
          equals(0),
          reason: 'a pending row is cancelled by the block too',
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });

  group('#8665 queued DM reactions to a pubkey the viewer then blocks', () {
    Future<DmReactionPublishResult> react(DmReactionsRepository reactions) =>
        reactions.publish(
          conversationId: conversationId,
          targetMessageId: targetMessageId,
          targetMessageAuthor: peerPubkey,
          emoji: '🔥',
        );

    testWidgets(
      'a failed reaction is not delivered to the blocked pubkey',
      (tester) async {
        final stack = await buildStack();
        stack.setPeerWraps(_PeerWraps.refuse);
        final result = await react(stack.reactions);
        expect(result.success, isFalse);

        await blockPeer(stack.blocklist);
        stack.setPeerWraps(_PeerWraps.accept);
        final mark = stack.relay.receivedFrames.length;
        await stack.reactionSweep.sweep();

        expect(
          wrapsTo(stack.relay, peerPubkey, from: mark),
          equals(0),
          reason: 'a queued reaction is cancelled by the block (#7047)',
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    testWidgets(
      'control: without a block the same sweep delivers the failed reaction',
      (tester) async {
        final stack = await buildStack();
        stack.setPeerWraps(_PeerWraps.refuse);
        final result = await react(stack.reactions);
        expect(result.success, isFalse);

        stack.setPeerWraps(_PeerWraps.accept);
        final mark = stack.relay.receivedFrames.length;
        await stack.reactionSweep.sweep();

        expect(wrapsTo(stack.relay, peerPubkey, from: mark), greaterThan(0));
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    testWidgets(
      'a queued reaction removal still reaches the blocked pubkey',
      (tester) async {
        final stack = await buildStack();
        final result = await react(stack.reactions);
        expect(result.success, isTrue);

        stack.setPeerWraps(_PeerWraps.refuse);
        await stack.reactions.removeOwn(
          rumorId: result.rumorId,
          targetMessageAuthor: peerPubkey,
        );
        await blockPeer(stack.blocklist);
        stack.setPeerWraps(_PeerWraps.accept);
        final mark = stack.relay.receivedFrames.length;

        final delivered = await waitFor(() async {
          await stack.reactionSweep.sweep();
          return wrapsTo(stack.relay, peerPubkey, from: mark) > 0;
        });
        expect(
          delivered,
          isTrue,
          reason: 'retractions are let through on purpose (#8353)',
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });
}
