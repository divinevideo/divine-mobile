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
            isA<SocialSignInException>().having(
              (e) => e.failure,
              'failure',
              SocialLoginFailure.accountLinkRequired,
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
            isA<SocialSignInException>().having(
              (e) => e.failure,
              'failure',
              SocialLoginFailure.unknown,
            ),
          ),
        );
      });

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
            isA<SocialSignInException>().having(
              (e) => e.failure,
              'failure',
              SocialLoginFailure.network,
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
  });
}
