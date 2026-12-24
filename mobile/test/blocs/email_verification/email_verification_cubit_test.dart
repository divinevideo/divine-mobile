// ABOUTME: Tests for EmailVerificationCubit
// ABOUTME: Verifies polling lifecycle, state transitions, and error handling

import 'dart:async';
import 'dart:convert';

import 'package:analytics/analytics.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/email_verification/email_verification_cubit.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockKeycastOAuth extends Mock implements KeycastOAuth {}

class _MockAuthService extends Mock implements AuthService {}

class _FakeKeycastSession extends Fake implements KeycastSession {}

class _RecordingSink extends NoOpAnalyticsEventSink {
  final events = <(String, Map<String, Object>)>[];

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async => events.add((name, parameters));
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeKeycastSession());
    registerFallbackValue(
      const OAuthConfig(
        serverUrl: 'https://login.divine.video',
        clientId: 'client-id',
        redirectUri: 'divine://auth',
      ),
    );
  });

  group('EmailVerificationCubit', () {
    late _MockKeycastOAuth mockOAuth;
    late _MockAuthService mockAuthService;

    const testDeviceCode = 'test-device-code-abc123';
    const testVerifier = 'test-verifier-xyz789';
    const testEmail = 'test@example.com';

    setUp(() async {
      await LogCaptureService().clearAllLogs();
      mockOAuth = _MockKeycastOAuth();
      mockAuthService = _MockAuthService();
      when(() => mockAuthService.isAuthenticated).thenReturn(false);
      // Reset static state to ensure test isolation
      EmailVerificationCubit.resetCompletedDeviceCode();
    });

    EmailVerificationCubit buildCubit() {
      return EmailVerificationCubit(
        oauthClient: mockOAuth,
        authService: mockAuthService,
        analyticsTracker: const AuthAnalyticsTracker.noop(),
      );
    }

    group('initial state', () {
      test('has correct initial state', () async {
        final cubit = buildCubit();

        expect(cubit.state, const EmailVerificationState());
        expect(cubit.state.status, EmailVerificationStatus.initial);
        expect(cubit.state.isPolling, isFalse);
        expect(cubit.state.pendingEmail, isNull);
        expect(cubit.state.errorCode, isNull);

        await cubit.close();
      });
    });

    group('startPolling', () {
      blocTest<EmailVerificationCubit, EmailVerificationState>(
        'emits polling state with email',
        build: buildCubit,
        act: (cubit) => cubit.startPolling(
          deviceCode: testDeviceCode,
          verifier: testVerifier,
          email: testEmail,
        ),
        expect: () => [
          const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: testEmail,
          ),
        ],
      );

      blocTest<EmailVerificationCubit, EmailVerificationState>(
        'sets isPolling to true',
        build: buildCubit,
        act: (cubit) => cubit.startPolling(
          deviceCode: testDeviceCode,
          verifier: testVerifier,
          email: testEmail,
        ),
        verify: (cubit) {
          expect(cubit.state.isPolling, isTrue);
          expect(cubit.state.pendingEmail, testEmail);
        },
      );

      // BYOK verifiers embed the raw nsec (see PKCE.generateVerifier), and
      // captured logs are uploaded with bug reports — the verifier value
      // must never reach a log message.
      test('never logs raw verifier when completion is missing the code', () {
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult(status: PollStatus.complete));

        const nsecVerifier =
            'prefix.nsec1qwertyuiopasdfghjklzxcvbnm0123456789abcdef';

        fakeAsync((fake) {
          final cubit = buildCubit();
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: nsecVerifier,
            email: testEmail,
          );

          fake.elapse(const Duration(seconds: 4));

          expect(cubit.state.status, EmailVerificationStatus.failure);
          expect(cubit.state.errorCode, EmailVerificationError.missingAuthCode);

          final messages = LogCaptureService().getRecentLogs().map(
            (entry) => entry.message,
          );
          expect(
            messages.where(
              (message) =>
                  message.contains(nsecVerifier) || message.contains('nsec1'),
            ),
            isEmpty,
            reason:
                'the BYOK verifier embeds the raw nsec and must never be '
                'logged',
          );
          expect(
            messages.where(
              (message) =>
                  message.startsWith('Verification complete but missing'),
            ),
            isNotEmpty,
            reason: 'the edge-case error log itself must still fire',
          );

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });
    });

    group('poll failures', () {
      test('preserves stored email for duplicate-email token failure', () {
        when(() => mockOAuth.verifyEmail(token: 'verify-token')).thenAnswer(
          (_) async => VerifyEmailResult.error(
            'This email is already registered.',
            statusCode: 409,
            failure: KeycastAuthFailure.emailAlreadyRegistered,
          ),
        );

        fakeAsync((fake) {
          final cubit = buildCubit();
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          late EmailTokenVerificationResult verifyResult;
          unawaited(
            cubit
                .verifyEmailToken(
                  token: 'verify-token',
                  keepPollingOnTransient: true,
                )
                .then((result) => verifyResult = result),
          );
          fake.flushMicrotasks();

          expect(
            verifyResult.status,
            EmailTokenVerificationStatus.terminalFailure,
          );
          expect(
            verifyResult.errorCode,
            EmailVerificationError.emailAlreadyRegistered,
          );
          expect(cubit.state.status, EmailVerificationStatus.failure);
          expect(
            cubit.state.errorCode,
            EmailVerificationError.emailAlreadyRegistered,
          );
          expect(cubit.state.pendingEmail, testEmail);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test(
        'retries transient token verification while polling stays active',
        () {
          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(() => mockAuthService.isRegistered).thenReturn(false);
          when(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult(status: PollStatus.pending));

          var verifyCalls = 0;
          when(() => mockOAuth.verifyEmail(token: 'verify-token')).thenAnswer((
            _,
          ) async {
            verifyCalls++;
            if (verifyCalls < 4) {
              return VerifyEmailResult.error(
                'Temporary verification failure',
                statusCode: 503,
                failure: KeycastAuthFailure.temporary,
              );
            }
            return VerifyEmailResult(success: true);
          });

          fakeAsync((fake) {
            final cubit = buildCubit();
            cubit.startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

            late EmailTokenVerificationResult firstResult;
            unawaited(
              cubit
                  .verifyEmailToken(
                    token: 'verify-token',
                    keepPollingOnTransient: true,
                  )
                  .then((result) => firstResult = result),
            );

            fake.flushMicrotasks();
            fake.elapse(const Duration(seconds: 4));
            fake.flushMicrotasks();

            expect(
              firstResult.status,
              EmailTokenVerificationStatus.transientFailure,
            );
            expect(cubit.state.status, EmailVerificationStatus.polling);
            expect(cubit.state.errorCode, isNull);
            expect(verifyCalls, 3);

            fake.elapse(const Duration(seconds: 3));
            fake.flushMicrotasks();

            expect(verifyCalls, 4);
            expect(cubit.state.status, EmailVerificationStatus.polling);
            verify(
              () => mockOAuth.pollForCode(testDeviceCode),
            ).called(greaterThan(0));

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      test('stops polling on duplicate email conflict', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockOAuth.pollForCode(testDeviceCode)).thenAnswer(
          (_) async => PollResult.error(
            'This email is already registered.',
            statusCode: 409,
            failure: KeycastAuthFailure.emailAlreadyRegistered,
          ),
        );

        fakeAsync((fake) {
          final cubit = buildCubit();
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          fake.elapse(const Duration(seconds: 3));
          fake.flushMicrotasks();

          expect(cubit.state.status, EmailVerificationStatus.failure);
          expect(
            cubit.state.errorCode,
            EmailVerificationError.emailAlreadyRegistered,
          );
          expect(cubit.state.pendingEmail, testEmail);

          fake.elapse(const Duration(seconds: 30));
          fake.flushMicrotasks();
          verify(() => mockOAuth.pollForCode(testDeviceCode)).called(1);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('keeps polling on transient backend failure', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockOAuth.pollForCode(testDeviceCode)).thenAnswer(
          (_) async => PollResult.error(
            'Temporary verification failure',
            statusCode: 503,
            failure: KeycastAuthFailure.temporary,
          ),
        );

        fakeAsync((fake) {
          final cubit = buildCubit();
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          fake.elapse(const Duration(seconds: 3));
          fake.flushMicrotasks();

          expect(cubit.state.status, EmailVerificationStatus.polling);
          expect(cubit.state.errorCode, isNull);

          fake.elapse(const Duration(seconds: 3));
          fake.flushMicrotasks();
          verify(() => mockOAuth.pollForCode(testDeviceCode)).called(2);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('maps expired verification token to link-expired failure', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockOAuth.pollForCode(testDeviceCode)).thenAnswer(
          (_) async => PollResult.error(
            'Invalid or expired verification token',
            statusCode: 401,
            failure: KeycastAuthFailure.expiredVerification,
          ),
        );

        fakeAsync((fake) {
          final cubit = buildCubit();
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          fake.elapse(const Duration(seconds: 3));
          fake.flushMicrotasks();

          expect(cubit.state.status, EmailVerificationStatus.failure);
          expect(
            cubit.state.errorCode,
            EmailVerificationError.verificationLinkExpired,
          );

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });
    });

    group('stopPolling', () {
      blocTest<EmailVerificationCubit, EmailVerificationState>(
        'clears state and stops polling',
        build: buildCubit,
        seed: () => const EmailVerificationState(
          status: EmailVerificationStatus.polling,
          pendingEmail: testEmail,
        ),
        act: (cubit) => cubit.stopPolling(),
        expect: () => [const EmailVerificationState()],
        verify: (cubit) {
          expect(cubit.state.isPolling, isFalse);
          expect(cubit.state.pendingEmail, isNull);
          expect(cubit.state.errorCode, isNull);
        },
      );

      blocTest<EmailVerificationCubit, EmailVerificationState>(
        'preserves success state to avoid UI flash',
        build: buildCubit,
        seed: () => const EmailVerificationState(
          status: EmailVerificationStatus.success,
        ),
        act: (cubit) => cubit.stopPolling(),
        expect: () => <EmailVerificationState>[],
        verify: (cubit) {
          expect(cubit.state.status, EmailVerificationStatus.success);
        },
      );
    });

    group('reset', () {
      blocTest<EmailVerificationCubit, EmailVerificationState>(
        'resets from success state to initial',
        build: buildCubit,
        seed: () => const EmailVerificationState(
          status: EmailVerificationStatus.success,
        ),
        act: (cubit) => cubit.reset(),
        expect: () => [const EmailVerificationState()],
        verify: (cubit) {
          expect(cubit.state.status, EmailVerificationStatus.initial);
        },
      );

      blocTest<EmailVerificationCubit, EmailVerificationState>(
        'resets from polling state to initial',
        build: buildCubit,
        seed: () => const EmailVerificationState(
          status: EmailVerificationStatus.polling,
          pendingEmail: testEmail,
        ),
        act: (cubit) => cubit.reset(),
        expect: () => [const EmailVerificationState()],
        verify: (cubit) {
          expect(cubit.state.status, EmailVerificationStatus.initial);
          expect(cubit.state.pendingEmail, isNull);
        },
      );

      blocTest<EmailVerificationCubit, EmailVerificationState>(
        'resets from failure state to initial',
        build: buildCubit,
        seed: () => const EmailVerificationState(
          status: EmailVerificationStatus.failure,
          errorCode: EmailVerificationError.timeout,
        ),
        act: (cubit) => cubit.reset(),
        expect: () => [const EmailVerificationState()],
        verify: (cubit) {
          expect(cubit.state.status, EmailVerificationStatus.initial);
          expect(cubit.state.errorCode, isNull);
        },
      );
    });

    group('zombie cubit detection', () {
      const testCode = 'auth-code-from-server';

      test('zombie cubit stops polling when device code already completed', () {
        // Simulate cubit #1 (the one that completed verification)
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isAnonymous).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.complete(testCode));
        when(
          () => mockOAuth.exchangeCode(
            code: testCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer(
          (_) async => const TokenResponse(bunkerUrl: 'wss://relay.test'),
        );
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async {});

        fakeAsync((fake) {
          final cubit1 = buildCubit();
          cubit1.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          // Let the first poll cycle complete (exchange succeeds)
          fake.elapse(const Duration(seconds: 4));

          // Cubit #1 should have completed and set the static field
          expect(cubit1.state.status, EmailVerificationStatus.success);

          // Simulate cubit #2 (zombie from engine restart, different
          // auth service that doesn't know about the sign-in)
          final zombieOAuth = _MockKeycastOAuth();
          final zombieAuthService = _MockAuthService();
          when(() => zombieAuthService.isAuthenticated).thenReturn(false);
          when(() => zombieAuthService.isRegistered).thenReturn(false);
          when(
            () => zombieOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());

          final cubit2 = EmailVerificationCubit(
            oauthClient: zombieOAuth,
            authService: zombieAuthService,
            analyticsTracker: const AuthAnalyticsTracker.noop(),
          );
          cubit2.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          // Let the zombie's first poll cycle run
          fake.elapse(const Duration(seconds: 4));

          // Zombie should have emitted success (so the screen navigates)
          expect(cubit2.state.status, EmailVerificationStatus.success);

          // pollForCode should NOT have been called on the zombie
          // because the static guard fires before the network call
          verifyNever(() => zombieOAuth.pollForCode(any()));

          unawaited(cubit1.close());
          unawaited(cubit2.close());
          fake.flushMicrotasks();
        });
      });

      test('different device code is not affected by completed code', () {
        // Simulate cubit #1 completing with one device code
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isAnonymous).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.complete(testCode));
        when(
          () => mockOAuth.exchangeCode(
            code: testCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer(
          (_) async => const TokenResponse(bunkerUrl: 'wss://relay.test'),
        );
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async {});

        fakeAsync((fake) {
          final cubit1 = buildCubit();
          cubit1.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );
          fake.elapse(const Duration(seconds: 4));

          // Now a NEW registration with a different device code should
          // NOT be blocked
          const newDeviceCode = 'new-device-code-different';
          final newOAuth = _MockKeycastOAuth();
          final newAuthService = _MockAuthService();
          when(() => newAuthService.isAuthenticated).thenReturn(false);
          when(() => newAuthService.isRegistered).thenReturn(false);
          when(
            () => newOAuth.pollForCode(newDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());

          final cubit2 = EmailVerificationCubit(
            oauthClient: newOAuth,
            authService: newAuthService,
            analyticsTracker: const AuthAnalyticsTracker.noop(),
          );
          cubit2.startPolling(
            deviceCode: newDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );
          fake.elapse(const Duration(seconds: 4));

          // pollForCode SHOULD have been called — different device code
          verify(() => newOAuth.pollForCode(newDeviceCode)).called(1);

          unawaited(cubit1.close());
          unawaited(cubit2.close());
          fake.flushMicrotasks();
        });
      });
    });

    group('stale authSource guard', () {
      // Regression test for: isRegistered returns true based on _authSource
      // which persists across sign-outs. On a device with a prior OAuth session,
      // _authSource stays divineOAuth even after auth state goes unauthenticated.
      // The polling guard must require isAuthenticated AND isRegistered or it
      // kills legitimate new-user registration polls on the first tick.
      test(
        'does not stop polling when isRegistered=true but isAuthenticated=false',
        () {
          // Simulate stale authSource: device had a prior OAuth session (signed
          // out), so isRegistered=true but isAuthenticated=false.
          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(() => mockAuthService.isRegistered).thenReturn(true);
          when(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());

          fakeAsync((fake) {
            final cubit = buildCubit();
            cubit.startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

            // Advance past two poll cycles (fires at t=3s and t=6s)
            fake.elapse(const Duration(seconds: 7));

            // Polling should still be running — guard must NOT have fired
            expect(cubit.state.status, EmailVerificationStatus.polling);
            verify(
              () => mockOAuth.pollForCode(testDeviceCode),
            ).called(greaterThanOrEqualTo(2));

            // Cancel timers before fakeAsync exits
            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      test(
        'stops polling when both isAuthenticated=true and isRegistered=true',
        () {
          // Guard should still fire for the legitimate zombie-cubit case:
          // user IS authenticated AND registered (completed sign-in elsewhere).
          when(() => mockAuthService.isAuthenticated).thenReturn(true);
          when(() => mockAuthService.isRegistered).thenReturn(true);
          when(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());

          fakeAsync((fake) {
            final cubit = buildCubit();
            cubit.startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

            // Advance past first poll tick (fires at t=3s, guard cancels timers)
            fake.elapse(const Duration(seconds: 4));

            // Guard fires before the network call — pollForCode never called.
            // (The cubit stops its timer silently without emitting a state change.)
            verifyNever(() => mockOAuth.pollForCode(any()));

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );
    });

    group('close', () {
      test('cleans up timers on close', () async {
        final cubit = buildCubit();

        cubit.startPolling(
          deviceCode: testDeviceCode,
          verifier: testVerifier,
          email: testEmail,
        );

        expect(cubit.state.isPolling, isTrue);

        await cubit.close();

        // Cubit should be closed without errors
        // (verifying no lingering timers cause issues)
      });

      test('close leaves no pending timers', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());

        fakeAsync((fake) {
          final cubit = buildCubit();
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          // Advance enough to schedule a few backoff ticks.
          fake.elapse(const Duration(seconds: 8));

          unawaited(cubit.close());
          fake.flushMicrotasks();

          // No timers must remain after close — leaked timers would keep the
          // fake clock advancing and cause the test to hang on shutdown.
          expect(fake.pendingTimers, isEmpty);
        });
      });

      // The app-level cubit is re-created when its keyed dependencies change,
      // which closes it while a token verification is still retrying.
      test('stops retrying token verification once closed', () {
        when(() => mockOAuth.verifyEmail(token: 'verify-token')).thenAnswer(
          (_) async => VerifyEmailResult.error(
            'Temporary verification failure',
            statusCode: 503,
            failure: KeycastAuthFailure.temporary,
          ),
        );

        fakeAsync((fake) {
          final cubit = buildCubit();
          EmailTokenVerificationResult? result;
          Object? error;
          unawaited(
            cubit
                .verifyEmailToken(token: 'verify-token')
                .then(
                  (value) {
                    result = value;
                  },
                  onError: (Object e) {
                    error = e;
                  },
                ),
          );
          // The first attempt fails and the retry wait starts.
          fake.flushMicrotasks();

          unawaited(cubit.close());
          fake.elapse(const Duration(seconds: 10));
          fake.flushMicrotasks();

          expect(error, isNull);
          expect(result?.status, EmailTokenVerificationStatus.transientFailure);
          verify(() => mockOAuth.verifyEmail(token: 'verify-token')).called(1);
        });
      });

      test(
        'drops a token verification failure that lands after close',
        () async {
          final verification = Completer<VerifyEmailResult>();
          when(
            () => mockOAuth.verifyEmail(token: 'verify-token'),
          ).thenAnswer((_) => verification.future);
          final cubit = buildCubit();

          final pending = cubit.verifyEmailToken(token: 'verify-token');
          await cubit.close();
          verification.complete(
            VerifyEmailResult.error(
              'Invalid or expired verification token',
              statusCode: 401,
              failure: KeycastAuthFailure.expiredVerification,
            ),
          );

          final result = await pending;
          expect(result.status, EmailTokenVerificationStatus.terminalFailure);
          expect(cubit.state, const EmailVerificationState());
        },
      );
    });

    group('bounded backoff schedule', () {
      // The fixed-3 s Timer.periodic was replaced with a recursive Timer
      // using EmailVerificationCubit.pollBackoffSchedule (3, 3, 5, 8, 13,
      // 21 s) capped at 30 s. The schedule must:
      //   - keep first-poll UX snappy (no slower than the old 3 s),
      //   - reduce the wakeup count over the 15-min budget, and
      //   - cap at 30 s so users never wait too long after a delayed click.

      test('first poll fires at +3s (matches legacy snappy interval)', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());

        fakeAsync((fake) {
          final cubit = buildCubit();
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          // Just before the first scheduled tick.
          fake.elapse(const Duration(seconds: 2));
          verifyNever(() => mockOAuth.pollForCode(any()));

          // Cross the 3 s mark.
          fake.elapse(const Duration(seconds: 1));
          fake.flushMicrotasks();
          verify(() => mockOAuth.pollForCode(testDeviceCode)).called(1);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('issues fewer polls in 60 s than a fixed 3 s interval would', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());

        fakeAsync((fake) {
          final cubit = buildCubit();
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          // 60 s window.
          // Backoff schedule cumulative ticks at: 3, 6, 11, 19, 32, 53. After
          // index 5 the cap of 30 s applies, so the next tick lands at 83 s
          // (outside the window). That leaves 6 ticks total in 60 s vs the
          // 20 ticks a fixed 3 s interval would produce.
          fake.elapse(const Duration(seconds: 60));
          fake.flushMicrotasks();

          verify(() => mockOAuth.pollForCode(testDeviceCode)).called(6);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('caps subsequent polls at 30 s', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());

        fakeAsync((fake) {
          final cubit = buildCubit();
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );

          // Burn through the variable portion of the schedule (sums to
          // 3+3+5+8+13+21 = 53 s, after which the cap takes over).
          fake.elapse(const Duration(seconds: 53));
          fake.flushMicrotasks();
          final pollsAfterScheduleBody = verify(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).callCount;
          expect(pollsAfterScheduleBody, equals(6));

          // From here every additional 30 s should add exactly one poll.
          fake.elapse(const Duration(seconds: 30));
          fake.flushMicrotasks();
          verify(() => mockOAuth.pollForCode(testDeviceCode)).called(1);

          fake.elapse(const Duration(seconds: 30));
          fake.flushMicrotasks();
          verify(() => mockOAuth.pollForCode(testDeviceCode)).called(1);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('exposes a non-empty schedule and a sane cap', () {
        // Guard against future changes to the schedule constants that would
        // silently regress the 15-min budget or remove the cap.
        expect(EmailVerificationCubit.pollBackoffSchedule, isNotEmpty);
        // Cap is 30 s in the current schedule. Allow a small headroom for
        // future tweaks but flag anything that would noticeably blunt UX
        // for a late-clicking user.
        expect(
          EmailVerificationCubit.pollBackoffCap.inSeconds,
          lessThanOrEqualTo(45),
        );
        for (final entry in EmailVerificationCubit.pollBackoffSchedule) {
          expect(entry.inSeconds, greaterThan(0));
          expect(
            entry,
            lessThanOrEqualTo(EmailVerificationCubit.pollBackoffCap),
          );
        }
      });
    });

    group('submitPin', () {
      const pin = '123456';
      const pinCode = 'pin-auth-code';

      void stubExchangeSuccess() {
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isAnonymous).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
        ).thenAnswer((_) async => VerifyPinResult.success(pinCode));
        when(
          () => mockOAuth.exchangeCode(
            code: pinCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer(
          (_) async => const TokenResponse(bunkerUrl: 'wss://relay.test'),
        );
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async {});
      }

      List<(String, Map<String, Object>)> submitPinAndRecord(
        FakeAsync fake, {
        bool newlyRegistered = true,
      }) {
        final sink = _RecordingSink();
        final cubit =
            EmailVerificationCubit(
              oauthClient: mockOAuth,
              authService: mockAuthService,
              analyticsTracker: AuthAnalyticsTracker(
                analytics: sink,
                collectionAllowed: () => true,
              ),
            )..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
              newlyRegistered: newlyRegistered,
            );

        unawaited(cubit.submitPin(pin));
        fake.elapse(const Duration(seconds: 30));
        unawaited(cubit.close());
        fake.flushMicrotasks();
        return sink.events;
      }

      test('records successful activation after a registration PIN', () {
        stubExchangeSuccess();
        var authenticated = false;
        when(() => mockAuthService.isAuthenticated).thenAnswer(
          (_) => authenticated,
        );
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async {
          authenticated = true;
        });

        fakeAsync((fake) {
          final sink = _RecordingSink();
          final cubit =
              EmailVerificationCubit(
                oauthClient: mockOAuth,
                authService: mockAuthService,
                analyticsTracker: AuthAnalyticsTracker(
                  analytics: sink,
                  collectionAllowed: () => true,
                ),
              )..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

          unawaited(cubit.submitPin(pin));
          fake.flushMicrotasks();
          expect(sink.events, isEmpty);
          fake.elapse(const Duration(seconds: 2));

          final (name, parameters) = sink.events.single;
          expect(name, 'auth_method_completed');
          expect(parameters, {
            'method': 'email',
            'flow': 'sign_up',
            'outcome': 'success',
            'newly_registered': 1,
          });
          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('records a session that did not activate as a failure', () {
        stubExchangeSuccess();

        fakeAsync((fake) {
          final (name, parameters) = submitPinAndRecord(fake).single;
          expect(name, 'auth_method_completed');
          expect(parameters, {
            'method': 'email',
            'flow': 'sign_up',
            'outcome': 'failure',
            'failure_reason': 'session_activation_failed',
          });
        });
      });

      test('records nothing when an existing account confirms its email', () {
        stubExchangeSuccess();
        // The default newlyRegistered: false is the email-upgrade sign-in.
        when(
          () => mockAuthService.signInWithDivineOAuth(any()),
        ).thenAnswer((_) async {});

        fakeAsync((fake) {
          expect(submitPinAndRecord(fake, newlyRegistered: false), isEmpty);
          verify(() => mockAuthService.signInWithDivineOAuth(any())).called(1);
        });
      });

      test('records a refused cleanup with the shared cleanup reason', () {
        stubExchangeSuccess();
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenThrow(
          const UserDataCleanupException('Could not clear account data'),
        );

        fakeAsync((fake) {
          final (name, parameters) = submitPinAndRecord(fake).single;
          expect(name, 'auth_method_completed');
          expect(parameters, {
            'method': 'email',
            'flow': 'sign_up',
            'outcome': 'failure',
            'failure_reason': 'accountCleanupFailed',
          });
        });
      });

      test('records a rejected exchange with the shared OAuth reason', () {
        stubExchangeSuccess();
        when(
          () => mockOAuth.exchangeCode(
            code: pinCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenThrow(OAuthException('invalid_grant'));

        fakeAsync((fake) {
          final (name, parameters) = submitPinAndRecord(fake).single;
          expect(name, 'auth_method_completed');
          expect(parameters, {
            'method': 'email',
            'flow': 'sign_up',
            'outcome': 'failure',
            'failure_reason': 'oauth_exchange_failed',
          });
        });
      });

      test('records an exchange that keeps failing as a network failure', () {
        stubExchangeSuccess();
        when(
          () => mockOAuth.exchangeCode(
            code: pinCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenThrow(Exception('connection reset'));

        fakeAsync((fake) {
          final (name, parameters) = submitPinAndRecord(fake).single;
          expect(name, 'auth_method_completed');
          expect(parameters, {
            'method': 'email',
            'flow': 'sign_up',
            'outcome': 'failure',
            'failure_reason': 'networkExchange',
          });
        });
      });

      test('leaves a stored login for AuthService to put away', () {
        const kept = 'another account';
        final storage = MemoryKeycastStorage();
        final oauth = KeycastOAuth(
          config: const OAuthConfig(
            serverUrl: 'https://keycast.example.invalid',
            clientId: 'client-id',
            redirectUri: 'divine://auth',
          ),
          httpClient: MockClient(
            (request) async => switch (request.url.path) {
              '/api/headless/verify-pin' => http.Response(
                jsonEncode({'code': pinCode}),
                200,
              ),
              '/api/oauth/token' => http.Response(
                jsonEncode({'bunker_url': 'wss://relay.test'}),
                200,
              ),
              _ => http.Response('', 202),
            },
          ),
          storage: storage,
        );
        String? storedAtSignIn;
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async {
          storedAtSignIn = await storage.read('keycast_session');
        });

        fakeAsync((fake) {
          unawaited(storage.write('keycast_session', kept));
          final cubit =
              EmailVerificationCubit(
                oauthClient: oauth,
                authService: mockAuthService,
                analyticsTracker: const AuthAnalyticsTracker.noop(),
              )..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

          unawaited(cubit.submitPin(pin));
          fake.elapse(const Duration(seconds: 2));

          expect(cubit.state.status, EmailVerificationStatus.success);
          expect(storedAtSignIn, kept);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('valid PIN exchanges the code and authenticates', () {
        stubExchangeSuccess();

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.submitPin(pin));
          fake.elapse(const Duration(seconds: 2));

          expect(cubit.state.status, EmailVerificationStatus.success);
          verifyInOrder([
            () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
            () => mockOAuth.exchangeCode(
              code: pinCode,
              verifier: testVerifier,
              persistSession: false,
            ),
            () => mockAuthService.signInWithDivineOAuth(
              any(),
              newlyRegistered: true,
            ),
          ]);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test(
        'a refused account cleanup after the exchange ends in the sign-in '
        'failure state',
        () {
          stubExchangeSuccess();
          when(
            () => mockAuthService.signInWithDivineOAuth(
              any(),
              newlyRegistered: true,
            ),
          ).thenThrow(
            const UserDataCleanupException('Could not clear account data'),
          );

          fakeAsync((fake) {
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            unawaited(cubit.submitPin(pin));
            fake.elapse(const Duration(seconds: 30));

            expect(cubit.state.status, EmailVerificationStatus.failure);
            expect(cubit.state.errorCode, EmailVerificationError.signInFailed);
            verify(
              () => mockOAuth.exchangeCode(
                code: pinCode,
                verifier: testVerifier,
                persistSession: false,
              ),
            ).called(1);
            verify(
              () => mockAuthService.signInWithDivineOAuth(
                any(),
                newlyRegistered: true,
              ),
            ).called(1);

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      test(
        'already-completed PIN response clears submission without error',
        () {
          when(() => mockAuthService.isRegistered).thenReturn(false);
          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());
          when(
            () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
          ).thenAnswer((_) async => VerifyPinResult.alreadyCompleted());

          fakeAsync((fake) {
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            unawaited(cubit.submitPin(pin));
            fake.elapse(const Duration(milliseconds: 100));

            expect(cubit.state.status, EmailVerificationStatus.polling);
            expect(cubit.state.pinStatus, PinSubmissionStatus.idle);
            expect(cubit.state.pinErrorCode, isNull);
            verifyNever(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: any(named: 'persistSession'),
              ),
            );

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      test('duplicate email from PIN routes to sign-in recovery failure', () {
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
        ).thenAnswer(
          (_) async =>
              VerifyPinResult.failure(VerifyPinError.emailAlreadyRegistered),
        );

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.submitPin(pin));
          fake.elapse(const Duration(milliseconds: 100));

          expect(cubit.state.status, EmailVerificationStatus.failure);
          expect(
            cubit.state.errorCode,
            EmailVerificationError.emailAlreadyRegistered,
          );
          expect(cubit.state.pinStatus, PinSubmissionStatus.idle);
          expect(cubit.state.pinErrorCode, isNull);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test(
        'abandons exchange when pending context is cleared during verifyPin',
        () {
          late Completer<void> reply;

          when(() => mockAuthService.isRegistered).thenReturn(false);
          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(() => mockAuthService.isAnonymous).thenReturn(false);
          when(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());
          // verifyPin hangs so the escape hatch can clear the pending context
          // before it resolves.
          when(
            () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
          ).thenAnswer((_) async {
            await reply.future;
            return VerifyPinResult.success(pinCode);
          });
          when(
            () => mockOAuth.exchangeCode(
              code: pinCode,
              verifier: testVerifier,
              persistSession: false,
            ),
          ).thenAnswer(
            (_) async => const TokenResponse(bunkerUrl: 'wss://relay.test'),
          );
          when(
            () => mockAuthService.signInWithDivineOAuth(
              any(),
              newlyRegistered: true,
            ),
          ).thenAnswer((_) async {});

          fakeAsync((fake) {
            reply = Completer<void>();
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            unawaited(cubit.submitPin(pin));
            fake.elapse(const Duration(milliseconds: 100));
            expect(cubit.state.pinStatus, PinSubmissionStatus.submitting);

            // The user leaves (escape hatch) while verifyPin is still in
            // flight; stopPolling clears the pending context WITHOUT claiming
            // completion.
            cubit.stopPolling();

            // verifyPin now resolves success — the abandoned submit must NOT
            // exchange or sign in.
            reply.complete();
            fake.flushMicrotasks();
            fake.elapse(const Duration(seconds: 6));

            verifyNever(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: any(named: 'persistSession'),
              ),
            );
            verifyNever(
              () => mockAuthService.signInWithDivineOAuth(
                any(),
                newlyRegistered: true,
              ),
            );
            expect(cubit.state.status, isNot(EmailVerificationStatus.success));

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      test(
        'delayed PIN failure after a new attempt does not emit on current state',
        () {
          const secondDeviceCode = 'second-device-code-def456';
          const secondVerifier = 'second-verifier-uvw123';
          const secondEmail = 'second@example.com';

          late Completer<void> reply;

          when(() => mockAuthService.isRegistered).thenReturn(false);
          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());
          when(
            () => mockOAuth.pollForCode(secondDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());
          when(
            () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
          ).thenAnswer((_) async {
            await reply.future;
            return VerifyPinResult.failure(VerifyPinError.invalid);
          });

          fakeAsync((fake) {
            reply = Completer<void>();
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            unawaited(cubit.submitPin(pin));
            fake.elapse(const Duration(milliseconds: 100));
            expect(cubit.state.pinStatus, PinSubmissionStatus.submitting);

            cubit.startPolling(
              deviceCode: secondDeviceCode,
              verifier: secondVerifier,
              email: secondEmail,
            );

            reply.complete();

            fake.flushMicrotasks();

            fake.elapse(const Duration(seconds: 6));
            fake.flushMicrotasks();

            expect(cubit.state.status, EmailVerificationStatus.polling);
            expect(cubit.state.pendingEmail, secondEmail);
            expect(cubit.state.pinStatus, PinSubmissionStatus.idle);
            expect(cubit.state.pinErrorCode, isNull);

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      void stubPinFailure(VerifyPinError error) {
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
        ).thenAnswer((_) async => VerifyPinResult.failure(error));
      }

      test('invalid PIN surfaces pinInvalid and keeps polling status', () {
        stubPinFailure(VerifyPinError.invalid);

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.submitPin(pin));
          fake.elapse(const Duration(milliseconds: 100));

          expect(cubit.state.pinStatus, PinSubmissionStatus.failure);
          expect(cubit.state.pinErrorCode, EmailVerificationError.pinInvalid);
          expect(cubit.state.status, EmailVerificationStatus.polling);
          verifyNever(
            () => mockOAuth.exchangeCode(
              code: any(named: 'code'),
              verifier: any(named: 'verifier'),
              persistSession: any(named: 'persistSession'),
            ),
          );

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('expired PIN surfaces pinExpired', () {
        stubPinFailure(VerifyPinError.expired);

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.submitPin(pin));
          fake.elapse(const Duration(milliseconds: 100));

          expect(cubit.state.pinErrorCode, EmailVerificationError.pinExpired);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('locked PIN surfaces pinLocked', () {
        stubPinFailure(VerifyPinError.locked);

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.submitPin(pin));
          fake.elapse(const Duration(milliseconds: 100));

          expect(cubit.state.pinErrorCode, EmailVerificationError.pinLocked);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('unavailable PIN endpoint surfaces pinUnavailable', () {
        stubPinFailure(VerifyPinError.unavailable);

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.submitPin(pin));
          fake.elapse(const Duration(milliseconds: 100));

          expect(
            cubit.state.pinErrorCode,
            EmailVerificationError.pinUnavailable,
          );

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test(
        'without pending context fails without calling the server',
        () async {
          final cubit = buildCubit();

          await cubit.submitPin(pin);

          expect(cubit.state.pinStatus, PinSubmissionStatus.failure);
          expect(cubit.state.pinErrorCode, EmailVerificationError.pinFailed);
          verifyNever(
            () => mockOAuth.verifyPin(
              deviceCode: any(named: 'deviceCode'),
              pin: any(named: 'pin'),
            ),
          );

          await cubit.close();
        },
      );
    });

    group('completion race (poll vs PIN submit)', () {
      const pin = '123456';
      const pinCode = 'pin-auth-code';
      const pollCode = 'poll-auth-code';

      // A PIN submit and a poll completion can land on the same cubit at once
      // (user types the PIN while the link's poll is mid-flight). Only one may
      // reach token exchange, and the in-flight poll must
      // not overwrite the PIN-driven success with a missingAuthCode failure.
      test(
        'PIN submit wins; in-flight poll bails without a second exchange',
        () {
          late Completer<void> reply;

          when(() => mockAuthService.isRegistered).thenReturn(false);
          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(() => mockAuthService.isAnonymous).thenReturn(false);
          when(() => mockOAuth.config).thenReturn(
            const OAuthConfig(
              serverUrl: 'https://login.divine.video',
              clientId: 'client-id',
              redirectUri: 'divine://auth',
            ),
          );
          // pollForCode is held until the test releases it, so the poll is
          // still in flight when the PIN submit claims completion.
          when(() => mockOAuth.pollForCode(testDeviceCode)).thenAnswer((
            _,
          ) async {
            await reply.future;
            return PollResult.complete(pollCode);
          });
          when(
            () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
          ).thenAnswer((_) async => VerifyPinResult.success(pinCode));
          when(
            () => mockOAuth.exchangeCode(
              code: any(named: 'code'),
              verifier: any(named: 'verifier'),
              persistSession: false,
            ),
          ).thenAnswer(
            (_) async => const TokenResponse(bunkerUrl: 'wss://relay.test'),
          );
          when(
            () => mockAuthService.signInWithDivineOAuth(
              any(),
              newlyRegistered: true,
            ),
          ).thenAnswer((_) async {});

          fakeAsync((fake) {
            reply = Completer<void>();
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            // Fire the first poll tick; _poll() is now awaiting the held
            // pollForCode (in flight).
            fake.elapse(const Duration(seconds: 3));

            // User submits the PIN mid-flight. It claims completion and runs
            // the exchange to success.
            unawaited(cubit.submitPin(pin));
            fake.elapse(const Duration(seconds: 2));

            expect(cubit.state.status, EmailVerificationStatus.success);

            // Let the in-flight poll resolve. It must observe the claim and
            // bail — no second exchange, no missingAuthCode over success.
            reply.complete();
            fake.flushMicrotasks();
            fake.elapse(const Duration(seconds: 10));

            expect(cubit.state.status, EmailVerificationStatus.success);
            expect(cubit.state.errorCode, isNull);
            verify(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: false,
              ),
            ).called(1);
            verify(
              () => mockAuthService.signInWithDivineOAuth(
                any(),
                newlyRegistered: true,
              ),
            ).called(1);

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      test('a second PIN submit after one is claimed does not re-exchange', () {
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isAnonymous).thenReturn(false);
        when(() => mockOAuth.config).thenReturn(
          const OAuthConfig(
            serverUrl: 'https://login.divine.video',
            clientId: 'client-id',
            redirectUri: 'divine://auth',
          ),
        );
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
        ).thenAnswer((_) async => VerifyPinResult.success(pinCode));
        when(
          () => mockOAuth.exchangeCode(
            code: pinCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer(
          (_) async => const TokenResponse(bunkerUrl: 'wss://relay.test'),
        );
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async {});

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.submitPin(pin));
          fake.elapse(const Duration(seconds: 2));
          expect(cubit.state.status, EmailVerificationStatus.success);

          // Second submit after completion is already claimed must no-op.
          unawaited(cubit.submitPin(pin));
          fake.elapse(const Duration(seconds: 2));

          expect(cubit.state.status, EmailVerificationStatus.success);
          verify(
            () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: pin),
          ).called(1);
          verify(
            () => mockOAuth.exchangeCode(
              code: pinCode,
              verifier: testVerifier,
              persistSession: false,
            ),
          ).called(1);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test(
        'stale poll completion after a new attempt does not exchange or cleanup',
        () {
          const secondDeviceCode = 'second-device-code-def456';
          const secondVerifier = 'second-verifier-uvw123';
          const secondEmail = 'second@example.com';

          late Completer<void> reply;

          when(() => mockAuthService.isRegistered).thenReturn(false);
          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(() => mockAuthService.isAnonymous).thenReturn(false);
          when(() => mockOAuth.pollForCode(testDeviceCode)).thenAnswer((
            _,
          ) async {
            await reply.future;
            return PollResult.complete(pollCode);
          });
          when(
            () => mockOAuth.pollForCode(secondDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());
          when(
            () => mockOAuth.exchangeCode(
              code: pollCode,
              verifier: secondVerifier,
              persistSession: false,
            ),
          ).thenAnswer(
            (_) async => const TokenResponse(bunkerUrl: 'wss://relay.test'),
          );
          when(
            () => mockAuthService.signInWithDivineOAuth(
              any(),
              newlyRegistered: true,
            ),
          ).thenAnswer((_) async {});

          fakeAsync((fake) {
            reply = Completer<void>();
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            fake.elapse(const Duration(seconds: 3));
            verify(() => mockOAuth.pollForCode(testDeviceCode)).called(1);

            cubit.startPolling(
              deviceCode: secondDeviceCode,
              verifier: secondVerifier,
              email: secondEmail,
            );

            reply.complete();

            fake.flushMicrotasks();

            fake.elapse(const Duration(seconds: 5));
            fake.flushMicrotasks();

            expect(cubit.state.status, EmailVerificationStatus.polling);
            expect(cubit.state.pendingEmail, secondEmail);
            verifyNever(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: any(named: 'persistSession'),
              ),
            );
            verifyNever(
              () => mockOAuth.exchangeCode(
                code: pollCode,
                verifier: secondVerifier,
                persistSession: any(named: 'persistSession'),
              ),
            );

            verify(() => mockOAuth.pollForCode(secondDeviceCode)).called(1);

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      test(
        'stale terminal poll error after a new attempt does not emit or cleanup',
        () {
          const secondDeviceCode = 'second-device-code-def456';
          const secondVerifier = 'second-verifier-uvw123';
          const secondEmail = 'second@example.com';

          late Completer<void> reply;

          when(() => mockAuthService.isRegistered).thenReturn(false);
          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(() => mockOAuth.pollForCode(testDeviceCode)).thenAnswer((
            _,
          ) async {
            await reply.future;
            return PollResult.error(
              'Invalid or expired verification token',
              statusCode: 401,
              failure: KeycastAuthFailure.expiredVerification,
            );
          });
          when(
            () => mockOAuth.pollForCode(secondDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());

          fakeAsync((fake) {
            reply = Completer<void>();
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            fake.elapse(const Duration(seconds: 3));
            verify(() => mockOAuth.pollForCode(testDeviceCode)).called(1);

            cubit.startPolling(
              deviceCode: secondDeviceCode,
              verifier: secondVerifier,
              email: secondEmail,
            );

            reply.complete();

            fake.flushMicrotasks();

            fake.elapse(const Duration(seconds: 5));
            fake.flushMicrotasks();

            expect(cubit.state.status, EmailVerificationStatus.polling);
            expect(cubit.state.pendingEmail, secondEmail);
            expect(cubit.state.errorCode, isNull);

            verify(() => mockOAuth.pollForCode(secondDeviceCode)).called(1);

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      test(
        'stale exchange retry after a new attempt does not emit cleanup or sign in',
        () {
          const secondDeviceCode = 'second-device-code-def456';
          const secondVerifier = 'second-verifier-uvw123';
          const secondEmail = 'second@example.com';
          const firstCode = 'first-auth-code';

          when(() => mockAuthService.isRegistered).thenReturn(false);
          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(() => mockAuthService.isAnonymous).thenReturn(false);
          when(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult.complete(firstCode));
          when(
            () => mockOAuth.pollForCode(secondDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());

          var firstExchangeCalls = 0;
          when(
            () => mockOAuth.exchangeCode(
              code: firstCode,
              verifier: testVerifier,
              persistSession: false,
            ),
          ).thenAnswer((_) async {
            firstExchangeCalls++;
            if (firstExchangeCalls == 1) {
              throw Exception('transient network error');
            }
            return const TokenResponse(bunkerUrl: 'wss://first-session.test');
          });
          when(
            () => mockAuthService.signInWithDivineOAuth(
              any(),
              newlyRegistered: true,
            ),
          ).thenAnswer((_) async {});

          fakeAsync((fake) {
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            // First poll completes and starts exchange attempt A. Its first
            // exchange throws, putting A into the 2s retry delay.
            fake.elapse(const Duration(seconds: 4));
            expect(firstExchangeCalls, 1);

            // A fresh attempt B starts while A is waiting to retry. This bumps
            // the generation and must keep its polling context/timers intact.
            cubit.startPolling(
              deviceCode: secondDeviceCode,
              verifier: secondVerifier,
              email: secondEmail,
            );
            expect(cubit.state.status, EmailVerificationStatus.polling);
            expect(cubit.state.pendingEmail, secondEmail);

            // Let A's retry delay elapse and its second exchange return a
            // session. A is stale and must not commit, cleanup B, emit failure
            // or success, or sign in with the first session.
            fake.elapse(const Duration(seconds: 3));
            fake.flushMicrotasks();

            expect(firstExchangeCalls, 1);
            expect(cubit.state.status, EmailVerificationStatus.polling);
            expect(cubit.state.pendingEmail, secondEmail);
            expect(cubit.state.errorCode, isNull);
            verifyNever(
              () => mockAuthService.signInWithDivineOAuth(
                any(),
                newlyRegistered: true,
              ),
            );

            // B's scheduled poll should still be alive.
            verify(() => mockOAuth.pollForCode(secondDeviceCode)).called(1);

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );
    });

    group('resendVerification', () {
      test('sends, enters cooldown, then re-enables after 5 minutes', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.resendHeadlessVerification(testDeviceCode),
        ).thenAnswer((_) async => ResendVerificationResult(success: true));

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.resendVerification());
          fake.elapse(const Duration(milliseconds: 100));

          expect(cubit.state.resendStatus, ResendStatus.cooldown);
          expect(cubit.state.resendCooldownSeconds, 300);

          fake.elapse(const Duration(seconds: 1));
          expect(cubit.state.resendCooldownSeconds, 299);

          fake.elapse(const Duration(minutes: 5));
          expect(cubit.state.resendStatus, ResendStatus.idle);
          expect(cubit.state.resendCooldownSeconds, 0);

          verify(
            () => mockOAuth.resendHeadlessVerification(testDeviceCode),
          ).called(1);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('is ignored while already on cooldown', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.resendHeadlessVerification(testDeviceCode),
        ).thenAnswer((_) async => ResendVerificationResult(success: true));

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.resendVerification());
          fake.elapse(const Duration(milliseconds: 100));
          unawaited(cubit.resendVerification());
          fake.elapse(const Duration(milliseconds: 100));

          verify(
            () => mockOAuth.resendHeadlessVerification(testDeviceCode),
          ).called(1);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('a declined result surfaces retryable failure', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.resendHeadlessVerification(testDeviceCode),
        ).thenAnswer(
          (_) async => ResendVerificationResult.failure(
            ResendVerificationError.declined,
          ),
        );

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.resendVerification());
          fake.elapse(const Duration(milliseconds: 100));

          expect(cubit.state.resendStatus, ResendStatus.failure);
          expect(cubit.state.resendCooldownSeconds, 0);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('an unavailable endpoint surfaces the non-retryable status', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.resendHeadlessVerification(testDeviceCode),
        ).thenAnswer(
          (_) async => ResendVerificationResult.failure(
            ResendVerificationError.unavailable,
          ),
        );

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.resendVerification());
          fake.elapse(const Duration(milliseconds: 100));

          expect(cubit.state.resendStatus, ResendStatus.unavailable);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('an expired registration surfaces the expired status', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.resendHeadlessVerification(testDeviceCode),
        ).thenAnswer(
          (_) async =>
              ResendVerificationResult.failure(ResendVerificationError.expired),
        );

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.resendVerification());
          fake.elapse(const Duration(milliseconds: 100));

          expect(cubit.state.resendStatus, ResendStatus.expired);
          expect(cubit.state.resendCooldownSeconds, 0);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('a thrown error surfaces retryable failure', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.resendHeadlessVerification(testDeviceCode),
        ).thenThrow(Exception('network down'));

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.resendVerification());
          fake.elapse(const Duration(milliseconds: 100));

          expect(cubit.state.resendStatus, ResendStatus.failure);
          expect(cubit.state.resendCooldownSeconds, 0);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('startPolling cancels an active resend cooldown timer', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.resendHeadlessVerification(testDeviceCode),
        ).thenAnswer((_) async => ResendVerificationResult(success: true));

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          unawaited(cubit.resendVerification());
          fake.elapse(const Duration(milliseconds: 100));
          expect(cubit.state.resendStatus, ResendStatus.cooldown);
          expect(cubit.state.resendCooldownSeconds, 300);

          // Re-init polling (e.g. re-arm after timeout, or a fresh
          // registration). The cooldown timer must be cancelled so it cannot
          // keep ticking onto the reset state.
          cubit.startPolling(
            deviceCode: testDeviceCode,
            verifier: testVerifier,
            email: testEmail,
          );
          expect(cubit.state.resendStatus, ResendStatus.idle);
          expect(cubit.state.resendCooldownSeconds, 0);

          // An orphaned cooldown timer would fire here and mutate the state.
          fake.elapse(const Duration(seconds: 3));
          expect(cubit.state.resendStatus, ResendStatus.idle);
          expect(
            cubit.state.resendCooldownSeconds,
            0,
            reason: 'orphaned resend timer must be cancelled on re-init',
          );

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test(
        'delayed resend completion after a new attempt does not start cooldown',
        () {
          const secondDeviceCode = 'second-device-code-def456';
          const secondVerifier = 'second-verifier-uvw123';
          const secondEmail = 'second@example.com';

          late Completer<void> reply;

          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(() => mockAuthService.isRegistered).thenReturn(false);
          when(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());
          when(
            () => mockOAuth.pollForCode(secondDeviceCode),
          ).thenAnswer((_) async => PollResult.pending());
          when(
            () => mockOAuth.resendHeadlessVerification(testDeviceCode),
          ).thenAnswer((_) async {
            await reply.future;
            return ResendVerificationResult(success: true);
          });

          fakeAsync((fake) {
            reply = Completer<void>();
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            unawaited(cubit.resendVerification());
            fake.elapse(const Duration(milliseconds: 100));
            expect(cubit.state.resendStatus, ResendStatus.sending);

            cubit.startPolling(
              deviceCode: secondDeviceCode,
              verifier: secondVerifier,
              email: secondEmail,
            );

            reply.complete();

            fake.flushMicrotasks();

            fake.elapse(const Duration(seconds: 6));
            fake.flushMicrotasks();

            expect(cubit.state.status, EmailVerificationStatus.polling);
            expect(cubit.state.pendingEmail, secondEmail);
            expect(cubit.state.resendStatus, ResendStatus.idle);
            expect(cubit.state.resendCooldownSeconds, 0);
            verify(
              () => mockOAuth.resendHeadlessVerification(testDeviceCode),
            ).called(1);

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );
    });

    group('resumePollingAfterTimeout', () {
      const lateCode = 'late-poll-code';

      test('re-arms polling and completes after a late link click', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockAuthService.isAnonymous).thenReturn(false);
        // Pending the whole 15-min window, so the cubit times out.
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.exchangeCode(
            code: lateCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer(
          (_) async => const TokenResponse(bunkerUrl: 'wss://relay.test'),
        );
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async {});

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          fake.elapse(const Duration(minutes: 16));
          expect(cubit.state.status, EmailVerificationStatus.pollingTimedOut);

          // The late link click has now marked the email verified server-side,
          // so the re-armed poll returns a code.
          when(
            () => mockOAuth.pollForCode(testDeviceCode),
          ).thenAnswer((_) async => PollResult.complete(lateCode));

          cubit.resumePollingAfterTimeout();
          fake.elapse(const Duration(seconds: 4));

          expect(cubit.state.status, EmailVerificationStatus.success);
          verify(
            () => mockOAuth.exchangeCode(
              code: lateCode,
              verifier: testVerifier,
              persistSession: false,
            ),
          ).called(1);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('no-ops when not timed out', () async {
        final cubit = buildCubit();

        cubit.resumePollingAfterTimeout();

        expect(cubit.state.status, EmailVerificationStatus.initial);
        verifyNever(() => mockOAuth.pollForCode(any()));

        await cubit.close();
      });
    });

    group('poll timeout keeps PIN entry available', () {
      test(
        'an in-flight poll that resumes after timeout does not reschedule',
        () {
          late Completer<void> reply;

          when(() => mockAuthService.isAuthenticated).thenReturn(false);
          when(() => mockAuthService.isRegistered).thenReturn(false);

          // Hold the poll across the 15-minute timeout, release it, then
          // advance the fake clock to catch an incorrectly re-armed poll.
          var pollCalls = 0;
          when(() => mockOAuth.pollForCode(testDeviceCode)).thenAnswer((
            _,
          ) async {
            pollCalls++;
            await reply.future;
            return PollResult.pending();
          });

          fakeAsync((fake) {
            reply = Completer<void>();
            final cubit = buildCubit()
              ..startPolling(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
              );

            // First poll fires at +3s and remains held.
            fake.elapse(const Duration(seconds: 4));
            expect(pollCalls, 1);

            // The 15-minute timeout fires while the poll is still in flight.
            fake.elapse(const Duration(minutes: 15));
            expect(cubit.state.status, EmailVerificationStatus.pollingTimedOut);

            // Release the in-flight poll, then advance time. It must NOT
            // re-arm the poll loop — _onTimeout retains the pending device code
            // for PIN entry, but the poll loop is over. Without the guard, the
            // resumed poll reschedules and pollCalls climbs.
            reply.complete();
            fake.flushMicrotasks();
            fake.elapse(const Duration(minutes: 10));

            expect(
              pollCalls,
              1,
              reason: 'a poll resuming after timeout must not reschedule',
            );
            expect(cubit.state.status, EmailVerificationStatus.pollingTimedOut);

            unawaited(cubit.close());
            fake.flushMicrotasks();
          });
        },
      );

      test('timeout transitions to pollingTimedOut, not failure', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          fake.elapse(const Duration(minutes: 16));

          expect(cubit.state.status, EmailVerificationStatus.pollingTimedOut);
          expect(cubit.state.pendingEmail, testEmail);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('PIN can still be submitted after the poll timeout', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockAuthService.isAnonymous).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.verifyPin(deviceCode: testDeviceCode, pin: '123456'),
        ).thenAnswer((_) async => VerifyPinResult.success('late-code'));
        when(
          () => mockOAuth.exchangeCode(
            code: 'late-code',
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer(
          (_) async => const TokenResponse(bunkerUrl: 'wss://relay.test'),
        );
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async {});

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          fake.elapse(const Duration(minutes: 16));
          expect(cubit.state.status, EmailVerificationStatus.pollingTimedOut);

          unawaited(cubit.submitPin('123456'));
          fake.elapse(const Duration(seconds: 2));

          expect(cubit.state.status, EmailVerificationStatus.success);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('timeout does not clobber an in-flight claimed completion', () {
        late Completer<void> reply;

        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(() => mockAuthService.isAnonymous).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.complete('race-code'));
        // Exchange hangs past the 15-minute timeout, so the completion is
        // claimed (set synchronously in _exchangeCodeAndLogin) but unfinished
        // when _onTimeout fires.
        when(
          () => mockOAuth.exchangeCode(
            code: 'race-code',
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer((_) async {
          await reply.future;
          return const TokenResponse(bunkerUrl: 'wss://relay.test');
        });
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async {});

        fakeAsync((fake) {
          reply = Completer<void>();
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          // First poll at +3s returns complete and claims the exchange.
          fake.elapse(const Duration(seconds: 4));

          // The 15-minute timeout fires while the exchange is still in flight.
          fake.elapse(const Duration(minutes: 15));
          expect(
            cubit.state.status,
            isNot(EmailVerificationStatus.pollingTimedOut),
            reason: 'a claimed completion must not be clobbered by the timeout',
          );

          // Let the exchange finish — success lands.
          reply.complete();
          fake.flushMicrotasks();
          fake.elapse(const Duration(minutes: 6));
          expect(cubit.state.status, EmailVerificationStatus.success);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('in-flight recoverable poll error after timeout keeps PIN entry '
          'available', () {
        late Completer<void> reply;

        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);

        // The poll hangs past the 15-minute timeout, then resolves with a
        // non-transient but recoverable/unknown failure.
        when(() => mockOAuth.pollForCode(testDeviceCode)).thenAnswer((_) async {
          await reply.future;
          // No explicit failure -> defaults to the non-transient
          // KeycastAuthFailure.unknown (a recoverable/unknown poll error).
          return PollResult.error('server error');
        });

        fakeAsync((fake) {
          reply = Completer<void>();
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          fake.elapse(const Duration(seconds: 4)); // poll in flight
          fake.elapse(const Duration(minutes: 15)); // timeout fires
          expect(cubit.state.status, EmailVerificationStatus.pollingTimedOut);

          // The in-flight poll resolves with a recoverable error after the
          // window elapsed. It must NOT tear down the preserved PIN path.
          reply.complete();
          fake.flushMicrotasks();
          fake.elapse(const Duration(minutes: 10));

          expect(
            cubit.state.status,
            EmailVerificationStatus.pollingTimedOut,
            reason:
                'a recoverable poll error after timeout must keep PIN entry '
                'usable, not drop to terminal failure',
          );
          expect(cubit.state.pendingEmail, testEmail);

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('in-flight expired poll error after timeout still terminates', () {
        late Completer<void> reply;

        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);

        when(() => mockOAuth.pollForCode(testDeviceCode)).thenAnswer((_) async {
          await reply.future;
          return PollResult.error(
            'expired',
            failure: KeycastAuthFailure.expiredVerification,
          );
        });

        fakeAsync((fake) {
          reply = Completer<void>();
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          fake.elapse(const Duration(seconds: 4));
          fake.elapse(const Duration(minutes: 15));
          expect(cubit.state.status, EmailVerificationStatus.pollingTimedOut);

          reply.complete();

          fake.flushMicrotasks();

          fake.elapse(const Duration(minutes: 10));

          expect(
            cubit.state.status,
            EmailVerificationStatus.failure,
            reason:
                'a genuinely-expired device code must still terminate even '
                'after the poll window elapsed',
          );
          expect(
            cubit.state.errorCode,
            EmailVerificationError.verificationLinkExpired,
          );

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });

      test('timeout cancels an active resend cooldown timer', () {
        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.isRegistered).thenReturn(false);
        when(
          () => mockOAuth.pollForCode(testDeviceCode),
        ).thenAnswer((_) async => PollResult.pending());
        when(
          () => mockOAuth.resendHeadlessVerification(testDeviceCode),
        ).thenAnswer((_) async => ResendVerificationResult(success: true));

        fakeAsync((fake) {
          final cubit = buildCubit()
            ..startPolling(
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
            );

          // Resend late (minute 12) so the 5-minute cooldown is still active
          // when the 15-minute timeout fires.
          fake.elapse(const Duration(minutes: 12));
          unawaited(cubit.resendVerification());
          fake.elapse(const Duration(milliseconds: 100));
          expect(cubit.state.resendStatus, ResendStatus.cooldown);
          expect(cubit.state.resendCooldownSeconds, 300);

          // Timeout fires ~3 min into the cooldown.
          fake.elapse(const Duration(minutes: 3));
          expect(cubit.state.status, EmailVerificationStatus.pollingTimedOut);
          expect(cubit.state.resendStatus, ResendStatus.idle);
          expect(cubit.state.resendCooldownSeconds, 0);

          // An orphaned cooldown tick would revive resendCooldownSeconds onto
          // the timed-out state here.
          fake.elapse(const Duration(seconds: 3));
          expect(cubit.state.resendStatus, ResendStatus.idle);
          expect(
            cubit.state.resendCooldownSeconds,
            0,
            reason: 'resend timer must be cancelled on timeout',
          );

          unawaited(cubit.close());
          fake.flushMicrotasks();
        });
      });
    });
  });

  group('EmailVerificationState', () {
    test('creates with default values', () {
      const state = EmailVerificationState();

      expect(state.status, EmailVerificationStatus.initial);
      expect(state.isPolling, isFalse);
      expect(state.pendingEmail, isNull);
      expect(state.errorCode, isNull);
    });

    test('creates with custom values', () {
      const state = EmailVerificationState(
        status: EmailVerificationStatus.polling,
        pendingEmail: 'test@example.com',
        errorCode: EmailVerificationError.timeout,
      );

      expect(state.status, EmailVerificationStatus.polling);
      expect(state.isPolling, isTrue);
      expect(state.pendingEmail, 'test@example.com');
      expect(state.errorCode, EmailVerificationError.timeout);
    });

    test('isPolling returns true only when status is polling', () {
      expect(const EmailVerificationState().isPolling, isFalse);
      expect(
        const EmailVerificationState(
          status: EmailVerificationStatus.polling,
        ).isPolling,
        isTrue,
      );
      expect(
        const EmailVerificationState(
          status: EmailVerificationStatus.success,
        ).isPolling,
        isFalse,
      );
      expect(
        const EmailVerificationState(
          status: EmailVerificationStatus.failure,
        ).isPolling,
        isFalse,
      );
    });

    test('copyWith creates new state with updated values', () {
      const original = EmailVerificationState(
        status: EmailVerificationStatus.polling,
        pendingEmail: 'original@example.com',
      );

      final updated = original.copyWith(
        status: EmailVerificationStatus.success,
      );

      expect(updated.status, EmailVerificationStatus.success);
      expect(updated.pendingEmail, 'original@example.com');
      expect(updated.errorCode, isNull);
    });

    test('copyWith preserves errorCode when the argument is omitted', () {
      const original = EmailVerificationState(
        status: EmailVerificationStatus.failure,
        errorCode: EmailVerificationError.timeout,
      );

      final updated = original.copyWith(
        status: EmailVerificationStatus.polling,
      );

      expect(updated.status, EmailVerificationStatus.polling);
      expect(updated.errorCode, EmailVerificationError.timeout);
    });

    test('copyWith clears errorCode when passed explicit null', () {
      const original = EmailVerificationState(
        status: EmailVerificationStatus.failure,
        errorCode: EmailVerificationError.timeout,
      );

      final updated = original.copyWith(errorCode: null);

      expect(updated.errorCode, isNull);
    });

    test('copyWith preserves pinErrorCode when an unrelated field changes', () {
      const original = EmailVerificationState(
        status: EmailVerificationStatus.pollingTimedOut,
        pinStatus: PinSubmissionStatus.failure,
        pinErrorCode: EmailVerificationError.pinInvalid,
      );

      final updated = original.copyWith(resendCooldownSeconds: 42);

      expect(updated.resendCooldownSeconds, 42);
      expect(updated.pinErrorCode, EmailVerificationError.pinInvalid);
    });

    test('copyWith clears pinErrorCode when passed explicit null', () {
      const original = EmailVerificationState(
        status: EmailVerificationStatus.pollingTimedOut,
        pinStatus: PinSubmissionStatus.failure,
        pinErrorCode: EmailVerificationError.pinInvalid,
      );

      final updated = original.copyWith(pinErrorCode: null);

      expect(updated.pinErrorCode, isNull);
    });

    group('equality', () {
      test('states with same values are equal', () {
        expect(
          const EmailVerificationState(),
          equals(const EmailVerificationState()),
        );

        expect(
          const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'test@example.com',
          ),
          equals(
            const EmailVerificationState(
              status: EmailVerificationStatus.polling,
              pendingEmail: 'test@example.com',
            ),
          ),
        );
      });

      test('states with different values are not equal', () {
        expect(
          const EmailVerificationState(status: EmailVerificationStatus.polling),
          isNot(equals(const EmailVerificationState())),
        );

        expect(
          const EmailVerificationState(pendingEmail: 'a@example.com'),
          isNot(
            equals(const EmailVerificationState(pendingEmail: 'b@example.com')),
          ),
        );
      });
    });
  });

  group('EmailVerificationStatus', () {
    test('has all expected values', () {
      expect(EmailVerificationStatus.values, hasLength(5));
      expect(
        EmailVerificationStatus.values,
        containsAll([
          EmailVerificationStatus.initial,
          EmailVerificationStatus.polling,
          EmailVerificationStatus.pollingTimedOut,
          EmailVerificationStatus.success,
          EmailVerificationStatus.failure,
        ]),
      );
    });
  });
}
