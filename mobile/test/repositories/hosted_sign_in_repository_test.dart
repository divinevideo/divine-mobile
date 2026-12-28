// ABOUTME: Exercises the real Keycast URL builder and token exchange against
// ABOUTME: a simulated chooser and in-memory transport, without any login.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:openvine/repositories/hosted_sign_in_repository.dart';

class _Window implements SignInWindow {
  _Window(this.reply);

  final Uri? Function(Uri) reply;

  @override
  Future<Uri?> authorize(Uri url) async => reply(url);

  @override
  void close() {}
}

void main() {
  group(HostedSignInRepository, () {
    const redirect = 'https://app.example/callback';
    late KeycastOAuth client;
    late List<http.Request> requests;

    setUp(() {
      requests = [];
      client = KeycastOAuth(
        config: const OAuthConfig(
          serverUrl: 'https://login.example',
          clientId: 'test-client',
          redirectUri: redirect,
        ),
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response('{"bunker_url":"bunker://session"}', 200);
        }),
      );
      addTearDown(client.close);
    });

    Future<KeycastSession?> signIn(
      Uri? Function(Uri) reply, {
      void Function()? ensureCurrent,
    }) {
      final repository = HostedSignInRepository(
        client: client,
        openWindow: () => _Window(reply),
      );
      return repository.signIn(
        repository.openWindow(),
        ensureCurrent: ensureCurrent ?? () {},
      );
    }

    test(
      'binds the code to this request and leaves activation to the app',
      () async {
        late Uri authorization;
        final session = await signIn((url) {
          authorization = url;
          final state = url.queryParameters['state'];
          expect(state, isNotEmpty);
          return Uri.parse('$redirect?state=$state&code=example');
        });
        expect(session?.bunkerUrl, 'bunker://session');
        expect(await client.getStoredSession(), isNull);
        final params = authorization.queryParameters;
        expect(params['redirect_uri'], redirect);
        expect(params['prompt'], 'login');
        expect(params['code_challenge_method'], 'S256');
        expect(params.containsKey('code_verifier'), isFalse);
        final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
        expect(body['code'], 'example');
        expect(body['redirect_uri'], redirect);
        expect(
          Pkce.generateChallenge(body['code_verifier'] as String),
          params['code_challenge'],
        );
      },
    );

    test('closing the chooser sends no token request', () async {
      expect(await signIn((_) => null), isNull);
      expect(requests, isEmpty);
    });

    test(
      'rejects stale, ambiguous and misdirected replies before exchange',
      () async {
        for (final response in [
          '$redirect?code=example',
          '$redirect?code=example&state=other',
          '$redirect?code=example&state=STATE&state=other',
          '$redirect?code=example&code=other&state=STATE',
          '$redirect?code=example&state=STATE&error=denied',
          'https://other.example/callback?code=example&state=STATE',
          'https://app.example/other?code=example&state=STATE',
        ]) {
          await expectLater(
            signIn(
              (url) => Uri.parse(
                response.replaceAll('STATE', url.queryParameters['state']!),
              ),
            ),
            throwsFormatException,
          );
        }
        expect(requests, isEmpty);
      },
    );

    test('a retired attempt cannot redeem a returned code', () async {
      var retired = false;
      await expectLater(
        signIn(
          (url) {
            retired = true;
            return Uri.parse(
              '$redirect?state=${url.queryParameters['state']}&code=example',
            );
          },
          ensureCurrent: () {
            if (retired) throw StateError('retired');
          },
        ),
        throwsStateError,
      );
      expect(requests, isEmpty);
    });
  });
}
