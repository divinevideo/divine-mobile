// ABOUTME: Tests for SocialSignInCubit: which providers it offers, the
// ABOUTME: sign-in sequence, and how each failure reaches the UI.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/social_sign_in/social_sign_in_cubit.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:openvine/observability/divine_bloc_observer.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/repositories/hosted_sign_in_repository.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/account_storage_exception.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/crash_reporting_service.dart';
import 'package:openvine/services/social_identity_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockHosted extends Mock implements HostedSignInRepository {}

class _MockWindow extends Mock implements SignInWindow {}

class _MockRepository extends Mock implements SocialSignInRepository {}

class _MockAuthService extends Mock implements AuthService {}

class _MockCrashReporting extends Mock implements CrashReportingService {}

class _FakeKeycastSession extends Fake implements KeycastSession {}

class _MockPendingAuthAttempt extends Mock implements PendingAuthAttempt {}

class _FakeMailboxChallenge extends Fake implements SocialMailboxChallenge {
  @override
  SocialProvider get provider => SocialProvider.google;
}

class _RecordingAnalyticsSink implements AnalyticsEventSink {
  final List<Map<String, Object>> events = [];

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    events.add({
      'name': name,
      'parameters': Map<String, Object>.from(parameters),
    });
  }

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
    Map<String, Object>? parameters,
  }) async {}

  @override
  Future<void> setUserId(String? userId) async {}
}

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

    SocialSignInCubit buildCubit({
      HostedSignInRepository? hosted,
      List<SocialProvider> displayOrder = const [
        SocialProvider.apple,
        SocialProvider.google,
      ],
    }) => SocialSignInCubit(
      repository: repository,
      hostedRepository: hosted,
      authService: authService,
      displayOrder: displayOrder,
      analyticsTracker: const AuthAnalyticsTracker.noop(),
    );

    group('hosted chooser', () {
      late _MockWindow window;
      late _MockHosted hosted;
      late SocialSignInCubit cubit;
      late Completer<KeycastSession?> reply;

      setUp(() {
        window = _MockWindow();
        hosted = _MockHosted();
        reply = Completer<KeycastSession?>();
        when(hosted.openWindow).thenReturn(window);
        when(
          () =>
              hosted.signIn(window, ensureCurrent: any(named: 'ensureCurrent')),
        ).thenAnswer((_) => reply.future);
        cubit = buildCubit(hosted: hosted, displayOrder: []);
        addTearDown(cubit.close);
      });

      test(
        'opens during the tap, accepts terms and activates only once',
        () async {
          final pending = cubit.signInHosted();
          verify(hosted.openWindow).called(1);
          expect(cubit.state.isBusy, isTrue);
          await cubit.signInHosted();
          reply.complete(session);
          await pending;
          verify(authService.acceptTerms).called(1);
          verify(
            () => authService.signInWithDivineOAuth(
              session,
              pendingAttempt: attempt,
            ),
          ).called(1);
          expect(cubit.state.status, SocialSignInStatus.signedIn);
          verify(window.close).called(1);
        },
      );

      test('hosted sign-in clears the last native provider', () async {
        final mobile = buildCubit(hosted: hosted);
        addTearDown(mobile.close);
        when(
          () => repository.signIn(
            SocialProvider.apple,
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).thenThrow(
          const SocialIdentityException(
            SocialProvider.apple,
            SocialIdentityFailure.cancelled,
          ),
        );
        await mobile.signIn(SocialProvider.apple);
        expect(mobile.state.status, SocialSignInStatus.idle);

        final pending = mobile.signInHosted();
        expect(mobile.state.isBusy, isTrue);
        expect(mobile.state.activeProvider, isNull);
        expect(mobile.state.availableProviders, contains(SocialProvider.apple));
        reply.complete(null);
        await pending;
      });

      test('closing the chooser re-enables other sign-in options', () async {
        reply.complete(null);
        await cubit.signInHosted();
        expect(cubit.state.status, SocialSignInStatus.idle);
        verifyNever(activateAny);
      });

      test(
        'leaving the screen closes the chooser and drops a late session',
        () async {
          final pending = cubit.signInHosted();
          await pumpEventQueue();
          await cubit.close();
          verify(window.close).called(1);
          reply.complete(session);
          await pending;
          verifyNever(activateAny);
        },
      );
    });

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

    test(
      'reports malformed token exchange without the error payload',
      () async {
        final crash = _MockCrashReporting();
        registerFallbackValue(StackTrace.empty);
        final reports = <Object>[];
        when(
          () => crash.recordErrorWithCustomKeys(
            any(),
            any(),
            reason: any(named: 'reason'),
            customKeys: any(named: 'customKeys'),
          ),
        ).thenAnswer((invocation) async {
          reports.add(invocation.positionalArguments.first as Object);
        });
        final observer = Bloc.observer;
        Bloc.observer = DivineBlocObserver(crashReporting: crash);
        addTearDown(() => Bloc.observer = observer);
        when(
          () => repository.signIn(
            any(),
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).thenThrow(
          SocialSignInException.tokenExchange(
            SocialLoginFailure.unknown,
            StateError('private response text'),
          ),
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);

        await cubit.signIn(SocialProvider.apple);

        expect(cubit.state.status, SocialSignInStatus.failed);
        expect(reports, hasLength(1));
        expect(reports.single.toString(), contains('StateError'));
        expect(
          reports.single.toString(),
          isNot(contains('private response text')),
        );
      },
    );

    group('initial state', () {
      test('offers the providers in the given order', () {
        expect(buildCubit().state.availableProviders, [
          SocialProvider.apple,
          SocialProvider.google,
        ]);
        expect(
          buildCubit(
            displayOrder: const [SocialProvider.google, SocialProvider.apple],
          ).state.availableProviders,
          [SocialProvider.google, SocialProvider.apple],
        );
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

    group('isMailboxCodeShaped', () {
      test('accepts six digits, ignoring spacing', () {
        expect(SocialSignInCubit.isMailboxCodeShaped('482913'), isTrue);
        expect(SocialSignInCubit.isMailboxCodeShaped(' 482 913 '), isTrue);
      });

      test('rejects anything that is not six digits', () {
        for (final code in ['', '48291', '4829130', '48a913', 'eb4182aa']) {
          expect(SocialSignInCubit.isMailboxCodeShaped(code), isFalse);
        }
      });
    });

    group('mailbox code', () {
      final challenge = _FakeMailboxChallenge();
      late SocialMailboxStep step;

      const availableProviders = [SocialProvider.apple, SocialProvider.google];

      SocialSignInState awaitingCode({bool rejected = false}) =>
          SocialSignInState(
            availableProviders: availableProviders,
            status: SocialSignInStatus.awaitingMailboxCode,
            activeProvider: SocialProvider.google,
            mailboxStep: step,
            mailboxCodeRejected: rejected,
          );

      SocialSignInState confirmingCode() => SocialSignInState(
        availableProviders: availableProviders,
        status: SocialSignInStatus.confirmingMailboxCode,
        activeProvider: SocialProvider.google,
        mailboxStep: step,
      );

      void stubCodeResult(Future<SocialSignInResult> Function() answer) => when(
        () => repository.confirmMailboxCode(
          challenge,
          any(),
          ensureCurrent: any(named: 'ensureCurrent'),
        ),
      ).thenAnswer((_) => answer());

      setUp(() {
        step = SocialMailboxStep(challenge: challenge, attempt: attempt);
        registerFallbackValue(challenge);
      });

      blocTest<SocialSignInCubit, SocialSignInState>(
        'pauses the sign-in for the code Keycast emailed',
        setUp: () => when(
          () => repository.signIn(
            any(),
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).thenThrow(SocialMailboxCodeRequired(challenge)),
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.google),
        expect: () => [
          const SocialSignInState(
            availableProviders: availableProviders,
            status: SocialSignInStatus.inProgress,
            activeProvider: SocialProvider.google,
          ),
          isA<SocialSignInState>()
              .having(
                (s) => s.status,
                'status',
                SocialSignInStatus.awaitingMailboxCode,
              )
              .having((s) => s.mailboxStep?.challenge, 'challenge', challenge)
              .having((s) => s.mailboxStep?.attempt, 'attempt', attempt)
              .having((s) => s.isBusy, 'isBusy', isTrue),
        ],
        verify: (_) => verifyNever(activateAny),
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'signs in with the session the code unlocks, '
        'under the attempt taken at the start',
        setUp: () => stubCodeResult(() async => result),
        build: buildCubit,
        seed: awaitingCode,
        // As copied from a mail: spacing around and inside the code.
        act: (cubit) => cubit.submitMailboxCode(' 482 913 '),
        expect: () => [
          confirmingCode(),
          const SocialSignInState(
            availableProviders: availableProviders,
            status: SocialSignInStatus.signedIn,
            activeProvider: SocialProvider.google,
          ),
        ],
        verify: (_) => verifyInOrder([
          () => repository.confirmMailboxCode(
            challenge,
            '482913',
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
          () => authService.signInWithDivineOAuth(
            session,
            pendingAttempt: attempt,
          ),
        ]),
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'keeps the code step open and flags a wrong or expired code',
        setUp: () => stubCodeResult(
          () => Future.error(
            const SocialSignInException(SocialLoginFailure.invalidMailboxCode),
          ),
        ),
        build: buildCubit,
        seed: awaitingCode,
        act: (cubit) => cubit.submitMailboxCode('000000'),
        expect: () => [confirmingCode(), awaitingCode(rejected: true)],
        verify: (_) => verifyNever(activateAny),
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'fails the sign-in when Keycast refuses it for another reason',
        setUp: () => stubCodeResult(
          () => Future.error(
            const SocialSignInException(SocialLoginFailure.rateLimited),
          ),
        ),
        build: buildCubit,
        seed: awaitingCode,
        act: (cubit) => cubit.submitMailboxCode('482913'),
        expect: () => [
          confirmingCode(),
          const SocialSignInState(
            availableProviders: availableProviders,
            status: SocialSignInStatus.failed,
            activeProvider: SocialProvider.google,
            failureReason: SocialSignInFailureReason.rateLimited,
          ),
        ],
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'checks the attempt before Keycast sees the code, '
        'and drops the code step once a newer sign-in retired it',
        setUp: () {
          when(
            () => attempt.ensureCurrent(),
          ).thenThrow(const AccountActivationRetiredException());
          when(
            () => repository.confirmMailboxCode(
              challenge,
              any(),
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenAnswer((invocation) async {
            (invocation.namedArguments[#ensureCurrent] as void Function())();
            return result;
          });
        },
        build: buildCubit,
        seed: awaitingCode,
        act: (cubit) => cubit.submitMailboxCode('482913'),
        expect: () => [
          confirmingCode(),
          const SocialSignInState(
            availableProviders: availableProviders,
            activeProvider: SocialProvider.google,
          ),
        ],
        verify: (_) => verifyNever(activateAny),
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'ignores an empty code',
        build: buildCubit,
        seed: awaitingCode,
        act: (cubit) => cubit.submitMailboxCode('   '),
        expect: () => <SocialSignInState>[],
        verify: (_) => verifyNever(
          () => repository.confirmMailboxCode(
            any(),
            any(),
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ),
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'drops the paused sign-in when the person leaves the code step',
        build: buildCubit,
        seed: awaitingCode,
        act: (cubit) => cubit.cancelMailboxCode(),
        expect: () => [
          const SocialSignInState(
            availableProviders: availableProviders,
            activeProvider: SocialProvider.google,
          ),
        ],
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'drops a code still being checked when the person leaves',
        build: buildCubit,
        seed: confirmingCode,
        act: (cubit) => cubit.cancelMailboxCode(),
        expect: () => [
          const SocialSignInState(
            availableProviders: availableProviders,
            activeProvider: SocialProvider.google,
          ),
        ],
      );

      group('after the person left while the code was checked', () {
        /// Created inside `act`, so its error stays in bloc_test's zone.
        Completer<SocialSignInResult> stubPendingAnswer() {
          final answer = Completer<SocialSignInResult>();
          stubCodeResult(() => answer.future);
          return answer;
        }

        blocTest<SocialSignInCubit, SocialSignInState>(
          'ignores a rejected code instead of reopening the code step',
          build: buildCubit,
          seed: awaitingCode,
          act: (cubit) async {
            final answer = stubPendingAnswer();
            final submitted = cubit.submitMailboxCode('482913');
            cubit.cancelMailboxCode();
            answer.completeError(
              const SocialSignInException(
                SocialLoginFailure.invalidMailboxCode,
              ),
            );
            await submitted;
          },
          expect: () => [
            confirmingCode(),
            const SocialSignInState(
              availableProviders: availableProviders,
              activeProvider: SocialProvider.google,
            ),
          ],
        );

        blocTest<SocialSignInCubit, SocialSignInState>(
          'does not sign in with the session the code unlocked',
          build: buildCubit,
          seed: awaitingCode,
          act: (cubit) async {
            final answer = stubPendingAnswer();
            final submitted = cubit.submitMailboxCode('482913');
            cubit.cancelMailboxCode();
            answer.complete(result);
            await submitted;
          },
          expect: () => [
            confirmingCode(),
            const SocialSignInState(
              availableProviders: availableProviders,
              activeProvider: SocialProvider.google,
            ),
          ],
          verify: (_) => verifyNever(activateAny),
        );

        for (final (label, error, reportedError) in [
          ('an unexpected error', TypeError(), isA<TypeError>()),
          (
            'a malformed token exchange response',
            SocialSignInException.tokenExchange(
              SocialLoginFailure.unknown,
              TypeError(),
            ),
            isA<Reportable<UnexpectedSocialSignInFailure>>(),
          ),
        ]) {
          blocTest<SocialSignInCubit, SocialSignInState>(
            'reports $label without failing a newer sign-in',
            build: buildCubit,
            seed: awaitingCode,
            act: (cubit) async {
              final answer = stubPendingAnswer();
              final submitted = cubit.submitMailboxCode('482913');
              cubit.cancelMailboxCode();
              await cubit.signIn(SocialProvider.google);
              answer.completeError(error);
              await submitted;
            },
            expect: () => [
              confirmingCode(),
              const SocialSignInState(
                availableProviders: availableProviders,
                activeProvider: SocialProvider.google,
              ),
              const SocialSignInState(
                availableProviders: availableProviders,
                status: SocialSignInStatus.inProgress,
                activeProvider: SocialProvider.google,
              ),
              const SocialSignInState(
                availableProviders: availableProviders,
                status: SocialSignInStatus.signedIn,
                activeProvider: SocialProvider.google,
              ),
            ],
            errors: () => [reportedError],
          );
        }
      });

      for (final code in ['48291', '4829130', '48291a', 'eb4182aac6de0d35']) {
        blocTest<SocialSignInCubit, SocialSignInState>(
          'flags "$code", which is not six digits, without asking Keycast',
          build: buildCubit,
          seed: awaitingCode,
          act: (cubit) => cubit.submitMailboxCode(code),
          expect: () => [awaitingCode(rejected: true)],
          verify: (_) => verifyNever(
            () => repository.confirmMailboxCode(
              any(),
              any(),
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ),
        );
      }

      blocTest<SocialSignInCubit, SocialSignInState>(
        'does not open the code step once a newer auth action retired the '
        'attempt during the first request',
        setUp: () {
          when(
            () => repository.signIn(
              any(),
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenThrow(SocialMailboxCodeRequired(challenge));
          when(
            () => attempt.ensureCurrent(),
          ).thenThrow(const AccountActivationRetiredException());
        },
        build: buildCubit,
        act: (cubit) => cubit.signIn(SocialProvider.google),
        expect: () => [
          const SocialSignInState(
            availableProviders: availableProviders,
            status: SocialSignInStatus.inProgress,
            activeProvider: SocialProvider.google,
          ),
          const SocialSignInState(
            availableProviders: availableProviders,
            activeProvider: SocialProvider.google,
          ),
        ],
      );

      blocTest<SocialSignInCubit, SocialSignInState>(
        'closes the code step on a rejected code once a newer auth action '
        'retired the attempt during the check',
        setUp: () {
          stubCodeResult(
            () => Future.error(
              const SocialSignInException(
                SocialLoginFailure.invalidMailboxCode,
              ),
            ),
          );
          when(
            () => attempt.ensureCurrent(),
          ).thenThrow(const AccountActivationRetiredException());
        },
        build: buildCubit,
        seed: awaitingCode,
        act: (cubit) => cubit.submitMailboxCode('482913'),
        expect: () => [
          confirmingCode(),
          const SocialSignInState(
            availableProviders: availableProviders,
            activeProvider: SocialProvider.google,
          ),
        ],
      );

      test('describes the paused sign-in by its provider only', () {
        expect(step.toString(), 'SocialMailboxStep(google)');
      });
    });

    group('auth analytics', () {
      test(
        'classifies a terms persistence failure before provider handoff',
        () async {
          final sink = _RecordingAnalyticsSink();
          when(() => authService.acceptTerms()).thenThrow(
            const AccountStorageException('Could not persist terms acceptance'),
          );
          final cubit = SocialSignInCubit(
            repository: repository,
            authService: authService,
            displayOrder: const [SocialProvider.apple],
            analyticsTracker: AuthAnalyticsTracker(
              analytics: sink,
              collectionAllowed: () => true,
            ),
          );
          addTearDown(cubit.close);

          await cubit.signIn(SocialProvider.apple);
          await pumpEventQueue();

          verifyNever(
            () => repository.signIn(
              any(),
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          );
          expect(sink.events, [
            {
              'name': AuthAnalyticsTracker.startedEvent,
              'parameters': {'method': 'apple', 'flow': 'social'},
            },
            {
              'name': AuthAnalyticsTracker.completedEvent,
              'parameters': {
                'method': 'apple',
                'flow': 'social',
                'outcome': 'failure',
                'failure_reason': 'failed',
                'failure_stage': 'terms',
              },
            },
          ]);
        },
      );

      for (final (error, stage) in [
        (
          const SocialIdentityException(
            SocialProvider.apple,
            SocialIdentityFailure.failed,
          ),
          'provider',
        ),
        (Exception('native provider error detail'), 'provider'),
        (
          const SocialSignInException(SocialLoginFailure.invalidToken),
          'keycast',
        ),
        (
          const SocialSignInException.tokenExchange(
            SocialLoginFailure.unknown,
            'response detail',
          ),
          'token_exchange',
        ),
      ]) {
        test(
          'classifies $stage failures without sending error details',
          () async {
            when(
              () => repository.signIn(
                SocialProvider.apple,
                ensureCurrent: any(named: 'ensureCurrent'),
              ),
            ).thenAnswer((invocation) async {
              if (error is SocialSignInException) {
                final ensureCurrent =
                    invocation.namedArguments[#ensureCurrent]
                        as void Function();
                ensureCurrent();
              }
              throw error;
            });
            final sink = _RecordingAnalyticsSink();
            final cubit = SocialSignInCubit(
              repository: repository,
              authService: authService,
              displayOrder: const [SocialProvider.apple],
              analyticsTracker: AuthAnalyticsTracker(
                analytics: sink,
                collectionAllowed: () => true,
              ),
            );
            addTearDown(cubit.close);

            await cubit.signIn(SocialProvider.apple);
            await pumpEventQueue();

            expect(sink.events, [
              {
                'name': AuthAnalyticsTracker.startedEvent,
                'parameters': {'method': 'apple', 'flow': 'social'},
              },
              {
                'name': AuthAnalyticsTracker.completedEvent,
                'parameters': {
                  'method': 'apple',
                  'flow': 'social',
                  'outcome': 'failure',
                  'failure_reason': 'failed',
                  'failure_stage': stage,
                },
              },
            ]);
          },
        );
      }

      test('records started and success with newly_registered flag', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => repository.signIn(
            SocialProvider.google,
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).thenAnswer(
          (_) async => const SocialSignInResult(session, created: true),
        );
        final cubit = SocialSignInCubit(
          repository: repository,
          authService: authService,
          displayOrder: const [SocialProvider.google],
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);

        await cubit.signIn(SocialProvider.google);
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'google', 'flow': 'social'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'google',
              'flow': 'social',
              'outcome': 'success',
              'newly_registered': 1,
            },
          },
        ]);
      });

      test('records cancelled when provider sheet is dismissed', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => repository.signIn(
            SocialProvider.apple,
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).thenThrow(
          const SocialIdentityException(
            SocialProvider.apple,
            SocialIdentityFailure.cancelled,
          ),
        );
        final cubit = SocialSignInCubit(
          repository: repository,
          authService: authService,
          displayOrder: const [SocialProvider.apple],
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);

        await cubit.signIn(SocialProvider.apple);
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'apple', 'flow': 'social'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'apple',
              'flow': 'social',
              'outcome': 'cancelled',
            },
          },
        ]);
      });

      test('records a returning account as not newly registered', () async {
        final sink = _RecordingAnalyticsSink();
        final cubit = SocialSignInCubit(
          repository: repository,
          authService: authService,
          displayOrder: const [SocialProvider.google],
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);

        await cubit.signIn(SocialProvider.google);
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'google', 'flow': 'social'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'google',
              'flow': 'social',
              'outcome': 'success',
              'newly_registered': 0,
            },
          },
        ]);
      });

      test(
        'records a sign-in that did not authenticate as a failure',
        () async {
          final sink = _RecordingAnalyticsSink();
          when(() => authService.isAuthenticated).thenReturn(false);
          final cubit = SocialSignInCubit(
            repository: repository,
            authService: authService,
            displayOrder: const [SocialProvider.apple],
            analyticsTracker: AuthAnalyticsTracker(
              analytics: sink,
              collectionAllowed: () => true,
            ),
          );
          addTearDown(cubit.close);

          await cubit.signIn(SocialProvider.apple);
          await pumpEventQueue();

          expect(sink.events, [
            {
              'name': 'auth_method_started',
              'parameters': {'method': 'apple', 'flow': 'social'},
            },
            {
              'name': 'auth_method_completed',
              'parameters': {
                'method': 'apple',
                'flow': 'social',
                'outcome': 'failure',
                'failure_reason': 'failed',
                'failure_stage': 'session_activation',
              },
            },
          ]);
        },
      );

      test(
        'records a rejected mailbox code and a successful retry in one attempt',
        () async {
          final sink = _RecordingAnalyticsSink();
          final challenge = _FakeMailboxChallenge();
          when(
            () => repository.signIn(
              SocialProvider.google,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenThrow(SocialMailboxCodeRequired(challenge));
          when(
            () => repository.confirmMailboxCode(
              challenge,
              '123456',
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenThrow(
            const SocialSignInException(SocialLoginFailure.invalidMailboxCode),
          );
          when(
            () => repository.confirmMailboxCode(
              challenge,
              '482913',
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenAnswer((_) async => result);
          final cubit = SocialSignInCubit(
            repository: repository,
            authService: authService,
            displayOrder: const [SocialProvider.google],
            analyticsTracker: AuthAnalyticsTracker(
              analytics: sink,
              collectionAllowed: () => true,
            ),
          );
          addTearDown(cubit.close);

          await cubit.signIn(SocialProvider.google);
          await cubit.submitMailboxCode('123456');
          expect(cubit.state.mailboxCodeRejected, isTrue);
          await cubit.submitMailboxCode('482913');
          await pumpEventQueue();

          expect(cubit.state.status, SocialSignInStatus.signedIn);
          expect(sink.events, [
            {
              'name': AuthAnalyticsTracker.startedEvent,
              'parameters': {'method': 'google', 'flow': 'social'},
            },
            {
              'name': AuthAnalyticsTracker.completedEvent,
              'parameters': {
                'method': 'google',
                'flow': 'social',
                'outcome': 'verification_required',
              },
            },
            {
              'name': AuthAnalyticsTracker.completedEvent,
              'parameters': {
                'method': 'google',
                'flow': 'social',
                'outcome': 'verification_rejected',
                'failure_reason': 'invalidMailboxCode',
                'failure_stage': 'mailbox_code',
              },
            },
            {
              'name': AuthAnalyticsTracker.completedEvent,
              'parameters': {
                'method': 'google',
                'flow': 'social',
                'outcome': 'success',
                'newly_registered': 0,
              },
            },
          ]);
        },
      );

      test(
        'records verification_required before mailbox cancellation',
        () async {
          final sink = _RecordingAnalyticsSink();
          when(
            () => repository.signIn(
              SocialProvider.google,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenThrow(SocialMailboxCodeRequired(_FakeMailboxChallenge()));
          final cubit = SocialSignInCubit(
            repository: repository,
            authService: authService,
            displayOrder: const [SocialProvider.google],
            analyticsTracker: AuthAnalyticsTracker(
              analytics: sink,
              collectionAllowed: () => true,
            ),
          );
          addTearDown(cubit.close);

          await cubit.signIn(SocialProvider.google);
          cubit.cancelMailboxCode();
          await pumpEventQueue();

          expect(sink.events, [
            {
              'name': 'auth_method_started',
              'parameters': {'method': 'google', 'flow': 'social'},
            },
            {
              'name': 'auth_method_completed',
              'parameters': {
                'method': 'google',
                'flow': 'social',
                'outcome': 'verification_required',
              },
            },
            {
              'name': 'auth_method_completed',
              'parameters': {
                'method': 'google',
                'flow': 'social',
                'outcome': 'cancelled',
              },
            },
          ]);
        },
      );
    });

    group('email marketing consent', () {
      const createdSession = KeycastSession(
        bunkerUrl: 'bunker://new-user',
        accessToken: 'new-user-jwt',
      );
      const createdResult = SocialSignInResult(createdSession, created: true);
      const returningSession = KeycastSession(
        bunkerUrl: 'bunker://returning-user',
        accessToken: 'returning-user-jwt',
      );
      const returningResult = SocialSignInResult(
        returningSession,
        created: false,
      );

      setUp(() {
        when(
          () => repository.recordEmailMarketingConsent(
            accessToken: any(named: 'accessToken'),
            marketingConsent: any(named: 'marketingConsent'),
          ),
        ).thenAnswer((_) async => true);
      });

      test(
        'pauses at awaitingMarketingConsent for newly created accounts with an access token and activates on opt-in',
        () async {
          when(
            () => repository.signIn(
              SocialProvider.google,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenAnswer((_) async => createdResult);

          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.signIn(SocialProvider.google);

          expect(
            cubit.state.status,
            SocialSignInStatus.awaitingMarketingConsent,
          );
          expect(cubit.state.needsMarketingConsent, isTrue);
          verifyNever(activateAny);

          await cubit.submitMarketingConsent(true);

          verify(
            () => repository.recordEmailMarketingConsent(
              accessToken: 'new-user-jwt',
              marketingConsent: true,
            ),
          ).called(1);
          verify(
            () => authService.signInWithDivineOAuth(
              createdSession,
              newlyRegistered: true,
              pendingAttempt: attempt,
            ),
          ).called(1);
          expect(cubit.state.status, SocialSignInStatus.signedIn);
        },
      );

      test(
        'records explicit decline and still activates the new account',
        () async {
          when(
            () => repository.signIn(
              SocialProvider.apple,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenAnswer((_) async => createdResult);

          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.signIn(SocialProvider.apple);
          await cubit.submitMarketingConsent(false);

          verify(
            () => repository.recordEmailMarketingConsent(
              accessToken: 'new-user-jwt',
              marketingConsent: false,
            ),
          ).called(1);
          verify(
            () => authService.signInWithDivineOAuth(
              createdSession,
              newlyRegistered: true,
              pendingAttempt: attempt,
            ),
          ).called(1);
          expect(cubit.state.status, SocialSignInStatus.signedIn);
        },
      );

      test(
        'activates the new account when the sheet is dismissed without choosing',
        () async {
          when(
            () => repository.signIn(
              SocialProvider.google,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenAnswer((_) async => createdResult);

          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.signIn(SocialProvider.google);
          await cubit.skipMarketingConsent();

          verifyNever(
            () => repository.recordEmailMarketingConsent(
              accessToken: any(named: 'accessToken'),
              marketingConsent: any(named: 'marketingConsent'),
            ),
          );
          verify(
            () => authService.signInWithDivineOAuth(
              createdSession,
              newlyRegistered: true,
              pendingAttempt: attempt,
            ),
          ).called(1);
          expect(cubit.state.status, SocialSignInStatus.signedIn);
        },
      );

      test(
        'never blocks sign-in if recording consent throws',
        () async {
          when(
            () => repository.signIn(
              SocialProvider.google,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenAnswer((_) async => createdResult);
          when(
            () => repository.recordEmailMarketingConsent(
              accessToken: any(named: 'accessToken'),
              marketingConsent: any(named: 'marketingConsent'),
            ),
          ).thenThrow(Exception('offline'));

          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.signIn(SocialProvider.google);
          await cubit.submitMarketingConsent(true);

          verify(
            () => authService.signInWithDivineOAuth(
              createdSession,
              newlyRegistered: true,
              pendingAttempt: attempt,
            ),
          ).called(1);
          expect(cubit.state.status, SocialSignInStatus.signedIn);
        },
      );

      test(
        'skips the consent prompt for returning social logins',
        () async {
          when(
            () => repository.signIn(
              SocialProvider.google,
              ensureCurrent: any(named: 'ensureCurrent'),
            ),
          ).thenAnswer((_) async => returningResult);

          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.signIn(SocialProvider.google);

          expect(cubit.state.status, SocialSignInStatus.signedIn);
          verifyNever(
            () => repository.recordEmailMarketingConsent(
              accessToken: any(named: 'accessToken'),
              marketingConsent: any(named: 'marketingConsent'),
            ),
          );
        },
      );
    });
  });
}
