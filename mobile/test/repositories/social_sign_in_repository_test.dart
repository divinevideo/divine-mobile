// ABOUTME: Tests for SocialSignInRepository: the provider token reaches
// ABOUTME: Keycast intact, and every refusal surfaces as a typed exception.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/social_identity_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

class _MockIdentityService extends Mock implements SocialIdentityService {}

class _MockKeycastOAuth extends Mock implements KeycastOAuth {}

class _Retired implements Exception {
  const _Retired();
}

void main() {
  group(SocialSignInRepository, () {
    late _MockIdentityService identityService;
    late _MockKeycastOAuth oauthClient;
    late SharedPreferences preferences;
    late SocialSignInRepository repository;
    final newPubkey = testPubkeyFromSeed(1);

    const appleToken = SocialIdentityToken(
      provider: SocialProvider.apple,
      idToken: 'apple.id.token',
      rawNonce: 'raw-nonce',
      authorizationCode: 'apple-code',
    );

    void stubKeycastLogin(SocialLoginResult result) {
      when(
        () => oauthClient.headlessSocialLogin(
          provider: any(named: 'provider'),
          idToken: any(named: 'idToken'),
          rawNonce: any(named: 'rawNonce'),
          authorizationCode: any(named: 'authorizationCode'),
          mailboxProof: any(named: 'mailboxProof'),
          mailboxCode: any(named: 'mailboxCode'),
          verifier: any(named: 'verifier'),
        ),
      ).thenAnswer((_) async => (result, 'pkce-verifier'));
    }

    setUpAll(() => registerFallbackValue(SocialProvider.google));

    void stubExchange() {
      when(
        () => oauthClient.exchangeCode(
          code: any(named: 'code'),
          verifier: any(named: 'verifier'),
          persistSession: any(named: 'persistSession'),
        ),
      ).thenAnswer(
        (_) async => const TokenResponse(bunkerUrl: 'bunker://session'),
      );
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      identityService = _MockIdentityService();
      oauthClient = _MockKeycastOAuth();
      repository = SocialSignInRepository(
        identityService: identityService,
        oauthClient: oauthClient,
        preferences: preferences,
      );
      when(
        () => identityService.obtainToken(SocialProvider.apple),
      ).thenAnswer((_) async => appleToken);
    });

    group('confirmAvailability', () {
      test('asks the device which providers it can offer', () async {
        when(
          () => identityService.confirmAvailability(),
        ).thenAnswer((_) async {});

        await repository.confirmAvailability();

        verify(() => identityService.confirmAvailability()).called(1);
      });
    });

    group('signIn', () {
      test('sends the token to Keycast and exchanges the code it returns '
          'with the matching verifier', () async {
        stubKeycastLogin(SocialLoginResult(success: true, code: 'auth-code'));
        stubExchange();

        final result = await repository.signIn(
          SocialProvider.apple,
          ensureCurrent: () {},
        );

        expect(result.session.bunkerUrl, 'bunker://session');
        expect(result.created, isFalse);
        verify(
          () => oauthClient.headlessSocialLogin(
            provider: SocialProvider.apple,
            idToken: 'apple.id.token',
            rawNonce: 'raw-nonce',
            authorizationCode: 'apple-code',
            mailboxProof: true,
          ),
        ).called(1);
        verify(
          () => oauthClient.exchangeCode(
            code: 'auth-code',
            verifier: 'pkce-verifier',
            persistSession: false,
          ),
        ).called(1);
      });

      test('enrolls a new account in Classics before the exchange', () async {
        stubKeycastLogin(
          SocialLoginResult(
            success: true,
            code: 'auth-code',
            pubkey: newPubkey,
            created: true,
          ),
        );
        when(
          () => oauthClient.exchangeCode(
            code: any(named: 'code'),
            verifier: any(named: 'verifier'),
            persistSession: any(named: 'persistSession'),
          ),
        ).thenThrow(OAuthException('invalid_grant'));

        await expectLater(
          repository.signIn(SocialProvider.apple, ensureCurrent: () {}),
          throwsA(isA<SocialSignInException>()),
        );

        expect(ClassicsWarmup.isEnrolled(preferences, newPubkey), isTrue);
      });

      test('reports a new account as created', () async {
        stubKeycastLogin(
          SocialLoginResult(
            success: true,
            code: 'auth-code',
            pubkey: newPubkey,
            created: true,
          ),
        );
        stubExchange();

        final result = await repository.signIn(
          SocialProvider.apple,
          ensureCurrent: () {},
        );

        expect(result.created, isTrue);
      });

      test('leaves a returning account out of Classics', () async {
        stubKeycastLogin(
          SocialLoginResult(
            success: true,
            code: 'auth-code',
            pubkey: newPubkey,
          ),
        );
        stubExchange();

        await repository.signIn(SocialProvider.apple, ensureCurrent: () {});

        expect(ClassicsWarmup.isEnrolled(preferences, newPubkey), isFalse);
      });

      test('surfaces a Keycast refusal without exchanging anything', () async {
        stubKeycastLogin(
          SocialLoginResult.error('linked', code: 'ACCOUNT_LINK_REQUIRED'),
        );

        await expectLater(
          repository.signIn(SocialProvider.apple, ensureCurrent: () {}),
          throwsA(
            isA<SocialSignInException>()
                .having(
                  (e) => e.failure,
                  'failure',
                  SocialLoginFailure.accountLinkRequired,
                )
                .having(
                  (e) => e.duringTokenExchange,
                  'during token exchange',
                  isFalse,
                ),
          ),
        );
        verifyNever(
          () => oauthClient.exchangeCode(
            code: any(named: 'code'),
            verifier: any(named: 'verifier'),
            persistSession: any(named: 'persistSession'),
          ),
        );
      });

      test('treats a rejected code exchange as an unknown failure', () async {
        stubKeycastLogin(SocialLoginResult(success: true, code: 'auth-code'));
        when(
          () => oauthClient.exchangeCode(
            code: any(named: 'code'),
            verifier: any(named: 'verifier'),
            persistSession: any(named: 'persistSession'),
          ),
        ).thenThrow(OAuthException('invalid_grant'));

        await expectLater(
          repository.signIn(SocialProvider.apple, ensureCurrent: () {}),
          throwsA(
            isA<SocialSignInException>()
                .having((e) => e.failure, 'failure', SocialLoginFailure.unknown)
                .having(
                  (e) => e.duringTokenExchange,
                  'during token exchange',
                  isTrue,
                ),
          ),
        );
      });

      test(
        'marks a malformed exchange response as an exchange failure',
        () async {
          stubKeycastLogin(SocialLoginResult(success: true, code: 'auth-code'));
          when(
            () => oauthClient.exchangeCode(
              code: any(named: 'code'),
              verifier: any(named: 'verifier'),
              persistSession: any(named: 'persistSession'),
            ),
          ).thenAnswer((_) async => TokenResponse.fromJson(const {}));

          await expectLater(
            repository.signIn(SocialProvider.apple, ensureCurrent: () {}),
            throwsA(
              isA<SocialSignInException>()
                  .having(
                    (e) => e.duringTokenExchange,
                    'during token exchange',
                    isTrue,
                  )
                  .having((e) => e.cause, 'cause', isA<TypeError>()),
            ),
          );
        },
      );

      test('treats a code exchange timeout as a network failure', () async {
        stubKeycastLogin(SocialLoginResult(success: true, code: 'auth-code'));
        when(
          () => oauthClient.exchangeCode(
            code: any(named: 'code'),
            verifier: any(named: 'verifier'),
            persistSession: any(named: 'persistSession'),
          ),
        ).thenThrow(TimeoutException('slow'));

        await expectLater(
          repository.signIn(SocialProvider.apple, ensureCurrent: () {}),
          throwsA(
            isA<SocialSignInException>()
                .having((e) => e.failure, 'failure', SocialLoginFailure.network)
                .having(
                  (e) => e.duringTokenExchange,
                  'during token exchange',
                  isTrue,
                ),
          ),
        );
      });

      test(
        'stops before Keycast once the caller no longer wants the result',
        () async {
          await expectLater(
            repository.signIn(
              SocialProvider.apple,
              ensureCurrent: () => throw const _Retired(),
            ),
            throwsA(isA<_Retired>()),
          );

          verifyNoMoreInteractions(oauthClient);
        },
      );

      test('lets a provider failure through without calling Keycast', () async {
        when(() => identityService.obtainToken(SocialProvider.google))
            .thenThrow(
              const SocialIdentityException(
                SocialProvider.google,
                SocialIdentityFailure.cancelled,
              ),
            );

        await expectLater(
          repository.signIn(SocialProvider.google, ensureCurrent: () {}),
          throwsA(isA<SocialIdentityException>()),
        );
        verifyNoMoreInteractions(oauthClient);
      });
    });

    group('mailbox code', () {
      Future<SocialMailboxChallenge> pausedSignIn() async {
        stubKeycastLogin(
          SocialLoginResult.error('Enter the code', code: 'MAILBOX_CODE_SENT'),
        );
        try {
          await repository.signIn(SocialProvider.apple, ensureCurrent: () {});
        } on SocialMailboxCodeRequired catch (e) {
          return e.challenge;
        }
        fail('signIn did not pause for the emailed code');
      }

      test('pauses signIn when Keycast emails a code, '
          'without exchanging anything', () async {
        final challenge = await pausedSignIn();

        expect(challenge.provider, SocialProvider.apple);
        expect(challenge.toString(), isNot(contains('apple.id.token')));
        verifyNever(
          () => oauthClient.exchangeCode(
            code: any(named: 'code'),
            verifier: any(named: 'verifier'),
            persistSession: any(named: 'persistSession'),
          ),
        );
      });

      test('repeats the token and PKCE verifier with the trimmed code, '
          'then exchanges the code Keycast returns', () async {
        final challenge = await pausedSignIn();
        stubKeycastLogin(
          SocialLoginResult(
            success: true,
            code: 'auth-code',
            pubkey: newPubkey,
            created: true,
          ),
        );
        stubExchange();

        final result = await repository.confirmMailboxCode(
          challenge,
          ' 482913 ',
          ensureCurrent: () {},
        );

        expect(result.session.bunkerUrl, 'bunker://session');
        expect(result.created, isTrue);
        expect(ClassicsWarmup.isEnrolled(preferences, newPubkey), isTrue);
        verify(
          () => oauthClient.headlessSocialLogin(
            provider: SocialProvider.apple,
            idToken: 'apple.id.token',
            rawNonce: 'raw-nonce',
            authorizationCode: 'apple-code',
            mailboxProof: true,
            mailboxCode: '482913',
            verifier: 'pkce-verifier',
          ),
        ).called(1);
        verify(
          () => oauthClient.exchangeCode(
            code: 'auth-code',
            verifier: 'pkce-verifier',
            persistSession: false,
          ),
        ).called(1);
      });

      test('reports a wrong or expired code as invalidMailboxCode', () async {
        final challenge = await pausedSignIn();
        stubKeycastLogin(
          SocialLoginResult.error('expired', code: 'INVALID_MAILBOX_CODE'),
        );

        await expectLater(
          repository.confirmMailboxCode(
            challenge,
            '000000',
            ensureCurrent: () {},
          ),
          throwsA(
            isA<SocialSignInException>().having(
              (e) => e.failure,
              'failure',
              SocialLoginFailure.invalidMailboxCode,
            ),
          ),
        );
      });

      test('stops before Keycast once the caller no longer wants '
          'the result', () async {
        final challenge = await pausedSignIn();
        clearInteractions(oauthClient);

        await expectLater(
          repository.confirmMailboxCode(
            challenge,
            '482913',
            ensureCurrent: () => throw const _Retired(),
          ),
          throwsA(isA<_Retired>()),
        );
        verifyNoMoreInteractions(oauthClient);
      });
    });

    group('recordEmailMarketingConsent', () {
      test(
        'forwards accessToken, marketingConsent, and appVersion to Keycast',
        () async {
          final versionedRepository = SocialSignInRepository(
            identityService: identityService,
            oauthClient: oauthClient,
            preferences: preferences,
            appVersion: '1.0.48',
          );
          when(
            () => oauthClient.recordEmailMarketingConsent(
              accessToken: 'jwt-token',
              marketingConsent: true,
              appVersion: '1.0.48',
            ),
          ).thenAnswer((_) async => true);

          final ok = await versionedRepository.recordEmailMarketingConsent(
            accessToken: 'jwt-token',
            marketingConsent: true,
          );

          expect(ok, isTrue);
          verify(
            () => oauthClient.recordEmailMarketingConsent(
              accessToken: 'jwt-token',
              marketingConsent: true,
              appVersion: '1.0.48',
            ),
          ).called(1);
        },
      );
    });
  });
}
