// ABOUTME: The sender's own copy of a message keeps the time it was written,
// ABOUTME: however late its upload or relay confirmation finishes.

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    when(() => unsubscribe(any())).thenAnswer((_) async {});
  }
}

class _FakeEvent extends Fake implements Event {}

// Real key pairs: every wrap is sealed, signed and encrypted for real.
final String _ownerSecret = '1' * 64;
final String _peerSecret = '3' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _peer = getPublicKey(_peerSecret);

const _poolRelay = 'wss://relay.divine.video';

const _video = DmFileMetadata(
  fileType: 'video/mp4',
  encryptionAlgorithm: 'aes-gcm',
  decryptionKey:
      'f1e2d3c4b5a69788f9e0d1c2b3a49586'
      '77f8e9d0c1b2a3f4e5d6c7b8a9f0e1d2',
  decryptionNonce: 'a1b2c3d4e5f60718293a4b5c',
  fileHash:
      '0f1e2d3c4b5a69788f9e0d1c2b3a4958'
      '677f8e9d0c1b2a3f4e5d6c7b8a9f0e1d',
);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  group('the sender’s own copy', () {
    final conversationId = DmRepository.computeConversationId([_owner, _peer]);

    late AppDatabase db;
    late _MockNostrClient client;
    late DmRepository repository;

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      client = _MockNostrClient();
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
      when(
        () => client.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          diagnosticTag: any(named: 'diagnosticTag'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: const [_poolRelay],
          rejectedBy: const {},
          noResponseFrom: const [],
        );
      });
      when(
        () => client.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer(
        (invocation) async => PublishSuccess(
          event: invocation.positionalArguments.first as Event,
        ),
      );

      final signer = LocalNostrSigner(_ownerSecret);
      repository = DmRepository(
        nostrClient: client,
        messageService: NIP17MessageService(
          signer: signer,
          senderPublicKey: _owner,
          nostrService: client,
        ),
        directMessagesDao: DirectMessagesDao(db),
        conversationsDao: ConversationsDao(db),
        outgoingDmsDao: OutgoingDmsDao(db),
        userPubkey: _owner,
        signer: signer,
      );
    });

    tearDown(() async {
      await repository.stopListening();
      await db.close();
    });

    /// Each stored message of the thread as `(id, createdAt)`, newest first.
    Future<List<(String, int)>> thread() async => [
      for (final row in await DirectMessagesDao(
        db,
      ).getMessagesForConversation(conversationId, ownerPubkey: _owner))
        (row.id, row.createdAt),
    ];

    Future<ConversationRow> conversation() async => (await ConversationsDao(
      db,
    ).getConversation(conversationId, ownerPubkey: _owner))!;

    // Seconds in the past, so a copy stamped when its send finished cannot
    // pass for one stamped with its own time.
    int writtenAt(int secondsAgo) =>
        DateTime.now().millisecondsSinceEpoch ~/ 1000 - secondsAgo;

    group('sendFileMessage', () {
      test('stays before a later text that was published first, which keeps '
          'the preview', () async {
        // The composer dates a video and the text sent with it apart. The
        // text is out at once; the video's upload takes longer.
        final videoAt = writtenAt(60);
        final textAt = videoAt + 1;
        final text = await repository.sendMessage(
          recipientPubkey: _peer,
          content: 'look at these',
          createdAt: textAt,
        );
        expect(text.success, isTrue);

        final video = await repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: 'https://media.example.com/encrypted-video',
          fileMetadata: _video,
          createdAt: videoAt,
        );
        expect(video.success, isTrue);

        expect(await thread(), [
          (text.rumorEventId, textAt),
          (video.rumorEventId, videoAt),
        ]);
        final preview = await conversation();
        expect(preview.lastMessageId, text.rumorEventId);
        expect(preview.lastMessageContent, 'look at these');
        expect(preview.lastMessageTimestamp, textAt);
      });
    });

    group('sendMessage', () {
      test('previews the message with the time it was written', () async {
        final sentAt = writtenAt(60);
        final result = await repository.sendMessage(
          recipientPubkey: _peer,
          content: 'hello',
          createdAt: sentAt,
        );
        expect(result.success, isTrue);

        final preview = await conversation();
        expect(preview.lastMessageId, result.rumorEventId);
        expect(preview.lastMessageTimestamp, sentAt);
      });

      test('does not take the preview back from a later message confirmed '
          'first', () async {
        final laterAt = writtenAt(60);
        final later = await repository.sendMessage(
          recipientPubkey: _peer,
          content: 'second',
          createdAt: laterAt,
        );
        expect(later.success, isTrue);

        final earlier = await repository.sendMessage(
          recipientPubkey: _peer,
          content: 'first',
          createdAt: laterAt - 1,
        );
        expect(earlier.success, isTrue);

        final preview = await conversation();
        expect(preview.lastMessageId, later.rumorEventId);
        expect(preview.lastMessageContent, 'second');
        expect(preview.lastMessageTimestamp, laterAt);
      });
    });
  });
}
