// ABOUTME: Tests AES-GCM against files OpenSSL encrypted, in both directions.
// ABOUTME: Covers 12- and 16-byte nonces and a block counter that passes 2^32.

import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart'
    show SecretBoxAuthenticationError;
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/src/nip17/aes_gcm.dart';
import 'package:pointycastle/export.dart'
    show AEADParameters, AESEngine, GCMBlockCipher, KeyParameter;

import 'aes_gcm_vectors.dart';

/// Encrypts with pointycastle's own AES-GCM, which steps its counter as the
/// standard says but takes many times as long, so it only checks ours.
Uint8List _pointycastleEncrypt(
  Uint8List key,
  Uint8List nonce,
  Uint8List plaintext,
) {
  final cipher = GCMBlockCipher(AESEngine())
    ..init(
      true,
      AEADParameters(
        KeyParameter(key),
        aesGcmTagLength * 8,
        nonce,
        Uint8List(0),
      ),
    );
  return cipher.process(plaintext);
}

void main() {
  final vectors = loadAesGcmVectors();

  group('aesGcmDecrypt', () {
    for (final vector in vectors.values) {
      test('decrypts a file encrypted under ${vector.description}', () {
        final plaintext = aesGcmDecrypt(
          key: vector.key,
          nonce: vector.nonce,
          ciphertext: vector.ciphertext,
        );

        expect(plaintext, equals(vector.plaintext));
      });
    }

    test('decrypts a ciphertext handed in as a view into a larger buffer', () {
      final vector = vectors['nonce16']!;
      final length = vector.ciphertext.length;
      final larger = Uint8List(length + 13)
        ..setRange(5, 5 + length, vector.ciphertext);

      final plaintext = aesGcmDecrypt(
        key: vector.key,
        nonce: vector.nonce,
        ciphertext: Uint8List.sublistView(larger, 5, 5 + length),
      );

      expect(plaintext, equals(vector.plaintext));
    });

    test('refuses a file with one encrypted byte changed', () {
      final vector = vectors['nonce16']!;
      final changed = Uint8List.fromList(vector.ciphertext);
      changed[vector.plaintext.length - 1] ^= 0x01;

      expect(
        () => aesGcmDecrypt(
          key: vector.key,
          nonce: vector.nonce,
          ciphertext: changed,
        ),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    });

    test('refuses a file with any one byte of its tag changed', () {
      final vector = vectors['nonce16']!;
      final tagStart = vector.ciphertext.length - aesGcmTagLength;

      for (var i = 0; i < aesGcmTagLength; i++) {
        final changed = Uint8List.fromList(vector.ciphertext);
        changed[tagStart + i] ^= 0x01;

        expect(
          () => aesGcmDecrypt(
            key: vector.key,
            nonce: vector.nonce,
            ciphertext: changed,
          ),
          throwsA(isA<SecretBoxAuthenticationError>()),
          reason: 'tag byte $i',
        );
      }
    });

    test('refuses a file under the key of another', () {
      final vector = vectors['nonce16']!;

      expect(
        () => aesGcmDecrypt(
          key: vectors['nonce12']!.key,
          nonce: vector.nonce,
          ciphertext: vector.ciphertext,
        ),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    });

    test('refuses a file under the nonce of another', () {
      final vector = vectors['nonce16']!;

      expect(
        () => aesGcmDecrypt(
          key: vector.key,
          nonce: vectors['emptyFile']!.nonce,
          ciphertext: vector.ciphertext,
        ),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    });

    test('throws $ArgumentError for a file shorter than its tag', () {
      final vector = vectors['nonce16']!;

      expect(
        () => aesGcmDecrypt(
          key: vector.key,
          nonce: vector.nonce,
          ciphertext: Uint8List(aesGcmTagLength - 1),
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws $ArgumentError for a key that is not 32 bytes, quoting none '
        'of it', () {
      final vector = vectors['nonce16']!;
      final shortKey = Uint8List.sublistView(vector.key, 0, 16);

      expect(
        () => aesGcmDecrypt(
          key: shortKey,
          nonce: vector.nonce,
          ciphertext: vector.ciphertext,
        ),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.toString(),
            'description',
            isNot(contains(vector.hexKey.substring(0, 32))),
          ),
        ),
      );
    });

    test('throws $ArgumentError for an empty nonce', () {
      final vector = vectors['nonce16']!;

      expect(
        () => aesGcmDecrypt(
          key: vector.key,
          nonce: Uint8List(0),
          ciphertext: vector.ciphertext,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('aesGcmEncrypt', () {
    for (final vector in vectors.values) {
      test('encrypts under ${vector.description} to the bytes OpenSSL '
          'writes', () {
        final ciphertext = aesGcmEncrypt(
          key: vector.key,
          nonce: vector.nonce,
          plaintext: vector.plaintext,
        );

        expect(ciphertext, equals(vector.ciphertext));
      });
    }

    test('throws $ArgumentError for an empty nonce', () {
      final vector = vectors['nonce16']!;

      expect(
        () => aesGcmEncrypt(
          key: vector.key,
          nonce: Uint8List(0),
          plaintext: vector.plaintext,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('against another AES-GCM', () {
    // Long enough that every byte value turns up at every place in a block.
    const fileLength = 64 * 1024 + 7;

    for (final nonceLength in [12, 16]) {
      test('writes and reads the same bytes as pointycastle under a '
          '$nonceLength-byte nonce', () {
        final random = Random(nonceLength);
        Uint8List bytes(int length) => Uint8List.fromList(
          List.generate(length, (_) => random.nextInt(256)),
        );
        final key = bytes(aesGcmKeyLength);
        final nonce = bytes(nonceLength);
        final plaintext = bytes(fileLength);

        final expected = _pointycastleEncrypt(key, nonce, plaintext);

        expect(
          aesGcmEncrypt(key: key, nonce: nonce, plaintext: plaintext),
          equals(expected),
        );
        expect(
          aesGcmDecrypt(key: key, nonce: nonce, ciphertext: expected),
          equals(plaintext),
        );
      });
    }
  });
}
