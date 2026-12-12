// ABOUTME: Tests for DivineAuthCubit
// ABOUTME: Verifies form state, validation, sign-in, sign-up, and error handling

import 'dart:async';
import 'dart:convert';

import 'package:analytics/analytics.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/divine_auth/divine_auth_cubit.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:openvine/repositories/email_confirmation_repository.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/utils/validators.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/test_pubkeys.dart';

class _MockKeycastOAuth extends Mock implements KeycastOAuth {}

class _MockAuthService extends Mock implements AuthService {}

class _MockEmailConfirmationRepository extends Mock
    implements EmailConfirmationRepository {}

class _MockPendingVerificationService extends Mock
    implements PendingVerificationService {}

class _MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

class _FakeKeycastSession extends Fake implements KeycastSession {}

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

/// Captures errors routed through [Bloc.observer] so a test can assert that a
/// flow reported none.
class _RecordingBlocObserver extends BlocObserver {
  _RecordingBlocObserver(this.errors);

  final List<Object> errors;

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(const EmailConfirmation.unknown());
    registerFallbackValue(_FakeKeycastSession());
    registerFallbackValue(
      const OAuthConfig(
        serverUrl: 'https://login.divine.video',
        clientId: 'client-id',
        redirectUri: 'divine://auth',
      ),
    );
  });

  group(DivineAuthCubit, () {
    late _MockKeycastOAuth mockOAuth;
    late _MockAuthService mockAuthService;
    late _MockPendingVerificationService mockPendingVerification;

    const testEmail = 'test@example.com';
    const testPassword = 'password123';
    const testVerifier = 'test-verifier-xyz789';
    const testDeviceCode = 'test-device-code-abc123';
    const testCode = 'auth-code-456';

    setUp(() async {
      await LogCaptureService().clearAllLogs();
      mockOAuth = _MockKeycastOAuth();
      mockAuthService = _MockAuthService();
      when(() => mockAuthService.isAuthenticated).thenReturn(true);
      mockPendingVerification = _MockPendingVerificationService();
      when(() => mockOAuth.config).thenReturn(
        const OAuthConfig(
          serverUrl: 'https://login.divine.video',
          clientId: 'client-id',
          redirectUri: 'divine://auth',
        ),
      );
    });

    DivineAuthCubit buildCubit({
      String? appVersion,
      KeycastOAuth? oauthClient,
      EmailConfirmationRepository? emailConfirmationRepository,
      SharedPreferences? sharedPreferences,
      PendingVerificationService? pendingVerificationService,
      AuthAnalyticsTracker analyticsTracker = const AuthAnalyticsTracker.noop(),
    }) {
      return DivineAuthCubit(
        oauthClient: oauthClient ?? mockOAuth,
        authService: mockAuthService,
        pendingVerificationService:
            pendingVerificationService ?? mockPendingVerification,
        emailConfirmationRepository: emailConfirmationRepository,
        sharedPreferences: sharedPreferences,
        appVersion: appVersion,
        validationMessages: AuthValidationMessages.englishDefaults,
        analyticsTracker: analyticsTracker,
      );
    }

    group('initial state', () {
      test('is $DivineAuthInitial', () async {
        final cubit = buildCubit();
        expect(cubit.state, isA<DivineAuthInitial>());
        await cubit.close();
      });
    });

    group('initialize', () {
      blocTest<DivineAuthCubit, DivineAuthState>(
        'emits $DivineAuthFormState in sign-up mode by default',
        build: buildCubit,
        act: (cubit) => cubit.initialize(),
        expect: () => [const DivineAuthFormState()],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'emits $DivineAuthFormState in sign-in mode when isSignIn is true',
        build: buildCubit,
        act: (cubit) => cubit.initialize(isSignIn: true),
        expect: () => [const DivineAuthFormState(isSignIn: true)],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'emits $DivineAuthFormState with initial email when provided',
        build: buildCubit,
        act: (cubit) =>
            cubit.initialize(initialEmail: testEmail, isSignIn: true),
        expect: () => [
          const DivineAuthFormState(email: testEmail, isSignIn: true),
        ],
      );
    });

    group('updateEmail', () {
      blocTest<DivineAuthCubit, DivineAuthState>(
        'updates email and clears email and general errors',
        build: buildCubit,
        seed: () => const DivineAuthFormState(
          emailError: 'old error',
          generalError: 'old general error',
        ),
        act: (cubit) => cubit.updateEmail(testEmail),
        expect: () => [const DivineAuthFormState(email: testEmail)],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'does nothing when state is not $DivineAuthFormState',
        build: buildCubit,
        act: (cubit) => cubit.updateEmail(testEmail),
        expect: () => <DivineAuthState>[],
      );
    });

    group('updatePassword', () {
      blocTest<DivineAuthCubit, DivineAuthState>(
        'updates password and clears password and general errors',
        build: buildCubit,
        seed: () => const DivineAuthFormState(
          passwordError: 'old error',
          generalError: 'old general error',
        ),
        act: (cubit) => cubit.updatePassword(testPassword),
        expect: () => [const DivineAuthFormState(password: testPassword)],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'does nothing when state is not $DivineAuthFormState',
        build: buildCubit,
        act: (cubit) => cubit.updatePassword(testPassword),
        expect: () => <DivineAuthState>[],
      );
    });

    group('togglePasswordVisibility', () {
      blocTest<DivineAuthCubit, DivineAuthState>(
        'toggles obscurePassword from true to false',
        build: buildCubit,
        seed: () => const DivineAuthFormState(),
        act: (cubit) => cubit.togglePasswordVisibility(),
        expect: () => [const DivineAuthFormState(obscurePassword: false)],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'toggles obscurePassword from false to true',
        build: buildCubit,
        seed: () => const DivineAuthFormState(obscurePassword: false),
        act: (cubit) => cubit.togglePasswordVisibility(),
        expect: () => [const DivineAuthFormState()],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'does nothing when state is not $DivineAuthFormState',
        build: buildCubit,
        act: (cubit) => cubit.togglePasswordVisibility(),
        expect: () => <DivineAuthState>[],
      );
    });

    group('updateMarketingConsent', () {
      blocTest<DivineAuthCubit, DivineAuthState>(
        'sets marketingConsent when the user opts in',
        build: buildCubit,
        seed: () => const DivineAuthFormState(),
        act: (cubit) => cubit.updateMarketingConsent(true),
        expect: () => [const DivineAuthFormState(marketingConsent: true)],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'does nothing when state is not $DivineAuthFormState',
        build: buildCubit,
        act: (cubit) => cubit.updateMarketingConsent(true),
        expect: () => <DivineAuthState>[],
      );
    });

    group('submit', () {
      group('validation', () {
        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits email error when email is empty',
          build: buildCubit,
          seed: () => const DivineAuthFormState(password: testPassword),
          act: (cubit) => cubit.submit(),
          expect: () => [
            isA<DivineAuthFormState>().having(
              (s) => s.emailError,
              'emailError',
              isNotNull,
            ),
          ],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits email error when email is invalid',
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: 'not-an-email',
            password: testPassword,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            isA<DivineAuthFormState>().having(
              (s) => s.emailError,
              'emailError',
              isNotNull,
            ),
          ],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits password error when password is empty',
          build: buildCubit,
          seed: () => const DivineAuthFormState(email: testEmail),
          act: (cubit) => cubit.submit(),
          expect: () => [
            isA<DivineAuthFormState>().having(
              (s) => s.passwordError,
              'passwordError',
              isNotNull,
            ),
          ],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits password error when password is too short',
          build: buildCubit,
          seed: () =>
              const DivineAuthFormState(email: testEmail, password: 'short'),
          act: (cubit) => cubit.submit(),
          expect: () => [
            isA<DivineAuthFormState>().having(
              (s) => s.passwordError,
              'passwordError',
              isNotNull,
            ),
          ],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits both errors when email and password are empty',
          build: buildCubit,
          seed: () => const DivineAuthFormState(),
          act: (cubit) => cubit.submit(),
          expect: () => [
            isA<DivineAuthFormState>()
                .having((s) => s.emailError, 'emailError', isNotNull)
                .having((s) => s.passwordError, 'passwordError', isNotNull),
          ],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'does nothing when state is not $DivineAuthFormState',
          build: buildCubit,
          act: (cubit) => cubit.submit(),
          expect: () => <DivineAuthState>[],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'does nothing when already submitting',
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSubmitting: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => <DivineAuthState>[],
        );
      });

      group('sign in', () {
        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits submitting then $DivineAuthSuccess on successful sign in',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult(success: true, code: testCode),
                testVerifier,
              ),
            );
            when(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: false,
              ),
            ).thenAnswer(
              (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
            );
            when(
              () => mockAuthService.signInWithDivineOAuth(any()),
            ).thenAnswer((_) async {});
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              isSubmitting: true,
            ),
            isA<DivineAuthSuccess>(),
          ],
          verify: (_) {
            verify(
              () => mockOAuth.headlessLogin(
                email: testEmail,
                password: testPassword,
                scope: 'policy:full',
                instantAccess: true,
              ),
            ).called(1);
            verify(
              () => mockOAuth.exchangeCode(
                code: testCode,
                verifier: testVerifier,
                persistSession: false,
              ),
            ).called(1);
            verify(
              () => mockAuthService.signInWithDivineOAuth(any()),
            ).called(1);
          },
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'normalizes email before sign in',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult(success: true, code: testCode),
                testVerifier,
              ),
            );
            when(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: false,
              ),
            ).thenAnswer(
              (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
            );
            when(
              () => mockAuthService.signInWithDivineOAuth(any()),
            ).thenAnswer((_) async {});
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: ' Test@Example.com ',
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          verify: (_) {
            verify(
              () => mockOAuth.headlessLogin(
                email: testEmail,
                password: testPassword,
                scope: 'policy:full',
                instantAccess: true,
              ),
            ).called(1);
          },
        );

        test(
          'closing mid-sign-in reports no error to the bloc observer',
          () async {
            // Same close-mid-flight race as skipWithAnonymousAccount: the
            // sign-in flips AuthService to `authenticated` before returning,
            // which reroutes off the auth screen and closes this cubit while
            // the await is still in flight.
            //
            // Assert via the observer, not on completion: emit-after-close is
            // swallowed by the generic catch, so `completes` alone stays green
            // even with the guard removed.
            final signedIn = Completer<void>();
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult(success: true, code: testCode),
                testVerifier,
              ),
            );
            when(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: false,
              ),
            ).thenAnswer(
              (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
            );
            when(
              () => mockAuthService.signInWithDivineOAuth(any()),
            ).thenAnswer((_) => signedIn.future);

            final observed = <Object>[];
            final previousObserver = Bloc.observer;
            Bloc.observer = _RecordingBlocObserver(observed);
            addTearDown(() => Bloc.observer = previousObserver);

            final cubit = buildCubit()
              ..initialize(isSignIn: true)
              ..updateEmail(testEmail)
              ..updatePassword(testPassword);

            final submit = cubit.submit();
            await cubit.close();
            signedIn.complete();

            await expectLater(submit, completes);
            expect(observed, isEmpty);
          },
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits invalidCredentials reason on a keycast 401 '
          '(INVALID_CREDENTIALS), no error string in state',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult(
                  success: false,
                  errorCode: 'INVALID_CREDENTIALS',
                  errorDescription: 'Invalid email or password',
                ),
                testVerifier,
              ),
            );
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              isSubmitting: true,
            ),
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              signInFailureReason: SignInFailureReason.invalidCredentials,
            ),
          ],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits emailNotVerified reason on a keycast 403',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult(
                  success: false,
                  errorCode: 'EMAIL_NOT_VERIFIED',
                  errorDescription:
                      'Please verify your email address before signing in',
                ),
                testVerifier,
              ),
            );
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              isSubmitting: true,
            ),
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              signInFailureReason: SignInFailureReason.emailNotVerified,
            ),
          ],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits rateLimited reason on a keycast 429',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult(
                  success: false,
                  errorCode: 'TOO_MANY_ATTEMPTS',
                  errorDescription: 'Too many sign-in attempts',
                ),
                testVerifier,
              ),
            );
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              isSubmitting: true,
            ),
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              signInFailureReason: SignInFailureReason.rateLimited,
            ),
          ],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits network reason and logs description on transport failure',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult.error(
                  'Network error: ClientException: XMLHttpRequest error.',
                  code: 'network_error',
                ),
                testVerifier,
              ),
            );
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              isSubmitting: true,
            ),
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              signInFailureReason: SignInFailureReason.network,
            ),
          ],
          verify: (_) {
            final logMessage = LogCaptureService()
                .getRecentLogs()
                .map((entry) => entry.message)
                .lastWhere((message) => message.startsWith('Sign in failed:'));

            expect(logMessage, contains('code=network_error'));
            expect(logMessage, contains('reason=SignInFailureReason.network'));
            expect(
              logMessage,
              contains('ClientException: XMLHttpRequest error.'),
            );
          },
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits unknown reason when login returns success but no code',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (HeadlessLoginResult(success: true), testVerifier),
            );
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              isSubmitting: true,
            ),
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              signInFailureReason: SignInFailureReason.unknown,
            ),
          ],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'keeps sign-in form retryable when account cleanup is refused',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult(success: true, code: testCode),
                testVerifier,
              ),
            );
            when(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: false,
              ),
            ).thenAnswer(
              (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
            );
            when(() => mockAuthService.signInWithDivineOAuth(any())).thenThrow(
              const UserDataCleanupException('Could not clear account cache'),
            );
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              isSubmitting: true,
            ),
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              signInFailureReason: SignInFailureReason.accountCleanupFailed,
            ),
          ],
          errors: () => [isA<UserDataCleanupException>()],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits general error when code exchange throws $OAuthException',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult(success: true, code: testCode),
                testVerifier,
              ),
            );
            when(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: false,
              ),
            ).thenThrow(OAuthException('Token exchange failed'));
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              isSubmitting: true,
            ),
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              generalError: 'Token exchange failed',
            ),
          ],
          errors: () => [isA<OAuthException>()],
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits generic error when code exchange throws unexpected exception',
          setUp: () {
            when(
              () => mockOAuth.headlessLogin(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessLoginResult(success: true, code: testCode),
                testVerifier,
              ),
            );
            when(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: false,
              ),
            ).thenThrow(Exception('network timeout'));
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSignIn: true,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              isSubmitting: true,
            ),
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSignIn: true,
              generalError: 'Failed to complete authentication',
            ),
          ],
          errors: () => [isA<Exception>()],
        );
      });

      group('confirmation status', () {
        late _MockEmailConfirmationRepository confirmations;
        const pubkey =
            'a3c1e0b6f7d2948e5c1b0a9f8e7d6c5b4a3928170f6e5d4c3b2a19087f6e5d4c';

        setUp(() {
          confirmations = _MockEmailConfirmationRepository();
          when(
            () => confirmations.remember(any(), any()),
          ).thenAnswer((_) async {});
          when(
            () => mockOAuth.exchangeCode(
              code: any(named: 'code'),
              verifier: any(named: 'verifier'),
              persistSession: false,
            ),
          ).thenAnswer(
            (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
          );
          when(
            () => mockAuthService.signInWithDivineOAuth(any()),
          ).thenAnswer((_) async {});
        });

        void stubSuccessfulUnconfirmedSignIn() {
          when(
            () => mockOAuth.headlessLogin(
              email: any(named: 'email'),
              password: any(named: 'password'),
              scope: any(named: 'scope'),
              instantAccess: any(named: 'instantAccess'),
            ),
          ).thenAnswer(
            (_) async => (
              HeadlessLoginResult(
                success: true,
                code: testCode,
                pubkey: pubkey,
                emailVerified: false,
              ),
              testVerifier,
            ),
          );
        }

        test(
          'records an instant sign-up as unconfirmed before signing in',
          () async {
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessRegisterResult(
                  success: true,
                  pubkey: pubkey,
                  verificationRequired: false,
                  code: testCode,
                  email: testEmail,
                ),
                testVerifier,
              ),
            );
            when(
              () => mockAuthService.signInWithDivineOAuth(
                any(),
                newlyRegistered: true,
              ),
            ).thenAnswer((_) async {});
            final cubit = buildCubit(emailConfirmationRepository: confirmations)
              ..initialize()
              ..updateEmail(testEmail)
              ..updatePassword(testPassword);

            await cubit.submit();

            verifyInOrder([
              () => confirmations.remember(
                pubkey,
                const EmailConfirmation.unconfirmed(testEmail),
              ),
              () => mockAuthService.signInWithDivineOAuth(
                any(),
                newlyRegistered: true,
              ),
            ]);
            await cubit.close();
          },
        );

        test('records what sign-in reports about the email', () async {
          stubSuccessfulUnconfirmedSignIn();
          final cubit = buildCubit(emailConfirmationRepository: confirmations)
            ..initialize(isSignIn: true)
            ..updateEmail(testEmail)
            ..updatePassword(testPassword);

          await cubit.submit();

          verify(
            () => mockOAuth.headlessLogin(
              email: testEmail,
              password: testPassword,
              scope: any(named: 'scope'),
              instantAccess: true,
            ),
          ).called(1);
          verifyInOrder([
            () => confirmations.remember(
              pubkey,
              const EmailConfirmation.unconfirmed(testEmail),
            ),
            () => mockAuthService.signInWithDivineOAuth(any()),
          ]);
          await cubit.close();
        });

        for (final isSignIn in [true, false]) {
          test(
            'abandoned ${isSignIn ? 'sign-in' : 'sign-up'} leaves the cache clear',
            () async {
              final requested = Completer<void>();
              final reply = Completer<void>();
              if (isSignIn) {
                when(
                  () => mockOAuth.headlessLogin(
                    email: any(named: 'email'),
                    password: any(named: 'password'),
                    scope: any(named: 'scope'),
                    instantAccess: any(named: 'instantAccess'),
                  ),
                ).thenAnswer((_) async {
                  requested.complete();
                  await reply.future;
                  return (
                    HeadlessLoginResult(
                      success: true,
                      code: testCode,
                      pubkey: pubkey,
                      emailVerified: false,
                    ),
                    testVerifier,
                  );
                });
              } else {
                when(
                  () => mockOAuth.headlessRegister(
                    email: any(named: 'email'),
                    password: any(named: 'password'),
                    scope: any(named: 'scope'),
                    marketingConsent: any(named: 'marketingConsent'),
                    instantAccess: any(named: 'instantAccess'),
                  ),
                ).thenAnswer((_) async {
                  requested.complete();
                  await reply.future;
                  return (
                    HeadlessRegisterResult(
                      success: true,
                      pubkey: pubkey,
                      verificationRequired: false,
                      code: testCode,
                      email: testEmail,
                    ),
                    testVerifier,
                  );
                });
              }

              SharedPreferences.setMockInitialValues({});
              final preferences = await SharedPreferences.getInstance();
              final repository = EmailConfirmationRepository(
                oauthClient: mockOAuth,
                readAccessToken: (_) async => null,
                preferences: preferences,
              );
              await repository.remember(
                pubkey,
                const EmailConfirmation.unconfirmed(testEmail),
              );
              final cubit = buildCubit(emailConfirmationRepository: repository)
                ..initialize(isSignIn: isSignIn)
                ..updateEmail(testEmail)
                ..updatePassword(testPassword);

              final submission = cubit.submit();
              await requested.future;
              await cubit.close();
              await UserDataCleanupService(preferences).clearUserSpecificData(
                userPubkey: pubkey,
                forgetAccount: true,
              );
              expect(
                repository.remembered(pubkey),
                const EmailConfirmation.unknown(),
              );

              reply.complete();
              await submission;
              await preferences.reload();

              expect(
                preferences.containsKey(
                  EmailConfirmationRepository.storageKey(pubkey),
                ),
                isFalse,
              );
              verifyNever(
                () => mockOAuth.exchangeCode(
                  code: any(named: 'code'),
                  verifier: any(named: 'verifier'),
                  persistSession: any(named: 'persistSession'),
                ),
              );
            },
          );
        }

        test(
          'failed token exchange preserves the existing confirmation',
          () async {
            stubSuccessfulUnconfirmedSignIn();
            const original = EmailConfirmation.confirmed(
              'previous@example.com',
            );
            SharedPreferences.setMockInitialValues({});
            final preferences = await SharedPreferences.getInstance();
            final repository = EmailConfirmationRepository(
              oauthClient: mockOAuth,
              readAccessToken: (_) async => null,
              preferences: preferences,
            );
            await repository.remember(pubkey, original);
            when(
              () => mockOAuth.exchangeCode(
                code: testCode,
                verifier: testVerifier,
                persistSession: false,
              ),
            ).thenThrow(OAuthException('Token exchange failed'));
            final cubit = buildCubit(emailConfirmationRepository: repository)
              ..initialize(isSignIn: true)
              ..updateEmail(testEmail)
              ..updatePassword(testPassword);
            addTearDown(cubit.close);

            await cubit.submit();

            await preferences.reload();
            expect(repository.remembered(pubkey), original);
            verifyNever(() => mockAuthService.signInWithDivineOAuth(any()));
          },
        );

        test(
          'does not activate the account after closing during a cache write',
          () async {
            stubSuccessfulUnconfirmedSignIn();
            final writing = Completer<void>();
            final written = Completer<void>();
            when(() => confirmations.remember(any(), any())).thenAnswer((_) {
              writing.complete();
              return written.future;
            });
            final cubit = buildCubit(emailConfirmationRepository: confirmations)
              ..initialize(isSignIn: true)
              ..updateEmail(testEmail)
              ..updatePassword(testPassword);

            final submission = cubit.submit();
            await writing.future;
            await cubit.close();
            written.complete();
            await submission;

            verifyNever(() => mockAuthService.signInWithDivineOAuth(any()));
          },
        );

        test(
          'abandoned instant signup leaves credentials empty after exchange',
          () async {
            final exchanging = Completer<void>();
            final exchanged = Completer<http.Response>();
            final storage = MemoryKeycastStorage();
            final oauth = KeycastOAuth(
              config: mockOAuth.config,
              storage: storage,
              httpClient: MockClient((request) async {
                if (request.url.path == '/api/headless/register') {
                  return http.Response(
                    jsonEncode({
                      'success': true,
                      'pubkey': pubkey,
                      'verification_required': false,
                      'code': testCode,
                    }),
                    201,
                  );
                }
                expect(request.url.path, '/api/oauth/token');
                exchanging.complete();
                return exchanged.future;
              }),
            );
            addTearDown(oauth.close);
            final cubit =
                buildCubit(
                    oauthClient: oauth,
                    emailConfirmationRepository: confirmations,
                  )
                  ..initialize()
                  ..updateEmail(testEmail)
                  ..updatePassword(testPassword);

            final submission = cubit.submit();
            await exchanging.future;
            await cubit.close();
            exchanged.complete(
              http.Response(
                jsonEncode({
                  'bunker_url': 'bunker://test',
                  'access_token': 'test-access-token',
                  'refresh_token': 'test-refresh-token',
                  'authorization_handle': 'test-handle',
                }),
                200,
              ),
            );
            await submission;

            verifyNever(() => mockAuthService.signInWithDivineOAuth(any()));
            expect(await oauth.getSession(), isNull);
            expect(await oauth.getAuthorizationHandle(), isNull);
            expect(await storage.read('keycast_refresh_token'), isNull);
            verifyNever(() => confirmations.remember(any(), any()));
          },
        );

        test('records nothing when the server does not report it', () async {
          when(
            () => mockOAuth.headlessLogin(
              email: any(named: 'email'),
              password: any(named: 'password'),
              scope: any(named: 'scope'),
              instantAccess: any(named: 'instantAccess'),
            ),
          ).thenAnswer(
            (_) async => (
              HeadlessLoginResult(
                success: true,
                code: testCode,
                pubkey: pubkey,
              ),
              testVerifier,
            ),
          );
          final cubit = buildCubit(emailConfirmationRepository: confirmations)
            ..initialize(isSignIn: true)
            ..updateEmail(testEmail)
            ..updatePassword(testPassword);

          await cubit.submit();

          verifyNever(() => confirmations.remember(any(), any()));
          await cubit.close();
        });
      });

      group('sign up', () {
        // Duplicate registrations are not cosmetic: each one mints a separate
        // pending row with its own token, so the first email's link dies and
        // the second registration's pubkey becomes the account. Measured in
        // prod on 2026-08-10 (two registers 2.9s apart for one signup).
        test(
          'a second submit while the first is in flight is dropped',
          () async {
            final registered = Completer<(HeadlessRegisterResult, String)>();
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer((_) => registered.future);
            when(
              () => mockPendingVerification.save(
                deviceCode: any(named: 'deviceCode'),
                verifier: any(named: 'verifier'),
                email: any(named: 'email'),
                isCurrentActivation: any(named: 'isCurrentActivation'),
              ),
            ).thenAnswer(
              (invocation) async => PendingVerification(
                deviceCode: invocation.namedArguments[#deviceCode]! as String,
                verifier: invocation.namedArguments[#verifier]! as String,
                email: invocation.namedArguments[#email]! as String,
                createdAt: DateTime.now(),
                attemptId: 'pending_verification_record_test',
              ),
            );

            final cubit = buildCubit()
              ..initialize()
              ..updateEmail(testEmail)
              ..updatePassword(testPassword);

            final first = cubit.submit();
            // No await between the two: this is the same-frame double tap.
            final second = cubit.submit();

            registered.complete((
              HeadlessRegisterResult(
                success: true,
                pubkey: 'test-pubkey',
                verificationRequired: true,
                deviceCode: testDeviceCode,
                email: testEmail,
              ),
              testVerifier,
            ));
            await Future.wait([first, second]);

            verify(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).called(1);

            await cubit.close();
          },
        );

        test(
          'forwards consent provenance to headlessRegister when opted in',
          () async {
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                appVersion: any(named: 'appVersion'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessRegisterResult(
                  success: true,
                  pubkey: 'test-pubkey',
                  verificationRequired: true,
                  deviceCode: testDeviceCode,
                  email: testEmail,
                ),
                testVerifier,
              ),
            );
            when(
              () => mockPendingVerification.save(
                deviceCode: any(named: 'deviceCode'),
                verifier: any(named: 'verifier'),
                email: any(named: 'email'),
                isCurrentActivation: any(named: 'isCurrentActivation'),
              ),
            ).thenAnswer(
              (invocation) async => PendingVerification(
                deviceCode: invocation.namedArguments[#deviceCode]! as String,
                verifier: invocation.namedArguments[#verifier]! as String,
                email: invocation.namedArguments[#email]! as String,
                createdAt: DateTime.now(),
                attemptId: 'pending_verification_record_test',
              ),
            );

            final cubit = buildCubit(appVersion: '1.2.3')
              ..initialize()
              ..updateEmail(testEmail)
              ..updatePassword(testPassword)
              ..updateMarketingConsent(true);

            await cubit.submit();

            verify(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: true,
                appVersion: '1.2.3',
                instantAccess: any(named: 'instantAccess'),
              ),
            ).called(1);

            await cubit.close();
          },
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'signs in straight away when Keycast grants instant access',
          setUp: () {
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessRegisterResult(
                  success: true,
                  pubkey: 'test-pubkey',
                  verificationRequired: false,
                  code: testCode,
                  email: testEmail,
                ),
                testVerifier,
              ),
            );
            when(
              () => mockOAuth.exchangeCode(
                code: any(named: 'code'),
                verifier: any(named: 'verifier'),
                persistSession: false,
              ),
            ).thenAnswer(
              (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
            );
            when(
              () => mockAuthService.signInWithDivineOAuth(
                any(),
                newlyRegistered: any(named: 'newlyRegistered'),
              ),
            ).thenAnswer((_) async {});
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSubmitting: true,
            ),
            isA<DivineAuthSuccess>(),
          ],
          verify: (_) {
            verify(
              () => mockOAuth.headlessRegister(
                email: testEmail,
                password: testPassword,
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: true,
              ),
            ).called(1);
            verify(
              () => mockOAuth.exchangeCode(
                code: testCode,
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
            verifyNever(
              () => mockPendingVerification.save(
                deviceCode: any(named: 'deviceCode'),
                verifier: any(named: 'verifier'),
                email: any(named: 'email'),
                isCurrentActivation: any(named: 'isCurrentActivation'),
              ),
            );
          },
        );

        test(
          'keeps an instant sign-up enrolled in Classics when the exchange '
          'fails',
          () async {
            const pubkey =
                'a3c1e0b6f7d2948e5c1b0a9f8e7d6c5b4a3928170f6e5d4c3b2a19087f6e5d4c';
            SharedPreferences.setMockInitialValues({});
            final preferences = await SharedPreferences.getInstance();
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessRegisterResult(
                  success: true,
                  pubkey: pubkey,
                  verificationRequired: false,
                  code: testCode,
                  email: testEmail,
                ),
                testVerifier,
              ),
            );
            when(
              () => mockOAuth.exchangeCode(
                code: testCode,
                verifier: testVerifier,
                persistSession: false,
              ),
            ).thenThrow(OAuthException('Token exchange failed'));
            final cubit = buildCubit(sharedPreferences: preferences)
              ..initialize()
              ..updateEmail(testEmail)
              ..updatePassword(testPassword);
            addTearDown(cubit.close);

            await cubit.submit();

            expect(
              ClassicsWarmup.startsInClassics(preferences, pubkey),
              isTrue,
            );
            verifyNever(
              () => mockAuthService.signInWithDivineOAuth(
                any(),
                newlyRegistered: any(named: 'newlyRegistered'),
              ),
            );
          },
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits $DivineAuthEmailVerification when verification is required',
          setUp: () {
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessRegisterResult(
                  success: true,
                  pubkey: 'test-pubkey',
                  verificationRequired: true,
                  deviceCode: testDeviceCode,
                  email: testEmail,
                ),
                testVerifier,
              ),
            );
            when(
              () => mockPendingVerification.save(
                deviceCode: any(named: 'deviceCode'),
                verifier: any(named: 'verifier'),
                email: any(named: 'email'),
                isCurrentActivation: any(named: 'isCurrentActivation'),
              ),
            ).thenAnswer(
              (invocation) async => PendingVerification(
                deviceCode: invocation.namedArguments[#deviceCode]! as String,
                verifier: invocation.namedArguments[#verifier]! as String,
                email: invocation.namedArguments[#email]! as String,
                createdAt: DateTime.now(),
                attemptId: 'pending_verification_record_test',
              ),
            );
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSubmitting: true,
            ),
            const DivineAuthEmailVerification(
              attemptId: 'pending_verification_record_test',
              email: testEmail,
              deviceCode: testDeviceCode,
              verifier: testVerifier,
            ),
          ],
          verify: (_) {
            verify(
              () => mockPendingVerification.save(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
                isCurrentActivation: any(named: 'isCurrentActivation'),
              ),
            ).called(1);
          },
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'normalizes email before sign up and pending verification',
          setUp: () {
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessRegisterResult(
                  success: true,
                  pubkey: 'test-pubkey',
                  verificationRequired: true,
                  deviceCode: testDeviceCode,
                  email: testEmail,
                ),
                testVerifier,
              ),
            );
            when(
              () => mockPendingVerification.save(
                deviceCode: any(named: 'deviceCode'),
                verifier: any(named: 'verifier'),
                email: any(named: 'email'),
                isCurrentActivation: any(named: 'isCurrentActivation'),
              ),
            ).thenAnswer(
              (invocation) async => PendingVerification(
                deviceCode: invocation.namedArguments[#deviceCode]! as String,
                verifier: invocation.namedArguments[#verifier]! as String,
                email: invocation.namedArguments[#email]! as String,
                createdAt: DateTime.now(),
                attemptId: 'pending_verification_record_test',
              ),
            );
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: ' Test@Example.com ',
            password: testPassword,
          ),
          act: (cubit) => cubit.submit(),
          verify: (_) {
            verify(
              () => mockOAuth.headlessRegister(
                email: testEmail,
                password: testPassword,
                scope: 'policy:full',
                marketingConsent: false,
                instantAccess: any(named: 'instantAccess'),
              ),
            ).called(1);
            verify(
              () => mockPendingVerification.save(
                deviceCode: testDeviceCode,
                verifier: testVerifier,
                email: testEmail,
                isCurrentActivation: any(named: 'isCurrentActivation'),
              ),
            ).called(1);
          },
        );

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits general message when registration succeeds '
          'without verification required',
          setUp: () {
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer(
              (_) async => (
                HeadlessRegisterResult(
                  success: true,
                  pubkey: 'test-pubkey',
                  verificationRequired: false,
                ),
                testVerifier,
              ),
            );
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSubmitting: true,
            ),
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              generalError: 'Registration complete. Please check your email.',
            ),
          ],
        );

        group('registration error codes', () {
          blocTest<DivineAuthCubit, DivineAuthState>(
            'maps CONFLICT to localized recovery',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult.error('Email taken', code: 'CONFLICT'),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              isA<DivineAuthFormState>()
                  .having(
                    (s) => s.generalError,
                    'generalError',
                    contains('already registered'),
                  )
                  .having(
                    (s) => s.showLoginOptionsRecovery,
                    'showLoginOptionsRecovery',
                    isTrue,
                  ),
            ],
          );

          blocTest<DivineAuthCubit, DivineAuthState>(
            'maps EMAIL_ALREADY_EXISTS to the same recovery as CONFLICT',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult.error(
                    'Email already registered',
                    code: 'EMAIL_ALREADY_EXISTS',
                  ),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              isA<DivineAuthFormState>()
                  .having(
                    (s) => s.generalError,
                    'generalError',
                    contains('already registered'),
                  )
                  .having(
                    (s) => s.showLoginOptionsRecovery,
                    'showLoginOptionsRecovery',
                    isTrue,
                  ),
            ],
          );

          blocTest<DivineAuthCubit, DivineAuthState>(
            'maps INVALID_EMAIL error code to localized message',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult.error(
                    'Bad email',
                    code: 'INVALID_EMAIL',
                  ),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              isA<DivineAuthFormState>().having(
                (s) => s.generalError,
                'generalError',
                contains('valid email'),
              ),
            ],
          );

          blocTest<DivineAuthCubit, DivineAuthState>(
            'maps rate_limited error code to localized message',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult.error(
                    'Slow down',
                    code: 'rate_limited',
                  ),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              isA<DivineAuthFormState>().having(
                (s) => s.generalError,
                'generalError',
                contains('Too many attempts'),
              ),
            ],
          );

          blocTest<DivineAuthCubit, DivineAuthState>(
            'maps server_error code to localized message',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult.error(
                    'Internal error',
                    code: 'server_error',
                  ),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              isA<DivineAuthFormState>().having(
                (s) => s.generalError,
                'generalError',
                contains('Server error'),
              ),
            ],
          );

          blocTest<DivineAuthCubit, DivineAuthState>(
            'maps connection_error code to localized message',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult.error(
                    'No network',
                    code: 'connection_error',
                  ),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              isA<DivineAuthFormState>().having(
                (s) => s.generalError,
                'generalError',
                contains('check your internet'),
              ),
            ],
          );

          blocTest<DivineAuthCubit, DivineAuthState>(
            'maps network_error code to localized message',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult.error(
                    'No network',
                    code: 'network_error',
                  ),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              isA<DivineAuthFormState>().having(
                (s) => s.generalError,
                'generalError',
                contains('check your internet'),
              ),
            ],
          );

          blocTest<DivineAuthCubit, DivineAuthState>(
            'falls back to server description for unknown error codes',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult(
                    success: false,
                    pubkey: '',
                    verificationRequired: false,
                    errorCode: 'unknown_code_xyz',
                    errorDescription: 'A server-provided description',
                  ),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                generalError: 'A server-provided description',
              ),
            ],
          );

          blocTest<DivineAuthCubit, DivineAuthState>(
            'falls back to generic message when error code and '
            'description are null',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult(
                    success: false,
                    pubkey: '',
                    verificationRequired: false,
                  ),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              isA<DivineAuthFormState>().having(
                (s) => s.generalError,
                'generalError',
                contains('Registration failed'),
              ),
            ],
          );

          blocTest<DivineAuthCubit, DivineAuthState>(
            'uses generic fallback for registration_failed error code',
            setUp: () {
              when(
                () => mockOAuth.headlessRegister(
                  email: any(named: 'email'),
                  password: any(named: 'password'),
                  scope: any(named: 'scope'),
                  marketingConsent: any(named: 'marketingConsent'),
                  instantAccess: any(named: 'instantAccess'),
                ),
              ).thenAnswer(
                (_) async => (
                  HeadlessRegisterResult.error(
                    'Failed',
                    code: 'registration_failed',
                  ),
                  testVerifier,
                ),
              );
            },
            build: buildCubit,
            seed: () => const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
            ),
            act: (cubit) => cubit.submit(),
            expect: () => [
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                isSubmitting: true,
              ),
              const DivineAuthFormState(
                email: testEmail,
                password: testPassword,
                generalError: 'Failed',
              ),
            ],
          );
        });

        blocTest<DivineAuthCubit, DivineAuthState>(
          'emits general error when headlessRegister throws',
          setUp: () {
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenThrow(Exception('network failure'));
          },
          build: buildCubit,
          seed: () => const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
          ),
          act: (cubit) => cubit.submit(),
          expect: () => [
            const DivineAuthFormState(
              email: testEmail,
              password: testPassword,
              isSubmitting: true,
            ),
            isA<DivineAuthFormState>().having(
              (s) => s.generalError,
              'generalError',
              contains('unexpected error'),
            ),
          ],
          errors: () => [isA<Exception>()],
        );

        test(
          'a closed signup cannot retire a newer saved verification',
          () async {
            final originalStore = SharedPreferencesStorePlatform.instance;
            addTearDown(() {
              SharedPreferences.resetStatic();
              SharedPreferencesStorePlatform.instance = originalStore;
            });
            SharedPreferences.setMockInitialValues({});
            final preferences = await SharedPreferences.getInstance();
            final storage = _MockFlutterSecureStorage();
            final records = <String, String>{};
            when(() => storage.read(key: any(named: 'key'))).thenAnswer(
              (call) async => records[call.namedArguments[#key]! as String],
            );
            when(
              () => storage.write(
                key: any(named: 'key'),
                value: any(named: 'value'),
              ),
            ).thenAnswer((call) async {
              records[call.namedArguments[#key]! as String] =
                  call.namedArguments[#value]! as String;
            });
            when(() => storage.delete(key: any(named: 'key'))).thenAnswer(
              (call) async => records.remove(
                call.namedArguments[#key]! as String,
              ),
            );
            final pending = PendingVerificationService(
              storage,
              preferences,
              storageQueue: PendingVerificationStorageQueue(),
            );
            final entered = Completer<void>();
            final registered = Completer<(HeadlessRegisterResult, String)>();
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer((_) {
              entered.complete();
              return registered.future;
            });
            final cubit = buildCubit(pendingVerificationService: pending)
              ..initialize()
              ..updateEmail(testEmail)
              ..updatePassword(testPassword);
            final submitting = cubit.submit();
            await entered.future;
            await cubit.close();
            final newer = (await pending.save(
              deviceCode: 'newer-device',
              verifier: 'newer-verifier',
              email: 'newer@example.com',
            ))!;

            registered.complete((
              HeadlessRegisterResult(
                success: true,
                pubkey: 'test-pubkey',
                verificationRequired: true,
                deviceCode: testDeviceCode,
                email: testEmail,
              ),
              testVerifier,
            ));
            await submitting;

            expect((await pending.load())?.attemptId, newer.attemptId);
            expect((await pending.load())?.deviceCode, 'newer-device');
            expect(records, contains(newer.attemptId));
          },
        );

        test(
          'closing mid-sign-up reports no error to the bloc observer',
          () async {
            // The sign-up path emits DivineAuthEmailVerification after two
            // awaits. Leaving the screen while headlessRegister is in flight
            // closes the cubit, so that emit throws — and submit()'s own
            // recovery emit then throws again with nothing left to catch it.
            final registered = Completer<(HeadlessRegisterResult, String)>();
            when(
              () => mockOAuth.headlessRegister(
                email: any(named: 'email'),
                password: any(named: 'password'),
                scope: any(named: 'scope'),
                marketingConsent: any(named: 'marketingConsent'),
                instantAccess: any(named: 'instantAccess'),
              ),
            ).thenAnswer((_) => registered.future);
            when(
              () => mockPendingVerification.save(
                deviceCode: any(named: 'deviceCode'),
                verifier: any(named: 'verifier'),
                email: any(named: 'email'),
                isCurrentActivation: any(named: 'isCurrentActivation'),
              ),
            ).thenAnswer(
              (invocation) async => PendingVerification(
                deviceCode: invocation.namedArguments[#deviceCode]! as String,
                verifier: invocation.namedArguments[#verifier]! as String,
                email: invocation.namedArguments[#email]! as String,
                createdAt: DateTime.now(),
                attemptId: 'pending_verification_record_test',
              ),
            );

            final observed = <Object>[];
            final previousObserver = Bloc.observer;
            Bloc.observer = _RecordingBlocObserver(observed);
            addTearDown(() => Bloc.observer = previousObserver);

            final cubit = buildCubit()
              ..initialize()
              ..updateEmail(testEmail)
              ..updatePassword(testPassword);

            final submit = cubit.submit();
            await cubit.close();
            registered.complete((
              HeadlessRegisterResult(
                success: true,
                pubkey: 'test-pubkey',
                verificationRequired: true,
                deviceCode: testDeviceCode,
                email: testEmail,
              ),
              testVerifier,
            ));

            await expectLater(submit, completes);
            expect(observed, isEmpty);
          },
        );
      });
    });

    group('sendPasswordResetEmail', () {
      test('returns true when the OAuth client accepts the request', () async {
        final expected = ForgotPasswordResult(success: true);
        when(
          () => mockOAuth.sendPasswordResetEmail(any()),
        ).thenAnswer((_) async => expected);

        final cubit = buildCubit();
        addTearDown(cubit.close);
        final result = await cubit.sendPasswordResetEmail(testEmail);

        expect(result, isTrue);
        verify(() => mockOAuth.sendPasswordResetEmail(testEmail)).called(1);
      });

      test('returns false when the OAuth client rejects the request', () async {
        final expected = ForgotPasswordResult(
          success: false,
          error: 'Not found',
        );
        when(
          () => mockOAuth.sendPasswordResetEmail(any()),
        ).thenAnswer((_) async => expected);

        final cubit = buildCubit();
        addTearDown(cubit.close);
        final result = await cubit.sendPasswordResetEmail(testEmail);

        expect(result, isFalse);
      });

      blocTest<DivineAuthCubit, DivineAuthState>(
        'normalizes email before password reset',
        setUp: () {
          when(
            () => mockOAuth.sendPasswordResetEmail(any()),
          ).thenAnswer((_) async => ForgotPasswordResult(success: true));
        },
        build: buildCubit,
        act: (cubit) => cubit.sendPasswordResetEmail(' Test@Example.com '),
        expect: () => <DivineAuthState>[],
        verify: (_) {
          verify(() => mockOAuth.sendPasswordResetEmail(testEmail)).called(1);
        },
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'handles failed password reset without emitting error state',
        setUp: () {
          when(() => mockOAuth.sendPasswordResetEmail(any())).thenAnswer(
            (_) async =>
                ForgotPasswordResult(success: false, error: 'Not found'),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.sendPasswordResetEmail(testEmail),
        expect: () => <DivineAuthState>[],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'returns failure and reports exceptions without emitting state',
        setUp: () {
          when(
            () => mockOAuth.sendPasswordResetEmail(any()),
          ).thenThrow(Exception('network error'));
        },
        build: buildCubit,
        act: (cubit) async {
          final result = await cubit.sendPasswordResetEmail(testEmail);
          expect(result, isFalse);
        },
        expect: () => <DivineAuthState>[],
        errors: () => [isA<Exception>()],
      );
    });

    group('skipWithAnonymousAccount', () {
      blocTest<DivineAuthCubit, DivineAuthState>(
        'keeps cleanup failure distinct and restores an interactive form',
        setUp: () {
          when(() => mockAuthService.createAnonymousAccount()).thenThrow(
            const UserDataCleanupException('Account cache unavailable'),
          );
        },
        build: buildCubit,
        seed: () => const DivineAuthFormState(),
        act: (cubit) => cubit.skipWithAnonymousAccount(),
        expect: () => [
          const DivineAuthFormState(isSkipping: true),
          const DivineAuthFormState(
            signInFailureReason: SignInFailureReason.accountCleanupFailed,
          ),
        ],
        errors: () => [isA<UserDataCleanupException>()],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'clears a previous cleanup failure before retrying ordinary creation',
        setUp: () {
          when(() => mockAuthService.createAnonymousAccount()).thenThrow(
            Exception('key generation failed'),
          );
        },
        build: buildCubit,
        seed: () => const DivineAuthFormState(
          signInFailureReason: SignInFailureReason.accountCleanupFailed,
        ),
        act: (cubit) => cubit.skipWithAnonymousAccount(),
        expect: () => [
          const DivineAuthFormState(isSkipping: true),
          const DivineAuthFormState(
            generalError: 'Failed to create account. Please try again.',
          ),
        ],
        errors: () => [isA<Exception>()],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'emits isSkipping then $DivineAuthSuccess on success',
        setUp: () {
          when(
            () => mockAuthService.createAnonymousAccount(),
          ).thenAnswer((_) async {});
        },
        build: buildCubit,
        seed: () =>
            const DivineAuthFormState(email: testEmail, password: testPassword),
        act: (cubit) => cubit.skipWithAnonymousAccount(),
        expect: () => [
          const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSkipping: true,
          ),
          isA<DivineAuthSuccess>(),
        ],
        verify: (_) {
          verify(() => mockAuthService.createAnonymousAccount()).called(1);
        },
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'emits isSkipping then generalError on failure',
        setUp: () {
          when(
            () => mockAuthService.createAnonymousAccount(),
          ).thenThrow(Exception('identity creation failed'));
        },
        build: buildCubit,
        seed: () =>
            const DivineAuthFormState(email: testEmail, password: testPassword),
        act: (cubit) => cubit.skipWithAnonymousAccount(),
        expect: () => [
          const DivineAuthFormState(
            email: testEmail,
            password: testPassword,
            isSkipping: true,
          ),
          isA<DivineAuthFormState>()
              .having((s) => s.isSkipping, 'isSkipping', isFalse)
              .having((s) => s.generalError, 'generalError', isNotNull),
        ],
        errors: () => [isA<Exception>()],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'does nothing when state is not $DivineAuthFormState',
        build: buildCubit,
        act: (cubit) => cubit.skipWithAnonymousAccount(),
        expect: () => <DivineAuthState>[],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'does nothing when already skipping',
        build: buildCubit,
        seed: () => const DivineAuthFormState(isSkipping: true),
        act: (cubit) => cubit.skipWithAnonymousAccount(),
        expect: () => <DivineAuthState>[],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'does nothing when already submitting',
        build: buildCubit,
        seed: () => const DivineAuthFormState(isSubmitting: true),
        act: (cubit) => cubit.skipWithAnonymousAccount(),
        expect: () => <DivineAuthState>[],
      );

      test(
        'closing mid-creation reports no error to the bloc observer',
        () async {
          // Account creation flips AuthService to `authenticated` before it
          // returns. The router then leaves the create-account screen, which
          // closes this cubit while the await is still in flight.
          final accountCreated = Completer<void>();
          when(
            () => mockAuthService.createAnonymousAccount(),
          ).thenAnswer((_) => accountCreated.future);

          final observed = <Object>[];
          final previousObserver = Bloc.observer;
          Bloc.observer = _RecordingBlocObserver(observed);
          addTearDown(() => Bloc.observer = previousObserver);

          final cubit = buildCubit();
          cubit.initialize();

          final skip = cubit.skipWithAnonymousAccount();
          await cubit.close();
          accountCreated.complete();
          await skip;

          expect(observed, isEmpty);
        },
      );
    });

    group('returnToForm', () {
      blocTest<DivineAuthCubit, DivineAuthState>(
        'returns to form with email preserved from '
        '$DivineAuthEmailVerification state',
        build: buildCubit,
        seed: () => const DivineAuthEmailVerification(
          email: testEmail,
          deviceCode: testDeviceCode,
          verifier: testVerifier,
        ),
        act: (cubit) => cubit.returnToForm(),
        expect: () => [const DivineAuthFormState(email: testEmail)],
      );

      blocTest<DivineAuthCubit, DivineAuthState>(
        'returns to default form state from non-verification state',
        build: buildCubit,
        seed: () => const DivineAuthSuccess(),
        act: (cubit) => cubit.returnToForm(),
        expect: () => [const DivineAuthFormState()],
      );
    });

    group('$DivineAuthFormState', () {
      test('canSubmit returns true when form is valid and not submitting', () {
        const state = DivineAuthFormState(
          email: testEmail,
          password: testPassword,
        );
        expect(state.canSubmit, isTrue);
      });

      test('canSubmit returns false when email is empty', () {
        const state = DivineAuthFormState(password: testPassword);
        expect(state.canSubmit, isFalse);
      });

      test('canSubmit returns false when password is empty', () {
        const state = DivineAuthFormState(email: testEmail);
        expect(state.canSubmit, isFalse);
      });

      test('canSubmit returns false when there is an email error', () {
        const state = DivineAuthFormState(
          email: testEmail,
          password: testPassword,
          emailError: 'Invalid',
        );
        expect(state.canSubmit, isFalse);
      });

      test('canSubmit returns false when there is a password error', () {
        const state = DivineAuthFormState(
          email: testEmail,
          password: testPassword,
          passwordError: 'Too short',
        );
        expect(state.canSubmit, isFalse);
      });

      test('canSubmit returns false when submitting', () {
        const state = DivineAuthFormState(
          email: testEmail,
          password: testPassword,
          isSubmitting: true,
        );
        expect(state.canSubmit, isFalse);
      });

      test('canSubmit returns false when skipping', () {
        const state = DivineAuthFormState(
          email: testEmail,
          password: testPassword,
          isSkipping: true,
        );
        expect(state.canSubmit, isFalse);
      });

      test('copyWith preserves values when no arguments provided', () {
        const original = DivineAuthFormState(
          email: testEmail,
          password: testPassword,
          isSignIn: true,
          emailError: 'err',
          passwordError: 'perr',
          generalError: 'gerr',
          obscurePassword: false,
          isSubmitting: true,
        );
        final copied = original.copyWith();
        expect(copied, equals(original));
      });

      test('copyWith clears errors when clear flags are set', () {
        const original = DivineAuthFormState(
          email: testEmail,
          emailError: 'err',
          passwordError: 'perr',
          generalError: 'gerr',
        );
        final cleared = original.copyWith(
          clearEmailError: true,
          clearPasswordError: true,
          clearGeneralError: true,
        );
        expect(cleared.emailError, isNull);
        expect(cleared.passwordError, isNull);
        expect(cleared.generalError, isNull);
      });

      test('props contains all fields', () {
        const state = DivineAuthFormState(
          email: testEmail,
          password: testPassword,
          isSignIn: true,
          emailError: 'e',
          passwordError: 'p',
          generalError: 'g',
          signInFailureReason: SignInFailureReason.invalidCredentials,
          obscurePassword: false,
          isSubmitting: true,
          marketingConsent: true,
        );
        expect(state.props, hasLength(15));
      });
    });

    group('$DivineAuthEmailVerification', () {
      test('props contains all fields', () {
        const state = DivineAuthEmailVerification(
          email: testEmail,
          deviceCode: testDeviceCode,
          verifier: testVerifier,
        );
        expect(
          state.props,
          equals([testEmail, testDeviceCode, testVerifier, null]),
        );
      });

      test('two states with same values are equal', () {
        const a = DivineAuthEmailVerification(
          email: testEmail,
          deviceCode: testDeviceCode,
          verifier: testVerifier,
        );
        const b = DivineAuthEmailVerification(
          email: testEmail,
          deviceCode: testDeviceCode,
          verifier: testVerifier,
        );
        expect(a, equals(b));
      });
    });

    group('auth analytics', () {
      test('records failed session activation as an email failure', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => mockOAuth.headlessLogin(
            email: testEmail,
            password: testPassword,
            scope: any(named: 'scope'),
            instantAccess: any(named: 'instantAccess'),
          ),
        ).thenAnswer(
          (_) async => (
            HeadlessLoginResult(success: true, code: testCode),
            testVerifier,
          ),
        );
        when(
          () => mockOAuth.exchangeCode(
            code: testCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer(
          (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
        );
        when(
          () => mockAuthService.signInWithDivineOAuth(any()),
        ).thenAnswer((_) async {});
        when(() => mockAuthService.isAuthenticated).thenReturn(false);

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit
          ..initialize(isSignIn: true)
          ..updateEmail(testEmail)
          ..updatePassword(testPassword);

        await cubit.submit();
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'email', 'flow': 'sign_in'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'email',
              'flow': 'sign_in',
              'outcome': 'failure',
              'failure_reason': 'session_activation_failed',
            },
          },
        ]);
      });

      test('records email sign-in started and failure reason', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => mockOAuth.headlessLogin(
            email: testEmail,
            password: testPassword,
            scope: any(named: 'scope'),
            instantAccess: any(named: 'instantAccess'),
          ),
        ).thenAnswer(
          (_) async => (
            HeadlessLoginResult.error(
              'Network error',
              code: 'network_error',
            ),
            testVerifier,
          ),
        );

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit
          ..initialize(isSignIn: true)
          ..updateEmail(testEmail)
          ..updatePassword(testPassword);

        await cubit.submit();
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'email', 'flow': 'sign_in'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'email',
              'flow': 'sign_in',
              'outcome': 'failure',
              'failure_reason': 'network',
            },
          },
        ]);
      });

      test(
        'records email sign-up started and verification_required',
        () async {
          final sink = _RecordingAnalyticsSink();
          when(
            () => mockOAuth.headlessRegister(
              email: testEmail,
              password: testPassword,
              scope: any(named: 'scope'),
              marketingConsent: any(named: 'marketingConsent'),
              appVersion: any(named: 'appVersion'),
              instantAccess: any(named: 'instantAccess'),
            ),
          ).thenAnswer(
            (_) async => (
              HeadlessRegisterResult(
                success: true,
                pubkey: '',
                deviceCode: testDeviceCode,
                verificationRequired: true,
              ),
              testVerifier,
            ),
          );
          when(
            () => mockPendingVerification.save(
              deviceCode: any(named: 'deviceCode'),
              verifier: any(named: 'verifier'),
              email: any(named: 'email'),
              isCurrentActivation: any(named: 'isCurrentActivation'),
            ),
          ).thenAnswer(
            (_) async => PendingVerification(
              attemptId: 'attempt-1',
              deviceCode: testDeviceCode,
              verifier: testVerifier,
              email: testEmail,
              createdAt: DateTime(2026),
            ),
          );

          final cubit = buildCubit(
            analyticsTracker: AuthAnalyticsTracker(
              analytics: sink,
              collectionAllowed: () => true,
            ),
          );
          addTearDown(cubit.close);
          cubit
            ..initialize()
            ..updateEmail(testEmail)
            ..updatePassword(testPassword);

          await cubit.submit();
          await pumpEventQueue();

          expect(sink.events, [
            {
              'name': 'auth_method_started',
              'parameters': {'method': 'email', 'flow': 'sign_up'},
            },
            {
              'name': 'auth_method_completed',
              'parameters': {
                'method': 'email',
                'flow': 'sign_up',
                'outcome': 'verification_required',
              },
            },
          ]);
        },
      );

      test('records an email sign-in as a returning account', () async {
        final sink = _RecordingAnalyticsSink();
        var authenticated = false;
        when(
          () => mockAuthService.isAuthenticated,
        ).thenAnswer((_) => authenticated);
        when(
          () => mockOAuth.headlessLogin(
            email: testEmail,
            password: testPassword,
            scope: any(named: 'scope'),
            instantAccess: any(named: 'instantAccess'),
          ),
        ).thenAnswer(
          (_) async => (
            HeadlessLoginResult(success: true, code: testCode),
            testVerifier,
          ),
        );
        when(
          () => mockOAuth.exchangeCode(
            code: testCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer(
          (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
        );
        when(() => mockAuthService.signInWithDivineOAuth(any())).thenAnswer(
          (_) async => authenticated = true,
        );

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit
          ..initialize(isSignIn: true)
          ..updateEmail(testEmail)
          ..updatePassword(testPassword);

        await cubit.submit();
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'email', 'flow': 'sign_in'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'email',
              'flow': 'sign_in',
              'outcome': 'success',
              'newly_registered': 0,
            },
          },
        ]);
      });

      test('records an instant email sign-up as a new account', () async {
        final sink = _RecordingAnalyticsSink();
        var authenticated = false;
        when(
          () => mockAuthService.isAuthenticated,
        ).thenAnswer((_) => authenticated);
        when(
          () => mockOAuth.headlessRegister(
            email: testEmail,
            password: testPassword,
            scope: any(named: 'scope'),
            marketingConsent: any(named: 'marketingConsent'),
            appVersion: any(named: 'appVersion'),
            instantAccess: any(named: 'instantAccess'),
          ),
        ).thenAnswer(
          (_) async => (
            HeadlessRegisterResult(
              success: true,
              pubkey: syntheticTestPubkey,
              verificationRequired: false,
              code: testCode,
              email: testEmail,
            ),
            testVerifier,
          ),
        );
        when(
          () => mockOAuth.exchangeCode(
            code: testCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenAnswer(
          (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
        );
        when(
          () => mockAuthService.signInWithDivineOAuth(
            any(),
            newlyRegistered: true,
          ),
        ).thenAnswer((_) async => authenticated = true);

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit
          ..initialize()
          ..updateEmail(testEmail)
          ..updatePassword(testPassword);

        await cubit.submit();
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'email', 'flow': 'sign_up'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'email',
              'flow': 'sign_up',
              'outcome': 'success',
              'newly_registered': 1,
            },
          },
        ]);
      });

      test('records why an email sign-up was refused', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => mockOAuth.headlessRegister(
            email: testEmail,
            password: testPassword,
            scope: any(named: 'scope'),
            marketingConsent: any(named: 'marketingConsent'),
            appVersion: any(named: 'appVersion'),
            instantAccess: any(named: 'instantAccess'),
          ),
        ).thenAnswer(
          (_) async => (
            HeadlessRegisterResult.error(
              'Email already registered',
              code: 'EMAIL_ALREADY_EXISTS',
            ),
            testVerifier,
          ),
        );

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit
          ..initialize()
          ..updateEmail(testEmail)
          ..updatePassword(testPassword);

        await cubit.submit();
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'email', 'flow': 'sign_up'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'email',
              'flow': 'sign_up',
              'outcome': 'failure',
              'failure_reason': 'emailAlreadyRegistered',
            },
          },
        ]);
      });

      test('starts an email attempt only once the form is valid', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => mockOAuth.headlessLogin(
            email: testEmail,
            password: testPassword,
            scope: any(named: 'scope'),
            instantAccess: any(named: 'instantAccess'),
          ),
        ).thenAnswer(
          (_) async => (
            HeadlessLoginResult.error('Network error', code: 'network_error'),
            testVerifier,
          ),
        );

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit
          ..initialize(isSignIn: true)
          ..updateEmail('not-an-email')
          ..updatePassword(testPassword);

        await cubit.submit();
        await pumpEventQueue();
        expect(sink.events, isEmpty);

        cubit.updateEmail(testEmail);
        await cubit.submit();
        await pumpEventQueue();

        expect(
          sink.events.where((event) => event['name'] == 'auth_method_started'),
          hasLength(1),
        );
      });

      test('records anonymous sign-up started and success', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => mockAuthService.createAnonymousAccount(),
        ).thenAnswer((_) async {});

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit.initialize();

        await cubit.skipWithAnonymousAccount();
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'anonymous', 'flow': 'sign_up'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'anonymous',
              'flow': 'sign_up',
              'outcome': 'success',
              'newly_registered': 1,
            },
          },
        ]);
      });

      test('records an unexpected exchange error', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => mockOAuth.headlessLogin(
            email: testEmail,
            password: testPassword,
            scope: any(named: 'scope'),
            instantAccess: any(named: 'instantAccess'),
          ),
        ).thenAnswer(
          (_) async => (
            HeadlessLoginResult(success: true, code: testCode),
            testVerifier,
          ),
        );
        when(
          () => mockOAuth.exchangeCode(
            code: testCode,
            verifier: testVerifier,
            persistSession: false,
          ),
        ).thenThrow(Exception('connection reset'));

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit
          ..initialize(isSignIn: true)
          ..updateEmail(testEmail)
          ..updatePassword(testPassword);

        await cubit.submit();
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'email', 'flow': 'sign_in'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'email',
              'flow': 'sign_in',
              'outcome': 'failure',
              'failure_reason': 'exchange_unexpected',
            },
          },
        ]);
      });

      test('records a failed anonymous sign-up', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => mockAuthService.createAnonymousAccount(),
        ).thenThrow(Exception('key generation failed'));

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit.initialize();

        await cubit.skipWithAnonymousAccount();
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'anonymous', 'flow': 'sign_up'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'anonymous',
              'flow': 'sign_up',
              'outcome': 'failure',
              'failure_reason': 'anonymous_creation_failed',
            },
          },
        ]);
      });

      test('records a sign-in request that throws', () async {
        final sink = _RecordingAnalyticsSink();
        when(
          () => mockOAuth.headlessLogin(
            email: testEmail,
            password: testPassword,
            scope: any(named: 'scope'),
            instantAccess: any(named: 'instantAccess'),
          ),
        ).thenThrow(Exception('connection reset'));

        final cubit = buildCubit(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        );
        addTearDown(cubit.close);
        cubit
          ..initialize(isSignIn: true)
          ..updateEmail(testEmail)
          ..updatePassword(testPassword);

        await cubit.submit();
        await pumpEventQueue();

        expect(sink.events, [
          {
            'name': 'auth_method_started',
            'parameters': {'method': 'email', 'flow': 'sign_in'},
          },
          {
            'name': 'auth_method_completed',
            'parameters': {
              'method': 'email',
              'flow': 'sign_in',
              'outcome': 'failure',
              'failure_reason': 'unexpected',
            },
          },
        ]);
      });

      test(
        'records a refused account cleanup during an email sign-in',
        () async {
          final sink = _RecordingAnalyticsSink();
          when(
            () => mockOAuth.headlessLogin(
              email: testEmail,
              password: testPassword,
              scope: any(named: 'scope'),
              instantAccess: any(named: 'instantAccess'),
            ),
          ).thenAnswer(
            (_) async => (
              HeadlessLoginResult(success: true, code: testCode),
              testVerifier,
            ),
          );
          when(
            () => mockOAuth.exchangeCode(
              code: testCode,
              verifier: testVerifier,
              persistSession: false,
            ),
          ).thenAnswer(
            (_) async => const TokenResponse(bunkerUrl: 'bunker://test'),
          );
          when(() => mockAuthService.signInWithDivineOAuth(any())).thenThrow(
            const UserDataCleanupException('Could not clear account cache'),
          );

          final cubit = buildCubit(
            analyticsTracker: AuthAnalyticsTracker(
              analytics: sink,
              collectionAllowed: () => true,
            ),
          );
          addTearDown(cubit.close);
          cubit
            ..initialize(isSignIn: true)
            ..updateEmail(testEmail)
            ..updatePassword(testPassword);

          await cubit.submit();
          await pumpEventQueue();

          expect(sink.events, [
            {
              'name': 'auth_method_started',
              'parameters': {'method': 'email', 'flow': 'sign_in'},
            },
            {
              'name': 'auth_method_completed',
              'parameters': {
                'method': 'email',
                'flow': 'sign_in',
                'outcome': 'failure',
                'failure_reason': 'accountCleanupFailed',
              },
            },
          ]);
        },
      );

      test(
        'records a rejected OAuth exchange during an email sign-in',
        () async {
          final sink = _RecordingAnalyticsSink();
          when(
            () => mockOAuth.headlessLogin(
              email: testEmail,
              password: testPassword,
              scope: any(named: 'scope'),
              instantAccess: any(named: 'instantAccess'),
            ),
          ).thenAnswer(
            (_) async => (
              HeadlessLoginResult(success: true, code: testCode),
              testVerifier,
            ),
          );
          when(
            () => mockOAuth.exchangeCode(
              code: testCode,
              verifier: testVerifier,
              persistSession: false,
            ),
          ).thenThrow(OAuthException('invalid_grant'));

          final cubit = buildCubit(
            analyticsTracker: AuthAnalyticsTracker(
              analytics: sink,
              collectionAllowed: () => true,
            ),
          );
          addTearDown(cubit.close);
          cubit
            ..initialize(isSignIn: true)
            ..updateEmail(testEmail)
            ..updatePassword(testPassword);

          await cubit.submit();
          await pumpEventQueue();

          expect(sink.events, [
            {
              'name': 'auth_method_started',
              'parameters': {'method': 'email', 'flow': 'sign_in'},
            },
            {
              'name': 'auth_method_completed',
              'parameters': {
                'method': 'email',
                'flow': 'sign_in',
                'outcome': 'failure',
                'failure_reason': 'oauth_exchange_failed',
              },
            },
          ]);
        },
      );

      test(
        'records a refused account cleanup during an anonymous sign-up',
        () async {
          final sink = _RecordingAnalyticsSink();
          when(() => mockAuthService.createAnonymousAccount()).thenThrow(
            const UserDataCleanupException('Account cache unavailable'),
          );

          final cubit = buildCubit(
            analyticsTracker: AuthAnalyticsTracker(
              analytics: sink,
              collectionAllowed: () => true,
            ),
          );
          addTearDown(cubit.close);
          cubit.initialize();

          await cubit.skipWithAnonymousAccount();
          await pumpEventQueue();

          expect(sink.events, [
            {
              'name': 'auth_method_started',
              'parameters': {'method': 'anonymous', 'flow': 'sign_up'},
            },
            {
              'name': 'auth_method_completed',
              'parameters': {
                'method': 'anonymous',
                'flow': 'sign_up',
                'outcome': 'failure',
                'failure_reason': 'accountCleanupFailed',
              },
            },
          ]);
        },
      );
    });
  });
}
