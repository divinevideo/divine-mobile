// ABOUTME: KeycastRpc's side of the NostrSigner failure contract (#8713):
// ABOUTME: every failed crypto call throws a typed RpcException, never null.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/src/models/exceptions.dart';
import 'package:keycast_flutter/src/rpc/keycast_rpc.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show SignerRequestRefusedException;

const _peer =
    'deadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef';

KeycastRpc _rpc(http.Response Function() respond) => KeycastRpc(
  nostrApi: 'https://login.divine.video/api/nostr',
  accessToken: 'test_token',
  httpClient: MockClient((_) async => respond()),
);

void main() {
  group('KeycastRpc failure contract (#8713)', () {
    const methods = {
      'encrypt': 'nip04_encrypt',
      'decrypt': 'nip04_decrypt',
      'nip44Encrypt': 'nip44_encrypt',
      'nip44Decrypt': 'nip44_decrypt',
    };

    final operations = <String, Future<String> Function(KeycastRpc)>{
      'encrypt': (rpc) => rpc.encrypt(_peer, 'hi'),
      'decrypt': (rpc) => rpc.decrypt(_peer, 'ct'),
      'nip44Encrypt': (rpc) => rpc.nip44Encrypt(_peer, 'hi'),
      'nip44Decrypt': (rpc) => rpc.nip44Decrypt(_peer, 'ct'),
    };

    final failures = <String, http.Response Function()>{
      'an RPC error': () => http.Response(jsonEncode({'error': 'denied'}), 200),
      'an HTTP 500': () => http.Response('boom', 500),
      'a reply with no result': () => http.Response(jsonEncode({'id': 1}), 200),
      'a reply with a null result': () =>
          http.Response(jsonEncode({'result': null}), 200),
      'a reply with a non-string result': () =>
          http.Response(jsonEncode({'result': 42}), 200),
      'a JSON null body': () => http.Response('null', 200),
      'a JSON array body': () => http.Response('[]', 200),
    };

    for (final operation in operations.entries) {
      group(operation.key, () {
        test('returns the result the server sent', () async {
          final rpc = _rpc(
            () => http.Response(jsonEncode({'result': 'value'}), 200),
          );

          expect(await operation.value(rpc), equals('value'));
        });

        test('refuses on a policy denial, still as an RpcException', () async {
          final rpc = _rpc(
            () => http.Response(
              jsonEncode({'error': 'Operation denied by policy'}),
              403,
            ),
          );

          await expectLater(
            operation.value(rpc),
            throwsA(
              allOf(
                isA<RpcException>(),
                isA<SignerRequestRefusedException>()
                    .having(
                      (e) => e.operation,
                      'operation',
                      methods[operation.key],
                    )
                    .having(
                      (e) => e.reason,
                      'reason',
                      'Operation denied by policy',
                    ),
              ),
            ),
          );
        });

        test('does not refuse on another HTTP 403', () async {
          final rpc = _rpc(
            () =>
                http.Response(jsonEncode({'error': 'Account suspended'}), 403),
          );

          await expectLater(
            operation.value(rpc),
            throwsA(
              allOf(
                isA<RpcException>(),
                isNot(isA<SignerRequestRefusedException>()),
              ),
            ),
          );
        });

        for (final failure in failures.entries) {
          test('throws RpcException on ${failure.key}', () async {
            await expectLater(
              operation.value(_rpc(failure.value)),
              throwsA(isA<RpcException>()),
            );
          });
        }
      });
    }
  });
}
