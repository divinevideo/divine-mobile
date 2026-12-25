// ABOUTME: Tests the `["signals","typing"]` marker on outgoing NIP-17 rumors
// ABOUTME: (#11817): when it is written, when it never is, and that a stored
// ABOUTME: rumor keeps its tags and id whatever the preference does later.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show DmFileMetadata, NIP17SendResult;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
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
final String _second = getPublicKey('4' * 64);
final String _official = getPublicKey('5' * 64);

const _marker = ['signals', 'typing'];
const _fileUrl = 'https://media.example.com/encrypted-file';
final _metadata = DmFileMetadata(
  fileType: 'image/jpeg',
  encryptionAlgorithm: 'aes-gcm',
  decryptionKey: 'f1e2' * 16,
  decryptionNonce: 'a1b2c3d4e5f60718293a4b5c',
  fileHash: '0f1e' * 16,
);

int _markerCount(List<List<String>> tags) =>
    tags.where((tag) => tag.length == 2 && tag[0] == 'signals').length;

bool _hasMarker(List<List<String>> tags) =>
    tags.any((tag) => jsonEncode(tag) == jsonEncode(_marker));

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
  });

  group('typing marker on outgoing rumors', () {
    late AppDatabase db;
    late OutgoingDmsDao outgoingDao;
    late _MockNostrClient nostrClient;
    late _MockMessageService messageService;
    late NIP17MessageService realBuilder;
    late DmRepository repository;
    late List<Event> published;
    late bool sharing;
    late bool restricted;

    setUp(() {
      sharing = true;
      restricted = false;
      published = [];
      db = AppDatabase.test(NativeDatabase.memory());
      outgoingDao = OutgoingDmsDao(db);
      nostrClient = _MockNostrClient();
      messageService = _MockMessageService();
      final signer = LocalNostrSigner(_ownerSecret);
      realBuilder = NIP17MessageService(
        signer: signer,
        senderPublicKey: _owner,
        nostrService: nostrClient,
      );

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
      when(() => messageService.canSendTo(any())).thenAnswer((_) async => true);
      // The real builders, so the rumor under test is the one the wire gets.
      when(
        () => messageService.buildRumor(
          recipientPubkey: any(named: 'recipientPubkey'),
          content: any(named: 'content'),
          eventKind: any(named: 'eventKind'),
          additionalTags: any(named: 'additionalTags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer(
        (call) => realBuilder.buildRumor(
          recipientPubkey: call.namedArguments[#recipientPubkey] as String,
          content: call.namedArguments[#content] as String,
          eventKind: call.namedArguments[#eventKind] as int? ?? 14,
          additionalTags:
              call.namedArguments[#additionalTags] as List<List<String>>? ??
              const [],
          createdAt: call.namedArguments[#createdAt] as int?,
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
          canNotify: any(named: 'canNotify'),
          recipientNotify: any(named: 'recipientNotify'),
          recipientWrapNotifyRequest: any(
            named: 'recipientWrapNotifyRequest',
          ),
          notifyRelayUrl: any(named: 'notifyRelayUrl'),
          onRecipientNotify: any(named: 'onRecipientNotify'),
          onRecipientAccepted: any(named: 'onRecipientAccepted'),
        ),
      ).thenAnswer((call) async {
        published.add(call.namedArguments[#rumorEvent] as Event);
        return const NIP17SendResult.failure('stubbed');
      });
      repository = DmRepository(
        nostrClient: nostrClient,
        messageService: messageService,
        directMessagesDao: DirectMessagesDao(db),
        conversationsDao: ConversationsDao(db),
        outgoingDmsDao: outgoingDao,
        userPubkey: _owner,
        signer: signer,
        typingPolicy: DmTypingPolicy(
          sharesTyping: (_) => sharing,
          isOfficialAccount: (pubkey) => pubkey == _official,
          isRestricted: () => restricted,
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    /// The stored rumors of the queue, in queue order.
    Future<List<Event>> storedRumors() async {
      final rows = await outgoingDao.getAllForOwner(_owner);
      return [
        for (final row in rows)
          Event.fromJson(
            jsonDecode(row.rumorEventJson) as Map<String, dynamic>,
          ),
      ];
    }

    /// Queues one message and returns its stored rumor's tags.
    Future<List<List<String>>> queuedTags(
      String recipient, {
      String content = 'hello there',
      String? idempotencyKey,
    }) async {
      final before = (await outgoingDao.getAllForOwner(_owner)).length;
      final result = await repository.enqueueSend(
        recipientPubkey: recipient,
        content: content,
        idempotencyKey: idempotencyKey,
        createdAt: idempotencyKey == null ? null : 1700000000,
      );
      expect(
        result.queuedRumorId,
        isNotNull,
        reason: 'the send must be queued',
      );
      final rumors = await storedRumors();
      expect(rumors, hasLength(before + 1));
      return rumors
          .firstWhere((rumor) => rumor.id == result.queuedRumorId)
          .tags;
    }

    group('a one-to-one message', () {
      test('carries the marker once while typing is shared', () async {
        final tags = await queuedTags(_peer);

        expect(_markerCount(tags), 1);
        expect(_hasMarker(tags), isTrue);
        expect(jsonEncode(tags.first), jsonEncode(['p', _peer]));
      });

      test('carries no marker once typing is not shared', () async {
        expect(_hasMarker(await queuedTags(_peer)), isTrue, reason: 'control');

        sharing = false;

        expect(_hasMarker(await queuedTags(_peer, content: 'again')), isFalse);
      });

      test('carries no marker to a moderation or official account', () async {
        expect(_hasMarker(await queuedTags(_peer)), isTrue, reason: 'control');

        expect(
          _hasMarker(await queuedTags(_official, content: 'to official')),
          isFalse,
        );
      });

      test('carries no marker from a restricted account', () async {
        expect(_hasMarker(await queuedTags(_peer)), isTrue, reason: 'control');

        restricted = true;

        expect(_hasMarker(await queuedTags(_peer, content: 'again')), isFalse);
      });

      test('carries no marker on an idempotent send', () async {
        expect(_hasMarker(await queuedTags(_peer)), isTrue, reason: 'control');

        expect(
          _hasMarker(
            await queuedTags(_peer, content: 'report', idempotencyKey: 'k1'),
          ),
          isFalse,
        );
      });

      test(
        'a recipient given in capitals is still treated as official',
        () async {
          expect(
            _hasMarker(await queuedTags(_peer)),
            isTrue,
            reason: 'control',
          );

          expect(
            _hasMarker(
              await queuedTags(_official.toUpperCase(), content: 'to official'),
            ),
            isFalse,
          );
        },
      );
    });

    group('a queued send replayed after the preference changed', () {
      test('keeps its original tags and id', () async {
        final result = await repository.enqueueSend(
          recipientPubkey: _peer,
          content: 'queued while sharing',
        );
        final queued = (await storedRumors()).single;
        expect(_hasMarker(queued.tags), isTrue, reason: 'control');

        sharing = false;
        final _ = await repository.recoverFullSend(
          rumorId: result.queuedRumorId!,
        );

        expect(published, hasLength(1));
        expect(published.single.id, queued.id);
        expect(
          jsonEncode(published.single.tags),
          jsonEncode(queued.tags),
        );
        expect(_hasMarker(published.single.tags), isTrue);
      });

      test('does not gain a marker when sharing is turned on', () async {
        sharing = false;
        final result = await repository.enqueueSend(
          recipientPubkey: _peer,
          content: 'queued while private',
        );
        final queued = (await storedRumors()).single;
        expect(_hasMarker(queued.tags), isFalse);

        sharing = true;
        final fresh = await queuedTags(_peer, content: 'sent while sharing');
        expect(_hasMarker(fresh), isTrue, reason: 'control: a new send has it');
        final _ = await repository.recoverFullSend(
          rumorId: result.queuedRumorId!,
        );

        expect(published, hasLength(1));
        expect(published.single.id, queued.id);
        expect(_hasMarker(published.single.tags), isFalse);
      });
    });

    group('the rumor size guard', () {
      test('counts the marker', () async {
        // One byte over the limit with the marker, so the marker's own bytes
        // are what tips it: the same body fits once typing is not shared.
        final probe = await queuedTags(_peer, content: 'a' * 1000);
        expect(_hasMarker(probe), isTrue, reason: 'control');
        final withMarker = dmRumorBytes((await storedRumors()).single);
        final content = 'a' * (1000 + maxDmRumorBytes - withMarker + 1);

        final refusedOn = await repository.sendMessage(
          recipientPubkey: _peer,
          content: content,
        );
        sharing = false;
        final admittedOff = await repository.sendMessage(
          recipientPubkey: _peer,
          content: content,
        );

        expect(refusedOn.tooLong, isTrue);
        expect(admittedOff.tooLong, isFalse);
      });
    });

    group('a group message', () {
      setUp(() {
        when(
          () => messageService.buildGroupRumor(
            recipientPubkeys: any(named: 'recipientPubkeys'),
            content: any(named: 'content'),
            eventKind: any(named: 'eventKind'),
            additionalTags: any(named: 'additionalTags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer(
          (call) => realBuilder.buildGroupRumor(
            recipientPubkeys:
                call.namedArguments[#recipientPubkeys] as List<String>,
            content: call.namedArguments[#content] as String,
            eventKind: call.namedArguments[#eventKind] as int? ?? 14,
            additionalTags:
                call.namedArguments[#additionalTags] as List<List<String>>? ??
                const [],
            createdAt: call.namedArguments[#createdAt] as int?,
          ),
        );
      });

      test('carries the marker once on the one shared rumor', () async {
        final results = await repository.sendGroupMessage(
          recipientPubkeys: [_peer, _second],
          content: 'hello group',
        );

        expect(results, hasLength(2));
        final rumors = await storedRumors();
        expect(rumors, isNotEmpty);
        for (final rumor in rumors) {
          expect(_markerCount(rumor.tags), 1);
          expect(rumor.id, rumors.first.id);
        }
        expect(published, isNotEmpty);
        expect(published.map((rumor) => rumor.id).toSet(), {rumors.first.id});
      });

      test('carries no marker when any member is official', () async {
        final control = await repository.sendGroupMessage(
          recipientPubkeys: [_peer, _second],
          content: 'control group',
        );
        expect(control, hasLength(2));
        expect(
          (await storedRumors()).every((rumor) => _hasMarker(rumor.tags)),
          isTrue,
          reason: 'control',
        );

        final results = await repository.sendGroupMessage(
          recipientPubkeys: [_peer, _official],
          content: 'with an official member',
        );

        expect(results, hasLength(2));
        final withOfficial = (await storedRumors()).where(
          (rumor) => rumor.content == 'with an official member',
        );
        expect(withOfficial, isNotEmpty);
        expect(withOfficial.every((rumor) => !_hasMarker(rumor.tags)), isTrue);
      });
    });

    group('a file message', () {
      setUp(() {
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
            canNotify: any(named: 'canNotify'),
            recipientNotify: any(named: 'recipientNotify'),
            notifyRelayUrl: any(named: 'notifyRelayUrl'),
            onRecipientNotify: any(named: 'onRecipientNotify'),
            onRecipientAccepted: any(named: 'onRecipientAccepted'),
          ),
        ).thenAnswer((_) async => const NIP17SendResult.failure('stubbed'));
      });

      Future<Event> sendFile({
        Event? retained,
        List<List<String>> extraTags = const [],
      }) async {
        Event? created;
        final _ = await repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
          extraTags: extraTags,
          rumor: retained,
          createdAt: retained?.createdAt,
          onRumorCreated: (rumor) => created = rumor,
        );
        return created!;
      }

      test('carries the marker once while typing is shared', () async {
        final rumor = await sendFile();

        expect(_markerCount(rumor.tags), 1);
        expect(_hasMarker(rumor.tags), isTrue);
      });

      test('carries no marker once typing is not shared', () async {
        expect(_hasMarker((await sendFile()).tags), isTrue, reason: 'control');

        sharing = false;

        expect(_hasMarker((await sendFile()).tags), isFalse);
      });

      test('carries no marker on a note to self', () async {
        expect(_hasMarker((await sendFile()).tags), isTrue, reason: 'control');

        Event? created;
        final _ = await repository.sendFileMessage(
          recipientPubkey: _owner,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
          onRumorCreated: (rumor) => created = rumor,
        );

        expect(created, isNotNull);
        expect(_hasMarker(created!.tags), isFalse);
      });

      test('carries no marker to an official account', () async {
        expect(_hasMarker((await sendFile()).tags), isTrue, reason: 'control');

        Event? created;
        final _ = await repository.sendFileMessage(
          recipientPubkey: _official,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
          onRumorCreated: (rumor) => created = rumor,
        );

        expect(created, isNotNull);
        expect(_hasMarker(created!.tags), isFalse);
      });

      test(
        'a retry keeps the retained rumor after sharing is turned off',
        () async {
          final retained = await sendFile();
          expect(_hasMarker(retained.tags), isTrue, reason: 'control');

          sharing = false;
          final retried = await sendFile(retained: retained);

          expect(retried.id, retained.id);
          expect(jsonEncode(retried.tags), jsonEncode(retained.tags));
        },
      );

      test(
        'a retry keeps the retained rumor after sharing is turned on',
        () async {
          sharing = false;
          final retained = await sendFile();
          expect(_hasMarker(retained.tags), isFalse, reason: 'control');

          sharing = true;
          final fresh = await sendFile();
          expect(
            _hasMarker(fresh.tags),
            isTrue,
            reason: 'control: a new send has it',
          );
          final retried = await sendFile(retained: retained);

          expect(retried.id, retained.id);
          expect(_hasMarker(retried.tags), isFalse);
        },
      );

      test(
        'a retained rumor with any other extra tag is still refused',
        () async {
          final retained = await sendFile(
            extraTags: const [
              ['subject', 'one'],
            ],
          );
          expect(
            retained.tags.map(jsonEncode),
            contains(jsonEncode(['subject', 'one'])),
          );

          await expectLater(
            sendFile(
              retained: retained,
              extraTags: const [
                ['subject', 'two'],
              ],
            ),
            throwsArgumentError,
          );
        },
      );
    });
  });
}
