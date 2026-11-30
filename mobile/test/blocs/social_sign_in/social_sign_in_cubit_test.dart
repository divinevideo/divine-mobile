// ABOUTME: Tests for SocialSignInCubit: which providers it offers, the
// ABOUTME: sign-in sequence, and how each failure reaches the UI.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/social_sign_in/social_sign_in_cubit.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/social_identity_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockRepository extends Mock implements SocialSignInRepository {}

class _MockAuthService extends Mock implements AuthService {}

class _FakeKeycastSession extends Fake implements KeycastSession {}

class _MockPendingAuthAttempt extends Mock implements PendingAuthAttempt {}

void main() {
  group(SocialSignInCubit, () {
    late _MockRepository repository;
    late _MockAuthService authService;
    late _MockPendingAuthAttempt attempt;
    const session = KeycastSession(bunkerUrl: 'bunker://session');
    const result = SocialSignInResult(session, created: false);

    Future<void> activateAny() => authService.signInWithDivineOAuth(
      any(),
      newlyRegistered: any(named: 'newlyRegistered'),
      pendingAttempt: any(named: 'pendingAttempt'),
    );

    setUpAll(() {
      registerFallbackValue(_FakeKeycastSession());
      registerFallbackValue(SocialProvider.google);
      registerFallbackValue(_MockPendingAuthAttempt());
    });

    setUp(() {
      repository = _MockRepository();
      authService = _MockAuthService();
      attempt = _MockPendingAuthAttempt();
      when(() => authService.capturePendingAuthAttempt()).thenReturn(attempt);
      when(() => repository.isAvailable(any())).thenReturn(true);
      when(() => repository.confirmAvailability()).thenAnswer((_) async {});
      when(() => authService.acceptTerms()).thenAnswer((_) async {});
      when(
        () => repository.signIn(
          any(),
          ensureCurrent: any(named: 'ensureCurrent'),
        ),
      ).thenAnswer((_) async => result);
      when(activateAny).thenAnswer((_) async {});
      when(() => authService.isAuthenticated).thenReturn(true);
    });

    SocialSignInCubit buildCubit() => SocialSignInCubit(
      repository: repository,
      authService: authService,
    );

    const inProgressApple = SocialSignInState(
      availableProviders: [SocialProvider.apple, SocialProvider.google],
      status: SocialSignInStatus.inProgress,
      activeProvider: SocialProvider.apple,
    );

    SocialSignInState failedApple(SocialSignInFailureReason reason) =>
        SocialSignInState(
          availableProviders: const [
            SocialProvider.apple,
            SocialProvider.google,
          ],
          status: SocialSignInStatus.failed,
          activeProvider: SocialProvider.apple,
          failureReason: reason,
        );

    group('initial state', () {
      test('offers Apple before Google', () {
        expect(buildCubit().state.availableProviders, [
          SocialProvider.apple,
          SocialProvider.google,
        ]);
      });

      test('leaves out providers the device cannot use', () {
        when(
          () => repository.isAvailable(SocialProvider.apple),
        ).thenReturn(false);

        expect(buildCubit().state.availableProviders, [SocialProvider.google]);
      });
    });

    group('confirmProviders', () {
      blocTest<SocialSignInCubit, SocialSignInState>(
        'offers a provider the device confirms afterwards',
        setUp: () {
          var confirmed = false;
          when(
            () => repository.isAvailable(SocialProvider.google),
          ).thenAnswer((_) => confirmed);
          when(() => repository.confirmAvailability()).thenAnswer((_) async {
            confirmed = true;
          });
        },
        build: buildCubit,
        act: (cubit) => cubit.confirmProviders(),
        expect: () => [
          const SocialSignInState(
            availableProviders: [SocialProvider.apple, SocialProvider.google],
          ),
        ],
      );
    });

    group('signIn', () {
      blocTest<SocialSignInCubit, SocialSignInState>(
        'accepts the terms, then signs in with the Keycast session',
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          inProgressApple.copyWith(status: SocialSignInStatus.signedIn),
        ],
        verify: (_) {
          verifyInOrder([
            () => authService.capturePendingAuthAttempt(),
            () => authService.acceptTerms(),
            () => repository.signIn(
              SocialProvider.apple,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
            () => authService.signInWithDivineOAuth(
              session,
              pendingAttempt: attempt,
            ),
          ]);
        },
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'activates an account Keycast just created as newly registered',
        setUp: () =>
            when(
              () => repository.signIn(
                any(),
                ensureCurrent: any(named: 'ensureCurrent'),
              ),
            ).thenAnswer(
              (_) async => const SocialSignInResult(session, created: true),
            ),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        verify: (_) => verify(
          () => authService.signInWithDivineOAuth(
            session,
            newlyRegistered: true,
            pendingAttempt: attempt,
          ),
        ).called(1),
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'goes back to idle when the person closes the sheet',
        setUp: () =>
            when(
              () => repository.signIn(
                any(),
                ensureCurrent: any(named: 'ensureCurrent'),
              ),
            ).thenThrow(
              const SocialIdentityException(
                SocialProvider.apple,
                SocialIdentityFailure.cancelled,
              ),
            ),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          inProgressApple.copyWith(status: SocialSignInStatus.idle),
        ],
        verify: (_) => verifyNever(activateAny),
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'reports a provider that cannot sign in here as unavailable',
        setUp: () =>
            when(
              () => repository.signIn(
                any(),
                ensureCurrent: any(named: 'ensureCurrent'),
              ),
            ).thenThrow(
              const SocialIdentityException(
                SocialProvider.apple,
                SocialIdentityFailure.unavailable,
              ),
            ),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          failedApple(SocialSignInFailureReason.unavailable),
        ],
      );

      for (final (failure, reason) in [
        (
          SocialLoginFailure.accountLinkRequired,
          SocialSignInFailureReason.accountLinkRequired,
        ),
        (
          SocialLoginFailure.emailMissing,
          SocialSignInFailureReason.emailMissing,
        ),
        (
          SocialLoginFailure.emailNotVerified,
          SocialSignInFailureReason.emailNotVerified,
        ),
        (
          SocialLoginFailure.providerUnavailable,
          SocialSignInFailureReason.unavailable,
        ),
        (SocialLoginFailure.rateLimited, SocialSignInFailureReason.rateLimited),
        (SocialLoginFailure.network, SocialSignInFailureReason.network),
        (SocialLoginFailure.invalidToken, SocialSignInFailureReason.failed),
      ]) {
        blocTest<SocialSignInCubit, SocialSignInState>(
          'reports Keycast refusing with $failure as $reason',
          setUp: () => when(
            () => repository.signIn(
              any(),
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenThrow(SocialSignInException(failure)),
          build: buildCubit,
          act: (cubit) => cubit.signIn(SocialProvider.apple),
          expect: () => [inProgressApple, failedApple(reason)],
        );
      }

      blocTest<SocialSignInCubit, SocialSignInState>(
        'logs a failure without the server or provider text',
        setUp: () {
          unawaited(LogCaptureService().clearAllLogs());
          when(
            () => repository.signIn(
              any(),
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenThrow(
            const SocialSignInException(
              SocialLoginFailure.unknown,
              'leaked-description person@example.test',
            ),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          failedApple(SocialSignInFailureReason.failed),
        ],
        verify: (_) {
          final message = LogCaptureService()
              .getRecentLogs()
              .map((entry) => entry.message)
              .lastWhere((m) => m.startsWith('Sign in with apple failed'));

          expect(message, contains('SocialSignInException unknown'));
          expect(message, isNot(contains('leaked-description')));
          expect(message, isNot(contains('person@example.test')));
        },
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'reports an unexpected exception by type only',
        setUp: () => when(
          () => repository.signIn(
            any(),
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).thenThrow(const FormatException('person@example.test')),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          failedApple(SocialSignInFailureReason.failed),
        ],
        errors: () => [
          isA<UnexpectedSocialSignInFailure>()
              .having((e) => e.causeType, 'causeType', FormatException)
              .having(
                (e) => e.toString(),
                'toString',
                isNot(contains('person@example.test')),
              ),
        ],
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'keeps a programming error for crash reporting',
        setUp: () => when(
          () => repository.signIn(
            any(),
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).thenThrow(StateError('bad state')),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          failedApple(SocialSignInFailureReason.failed),
        ],
        errors: () => [isA<StateError>()],
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'fails when the app sign-in did not authenticate',
        setUp: () => when(() => authService.isAuthenticated).thenReturn(false),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          failedApple(SocialSignInFailureReason.failed),
        ],
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'reports leftover data of the previous account',
        setUp: () => when(
          activateAny,
        ).thenThrow(const UserDataCleanupException('wipe failed')),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          failedApple(SocialSignInFailureReason.accountCleanupFailed),
        ],
        errors: () => [isA<UserDataCleanupException>()],
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'stays quiet when a newer sign-in took over',
        setUp: () => when(
          activateAny,
        ).thenThrow(const AccountActivationRetiredException()),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          inProgressApple.copyWith(status: SocialSignInStatus.idle),
        ],
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'does not ask Keycast once a newer auth action retired the attempt',
        setUp: () {
          when(
            () => attempt.ensureCurrent(),
          ).thenThrow(const AccountActivationRetiredException());
          when(
            () => repository.signIn(
              any(),
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenAnswer((invocation) async {
            (invocation.namedArguments[#ensureCurrent] as void Function())();
            return result;
          });
        },
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => [
          inProgressApple,
          inProgressApple.copyWith(status: SocialSignInStatus.idle),
        ],
        verify: (_) => verifyNever(activateAny),
      );

      test('does not ask Keycast once its screen closed', () async {
        final sheet = Completer<void>();
        var reachedKeycast = false;
        when(
          () => repository.signIn(
            any(),
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).thenAnswer((invocation) async {
          await sheet.future;
          (invocation.namedArguments[#ensureCurrent] as void Function())();
          reachedKeycast = true;
          return result;
        });
        final cubit = buildCubit();

        final signIn = cubit.signIn(SocialProvider.apple);
        await pumpEventQueue();
        await cubit.close();
        sheet.complete();
        await signIn;

        expect(reachedKeycast, isFalse);
      });

      test(
        'does not activate a session that arrives after it closed',
        () async {
          final pending = Completer<SocialSignInResult>();
          when(
            () => repository.signIn(
              any(),
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenAnswer((_) => pending.future);
          final cubit = buildCubit();

          final signIn = cubit.signIn(SocialProvider.apple);
          await pumpEventQueue();
          verify(
            () => repository.signIn(
              SocialProvider.apple,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).called(1);
          await cubit.close();
          pending.complete(result);
          await signIn;

          verifyNever(activateAny);
        },
      );

      test('does not ask the provider once it closed during terms', () async {
        final terms = Completer<void>();
        when(() => authService.acceptTerms()).thenAnswer((_) => terms.future);
        final cubit = buildCubit();

        final signIn = cubit.signIn(SocialProvider.apple);
        await pumpEventQueue();
        verify(() => authService.acceptTerms()).called(1);
        await cubit.close();
        terms.complete();
        await signIn;

        verifyNever(
          () => repository.signIn(
            any(),
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        );
      });

      blocTest<SocialSignInCubit, SocialSignInState>(
        'ignores a second tap while a sign-in runs',
        build: buildCubit,
        act: (cubit) async {
          final first = cubit.signIn(SocialProvider.apple);
          await cubit.signIn(SocialProvider.google);
          await first;
        },
        verify: (_) {
          verify(
            () => repository.signIn(
              SocialProvider.apple,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).called(1);
          verifyNever(
            () => repository.signIn(
              SocialProvider.google,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          );
        },
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'ignores a provider it does not offer',
        setUp: () => when(
          () => repository.isAvailable(SocialProvider.apple),
        ).thenReturn(false),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.apple),
        expect: () => <SocialSignInState>[],
        verify: (_) => verifyNever(() => authService.acceptTerms()),
      );
    });
  });
}
