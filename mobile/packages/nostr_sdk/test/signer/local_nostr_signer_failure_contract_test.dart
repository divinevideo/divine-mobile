// ABOUTME: LocalNostrSigner's side of the NostrSigner failure contract
// ABOUTME: (#8713): every failure throws an Exception, never null or an Error.

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/client_utils/keys.dart' as keys;
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

// Off the curve (testing.md, "Pubkey Fixtures Must Be Points on the Curve").
const _offCurvePeer =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

void main() {
  group('LocalNostrSigner failure contract (#8713)', () {
    late LocalNostrSigner signer;
    late String peer;

    setUp(() {
      signer = LocalNostrSigner(keys.generatePrivateKey());
      peer = keys.getPublicKey(keys.generatePrivateKey());
    });

    group('nip44', () {
      test('round-trips a message', () async {
        final ciphertext = await signer.nip44Encrypt(peer, 'hello');

        expect(await signer.nip44Decrypt(peer, ciphertext!), equals('hello'));
      });

      test('nip44Decrypt throws on a malformed payload', () async {
        await expectLater(
          signer.nip44Decrypt(peer, 'nope!!!'),
          throwsA(isA<Exception>()),
        );
      });

      test('nip44Decrypt throws on a tampered ciphertext', () async {
        final ciphertext = (await signer.nip44Encrypt(peer, 'hello'))!;
        final last = ciphertext.length - 2;
        final tampered = ciphertext.replaceRange(
          last,
          last + 1,
          ciphertext[last] == 'A' ? 'B' : 'A',
        );

        await expectLater(
          signer.nip44Decrypt(peer, tampered),
          throwsA(isA<Exception>()),
        );
      });

      test(
        'nip44Encrypt throws FormatException for an off-curve peer',
        () async {
          await expectLater(
            signer.nip44Encrypt(_offCurvePeer, 'hi'),
            throwsA(isA<FormatException>()),
          );
        },
      );

      test(
        'nip44Decrypt throws FormatException for an off-curve peer',
        () async {
          await expectLater(
            signer.nip44Decrypt(_offCurvePeer, 'ciphertext'),
            throwsA(isA<FormatException>()),
          );
        },
      );
    });

    group('nip04', () {
      test('decrypt throws on a malformed payload', () async {
        await expectLater(
          signer.decrypt(peer, 'garbage'),
          throwsA(isA<FormatException>()),
        );
      });

      test('encrypt throws FormatException for an off-curve peer', () async {
        await expectLater(
          signer.encrypt(_offCurvePeer, 'hi'),
          throwsA(isA<FormatException>()),
        );
      });
    });
  });
}
