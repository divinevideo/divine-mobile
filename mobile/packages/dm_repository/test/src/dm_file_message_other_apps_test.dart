// ABOUTME: What Divine keeps of an encrypted file message (kind 15) tagged
// ABOUTME: the way 0xchat, Flotilla and nospeak tag theirs (#11816).

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockNip17MessageService extends Mock implements NIP17MessageService {}

final String _ownerSecret = '1' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _peer = getPublicKey('2' * 64);

const _createdAt = 1700000000;

/// Nothing answers on a reserved `.invalid` host, so no test can fetch it.
const _fileUrl =
    'https://blossom.invalid/'
    '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08.m4a';

final String _key = 'ab' * 32;
final String _nonce12 = 'cd' * 12;
final String _nonce16 = 'cd' * 16;
final String _cipherHash = 'ef' * 32;
final String _plainHash = '12' * 32;

/// A 64-character hex id made of one repeated digit.
String _id(String digit) => digit * 64;

/// A kind-15 rumor from the peer carrying [fileTags].
Event _fileRumor({
  required String id,
  required List<List<String>> fileTags,
  int createdAt = _createdAt,
}) => Event.fromJson({
  'id': id,
  'pubkey': _peer,
  'created_at': createdAt,
  'kind': EventKind.fileMessage,
  'tags': [
    ['p', _owner],
    ...fileTags,
  ],
  'content': _fileUrl,
  'sig': '',
});

/// The file tags nospeak writes (`Messaging.ts`, psic4t/nospeak e94a464):
/// every tag NIP-17 names, with a 16-byte nonce.
List<List<String>> _nospeakTags({String fileType = 'audio/mpeg'}) => [
  ['file-type', fileType],
  ['encryption-algorithm', 'aes-gcm'],
  ['decryption-key', _key],
  ['decryption-nonce', _nonce16],
  ['size', '48211'],
  ['x', _cipherHash],
  ['ox', _plainHash],
];

/// The file tags 0xchat writes (`nip_017.dart`, 0xchat-app-main ee3c422):
/// AAC labelled `audio/mp3`, a 16-byte nonce, and no `x`, `ox` or `size`.
List<List<String>> _oxchatTags() => [
  ['file-type', 'audio/mp3'],
  ['encryption-algorithm', 'aes-gcm'],
  ['decryption-key', _key],
  ['decryption-nonce', _nonce16],
];

/// The file tags Flotilla writes (`uploads.ts` and `Conversation.svelte`,
/// coracle-social/flotilla 886452b): the type in `m`, no `file-type`, and the
/// encrypted file's hash in both `x` and `ox`.
List<List<String>> _flotillaTags() => [
  ['decryption-key', _key],
  ['decryption-nonce', _nonce12],
  ['encryption-algorithm', 'aes-gcm'],
  ['m', 'audio/webm'],
  ['name', 'voice.webm'],
  ['ox', _cipherHash],
  ['size', '48195'],
  ['x', _cipherHash],
];

/// One listening [DmRepository] over a real database, fed gift wraps whose
/// rumors come from a map by wrap id instead of a decrypt.
class _Inbox {
  _Inbox._(this.repository, this._db, this._relay, this._quietRelays);

  final DmRepository repository;
  final AppDatabase _db;
  final StreamController<Event> _relay;
  final List<StreamController<Event>> _quietRelays;

  static final String conversationId = DmRepository.computeConversationId([
    _owner,
    _peer,
  ]);

  static Future<_Inbox> open({
    required AppDatabase db,
    required Map<String, Event> rumorByWrapId,
  }) async {
    final messagesDao = DirectMessagesDao(db);
    final conversationsDao = ConversationsDao(db);
    final nostrClient = _MockNostrClient();
    final relay = StreamController<Event>();
    final quietRelays = <StreamController<Event>>[];

    when(() => nostrClient.connectedRelayCount).thenReturn(1);
    when(() => nostrClient.configuredRelayCount).thenReturn(1);
    when(
      () => nostrClient.queryEvents(
        any(),
        subscriptionId: any(named: 'subscriptionId'),
        useCache: any(named: 'useCache'),
      ),
    ).thenAnswer((_) async => const <Event>[]);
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
      (_) async => (events: const <Event>[], timedOut: false, noRelays: false),
    );
    when(() => nostrClient.unsubscribe(any())).thenAnswer((_) async {});
    when(
      () => nostrClient.subscribe(
        any(),
        subscriptionId: any(named: 'subscriptionId'),
        tempRelays: any(named: 'tempRelays'),
        targetRelays: any(named: 'targetRelays'),
        onStoredEventsStart: any(named: 'onStoredEventsStart'),
        onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
      ),
    ).thenAnswer((invocation) {
      final filters =
          invocation.positionalArguments.first as List<nostr_filter.Filter>;
      final deletionsOnly =
          filters.isNotEmpty &&
          filters.every((filter) {
            final kinds = filter.kinds;
            return kinds != null &&
                kinds.length == 1 &&
                kinds.single == EventKind.eventDeletion;
          });
      // A separate deletion read stays open and quiet; closing it would also
      // end the live message read.
      if (!deletionsOnly) return relay.stream;
      final quiet = StreamController<Event>();
      quietRelays.add(quiet);
      return quiet.stream;
    });

    final reactions =
        DmReactionsRepository(
          reactionsDao: DmReactionsDao(db),
          conversationsDao: conversationsDao,
          directMessagesDao: messagesDao,
        )..setCredentials(
          userPubkey: _owner,
          messageService: _MockNip17MessageService(),
        );

    final repository = DmRepository(
      nostrClient: nostrClient,
      directMessagesDao: messagesDao,
      conversationsDao: conversationsDao,
      processedGiftWrapsDao: ProcessedGiftWrapsDao(db),
      removedConversationsDao: db.removedConversationsDao,
      removedMessageIdsDao: db.removedMessageIdsDao,
      reactionsRepository: reactions,
      userPubkey: _owner,
      signer: LocalNostrSigner(_ownerSecret),
      rumorDecryptor: (_, giftWrap) async => rumorByWrapId[giftWrap.id],
      nip04Decryptor: (_, ciphertext) async => ciphertext,
    );
    await repository.startListening();
    final inbox = _Inbox._(repository, db, relay, quietRelays);
    addTearDown(inbox.close);
    return inbox;
  }

  /// Hands the repository the gift wrap [wrapId] and returns the message its
  /// rumor [rumorId] was stored as, or null when nothing was stored. The wait
  /// is bounded: a skipped wrap leaves nothing to wait for.
  Future<DmMessage?> receive({
    required String wrapId,
    required String rumorId,
  }) async {
    _relay.add(
      Event.fromJson({
        'id': wrapId,
        'pubkey': _peer,
        'created_at': _createdAt,
        'kind': EventKind.giftWrap,
        'tags': [
          ['p', _owner],
        ],
        'content': 'wrapped-$wrapId',
        'sig': '',
      }),
    );
    for (var attempt = 0; attempt < 100; attempt += 1) {
      await pumpEventQueue();
      final row = await DirectMessagesDao(
        _db,
      ).getMessageById(rumorId, ownerPubkey: _owner);
      if (row == null) continue;
      final messages = await repository.getMessages(conversationId);
      return messages.firstWhere((message) => message.id == rumorId);
    }
    return null;
  }

  bool _closed = false;

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    // stopListening() before closing the stream: onDone would otherwise arm a
    // reconnect timer that outlives this test.
    await repository.stopListening();
    await _relay.close();
    for (final quiet in _quietRelays) {
      await quiet.close();
    }
  }
}

void main() {
  setUpAll(() {
    // queryEventsDetailed takes a `Duration timeout`, so a stub matching on it
    // needs a fallback.
    registerFallbackValue(Duration.zero);
  });

  group('a voice message from another Nostr app (#11816)', () {
    late AppDatabase db;
    late Map<String, Event> rumorByWrapId;

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      rumorByWrapId = <String, Event>{};
    });

    tearDown(() async {
      await db.close();
    });

    Future<DmMessage?> receive(
      _Inbox inbox, {
      required String digit,
      required List<List<String>> fileTags,
      int createdAt = _createdAt,
    }) {
      final rumor = _fileRumor(
        id: _id(digit),
        fileTags: fileTags,
        createdAt: createdAt,
      );
      final wrapId = _id(digit).replaceRange(0, 1, 'f');
      rumorByWrapId[wrapId] = rumor;
      return inbox.receive(wrapId: wrapId, rumorId: rumor.id);
    }

    group('file details', () {
      test('are kept for a message tagged as nospeak tags it', () async {
        final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

        final message = await receive(
          inbox,
          digit: '1',
          fileTags: _nospeakTags(),
        );

        expect(message, isNotNull, reason: 'the message was not stored');
        expect(message!.fileMetadata?.isAudio, isTrue);
        expect(message.fileMetadata?.decryptionNonce, equals(_nonce16));
      });

      test('give the conversation an audio preview token, not words', () async {
        final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

        await receive(inbox, digit: '9', fileTags: _oxchatTags());
        final conversation = await inbox.repository.getConversation(
          _Inbox.conversationId,
        );

        expect(
          conversation?.lastMessageContent,
          equals(DmFilePreview.audio.token),
        );
      });

      test('are kept for a 0xchat message, which carries no x tag', () async {
        final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

        final message = await receive(
          inbox,
          digit: '2',
          fileTags: _oxchatTags(),
        );

        expect(message, isNotNull, reason: 'the message was not stored');
        expect(
          message!.fileMetadata?.isAudio,
          isTrue,
        );
      });

      test(
        'are kept for a Flotilla message, which names the type in m',
        () async {
          final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

          final message = await receive(
            inbox,
            digit: '3',
            fileTags: _flotillaTags(),
          );

          expect(message, isNotNull, reason: 'the message was not stored');
          expect(
            message!.fileMetadata?.isAudio,
            isTrue,
          );
        },
      );

      test('are kept for an image, whichever app sent it', () async {
        final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

        final fromNospeak = await receive(
          inbox,
          digit: 'a',
          fileTags: _nospeakTags(fileType: 'image/jpeg'),
        );
        final fromOxchat = await receive(
          inbox,
          digit: 'b',
          fileTags: [
            ['file-type', 'image/png'],
            ..._oxchatTags().skip(1),
          ],
        );

        expect(fromNospeak?.fileMetadata?.isImage, isTrue);
        expect(fromNospeak?.isFileMessage, isTrue);
        expect(fromOxchat?.fileMetadata?.isImage, isTrue);
        expect(fromOxchat?.isFileMessage, isTrue);
      });

      test('are missing without a decryption key, but the message still '
          'says it is a file and keeps its caption', () async {
        final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

        final message = await receive(
          inbox,
          digit: 'c',
          fileTags: [
            for (final tag in _nospeakTags(fileType: 'image/jpeg'))
              if (tag.first != 'decryption-key') tag,
            ['alt', 'Sunset from the pier'],
          ],
        );

        expect(message, isNotNull, reason: 'the message was not stored');
        expect(message!.fileMetadata, isNull);
        expect(message.isFileMessage, isTrue);
        expect(message.readableText, equals('Sunset from the pier'));
      });

      test('keep the size, blurhash and thumbnail a message carries', () async {
        final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

        final message = await receive(
          inbox,
          digit: '8',
          fileTags: [
            ..._nospeakTags(fileType: 'image/jpeg'),
            ['dim', '1080x1920'],
            ['blurhash', 'L6Pj0^jE.AyE_3t7t7R**0o#DgR4'],
            ['thumb', 'https://blossom.invalid/thumb'],
          ],
        );

        final metadata = message?.fileMetadata;
        expect(metadata?.dimensions, equals('1080x1920'));
        expect(metadata?.blurhash, equals('L6Pj0^jE.AyE_3t7t7R**0o#DgR4'));
        expect(metadata?.thumbnailUrl, equals('https://blossom.invalid/thumb'));
        expect(metadata?.fileSize, equals(48211));
        expect(metadata?.originalFileHash, equals(_plainHash));
      });

      test('take the type from file-type when m names another', () async {
        final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

        final message = await receive(
          inbox,
          digit: '4',
          fileTags: [
            ..._nospeakTags(fileType: 'video/mp4'),
            ['m', 'audio/webm'],
          ],
        );

        expect(message?.fileMetadata?.fileType, equals('video/mp4'));
      });

      test('take the type from m when file-type is empty', () async {
        final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

        final message = await receive(
          inbox,
          digit: '7',
          fileTags: [
            ..._nospeakTags(fileType: ''),
            ['m', 'audio/webm'],
          ],
        );

        expect(message?.fileMetadata?.fileType, equals('audio/webm'));
        expect(message?.fileMetadata?.isAudio, isTrue);
      });

      test(
        'are dropped for an editing project that carries no x tag',
        () async {
          final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);

          final withX = await receive(
            inbox,
            digit: '5',
            fileTags: [
              ['file-type', DmFileMetadata.editableDraftMimeType],
              ['encryption-algorithm', 'aes-gcm'],
              ['decryption-key', _key],
              ['decryption-nonce', _nonce12],
              ['x', _cipherHash],
            ],
          );
          final withoutX = await receive(
            inbox,
            digit: '6',
            fileTags: [
              ['file-type', DmFileMetadata.editableDraftMimeType],
              ['encryption-algorithm', 'aes-gcm'],
              ['decryption-key', _key],
              ['decryption-nonce', _nonce12],
            ],
            createdAt: _createdAt + 1,
          );

          expect(withX?.fileMetadata?.isEditableDraft, isTrue);
          expect(withoutX, isNotNull, reason: 'the message was not stored');
          expect(withoutX!.fileMetadata, isNull);
        },
      );

      test('come back for a message stored before its tags were '
          'understood', () async {
        final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);
        await DirectMessagesDao(db).insertMessage(
          id: _id('7'),
          conversationId: _Inbox.conversationId,
          senderPubkey: _peer,
          content: _fileUrl,
          createdAt: _createdAt,
          giftWrapId: _id('e'),
          messageKind: EventKind.fileMessage,
          ownerPubkey: _owner,
          tagsJson: jsonEncode([
            ['p', _owner],
            ..._oxchatTags(),
          ]),
        );

        final messages = await inbox.repository.getMessages(
          _Inbox.conversationId,
        );

        expect(messages, hasLength(1));
        expect(messages.single.fileMetadata?.isAudio, isTrue);
        expect(messages.single.fileMetadata?.encryptedFileHash, isNull);
        expect(messages.single.fileMetadata?.fileHash, isEmpty);
      });

      test(
        'reads m for a stored kind-15 message with an empty file type',
        () async {
          final inbox = await _Inbox.open(db: db, rumorByWrapId: rumorByWrapId);
          await DirectMessagesDao(db).insertMessage(
            id: _id('7'),
            conversationId: _Inbox.conversationId,
            senderPubkey: _peer,
            content: _fileUrl,
            createdAt: _createdAt,
            giftWrapId: _id('e'),
            messageKind: EventKind.fileMessage,
            ownerPubkey: _owner,
            fileType: '',
            encryptionAlgorithm: 'aes-gcm',
            decryptionKey: _key,
            decryptionNonce: _nonce12,
            fileHash: _cipherHash,
            tagsJson: jsonEncode([
              ['p', _owner],
              ..._nospeakTags(fileType: ''),
              ['m', 'audio/webm'],
            ]),
          );

          final messages = await inbox.repository.getMessages(
            _Inbox.conversationId,
          );

          expect(messages.single.fileMetadata?.fileType, equals('audio/webm'));
        },
      );
    });
  });
}
