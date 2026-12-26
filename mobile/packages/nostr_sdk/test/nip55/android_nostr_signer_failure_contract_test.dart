// ABOUTME: AndroidNostrSigner's side of the NostrSigner failure contract
// ABOUTME: (#8713): a refusal from the signer app throws, never null.

import 'package:android_content_provider/android_content_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AndroidNostrSigner failure contract (#8713)', () {
    const owner =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const peer =
        'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
    const intentChannel = MethodChannel('nostrmoPlugin');
    final resolverChannel = AndroidContentResolver.methodChannel;
    final cursorChannel = MethodChannel(
      '${resolverChannel.name.replaceFirst('/ContentResolver', '')}'
      '/Cursor/contract-test',
      resolverChannel.codec,
    );

    /// What the signer app's content provider stores: the `result` and
    /// `rejected` columns. Both null means no stored decision, so the request
    /// falls through to the interactive intent.
    String? storedResult;
    String? storedDecision;

    /// What the interactive intent's activity returns: null when it returned
    /// nothing at all, else its result code and extras.
    ({int resultCode, Map<String, Object?> extras})? intentReply;

    const resultOk = -1;
    const resultCanceled = 0;

    setUp(() {
      storedResult = null;
      storedDecision = null;
      intentReply = null;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(resolverChannel, (call) async {
        return storedResult == null && storedDecision == null
            ? null
            : 'contract-test';
      });
      messenger.setMockMethodCallHandler(cursorChannel, (call) async {
        if (call.method == 'moveToFirst') return true;
        if (call.method == 'commitGetBatch') {
          final args = call.arguments as Map;
          final operations = args['operations'] as List;
          // Projection is [signature, result, rejected]; `signature` is never
          // set, and each value comes back in projection order.
          return (operations.first as List).first == 'getColumnIndex'
              ? [
                  -1,
                  storedResult == null ? -1 : 1,
                  storedDecision == null ? -1 : 2,
                ]
              : [
                  if (storedResult != null) storedResult,
                  if (storedDecision != null) storedDecision,
                ];
        }
        return null;
      });
      messenger.setMockMethodCallHandler(intentChannel, (call) async {
        final reply = intentReply;
        if (reply == null) return null;
        return {
          'resultCode': reply.resultCode,
          'intent': {'extras': reply.extras},
        };
      });
    });

    tearDown(() {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(intentChannel, null);
      messenger.setMockMethodCallHandler(resolverChannel, null);
      messenger.setMockMethodCallHandler(cursorChannel, null);
    });

    AndroidNostrSigner signer() =>
        AndroidNostrSigner(pubkey: owner, package: 'test.synthetic.signer');

    final operations = <String, Future<String?> Function(AndroidNostrSigner)>{
      'encrypt': (s) => s.encrypt(peer, 'hello'),
      'decrypt': (s) => s.decrypt(peer, 'ciphertext'),
      'nip44Encrypt': (s) => s.nip44Encrypt(peer, 'hello'),
      'nip44Decrypt': (s) => s.nip44Decrypt(peer, 'ciphertext'),
    };

    for (final operation in operations.entries) {
      group(operation.key, () {
        test('returns what the signer app approved', () async {
          intentReply = (resultCode: resultOk, extras: {'result': 'approved'});

          expect(await operation.value(signer()), equals('approved'));
        });

        // NIP-55: the user rejecting is RESULT_OK with `rejected` set.
        test('throws a refusal when the user rejects the request', () async {
          intentReply = (resultCode: resultOk, extras: {'rejected': true});

          await expectLater(
            operation.value(signer()),
            throwsA(isA<SignerRequestRefusedException>()),
          );
        });

        test('does not read a result from a rejected reply', () async {
          intentReply = (
            resultCode: resultOk,
            extras: {'rejected': true, 'result': 'stale'},
          );

          await expectLater(
            operation.value(signer()),
            throwsA(isA<SignerRequestRefusedException>()),
          );
        });

        // NIP-55: any other result code means the signer failed.
        test(
          'throws a failure, not a refusal, when the signer app fails',
          () async {
            intentReply = (
              resultCode: resultCanceled,
              extras: {'result': 'stale'},
            );

            await expectLater(
              operation.value(signer()),
              throwsA(isA<FormatException>()),
            );
          },
        );

        test('throws a failure when the signer app returns nothing', () async {
          await expectLater(
            operation.value(signer()),
            throwsA(isA<FormatException>()),
          );
        });

        test('returns a result the app stored', () async {
          storedResult = 'approved';

          expect(await operation.value(signer()), equals('approved'));
        });

        test('throws when the app has a stored denial', () async {
          storedDecision = '1';

          await expectLater(
            operation.value(signer()),
            throwsA(isA<SignerRequestRefusedException>()),
          );
        });

        // The same rule as a rejected intent reply: `rejected` wins.
        test('does not read a stored result beside a stored denial', () async {
          storedResult = 'stale';
          storedDecision = '1';

          await expectLater(
            operation.value(signer()),
            throwsA(isA<SignerRequestRefusedException>()),
          );
        });
      });
    }
  });
}
