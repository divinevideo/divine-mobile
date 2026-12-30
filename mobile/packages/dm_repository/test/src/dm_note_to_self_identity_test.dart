// ABOUTME: A note to self sent to the owner's key in another letter case is
// ABOUTME: stored in the thread another device of the same account files it in.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

import 'support/live_dm_reads.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    when(() => unsubscribe(any())).thenAnswer((_) async {});
  }
}

class _FakeEvent extends Fake implements Event {}

// A real key pair: every wrap is sealed, signed and decrypted for real.
final String _ownerSecret = '1' * 64;
final String _owner = getPublicKey(_ownerSecret);

const _poolRelay = 'wss://relay.divine.video';

/// Watchdog for a wrap the receive path never settles; nothing waits this
/// long on a passing run.
const _settleTimeout = Duration(seconds: 20);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  // Two installs of one account, each with its own database: the sending
  // device keys the thread on send, the other one on receive. The same note
  // has to land in the same thread on both.
  group('a note to self addressed in another letter case', () {
    final noteToSelfId = DmRepository.computeConversationId([_owner, _owner]);

    late AppDatabase sendingDb;
    late AppDatabase otherDb;
    late _MockNostrClient sendingClient;
    late _MockNostrClient otherClient;
    late StreamController<Event> relay;
    late List<Event> published;
    late DmRepository sendingDevice;
    late DmRepository otherDevice;
    late bool warnedAboutMultipleDatabases;

    setUp(() async {
      // Two in-memory databases, one per device, each on its own executor.
      warnedAboutMultipleDatabases =
          driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      sendingDb = AppDatabase.test(NativeDatabase.memory());
      otherDb = AppDatabase.test(NativeDatabase.memory());
      sendingClient = _MockNostrClient();
      otherClient = _MockNostrClient();
      relay = StreamController<Event>();
      published = [];

      for (final client in [sendingClient, otherClient]) {
        when(() => client.connectedRelayCount).thenReturn(1);
        when(() => client.configuredRelayCount).thenReturn(1);
        when(() => client.configuredRelays).thenReturn(const [_poolRelay]);
        when(() => client.isRelayAllowed(any())).thenReturn(true);
        // Every inbox lookup is answered, and finds no kind-10050 list.
        when(
          () => client.queryEventsDetailed(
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
          (_) async =>
              (events: const <Event>[], timedOut: false, noRelays: false),
        );
      }
      when(
        () => sendingClient.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          diagnosticTag: any(named: 'diagnosticTag'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: const [_poolRelay],
          rejectedBy: const {},
          noResponseFrom: const [],
        );
      });
      when(
        () => sendingClient.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        return PublishSuccess(event: event);
      });
      stubQuietLiveDeletions(otherClient);
      when(() => otherClient.unsubscribe(any())).thenAnswer((_) async {});
      when(
        () => otherClient.subscribe(
          any(that: isLiveDmRead),
          subscriptionId: any(named: 'subscriptionId'),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      ).thenAnswer((_) => relay.stream);

      final signer = LocalNostrSigner(_ownerSecret);
      sendingDevice = DmRepository(
        nostrClient: sendingClient,
        messageService: NIP17MessageService(
          signer: signer,
          senderPublicKey: _owner,
          nostrService: sendingClient,
        ),
        directMessagesDao: DirectMessagesDao(sendingDb),
        conversationsDao: ConversationsDao(sendingDb),
        outgoingDmsDao: OutgoingDmsDao(sendingDb),
        userPubkey: _owner,
        signer: signer,
      );
      otherDevice = DmRepository(
        nostrClient: otherClient,
        directMessagesDao: DirectMessagesDao(otherDb),
        conversationsDao: ConversationsDao(otherDb),
        processedGiftWrapsDao: ProcessedGiftWrapsDao(otherDb),
        userPubkey: _owner,
        signer: LocalNostrSigner(_ownerSecret),
      );
      await otherDevice.startListening();
    });

    tearDown(() async {
      // stopListening() before closing the stream: onDone would otherwise arm
      // a reconnect timer that outlives this test.
      await otherDevice.stopListening();
      await sendingDevice.stopListening();
      await relay.close();
      await sendingDb.close();
      await otherDb.close();
      driftRuntimeOptions.dontWarnAboutMultipleDatabases =
          warnedAboutMultipleDatabases;
    });

    /// Completes once the other device has stored the gift wrap [id] as a
    /// message, or recorded it as processed.
    Future<void> settled(String id) => otherDb
        .customSelect(
          '''
          SELECT EXISTS (
            SELECT 1 FROM direct_messages WHERE gift_wrap_id = ?1
          ) OR EXISTS (
            SELECT 1 FROM processed_gift_wraps WHERE gift_wrap_id = ?1
          ) AS settled
          ''',
          variables: [Variable.withString(id)],
          readsFrom: {otherDb.directMessages, otherDb.processedGiftWraps},
        )
        .watchSingle()
        .firstWhere((row) => row.read<bool>('settled'))
        .timeout(
          _settleTimeout,
          onTimeout: () => fail('gift wrap $id was never settled'),
        );

    /// Hands the first gift wrap the sending device published to the other
    /// device, as its relay would.
    Future<void> receiveOnOtherDevice() async {
      final wrap = published.firstWhere(
        (event) => event.kind == EventKind.giftWrap,
      );
      relay.add(wrap);
      await settled(wrap.id);
    }

    /// Where [device] keeps its conversations, and what each holds.
    Future<Map<String, List<String>>> threadsOn(DmRepository device) async {
      final db = identical(device, sendingDevice) ? sendingDb : otherDb;
      final conversations = await ConversationsDao(
        db,
      ).getAllConversations(ownerPubkey: _owner);
      return {
        for (final conversation in conversations)
          conversation.id: [
            for (final row
                in await DirectMessagesDao(db).getMessagesForConversation(
                  conversation.id,
                  ownerPubkey: _owner,
                ))
              row.id,
          ],
      };
    }

    test('is one thread on both devices when sent as text', () async {
      final result = await sendingDevice.sendMessage(
        recipientPubkey: _owner.toUpperCase(),
        content: 'for my other phone',
      );
      expect(result.success, isTrue);

      await receiveOnOtherDevice();

      final expected = {
        noteToSelfId: [result.rumorEventId],
      };
      expect(await threadsOn(sendingDevice), equals(expected));
      expect(await threadsOn(otherDevice), equals(expected));
    });

    test('is one thread on both devices when sent as a file', () async {
      final result = await sendingDevice.sendFileMessage(
        recipientPubkey: _owner.toUpperCase(),
        fileUrl: 'https://media.example.com/encrypted-file',
        fileMetadata: const DmFileMetadata(
          fileType: 'video/mp4',
          encryptionAlgorithm: 'aes-gcm',
          decryptionKey:
              'f1e2d3c4b5a69788f9e0d1c2b3a49586'
              '77f8e9d0c1b2a3f4e5d6c7b8a9f0e1d2',
          decryptionNonce: 'a1b2c3d4e5f60718293a4b5c',
          fileHash:
              '0f1e2d3c4b5a69788f9e0d1c2b3a4958'
              '677f8e9d0c1b2a3f4e5d6c7b8a9f0e1d',
        ),
      );
      expect(result.success, isTrue);

      await receiveOnOtherDevice();

      final expected = {
        noteToSelfId: [result.rumorEventId],
      };
      expect(await threadsOn(sendingDevice), equals(expected));
      expect(await threadsOn(otherDevice), equals(expected));
    });
  });
}
