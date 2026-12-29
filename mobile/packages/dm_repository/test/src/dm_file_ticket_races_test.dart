// ABOUTME: File sends keep their account and original ticket across async
// ABOUTME: lookups and retries of an already uploaded encrypted file.

import 'dart:async';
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
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/nip44/nip44_v2.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

import 'support/live_dm_reads.dart';

class _Client extends Mock implements NostrClient {
  _Client() {
    stubQuietLiveDeletions(this);
    when(() => unsubscribe(any())).thenAnswer((_) async {});
  }
}

class _Conversations extends ConversationsDao {
  _Conversations(super.attachedDatabase);

  Completer<void>? readGate;
  final readEntered = Completer<void>();

  @override
  Future<ConversationRow?> getConversation(
    String id, {
    String? ownerPubkey,
  }) async {
    final gate = readGate;
    if (gate != null) {
      readGate = null;
      readEntered.complete();
      await gate.future;
    }
    return super.getConversation(id, ownerPubkey: ownerPubkey);
  }
}

class _FileSigner extends LocalNostrSigner {
  _FileSigner(super._privateKey);

  bool holdPublicKey = false;
  String? holdEncryptionFor;
  final entered = Completer<void>();
  final release = Completer<void>();
  int keyReads = 0;
  int sealsSigned = 0;

  @override
  Future<String?> getPublicKey() async {
    keyReads++;
    if (holdPublicKey) {
      entered.complete();
      await release.future;
    }
    return super.getPublicKey();
  }

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) async {
    if (pubkey == holdEncryptionFor) {
      entered.complete();
      await release.future;
    }
    return super.nip44Encrypt(pubkey, plaintext);
  }

  @override
  Future<Event?> signEvent(Event event) {
    if (event.kind == EventKind.sealEventKind) sealsSigned++;
    return super.signEvent(event);
  }
}

class _NotifyClient extends Mock implements DmNotifyClient {}

class _Tickets extends DmPushTickets {
  _Tickets({
    required super.dao,
    required super.conversationsDao,
    required super.outgoingDmsDao,
    required super.hiddenPeers,
    required super.mayIssue,
    required super.captureIssuanceConsent,
    required super.restricted,
    required super.notifyUrl,
    required this.beforeReceived,
  });

  final Future<void> Function() beforeReceived;
  void Function()? afterGrant;

  @override
  Future<String?> ticketFor(String owner, String peer) async {
    final grant = await super.ticketFor(owner, peer);
    if (grant != null) afterGrant?.call();
    return grant;
  }

  @override
  Future<String?> receivedForNotify(String owner, String peer, Uri url) async {
    await beforeReceived();
    return super.receivedForNotify(owner, peer, url);
  }
}

final String _ownerSecret = '1' * 64;
final String _peerSecret = '3' * 64;
final String _otherSecret = '4' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _peer = getPublicKey(_peerSecret);
final String _other = getPublicKey(_otherSecret);
const _fileUrl = 'https://media.example.com/encrypted-file';
final _metadata = DmFileMetadata(
  fileType: 'image/jpeg',
  encryptionAlgorithm: 'aes-gcm',
  decryptionKey: 'f1e2' * 16,
  decryptionNonce: 'a1b2c3d4e5f60718293a4b5c',
  fileHash: '0f1e' * 16,
);

/// The owner's own copy of a message, which waits for a relay's `OK` like
/// the recipient's wrap does (#11524).
final Matcher _ownCopy = predicate<Event>(
  (event) =>
      event.kind == EventKind.giftWrap &&
      event.tags.any(
        (tag) => tag.length >= 2 && tag[0] == 'p' && tag[1] == _owner,
      ),
  "the owner's own copy",
);

Future<Event> _open(Event wrap, {String? recipientSecret}) async {
  final secret = recipientSecret ?? _peerSecret;
  final seal = Event.fromJson(
    jsonDecode(
          await NIP44V2.decrypt(
            wrap.content,
            NIP44V2.shareSecret(secret, wrap.pubkey),
          ),
        )
        as Map<String, dynamic>,
  );
  return Event.fromJson(
    jsonDecode(
          await NIP44V2.decrypt(
            seal.content,
            NIP44V2.shareSecret(secret, seal.pubkey),
          ),
        )
        as Map<String, dynamic>,
  );
}

void main() {
  late AppDatabase db;
  late _Client client;
  late _Tickets tickets;
  late _Conversations conversations;
  late DmRepository repository;
  late List<Event> published;
  late List<Event> selfCopies;
  late _FileSigner ownerSigner;
  late _FileSigner replacementSigner;
  late bool alertsOn;
  late bool restricted;
  void Function()? consentRead;
  late Completer<void>? inboxGate;
  late Completer<void> inboxEntered;
  late Completer<void>? publishGate;
  late Completer<void> publishEntered;
  Completer<void>? selfWriteAck;
  late Completer<void> selfWritten;
  late Completer<void>? wrapGate;
  late Completer<void> wrapEntered;
  late Completer<void>? notifyGate;
  late Completer<void> notifyEntered;

  NIP17MessageService serviceFor(String secret, {bool holdWrap = false}) =>
      NIP17MessageService(
        signer: secret == _ownerSecret ? ownerSigner : replacementSigner,
        senderPublicKey: getPublicKey(secret),
        nostrService: client,
        giftWrapBuilder: !holdWrap
            ? null
            : (nostr, rumor, recipient) async {
                if (!wrapEntered.isCompleted) wrapEntered.complete();
                await wrapGate?.future;
                return GiftWrapUtil.getGiftWrapEvent(nostr, rumor, recipient);
              },
      );

  DmRepository buildRepository({bool holdWrap = false}) => DmRepository(
    nostrClient: client,
    messageService: serviceFor(_ownerSecret, holdWrap: holdWrap),
    directMessagesDao: db.directMessagesDao,
    conversationsDao: conversations,
    outgoingDmsDao: db.outgoingDmsDao,
    userPubkey: _owner,
    signer: LocalNostrSigner(_ownerSecret),
    pushTickets: tickets,
    notifyRequestsDao: db.dmNotifyRequestsDao,
    notify: DmNotifyConfig(
      client: _NotifyClient(),
      url: Uri.parse('https://relay.example.com/notify'),
      relayUrl: 'wss://r',
      status: () => DmNotifyStatus.enabled,
    ),
  );

  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(Event(_owner, 1, const [], ''));
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  setUp(() {
    db = AppDatabase.test(NativeDatabase.memory());
    alertsOn = true;
    restricted = false;
    consentRead = null;
    inboxGate = null;
    publishGate = null;
    selfWriteAck = null;
    selfWritten = Completer<void>();
    wrapGate = null;
    notifyGate = null;
    notifyEntered = Completer<void>();
    inboxEntered = Completer<void>();
    publishEntered = Completer<void>();
    wrapEntered = Completer<void>();
    published = [];
    selfCopies = [];
    ownerSigner = _FileSigner(_ownerSecret);
    replacementSigner = _FileSigner(_otherSecret);
    client = _Client();
    when(() => client.connectedRelayCount).thenReturn(1);
    when(() => client.configuredRelayCount).thenReturn(1);
    when(() => client.configuredRelays).thenReturn(const ['wss://r']);
    when(() => client.isRelayAllowed(any())).thenReturn(true);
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
    ).thenAnswer((_) async {
      if (!inboxEntered.isCompleted) inboxEntered.complete();
      await inboxGate?.future;
      return (events: const <Event>[], timedOut: false, noRelays: false);
    });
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
      if (!publishEntered.isCompleted) publishEntered.complete();
      await publishGate?.future;
      published.add(event);
      return PublishOutcome(
        eventId: event.id,
        acceptedBy: const ['wss://r'],
        rejectedBy: const {},
        noResponseFrom: const [],
      );
    });
    when(
      () => client.publishEventAwaitOk(
        any(that: _ownCopy),
        targetRelays: any(named: 'targetRelays'),
        timeout: any(named: 'timeout'),
        diagnosticTag: any(named: 'diagnosticTag'),
        canPublish: any(named: 'canPublish'),
      ),
    ).thenAnswer((invocation) async {
      final event = invocation.positionalArguments.first as Event;
      selfCopies.add(event);
      if (!selfWritten.isCompleted) selfWritten.complete();
      await selfWriteAck?.future;
      return PublishOutcome(
        eventId: event.id,
        acceptedBy: const ['wss://r'],
        rejectedBy: const {},
        noResponseFrom: const [],
      );
    });
    tickets = _Tickets(
      notifyUrl: Uri.parse('https://relay.example.com/notify'),
      dao: db.dmPushTicketsDao,
      conversationsDao: db.conversationsDao,
      outgoingDmsDao: db.outgoingDmsDao,
      hiddenPeers: (_) => {},
      restricted: (_) => restricted,
      captureIssuanceConsent: (_) =>
          () => alertsOn && !restricted,
      mayIssue: (_) async {
        final allowed = alertsOn && !restricted;
        consentRead?.call();
        return allowed;
      },
      beforeReceived: () async {
        if (!notifyEntered.isCompleted) notifyEntered.complete();
        await notifyGate?.future;
      },
    );
    conversations = _Conversations(db);
    repository = buildRepository();
  });

  tearDown(() async {
    await repository.stopListening();
    await db.close();
  });

  void switchAccount() => repository.setCredentials(
    userPubkey: _other,
    signer: LocalNostrSigner(_otherSecret),
    messageService: serviceFor(_otherSecret),
  );

  group('account switch during recipient ticket lookup', () {
    for (final group in [false, true]) {
      test(
        'refuses a ${group ? 'group' : 'text'} send before wrapping',
        () async {
          notifyGate = Completer<void>();
          final sending = group
              ? repository.sendGroupMessage(
                  recipientPubkeys: [_peer, _other],
                  content: 'hello',
                )
              : repository
                    .sendMessage(
                      recipientPubkey: _peer,
                      content: 'hello',
                    )
                    .then((result) => [result]);
          await notifyEntered.future;
          switchAccount();
          notifyGate!.complete();
          await sending;

          expect(published, isEmpty);
        },
      );
    }
  });

  group('sendFileMessage account and ticket identity', () {
    test(
      'revoking the grant after recipient dispatch preserves history sync',
      () async {
        publishGate = Completer<void>();
        final sending = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
        );
        await publishEntered.future;
        expect(await tickets.revokePeer(_owner, _peer), 1);
        publishGate!.complete();

        expect((await sending).selfWrapPublished, isTrue);
        final delivered = await _open(published.single);
        final ownCopy = await _open(
          selfCopies.single,
          recipientSecret: _ownerSecret,
        );
        expect(DmPushTickets.ticketIn(delivered) != null, isTrue);
        expect(ownCopy.id, delivered.id);
      },
    );

    test('a switch during file signer lookup stops the first wrap', () async {
      ownerSigner.holdPublicKey = true;
      final sending = repository.sendFileMessage(
        recipientPubkey: _peer,
        fileUrl: _fileUrl,
        fileMetadata: _metadata,
      );
      await ownerSigner.entered.future;
      switchAccount();
      ownerSigner.release.complete();

      expect((await sending).success, isFalse);
      expect(published.length, 0);
      expect(selfCopies.length, 0);
      expect(ownerSigner.sealsSigned, 0);
      expect(replacementSigner.keyReads, 0);
      expect(replacementSigner.sealsSigned, 0);
    });

    test(
      'a switch during retained file encryption stops seal signing',
      () async {
        Event? original;
        final sent = await repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
          onRumorCreated: (rumor) => original = rumor,
        );
        expect(sent.success, isTrue);
        expect(original, isNotNull);
        expect(ownerSigner.sealsSigned, 2);
        ownerSigner.holdEncryptionFor = _peer;
        final retry = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
          rumor: original,
        );
        await ownerSigner.entered.future;
        switchAccount();
        ownerSigner.release.complete();

        expect((await retry).success, isFalse);
        expect(ownerSigner.sealsSigned, 2);
        expect(replacementSigner.keyReads, 0);
        expect(replacementSigner.sealsSigned, 0);
        expect(published.length, 1);
        expect(selfCopies.length, 1);
      },
    );

    test('a switch during the file self-wrap stops the self publish', () async {
      ownerSigner.holdEncryptionFor = _owner;
      final sending = repository.sendFileMessage(
        recipientPubkey: _peer,
        fileUrl: _fileUrl,
        fileMetadata: _metadata,
      );
      await ownerSigner.entered.future;
      expect(published.length, 1);
      switchAccount();
      ownerSigner.release.complete();

      expect((await sending).success, isFalse);
      expect(selfCopies.length, 0);
      expect(ownerSigner.sealsSigned, 1);
      expect(replacementSigner.keyReads, 0);
      expect(replacementSigner.sealsSigned, 0);
    });

    test(
      'an account switch during inbox lookup publishes no old ticket',
      () async {
        inboxGate = Completer<void>();
        final sending = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
        );
        await inboxEntered.future;
        switchAccount();
        inboxGate!.complete();

        expect((await sending).success, isFalse);
        expect(published, isEmpty);
        expect(await db.select(db.directMessages).get(), isEmpty);
      },
    );

    test(
      'an account switch during notify lookup publishes no old ticket',
      () async {
        notifyGate = Completer<void>();
        final sending = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
        );
        await notifyEntered.future;
        switchAccount();
        notifyGate!.complete();

        expect((await sending).success, isFalse);
        expect(published, isEmpty);
        expect(await db.select(db.directMessages).get(), isEmpty);
      },
    );

    test(
      'an account switch during wrap building prevents publication',
      () async {
        await repository.stopListening();
        repository = buildRepository(holdWrap: true);
        wrapGate = Completer<void>();
        final sending = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
        );
        await wrapEntered.future;
        switchAccount();
        wrapGate!.complete();

        expect((await sending).success, isFalse);
        expect(published, isEmpty);
      },
    );

    test(
      'an account switch during publish persists no cross-account message',
      () async {
        publishGate = Completer<void>();
        final sending = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
        );
        await publishEntered.future;
        switchAccount();
        publishGate!.complete();
        await sending;

        expect(await db.select(db.directMessages).get(), isEmpty);
        expect(await db.select(db.conversations).get(), isEmpty);
      },
    );

    test(
      'an account switch during persistence rolls back the old transaction',
      () async {
        final release = Completer<void>();
        conversations.readGate = release;
        final sending = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
        );
        await conversations.readEntered.future;
        switchAccount();
        release.complete();

        expect((await sending).success, isFalse);
        expect(await db.select(db.directMessages).get(), isEmpty);
        expect(await db.select(db.conversations).get(), isEmpty);
      },
    );

    test(
      'a same-account stop during publish still reports the delivered file',
      () async {
        selfWriteAck = Completer<void>();
        late Event original;
        final sending = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
          onRumorCreated: (rumor) => original = rumor,
        );
        await selfWritten.future;
        expect(selfCopies, hasLength(1));
        // A provider rebuild stops this repository for the same account.
        await repository.stopListening();
        selfWriteAck!.complete();
        final result = await sending;

        expect(published, hasLength(1));
        expect(result.success, isTrue);
        expect(result.rumorEventId, original.id);
        // The stopped session still writes nothing; the self-copy brings the
        // message back to the next session.
        expect(await db.select(db.directMessages).get(), isEmpty);
      },
    );

    test(
      'a same-account stop without a published self-copy keeps the failure',
      () async {
        when(
          () => client.publishEventAwaitOk(
            any(that: _ownCopy),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
            diagnosticTag: any(named: 'diagnosticTag'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer(
          (invocation) async => PublishOutcome(
            eventId: (invocation.positionalArguments.first as Event).id,
            acceptedBy: const [],
            rejectedBy: const {'wss://r': 'blocked: test'},
            noResponseFrom: const [],
          ),
        );
        publishGate = Completer<void>();
        final sending = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
        );
        await publishEntered.future;
        await repository.stopListening();
        publishGate!.complete();
        final result = await sending;

        // Nothing brings this message back, so the result invites the retry
        // that stores it.
        expect(published, hasLength(1));
        expect(result.success, isFalse);
      },
    );

    test('rejects a retained rumor outside the original file scope', () async {
      Event? original;
      final result = await repository.sendFileMessage(
        recipientPubkey: _peer,
        fileUrl: _fileUrl,
        fileMetadata: _metadata,
        onRumorCreated: (rumor) => original = rumor,
      );
      expect(result.success, isTrue);
      final first = original!;
      final mismatches = [
        Event(
          _other,
          first.kind,
          first.tags,
          first.content,
          createdAt: first.createdAt,
        ),
        Event(
          _owner,
          EventKind.privateDirectMessage,
          first.tags,
          first.content,
          createdAt: first.createdAt,
        ),
        Event(
          _owner,
          first.kind,
          [
            ['p', _other],
            ...first.tags.skip(1),
          ],
          first.content,
          createdAt: first.createdAt,
        ),
        Event(
          _owner,
          first.kind,
          first.tags,
          'https://media.example.com/another-file',
          createdAt: first.createdAt,
        ),
        Event(
          _owner,
          first.kind,
          [
            for (final tag in first.tags)
              if (tag.first == 'x') ['x', '9' * 64] else tag,
          ],
          first.content,
          createdAt: first.createdAt,
        ),
        Event(
          _owner,
          first.kind,
          [first.tags.last, ...first.tags.take(first.tags.length - 1)],
          first.content,
          createdAt: first.createdAt,
        ),
      ];
      for (final mismatch in mismatches) {
        await expectLater(
          repository.sendFileMessage(
            recipientPubkey: _peer,
            fileUrl: _fileUrl,
            fileMetadata: _metadata,
            rumor: mismatch,
          ),
          throwsArgumentError,
        );
      }
      expect(published, hasLength(1));
    });

    test(
      'a new file omits its ticket if consent ends during inbox lookup',
      () async {
        inboxGate = Completer<void>();
        final sending = repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
        );
        await inboxEntered.future;
        alertsOn = false;
        inboxGate!.complete();

        expect((await sending).success, isTrue);
        expect(
          DmPushTickets.ticketIn(await _open(published.single)) == null,
          isTrue,
        );
      },
    );

    for (final file in [true, false]) {
      test('opt-out at the last attachment read delivers an untagged '
          '${file ? 'file' : 'text'}', () async {
        tickets.afterGrant = () {
          consentRead = () => scheduleMicrotask(() => alertsOn = false);
        };
        final result = file
            ? await repository.sendFileMessage(
                recipientPubkey: _peer,
                fileUrl: _fileUrl,
                fileMetadata: _metadata,
              )
            : await repository.sendMessage(
                recipientPubkey: _peer,
                content: 'hello',
              );
        expect(alertsOn, isFalse);
        expect(result.success, isTrue);
        expect(
          DmPushTickets.ticketIn(await _open(published.single)) != null,
          isFalse,
        );
      });
    }

    test(
      'a retained file grant stops before signing after account restriction',
      () async {
        Event? original;
        final first = await repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
          onRumorCreated: (rumor) => original = rumor,
        );
        expect(first.success, isTrue);
        expect(DmPushTickets.ticketIn(original!) != null, isTrue);
        final seals = ownerSigner.sealsSigned;
        restricted = true;
        final retry = await repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: _fileUrl,
          fileMetadata: _metadata,
          rumor: original,
        );
        expect(retry.blocked, isTrue);
        expect(ownerSigner.sealsSigned, seals);
        expect(published, hasLength(1));
        expect((await _open(published.single)).id, original!.id);
      },
    );

    test('a retry keeps the rumor when ticket consent changes', () async {
      final reported = <int>[];
      Event? original;
      Future<NIP17SendResult> send({int? createdAt}) =>
          repository.sendFileMessage(
            recipientPubkey: _peer,
            fileUrl: _fileUrl,
            fileMetadata: _metadata,
            createdAt: createdAt,
            onRumorCreatedAt: reported.add,
            rumor: original,
            onRumorCreated: (rumor) => original = rumor,
          );
      await send(createdAt: 1700000000);
      alertsOn = false;
      await send(createdAt: reported.single);
      final rumors = [for (final wrap in published) await _open(wrap)];
      expect(rumors, hasLength(2));
      expect(DmPushTickets.ticketIn(rumors.first), isNotNull);
      expect(rumors.last.id, rumors.first.id);
    });
  });
}
