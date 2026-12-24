// ABOUTME: Tests the email confirmation repository: mapping Keycast account
// ABOUTME: status, unknown on missing token or failure, and bearer resend.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:openvine/blocs/email_confirmation/email_confirmation_cubit.dart';
import 'package:openvine/repositories/account_credentials_repository.dart';
import 'package:openvine/repositories/email_confirmation_repository.dart';
import 'package:openvine/repositories/protected_minor_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _config = OAuthConfig(
  serverUrl: 'https://login.divine.video',
  clientId: 'c',
  redirectUri: 'divine://cb',
);

KeycastOAuth _oauth(Future<http.Response> Function(http.Request) handler) =>
    KeycastOAuth(config: _config, httpClient: MockClient(handler));

String _accountBody({required String email, required bool verified}) =>
    '{"email":"$email","email_verified":$verified,"public_key":"p",'
    '"verified_minor":false}';

const _account =
    'a3c1e0b6f7d2948e5c1b0a9f8e7d6c5b4a3928170f6e5d4c3b2a19087f6e5d4c';

/// Keycast's bearer token for [_account] only, as the owner-bound reader
/// answers once [_account] is the signed-in account.
Future<String?> _tokenFor(String account) async =>
    account == _account ? 'token' : null;

void main() {
  group(EmailConfirmationRepository, () {
    late SharedPreferences preferences;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
    });

    group('fetchStatus', () {
      test('startup shares the read but rechecks get new answers', () async {
        final pending = Completer<http.Response>();
        var calls = 0;
        final oauth = _oauth((_) async {
          if (++calls == 1) return pending.future;
          return http.Response(
            '{"email":"new","email_verified":true,"verified_minor":true}',
            200,
          );
        });
        final credentials = AccountCredentialsRepository(
          oauthClient: oauth,
          readAccessToken: () async => 'token',
        );
        final minor = ProtectedMinorRepository(
          oauthClient: oauth,
          readAccessToken: () async => 'token',
        );
        final repository = EmailConfirmationRepository(
          oauthClient: oauth,
          readAccessToken: _tokenFor,
          preferences: preferences,
        );
        final cubit = EmailConfirmationCubit(repository: repository);
        addTearDown(cubit.close);
        final initial = credentials.fetchAccountStatus();
        final originalMinor = minor.fetchCurrentStatus();
        final startup = cubit.loadFor(_account);
        await pumpEventQueue();
        expect(calls, 1);

        final resume = cubit.refresh();
        final recheck = minor.fetchCurrentStatus();
        await pumpEventQueue();
        expect(calls, 3);
        await resume;
        expect((await recheck).isProtectedMinor, isTrue);
        expect(cubit.state.status, EmailConfirmationStatus.confirmed);

        pending.complete(
          http.Response(
            _accountBody(email: 'old', verified: false),
            200,
          ),
        );
        await startup;
        expect((await initial)?.email, 'old');
        expect((await originalMinor).isProtectedMinor, isFalse);
        expect(cubit.state.email, 'new');
        expect(
          repository.remembered(_account),
          const EmailConfirmation.confirmed('new'),
        );
      });

      test('is unconfirmed with the address when Keycast says so', () async {
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth(
            (_) async => http.Response(
              _accountBody(email: 'you@example.com', verified: false),
              200,
            ),
          ),
          readAccessToken: _tokenFor,
          preferences: preferences,
        );

        expect(
          await repository.fetchStatus(_account),
          equals(const EmailConfirmation.unconfirmed('you@example.com')),
        );
      });

      test('is confirmed for the verified address', () async {
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth(
            (_) async => http.Response(
              _accountBody(email: 'you@example.com', verified: true),
              200,
            ),
          ),
          readAccessToken: _tokenFor,
          preferences: preferences,
        );

        expect(
          await repository.fetchStatus(_account),
          equals(const EmailConfirmation.confirmed('you@example.com')),
        );
      });

      test('is missing when the account has no email at all', () async {
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth(
            (_) async =>
                http.Response(_accountBody(email: '', verified: false), 200),
          ),
          readAccessToken: _tokenFor,
          preferences: preferences,
        );

        expect(
          await repository.fetchStatus(_account),
          equals(const EmailConfirmation.missing()),
        );
      });

      test('is unknown without a Keycast token', () async {
        var requested = false;
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth((_) async {
            requested = true;
            return http.Response('{}', 200);
          }),
          readAccessToken: (_) async => null,
          preferences: preferences,
        );

        expect(
          await repository.fetchStatus(_account),
          equals(const EmailConfirmation.unknown()),
        );
        expect(requested, isFalse);
      });

      test('asks for the token of the account it checks', () async {
        final asked = <String>[];
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth(
            (_) async => http.Response(
              _accountBody(email: 'you@example.com', verified: true),
              200,
            ),
          ),
          readAccessToken: (account) async {
            asked.add(account);
            return _tokenFor(account);
          },
          preferences: preferences,
        );

        await repository.fetchStatus(_account);

        expect(asked, equals([_account]));
      });

      test('never answers for an account that has no token', () async {
        var requested = false;
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth((_) async {
            requested = true;
            return http.Response(
              _accountBody(email: 'someone@example.com', verified: true),
              200,
            );
          }),
          readAccessToken: _tokenFor,
          preferences: preferences,
        );

        expect(
          await repository.fetchStatus('b' * 64),
          equals(const EmailConfirmation.unknown()),
        );
        expect(requested, isFalse);
      });

      test('is unknown when Keycast fails', () async {
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth((_) async => http.Response('boom', 503)),
          readAccessToken: _tokenFor,
          preferences: preferences,
        );

        expect(
          await repository.fetchStatus(_account),
          equals(const EmailConfirmation.unknown()),
        );
      });
    });

    group('remembered', () {
      EmailConfirmationRepository buildRepository() =>
          EmailConfirmationRepository(
            oauthClient: _oauth((_) async => http.Response('{}', 200)),
            readAccessToken: _tokenFor,
            preferences: preferences,
          );

      test('is unknown for an account never seen', () {
        expect(
          buildRepository().remembered(_account),
          equals(const EmailConfirmation.unknown()),
        );
      });

      test('returns what was remembered for the account', () async {
        final repository = buildRepository();
        await repository.remember(
          _account,
          const EmailConfirmation.unconfirmed('you@example.com'),
        );

        expect(
          buildRepository().remembered(_account),
          equals(const EmailConfirmation.unconfirmed('you@example.com')),
        );
      });

      test('keeps each account separate', () async {
        final repository = buildRepository();
        await repository.remember(
          _account,
          const EmailConfirmation.unconfirmed('you@example.com'),
        );

        expect(
          repository.remembered('b' * 64),
          equals(const EmailConfirmation.unknown()),
        );
      });

      test('does not overwrite a known answer with unknown', () async {
        final repository = buildRepository();
        await repository.remember(_account, const EmailConfirmation.missing());
        await repository.remember(_account, const EmailConfirmation.unknown());

        expect(
          repository.remembered(_account),
          equals(const EmailConfirmation.missing()),
        );
      });

      test('reads a corrupt entry as unknown', () async {
        await preferences.setString('email_confirmation_$_account', '{oops');

        expect(
          buildRepository().remembered(_account),
          equals(const EmailConfirmation.unknown()),
        );
      });
    });

    group('resend', () {
      test('authenticates the resend with the account token', () async {
        String? authorization;
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth((request) async {
            authorization = request.headers['Authorization'];
            return http.Response('{"success":true,"message":"Sent"}', 200);
          }),
          readAccessToken: _tokenFor,
          preferences: preferences,
        );

        expect(await repository.resend(_account), isTrue);
        expect(authorization, equals('Bearer token'));
      });

      test('reports failure without a Keycast token', () async {
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth((_) async => http.Response('{}', 200)),
          readAccessToken: (_) async => null,
          preferences: preferences,
        );

        expect(await repository.resend(_account), isFalse);
      });

      test('never resends for an account that has no token', () async {
        var requested = false;
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth((_) async {
            requested = true;
            return http.Response('{"success":true,"message":"Sent"}', 200);
          }),
          readAccessToken: _tokenFor,
          preferences: preferences,
        );

        expect(await repository.resend('b' * 64), isFalse);
        expect(requested, isFalse);
      });

      test('reports failure when Keycast fails', () async {
        final repository = EmailConfirmationRepository(
          oauthClient: _oauth((_) async => http.Response('boom', 500)),
          readAccessToken: _tokenFor,
          preferences: preferences,
        );

        expect(await repository.resend(_account), isFalse);
      });
    });
  });
}
