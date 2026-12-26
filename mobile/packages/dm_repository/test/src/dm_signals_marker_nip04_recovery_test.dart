// ABOUTME: A recovered queued send that carries the typing marker still sends
// ABOUTME: the legacy kind-4 copy on a NIP-04 thread, with no marker in it.

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

import 'support/live_dm_reads.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    stubQuietLiveDeletions(this);
  }
}

class _MockMessageService extends Mock implements NIP17MessageService {}

class _FakeEvent extends Fake implements Event {}

// Throwaway test-only keys; real secp256k1 keypairs, they sign nothing.
final String _ownerSecret = '1' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _peer = getPublicKey('3' * 64);
const _wrapId =
    '3333333333333333333333333333333333333333333333333333333333333333';
const _relay = 'wss://relay.divine.video';
const _baseCreatedAt = 1700000000;

PublishOutcome _accepted(Event event) => PublishOutcome(
  eventId: event.id,
  acceptedBy: const [_relay],
  rejectedBy: const <String, String>{},
  noResponseFrom: const <String>[],
);

/// Runs [future] to completion under [async] and returns its value.
T _resolve<T>(FakeAsync async, Future<T> future) {
  late T value;
  var done = false;
  unawaited(
    future.then((v) {
      value = v;
      done = true;
    }),
  );
  async
    ..flushMicrotasks()
    ..elapse(Duration.zero);
  expect(done, isTrue, reason: 'the future did not complete');
  return value;
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
  });

  group('recoverFullSend with the typing marker on the rumor', () {
    late AppDatabase db;
    late _MockNostrClient nostrClient;
    late _MockMessageService messageService;
    late List<Event> kind4Attempts;

    final participants = [_owner, _peer]..sort();
    final conversationId = DmRepository.computeConversationId(participants);

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      nostrClient = _MockNostrClient();
      messageService = _MockMessageService();
      kind4Attempts = [];

      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(
        () => nostrClient.queryEventsDetailed(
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
        (_) async =>
            (events: const <Event>[], timedOut: false, noRelays: false),
      );
      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          diagnosticTag: any(named: 'diagnosticTag'),
        ),
      ).thenAnswer((call) async {
        final event = call.positionalArguments.first as Event;
        if (event.kind == EventKind.directMessage) kind4Attempts.add(event);
        return _accepted(event);
      });
      when(() => messageService.canSendTo(any())).thenAnswer((_) async => true);
      when(
        () => messageService.sendRumor(
          sessionRefusal: any(named: 'sessionRefusal'),
          rumorEvent: any(named: 'rumorEvent'),
          recipientPubkey: any(named: 'recipientPubkey'),
          targetRelays: any(named: 'targetRelays'),
          selfWrapTargetRelays: any(named: 'selfWrapTargetRelays'),
          awaitRecipientOk: any(named: 'awaitRecipientOk'),
          selfWrapOnSoftUnconfirmed: any(named: 'selfWrapOnSoftUnconfirmed'),
          recipientWrapBuildTimeout: any(named: 'recipientWrapBuildTimeout'),
          selfWrapBuildTimeout: any(named: 'selfWrapBuildTimeout'),
          onSelfWrapDue: any(named: 'onSelfWrapDue'),
          publishRefusal: any(named: 'publishRefusal'),
          onRecipientAccepted: any(named: 'onRecipientAccepted'),
        ),
      ).thenAnswer(
        (call) async => NIP17SendResult.success(
          rumorEventId: (call.namedArguments[#rumorEvent] as Event).id,
          messageEventId: _wrapId,
          recipientPubkey: _peer,
        ),
      );
    });

    tearDown(() => db.close());

    /// Queues an undelivered plain-text send whose rumor carries [tags] after
    /// the recipient's `p` tag, on a thread the peer opened over NIP-04.
    String queueOnLatchedThread(FakeAsync async, List<List<String>> tags) {
      _resolve(
        async,
        ConversationsDao(db).upsertConversation(
          id: conversationId,
          participantPubkeys: jsonEncode(participants),
          isGroup: false,
          createdAt: _baseCreatedAt,
          lastMessageTimestamp: _baseCreatedAt,
          ownerPubkey: _owner,
          dmProtocol: 'nip04',
        ),
      );
      final rumor = Event(
        _owner,
        EventKind.privateDirectMessage,
        [
          ['p', _peer],
          ...tags,
        ],
        'queued while offline',
        createdAt: _baseCreatedAt,
      );
      _resolve(
        async,
        OutgoingDmsDao(db).enqueue(
          OutgoingDm(
            id: rumor.id,
            conversationId: conversationId,
            recipientPubkey: _peer,
            content: rumor.content,
            createdAt: _baseCreatedAt,
            rumorEventJson: jsonEncode(rumor.toJson()),
            recipientWrapStatus: OutgoingWrapStatus.failed,
            selfWrapStatus: OutgoingWrapStatus.failed,
            queuedAt: DateTime.utc(2026, 10),
            ownerPubkey: _owner,
          ),
        ),
      );
      return rumor.id;
    }

    DmRepository buildRepository() => DmRepository(
      nostrClient: nostrClient,
      messageService: messageService,
      directMessagesDao: DirectMessagesDao(db),
      conversationsDao: ConversationsDao(db),
      outgoingDmsDao: OutgoingDmsDao(db),
      processedGiftWrapsDao: ProcessedGiftWrapsDao(db),
      userPubkey: _owner,
      signer: LocalNostrSigner(_ownerSecret),
    );

    test(
      'sends the kind-4 copy with only p and e tags, as it does without the '
      'marker',
      () {
        fakeAsync((async) {
          final repository = buildRepository();
          const marker = ['signals', 'typing'];
          final withoutMarker = queueOnLatchedThread(async, [
            ['batch', 'queued-send-batch'],
          ]);
          final withMarker = queueOnLatchedThread(async, [
            marker,
            ['batch', 'second-queued-send-batch'],
          ]);
          expect(withMarker, isNot(withoutMarker));

          final control = _resolve(
            async,
            repository.recoverFullSend(rumorId: withoutMarker),
          );
          async.elapse(const Duration(seconds: 30));
          expect(control.success, isTrue);
          expect(kind4Attempts, hasLength(1), reason: 'control');

          final result = _resolve(
            async,
            repository.recoverFullSend(rumorId: withMarker),
          );
          async.elapse(const Duration(seconds: 30));

          expect(result.success, isTrue);
          expect(kind4Attempts, hasLength(2));
          final tagNames = kind4Attempts.last.tags.map((tag) => tag.first);
          expect(tagNames, everyElement(isIn(['p', 'e'])));
          expect(tagNames, contains('p'));
        });
      },
    );
  });
}
