// ABOUTME: Keeps plaintext out of signer failure diagnostics.
// ABOUTME: Verifies fallback errors retain their control-flow classifications.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/src/models/exceptions.dart';
import 'package:keycast_flutter/src/rpc/keycast_rpc.dart';
import 'package:keycast_flutter/src/rpc/policy_refusal.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:unified_logger/unified_logger.dart';

void main() {
  group('KeycastRpc sensitive failures', () {
    final ticket = 'a8' * 32;
    final plaintext = jsonEncode({
      'kind': 14,
      'tags': [
        ['dm_push_ticket', ticket, 'https://notify.example/notify'],
      ],
      'content': 'private message',
    });

    for (final failure in [
      'http plain',
      'http json',
      'rpc',
      'malformed',
      'transport',
    ]) {
      test('$failure omits plaintext from logs and the thrown error', () async {
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
        http.Client client() => MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['method'], 'nip44_encrypt');
          expect((body['params'] as List).last, plaintext);
          return switch (failure) {
            'http plain' => http.Response(ticket, 500),
            'http json' => http.Response(jsonEncode({'ticket': ticket}), 500),
            'rpc' => http.Response(jsonEncode({'error': plaintext}), 200),
            'malformed' => http.Response('$plaintext trailing', 200),
            _ => throw http.ClientException(ticket),
          };
        });
        final rpc = KeycastRpc(
          nostrApi: 'https://signer.example/api/nostr',
          accessToken: 'fixture-token',
          httpClient: client(),
          httpClientFactory: client,
        );
        addTearDown(rpc.close);
        Object? error;
        try {
          await rpc.nip44Encrypt('e' * 64, plaintext);
        } on Object catch (caught) {
          error = caught;
        }
        expect(
          error,
          failure == 'transport'
              ? isA<http.ClientException>()
              : isA<RpcException>(),
        );
        final logs = (await LogCaptureService().getAllLogsAsText()).join('\n');
        expect(error.toString(), isNot(contains(ticket)));
        expect(error.toString(), isNot(contains('private message')));
        expect(logs, isNot(contains(ticket)));
        expect(logs, isNot(contains('private message')));
      });
    }

    for (final method in ['nip44Encrypt', 'nip17WrapBatch']) {
      for (final refusal in ['timeout', 'policy', 'email', 'rate limit']) {
        test(
          '$method preserves $refusal classification without echoed plaintext',
          () async {
            final response = switch (refusal) {
              'timeout' => http.Response('Unsupported method: $ticket', 504),
              'policy' => http.Response(
                jsonEncode({
                  'error': 'Operation denied by policy',
                  'detail': 'Unsupported method: $plaintext',
                }),
                403,
              ),
              'email' => http.Response(
                jsonEncode({
                  'code': 'EMAIL_NOT_CONFIRMED',
                  'error': 'Unsupported method: $plaintext',
                }),
                403,
              ),
              _ => http.Response(
                jsonEncode({
                  'code': 'UNCONFIRMED_RATE_LIMITED',
                  'error': 'Unsupported method: $plaintext',
                }),
                429,
                headers: {'retry-after': '60'},
              ),
            };
            final rpc = KeycastRpc(
              nostrApi: 'https://signer.example/api/nostr',
              accessToken: 'fixture-token',
              httpClient: MockClient((_) async => response),
            );
            addTearDown(rpc.close);
            Object? error;
            try {
              if (method == 'nip44Encrypt') {
                await rpc.nip44Encrypt('e' * 64, plaintext);
              } else {
                await rpc.nip17WrapBatch({'content': plaintext}, ['e' * 64]);
              }
            } on Object catch (caught) {
              error = caught;
            }
            switch (refusal) {
              case 'timeout':
                expect(error, isA<RpcTimeoutException>());
              case 'policy':
                if (method == 'nip44Encrypt') {
                  expect(error, isA<SignerRequestRefusedException>());
                } else {
                  expect(
                    error,
                    isA<RpcException>().having(
                      (error) => error.message,
                      'reason',
                      'Operation denied by policy',
                    ),
                  );
                }
              case 'email':
                expect(error, isA<EmailNotConfirmedException>());
              case 'rate limit':
                expect(error, isA<UnconfirmedRateLimitedException>());
                expect(
                  (error! as UnconfirmedRateLimitedException).retryAfter,
                  const Duration(seconds: 60),
                );
            }
            expect(error.toString(), isNot(contains(ticket)));
            expect(error.toString(), isNot(contains('private message')));
          },
        );
      }
    }

    test('preserves closed-client classification', () async {
      final rpc = KeycastRpc(
        nostrApi: 'https://signer.example/api/nostr',
        accessToken: 'fixture-token',
      )..close();
      await expectLater(
        rpc.nip44Encrypt('e' * 64, plaintext),
        throwsA(isA<KeycastRpcClosedException>()),
      );
    });

    test('returns the original successful ciphertext', () async {
      final rpc = KeycastRpc(
        nostrApi: 'https://signer.example/api/nostr',
        accessToken: 'fixture-token',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({'result': 'original ciphertext'}),
            200,
          ),
        ),
      );
      addTearDown(rpc.close);
      expect(
        await rpc.nip44Encrypt('e' * 64, plaintext),
        'original ciphertext',
      );
    });
  });
}
