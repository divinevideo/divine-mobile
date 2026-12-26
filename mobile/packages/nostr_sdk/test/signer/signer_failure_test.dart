import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nostr_sdk/signer/signer_failure.dart';

class _GaveUp implements TransientSignerFailure, Exception {}

void main() {
  group('isUnreachableSignerFailure', () {
    test('is true for a signer that bounded itself and gave up', () {
      expect(isUnreachableSignerFailure(_GaveUp()), isTrue);
    });

    test('is true for a local timeout', () {
      expect(
        isUnreachableSignerFailure(
          TimeoutException('sign_event', const Duration(seconds: 20)),
        ),
        isTrue,
      );
    });

    test('is true for an HTTP transport failure', () {
      expect(
        isUnreachableSignerFailure(
          http.ClientException(
            "Failed host lookup: 'login.divine.video'",
            Uri.parse('https://login.divine.video/api/nostr'),
          ),
        ),
        isTrue,
      );
    });

    test('is false for a refusal the signer answered with', () {
      expect(isUnreachableSignerFailure(Exception('HTTP 403')), isFalse);
    });

    test('is false for a programming error', () {
      expect(isUnreachableSignerFailure(StateError('no key')), isFalse);
    });

    test('is false for a request the signer refused', () {
      expect(
        isUnreachableSignerFailure(
          const SignerRequestRefusedException('nip44_decrypt'),
        ),
        isFalse,
      );
    });
  });

  group(SignerRequestRefusedException, () {
    test('is an Exception, so `on Exception` handlers catch it', () {
      expect(
        const SignerRequestRefusedException('nip44_decrypt'),
        isA<Exception>(),
      );
    });

    test('is not a transient failure, so it is not retried', () {
      expect(
        const SignerRequestRefusedException('nip44_decrypt'),
        isNot(isA<TransientSignerFailure>()),
      );
    });

    test('names the operation and the signer reason', () {
      expect(
        const SignerRequestRefusedException(
          'nip44_decrypt',
          reason: 'invalid payload length: 7',
        ).toString(),
        allOf(contains('nip44_decrypt'), contains('invalid payload length')),
      );
    });
  });
}
