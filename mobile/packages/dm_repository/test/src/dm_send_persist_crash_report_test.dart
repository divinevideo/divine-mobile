// ABOUTME: Regression coverage for #12017: a database failure while storing a
// ABOUTME: sent DM must not hand its statement's values to the crash reporter.

import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/drift.dart' show CouldNotRollBackException;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

/// Caps the database at its current size right before the next stored
/// message, so that insert fails with a real SQLITE_FULL inside the send's
/// persist transaction, after the queue row was written.
class _FillingDirectMessagesDao extends DirectMessagesDao {
  _FillingDirectMessagesDao(super.attachedDatabase);

  bool fillBeforeNextInsert = false;

  @override
  Future<bool> insertMessage({
    required String id,
    required String conversationId,
    required String senderPubkey,
    required String content,
    required int createdAt,
    required String giftWrapId,
    int messageKind = 14,
    String? replyToId,
    String? subject,
    String? tagsJson,
    String? fileType,
    String? encryptionAlgorithm,
    String? decryptionKey,
    String? decryptionNonce,
    String? fileHash,
    String? originalFileHash,
    int? fileSize,
    String? dimensions,
    String? blurhash,
    String? thumbnailUrl,
    String? ownerPubkey,
    String? sendBatchId,
  }) async {
    if (fillBeforeNextInsert) {
      fillBeforeNextInsert = false;
      final row = await attachedDatabase
          .customSelect('PRAGMA page_count')
          .getSingle();
      final pages = row.read<int>('page_count');
      await attachedDatabase.customStatement('PRAGMA max_page_count = $pages');
    }
    return super.insertMessage(
      id: id,
      conversationId: conversationId,
      senderPubkey: senderPubkey,
      content: content,
      createdAt: createdAt,
      giftWrapId: giftWrapId,
      messageKind: messageKind,
      replyToId: replyToId,
      subject: subject,
      tagsJson: tagsJson,
      fileType: fileType,
      encryptionAlgorithm: encryptionAlgorithm,
      decryptionKey: decryptionKey,
      decryptionNonce: decryptionNonce,
      fileHash: fileHash,
      originalFileHash: originalFileHash,
      fileSize: fileSize,
      dimensions: dimensions,
      blurhash: blurhash,
      thumbnailUrl: thumbnailUrl,
      ownerPubkey: ownerPubkey,
      sendBatchId: sendBatchId,
    );
  }
}

// Real curve keys: the real message service encrypts every wrap.
const _ownerKey =
    '5426e5b8b4b0e2a1f5e8d3c7a9b2f4e6d8c0a2b4f6e8d0c2a4b6f8e0d2c4a6b8';
const _peerKey =
    '6a1f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3';

const _poolRelay = 'wss://relay.divine.video';

/// Longer than one database page, so storing it needs pages the cap refuses.
final String _privateText = List.filled(400, 'private words 12017').join(' ');

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  // A file database on drift's background isolate, as the app opens it, so a
  // failure arrives through the same isolate hop and transaction it does in
  // production.
  group('$DmRepository crash reports', () {
    final owner = getPublicKey(_ownerKey);
    final peer = getPublicKey(_peerKey);
    final pairId = DmRepository.computeConversationId([owner, peer]..sort());

    late Directory dir;
    late AppDatabase db;
    late _FillingDirectMessagesDao messages;
    late List<(Object, String)> reported;
    late DmRepository repository;

    setUp(() async {
      await LogCaptureService().clearAllLogs();
      dir = Directory.systemTemp.createTempSync('dm_crash_report_');
      db = AppDatabase.test(
        NativeDatabase.createInBackground(File('${dir.path}/app.db')),
      );
      messages = _FillingDirectMessagesDao(db);
      reported = [];

      final nostrClient = _MockNostrClient();
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelays).thenReturn(const [_poolRelay]);
      when(() => nostrClient.isRelayAllowed(any())).thenReturn(true);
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
        (_) async =>
            (events: const <Event>[], timedOut: false, noRelays: false),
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
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: const [_poolRelay],
          rejectedBy: const {},
          noResponseFrom: const [],
        );
      });
      when(
        () => nostrClient.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer(
        (invocation) async => PublishSuccess(
          event: invocation.positionalArguments.first as Event,
        ),
      );

      final signer = LocalNostrSigner(_ownerKey);
      repository = DmRepository(
        nostrClient: nostrClient,
        messageService: NIP17MessageService(
          signer: signer,
          senderPublicKey: owner,
          nostrService: nostrClient,
        ),
        directMessagesDao: messages,
        conversationsDao: ConversationsDao(db),
        outgoingDmsDao: OutgoingDmsDao(db),
        userPubkey: owner,
        signer: signer,
        errorReporter: (error, stackTrace, {required site}) =>
            reported.add((error, site)),
      );
    });

    tearDown(() async {
      await repository.stopListening();
      await db.close();
      dir.deleteSync(recursive: true);
    });

    group('sendMessage', () {
      test('stores the sent message and reports nothing', () async {
        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: _privateText,
        );

        expect(result.success, isTrue);
        final stored = await messages.getMessagesForConversation(
          pairId,
          ownerPubkey: owner,
        );
        expect(stored.map((row) => row.content), [_privateText]);
        expect(reported, isEmpty);
      });

      test(
        'reports and logs a full database without the stored values',
        () async {
          messages.fillBeforeNextInsert = true;

          final result = await repository.sendMessage(
            recipientPubkey: peer,
            content: _privateText,
          );

          expect(result.success, isTrue, reason: 'the publish succeeded');
          expect(reported, hasLength(1));
          final (error, site) = reported.single;
          expect(site, DmRepositoryReportableSites.sendMessageOuterTransaction);
          // SQLite rolled the transaction back itself, so drift's ROLLBACK
          // failed: the shape the crash reporter unwraps to keep code 13.
          expect(
            error,
            isA<CouldNotRollBackException>().having(
              (e) => '${e.cause}',
              'cause',
              startsWith('SqliteException(13)'),
            ),
          );
          final logged = LogCaptureService()
              .getRecentLogs()
              .where(
                (entry) => entry.message.startsWith(
                  'Failed to persist sent message locally',
                ),
              )
              .map((entry) => '${entry.message}\n${entry.error}');
          expect(logged, hasLength(1));
          for (final text in [
            redactLogSecrets('$error'),
            redactLogSecrets('${(error as CouldNotRollBackException).cause}'),
            ...logged,
          ]) {
            expect(text, contains('SqliteException('));
            expect(text, isNot(contains('private words 12017')));
            expect(text, isNot(contains(owner)));
          }
        },
      );
    });
  });
}
