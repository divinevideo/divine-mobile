// ABOUTME: Tests for KeycastAccountStatus parsing and getAccountStatus over HTTP
// ABOUTME: Covers the GET /user/account verified_minor contract (keycast#263)

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/src/oauth/account_status.dart';
import 'package:keycast_flutter/src/oauth/oauth_client.dart';
import 'package:keycast_flutter/src/oauth/oauth_config.dart';

void main() {
  group('KeycastAccountStatus.fromJson', () {
    test('parses an approved minor with timestamp', () {
      final status = KeycastAccountStatus.fromJson({
        'email': 'a@b.com',
        'email_verified': true,
        'public_key': 'abc',
        'verified_minor': true,
        'verified_minor_at': '2026-06-30T12:00:00Z',
      });

      expect(status.verifiedMinor, isTrue);
      expect(status.verifiedMinorReported, isTrue);
      expect(status.verifiedMinorAt, DateTime.utc(2026, 6, 30, 12));
      expect(status.email, 'a@b.com');
      expect(status.emailVerified, isTrue);
      expect(status.publicKey, 'abc');
    });

    test('defaults verified_minor false and timestamp null when absent', () {
      final status = KeycastAccountStatus.fromJson({
        'email': 'a@b.com',
        'email_verified': false,
        'public_key': 'abc',
      });

      expect(status.verifiedMinor, isFalse);
      expect(status.verifiedMinorReported, isFalse);
      expect(status.verifiedMinorAt, isNull);
    });

    test('reports an explicit verified_minor false', () {
      final status = KeycastAccountStatus.fromJson({
        'email': 'a@b.com',
        'email_verified': true,
        'public_key': 'abc',
        'verified_minor': false,
      });

      expect(status.verifiedMinor, isFalse);
      expect(status.verifiedMinorReported, isTrue);
    });

    test('rejects a verified_minor that is not a boolean', () {
      expect(
        () => KeycastAccountStatus.fromJson({
          'email': 'a@b.com',
          'email_verified': true,
          'public_key': 'abc',
          'verified_minor': 'false',
        }),
        throwsA(isA<TypeError>()),
      );
    });

    test('keeps verified_minor true but null timestamp on a bad date', () {
      final status = KeycastAccountStatus.fromJson({
        'email': 'a@b.com',
        'email_verified': true,
        'public_key': 'abc',
        'verified_minor': true,
        'verified_minor_at': 'not-a-date',
      });

      expect(status.verifiedMinor, isTrue);
      expect(status.verifiedMinorAt, isNull);
    });
  });

  group('KeycastOAuth.getAccountStatus', () {
    const config = OAuthConfig(
      serverUrl: 'https://login.divine.video',
      clientId: 'test-client',
      redirectUri: 'divine://oauth/callback',
    );

    test('shares only overlapping reads for the same token', () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        final minor = request.headers['Authorization'] == 'Bearer first';
        return http.Response('{"verified_minor":$minor}', 200);
      });
      final oauth = KeycastOAuth(config: config, httpClient: client);
      final statuses = await Future.wait([
        oauth.getAccountStatus('first', joinPending: true),
        oauth.getAccountStatus('second'),
        oauth.getAccountStatus('first', joinPending: true),
        oauth.getAccountStatus('first', joinPending: true),
      ]);
      expect(statuses.map((s) => s?.verifiedMinor), [true, false, true, true]);
      expect(calls, 2);
      await oauth.getAccountStatus('first');
      expect(calls, 3);
    });

    test('a shared failure can be retried immediately', () async {
      var calls = 0;
      final client = MockClient((_) async {
        if (++calls == 1) return http.Response('unavailable', 503);
        return http.Response('{"verified_minor":false}', 200);
      });
      final oauth = KeycastOAuth(config: config, httpClient: client);
      expect(
        await Future.wait([
          oauth.getAccountStatus('first', joinPending: true),
          oauth.getAccountStatus('first', joinPending: true),
        ]),
        [null, null],
      );
      expect((await oauth.getAccountStatus('first'))?.verifiedMinor, isFalse);
      expect(calls, 2);
    });

    test('a read after logout does not join the earlier one', () async {
      final pending = <Completer<http.Response>>[];
      final client = MockClient((request) {
        if (request.url.path != '/api/user/account') {
          return Future.value(http.Response('', 200));
        }
        final response = Completer<http.Response>();
        pending.add(response);
        return response.future;
      });
      final oauth = KeycastOAuth(config: config, httpClient: client);
      final beforeLogout = oauth.getAccountStatus('first');
      await pumpEventQueue();
      expect(pending, hasLength(1));

      await oauth.logout();
      final afterLogout = oauth.getAccountStatus('first', joinPending: true);
      await pumpEventQueue();
      expect(pending, hasLength(2));

      pending[0].complete(http.Response('{"verified_minor":true}', 200));
      pending[1].complete(http.Response('{"verified_minor":false}', 200));
      expect((await beforeLogout)?.verifiedMinor, isTrue);
      expect((await afterLogout)?.verifiedMinor, isFalse);
    });

    test(
      'GETs /api/user/account with bearer token and parses the flag',
      () async {
        late http.Request captured;
        final client = MockClient((request) async {
          captured = request;
          return http.Response(
            '{"email":"a@b.com","email_verified":true,"public_key":"abc",'
            '"verified_minor":true,"verified_minor_at":"2026-06-30T12:00:00Z"}',
            200,
          );
        });
        final oauth = KeycastOAuth(config: config, httpClient: client);

        final status = await oauth.getAccountStatus('tok123');

        expect(captured.method, 'GET');
        expect(
          captured.url.toString(),
          'https://login.divine.video/api/user/account',
        );
        expect(captured.headers['Authorization'], 'Bearer tok123');
        expect(status, isNotNull);
        expect(status!.verifiedMinor, isTrue);
      },
    );

    test('returns null on server error', () async {
      final client = MockClient((request) async => http.Response('err', 500));
      final oauth = KeycastOAuth(config: config, httpClient: client);

      final status = await oauth.getAccountStatus('tok');

      expect(status, isNull);
    });
  });
}
