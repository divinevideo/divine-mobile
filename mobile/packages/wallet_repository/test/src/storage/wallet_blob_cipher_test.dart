// ABOUTME: Unit tests for AES-256-GCM wallet blob encryption/decryption.
// ABOUTME: Verifies roundtrip, tamper detection, and key/nonce validation.

import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:wallet_repository/wallet_repository.dart';

void main() {
  group('wallet_blob_cipher', () {
    final key = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    final wrongKey = Uint8List.fromList(List<int>.generate(32, (i) => 255 - i));

    test(
      'roundtrips plaintext and produces distinct ciphertexts per nonce',
      () {
        const plaintext =
            '{"accountPubkey":"abc","mints":["https://m.example"]}';
        final blob1 = encryptWalletBlob(key32: key, plaintext: plaintext);
        final blob2 = encryptWalletBlob(key32: key, plaintext: plaintext);
        expect(blob1, isNot(equals(blob2)));
        expect(decryptWalletBlob(key32: key, blob: blob1), equals(plaintext));
        expect(decryptWalletBlob(key32: key, blob: blob2), equals(plaintext));
      },
    );

    test('rejects tampered ciphertext, wrong key, bad version, and short '
        'blobs', () {
      final blob = encryptWalletBlob(key32: key, plaintext: 'secret');
      final tampered = Uint8List.fromList(blob)..[blob.length - 1] ^= 0xff;
      final badVersion = Uint8List.fromList(blob)..[0] = 99;

      expect(
        () => decryptWalletBlob(key32: key, blob: tampered),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => decryptWalletBlob(key32: wrongKey, blob: blob),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => decryptWalletBlob(key32: key, blob: badVersion),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => decryptWalletBlob(key32: key, blob: Uint8List(5)),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => encryptWalletBlob(key32: Uint8List(16), plaintext: 'x'),
        throwsArgumentError,
      );
      expect(
        () => encryptWalletBlob(
          key32: key,
          plaintext: 'x',
          nonce12: Uint8List(8),
        ),
        throwsArgumentError,
      );
      expect(
        () => decryptWalletBlob(key32: Uint8List(16), blob: blob),
        throwsArgumentError,
      );
    });
  });
}
