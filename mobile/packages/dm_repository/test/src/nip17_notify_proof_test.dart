// ABOUTME: Tests that NIP17MessageService signs the recipient wrap's notify
// ABOUTME: proof at build time and reports it with the relays that took it.

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show NIP17SendFailure, NIP17SendResult, NIP17SendSuccess;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip59/gift_wrap_batch_wrap.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/isolate_decrypt_signer.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

class _IsolateSigner extends LocalNostrSigner implements IsolateDecryptSigner {
  _IsolateSigner(this._key) : super(_key);

  final String _key;

  @override
  bool get canDecryptInIsolate => true;

  @override
  T withPrivateKeyHex<T>(T Function(String hex) operation) => operation(_key);
}

/// A Keycast-style signer that builds both wraps on the server, where the
/// ephemeral keys stay.
class _ServerBatchSigner extends LocalNostrSigner
    implements GiftWrapBatchWrapper {
  _ServerBatchSigner(super._privateKey);

  @override
  Future<List<GiftWrapSlot>?> nip17WrapBatch(
    Map<String, dynamic> rumor,
    List<String> recipientPubkeys,
  ) async => [
    for (final recipient in recipientPubkeys)
      GiftWrapSlot.success(_serverWrap(recipient)),
  ];

  static Map<String, dynamic> _serverWrap(String recipient) {
    final key = generatePrivateKey();
    return (Event(getPublicKey(key), 1059, [
      ['p', recipient],
    ], 'ciphertext')..sign(key)).toJson();
  }
}

const _url = 'https://relay.divine.video/api/dm/notify';
const _divineRelay = 'wss://relay.divine.video';

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
  });

  group('NIP17MessageService notify proof', () {
    late _MockNostrClient client;
    late String senderKey;
    late String recipient;
    final ticket = 'b' * 64;
    late List<Event> published;

    DmNotifySpec spec() =>
        DmNotifySpec(url: _url, recipientPubkey: recipient, ticket: ticket);

    setUp(() {
      client = _MockNostrClient();
      senderKey = generatePrivateKey();
      recipient = getPublicKey(generatePrivateKey());
      published = [];
      when(() => client.connectedRelayCount).thenReturn(1);
      when(() => client.publishEvent(any())).thenAnswer(
        (inv) async =>
            PublishSuccess(event: inv.positionalArguments[0] as Event),
      );
    });

    void answerRecipient({
      List<String> accepted = const [],
      List<String> noResponse = const [],
    }) {
      when(
        () => client.publishEventAwaitOk(
          any(),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((inv) async {
        final wrap = inv.positionalArguments[0] as Event;
        published.add(wrap);
        return PublishOutcome(
          eventId: wrap.id,
          acceptedBy: accepted,
          rejectedBy: const {},
          noResponseFrom: noResponse,
        );
      });
    }

    NIP17MessageService service(NostrSigner signer) => NIP17MessageService(
      signer: signer,
      senderPublicKey: getPublicKey(senderKey),
      nostrService: client,
      isolateGiftWrapBatchBuilder: buildGiftWrapBatch,
    );

    Future<NIP17SendResult> send(
      NIP17MessageService messages, {
      DmNotifySpec? notify,
      Event? recipientWrap,
      Event? recipientWrapNotifyProof,
    }) {
      final rumor = messages.buildRumor(
        recipientPubkey: recipient,
        content: 'hello',
      );
      return messages.sendRumor(
        rumorEvent: rumor,
        recipientPubkey: recipient,
        awaitRecipientOk: true,
        recipientNotify: notify,
        recipientWrap: recipientWrap,
        recipientWrapNotifyProof: recipientWrapNotifyProof,
      );
    }

    void expectProofFor(Event proof, Event wrap) {
      expect(proof.pubkey, equals(wrap.pubkey));
      expect(proof.isValid && proof.isSigned, isTrue);
      expect(
        dmNotifyPayloadOf(proof),
        equals(
          dmNotifyPayloadHash(dmNotifyBody(wrapId: wrap.id, ticket: ticket)),
        ),
      );
    }

    test('a local key signs the proof in the build worker', () async {
      answerRecipient(accepted: const [_divineRelay]);

      final result = await send(
        service(_IsolateSigner(senderKey)),
        notify: spec(),
      );

      final success = result as NIP17SendSuccess;
      expectProofFor(success.recipientNotifyProof!, published.single);
      expect(success.acceptedBy, equals({_divineRelay}));
    });

    test('a remote signer signs the proof beside the main-isolate '
        'build', () async {
      answerRecipient(accepted: const [_divineRelay]);

      final result = await send(
        service(LocalNostrSigner(senderKey)),
        notify: spec(),
      );

      expectProofFor(
        (result as NIP17SendSuccess).recipientNotifyProof!,
        published.single,
      );
    });

    test('no proof is signed without a notify request', () async {
      answerRecipient(accepted: const [_divineRelay]);

      final result = await send(service(_IsolateSigner(senderKey)));

      final success = result as NIP17SendSuccess;
      expect(success.recipientNotifyProof, isNull);
      expect(success.acceptedBy, equals({_divineRelay}));
    });

    test('a server-built wrap carries no proof: its ephemeral key never '
        'reached this device', () async {
      answerRecipient(accepted: const [_divineRelay]);

      final result = await send(
        service(_ServerBatchSigner(senderKey)),
        notify: spec(),
      );

      expect(result.success, isTrue);
      expect((result as NIP17SendSuccess).recipientNotifyProof, isNull);
    });

    test('an unconfirmed wrap is reported with its proof', () async {
      answerRecipient(noResponse: const [_divineRelay]);

      final result = await send(
        service(_IsolateSigner(senderKey)),
        notify: spec(),
      );

      final failure = result as NIP17SendFailure;
      expect(failure.retryablePending, isTrue);
      expectProofFor(
        failure.recipientNotifyProof!,
        failure.unconfirmedRecipientWrap!,
      );
    });

    test('a wrap sent again keeps the proof signed for it', () async {
      answerRecipient(noResponse: const [_divineRelay]);
      final messages = service(_IsolateSigner(senderKey));
      final first = await send(messages, notify: spec()) as NIP17SendFailure;
      answerRecipient(accepted: const [_divineRelay]);

      final retry = await send(
        messages,
        notify: spec(),
        recipientWrap: first.unconfirmedRecipientWrap,
        recipientWrapNotifyProof: first.recipientNotifyProof,
      );

      final success = retry as NIP17SendSuccess;
      expect(published.last.id, equals(first.unconfirmedRecipientWrap!.id));
      expect(success.recipientNotifyProof!.id, first.recipientNotifyProof!.id);
    });

    test('a kept proof signed by another key is not reused', () async {
      answerRecipient(noResponse: const [_divineRelay]);
      final messages = service(_IsolateSigner(senderKey));
      final first = await send(messages, notify: spec()) as NIP17SendFailure;
      final otherKey = generatePrivateKey();
      final stranger = Event(getPublicKey(otherKey), 27235, const [], '')
        ..sign(otherKey);
      answerRecipient(accepted: const [_divineRelay]);

      final retry = await send(
        messages,
        notify: spec(),
        recipientWrap: first.unconfirmedRecipientWrap,
        recipientWrapNotifyProof: stranger,
      );

      expect((retry as NIP17SendSuccess).recipientNotifyProof, isNull);
    });
  });
}
