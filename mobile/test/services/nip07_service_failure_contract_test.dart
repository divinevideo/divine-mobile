// ABOUTME: Nip07Service's side of the NostrSigner failure contract (#8713):
// ABOUTME: null only when the extension cannot encrypt; failures throw.

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show SignerRequestRefusedException;
import 'package:openvine/services/nip07_service.dart';
import 'package:openvine/services/nip07_types.dart';

import '../helpers/test_pubkeys.dart';

/// How the fake extension answers every encrypt and decrypt call.
enum _Answer {
  value,
  userRejected,
  nos2xDenied,
  albyDenied,
  notImplemented,
  broken,
}

Future<String> _answer(_Answer answer) async => switch (answer) {
  _Answer.value => 'value',
  // Browser extensions reject with plain JS errors; these are their texts.
  _Answer.userRejected => throw Exception('User rejected the request'),
  // nos2x denies prompt and stored requests alike; Alby a stored denial.
  _Answer.nos2xDenied => throw const _JsError('Error: nos2x: denied'),
  _Answer.albyDenied => throw const _JsError('Error: permission denied'),
  _Answer.notImplemented => throw Exception('Not implemented'),
  _Answer.broken => throw Exception('invalid payload'),
};

/// A browser extension's rejection: a JS `Error`, not a Dart exception.
class _JsError {
  const _JsError(this.text);
  final String text;

  @override
  String toString() => text;
}

class _Nip04 extends NIP04 {
  _Nip04(this.answer);
  final _Answer answer;

  @override
  Future<String> encrypt(String pubkey, String plaintext) => _answer(answer);

  @override
  Future<String> decrypt(String pubkey, String ciphertext) => _answer(answer);
}

class _Nip44 extends NIP44 {
  _Nip44(this.answer);
  final _Answer answer;

  @override
  Future<String> encrypt(String pubkey, String plaintext) => _answer(answer);

  @override
  Future<String> decrypt(String pubkey, String ciphertext) => _answer(answer);
}

class _Extension extends NostrExtension {
  _Extension({this.answer, this.supportsEncryption = true});

  final _Answer? answer;
  final bool supportsEncryption;

  @override
  Future<String> getPublicKey() async => syntheticTestPubkey;

  @override
  NIP04? get nip04 => supportsEncryption ? _Nip04(answer!) : null;

  @override
  NIP44? get nip44 => supportsEncryption ? _Nip44(answer!) : null;
}

void main() {
  group('Nip07Service failure contract (#8713)', () {
    Future<Nip07Service> connected(_Extension extension) async {
      final service = Nip07Service.withExtension(extension);
      await service.connect();
      expect(service.isConnected, isTrue);
      return service;
    }

    final operations = <String, Future<String?> Function(Nip07Service)>{
      'encryptMessage': (s) => s.encryptMessage(syntheticOtherTestPubkey, 'hi'),
      'decryptMessage': (s) => s.decryptMessage(syntheticOtherTestPubkey, 'ct'),
      'nip44EncryptMessage': (s) =>
          s.nip44EncryptMessage(syntheticOtherTestPubkey, 'hi'),
      'nip44DecryptMessage': (s) =>
          s.nip44DecryptMessage(syntheticOtherTestPubkey, 'ct'),
    };

    for (final operation in operations.entries) {
      group(operation.key, () {
        test('returns what the extension answered', () async {
          final service = await connected(_Extension(answer: _Answer.value));

          expect(await operation.value(service), equals('value'));
        });

        test('returns null when the extension has no such method', () async {
          final service = await connected(
            _Extension(supportsEncryption: false),
          );

          expect(await operation.value(service), isNull);
        });

        test(
          'returns null when the extension says it is not implemented',
          () async {
            final service = await connected(
              _Extension(answer: _Answer.notImplemented),
            );

            expect(await operation.value(service), isNull);
          },
        );

        test('returns null when no extension is connected', () async {
          final service = Nip07Service.withExtension(
            _Extension(answer: _Answer.value),
          );

          expect(await operation.value(service), isNull);
        });

        test('throws a refusal when the user rejects the request', () async {
          final service = await connected(
            _Extension(answer: _Answer.userRejected),
          );

          await expectLater(
            operation.value(service),
            throwsA(isA<SignerRequestRefusedException>()),
          );
        });

        for (final denial in [_Answer.nos2xDenied, _Answer.albyDenied]) {
          test('throws a refusal for the ${denial.name} reply', () async {
            final service = await connected(_Extension(answer: denial));

            await expectLater(
              operation.value(service),
              throwsA(isA<SignerRequestRefusedException>()),
            );
          });
        }

        test('throws when the extension fails the request', () async {
          final service = await connected(_Extension(answer: _Answer.broken));

          await expectLater(
            operation.value(service),
            throwsA(isA<Nip07Exception>()),
          );
        });
      });
    }
  });
}
