// ABOUTME: Tests for SecureAccountScreen
// ABOUTME: Verifies registration form, validation, and email verification flow

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/email_verification/email_verification_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/app_router.dart';
import 'package:openvine/router/providers/route_normalization_provider.dart';
import 'package:openvine/screens/auth/email_verification_screen.dart';
import 'package:openvine/screens/auth/secure_account_screen.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/registered_key_conflict_store.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/widgets/auth/auth_error_box.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/autofill_context_mock.dart';
import '../../helpers/committed_list_account.dart';
import '../../helpers/test_provider_overrides.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockKeycastOAuth extends Mock implements KeycastOAuth {}

class _MockAuthService extends Mock implements AuthService {
  @override
  Stream<AccountActivationReceipt?> get accountActivationChanges =>
      const Stream.empty();
}

class _MockPendingVerificationService extends Mock
    implements PendingVerificationService {}

class _MockRegisteredKeyConflictStore extends Mock
    implements RegisteredKeyConflictStore {}

class _MockEmailVerificationCubit extends MockCubit<EmailVerificationState>
    implements EmailVerificationCubit {}

Finder _divineIcon(DivineIconName name) =>
    find.byWidgetPredicate((w) => w is DivineIcon && w.icon == name);

void main() {
  group(SecureAccountScreen, () {
    const automaticOwnerPublicKeyHex =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
    late _MockKeycastOAuth mockOAuth;
    late _MockAuthService mockAuthService;
    late _MockPendingVerificationService mockPendingVerification;
    late _MockRegisteredKeyConflictStore mockRegisteredKeyConflictStore;
    late StreamController<AuthState> authStateController;

    setUp(() async {
      mockOAuth = _MockKeycastOAuth();
      mockAuthService = _MockAuthService();
      mockPendingVerification = _MockPendingVerificationService();
      mockRegisteredKeyConflictStore = _MockRegisteredKeyConflictStore();
      authStateController = StreamController<AuthState>.broadcast();

      // Default stubs
      when(() => mockAuthService.authState).thenReturn(AuthState.authenticated);
      when(() => mockAuthService.isAuthenticated).thenReturn(true);
      when(() => mockAuthService.isAnonymous).thenReturn(true);
      when(() => mockAuthService.isRegistered).thenReturn(false);
      when(() => mockAuthService.currentNpub).thenReturn('npub1test...');
      when(
        () => mockAuthService.currentPublicKeyHex,
      ).thenReturn(automaticOwnerPublicKeyHex);
      when(
        () => mockAuthService.exportNsec(),
      ).thenAnswer((_) async => 'nsec1testabc123xyz');
      when(
        () => mockAuthService.authStateStream,
      ).thenAnswer((_) => authStateController.stream);
      await stubCommittedListAccount(
        auth: mockAuthService,
        preferences: await SharedPreferences.getInstance(),
        replaceLiveAccount: true,
      );
    });

    tearDown(() async {
      await authStateController.close();
    });

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
    });

    Widget buildTestWidget() {
      return ProviderScope(
        overrides: [
          ...getStandardTestOverrides(),
          oauthClientProvider.overrideWithValue(mockOAuth),
          authServiceProvider.overrideWithValue(mockAuthService),
          registeredKeyConflictStoreProvider.overrideWithValue(
            mockRegisteredKeyConflictStore,
          ),
        ],
        child: BlocProvider<EmailVerificationCubit>(
          create: (_) => EmailVerificationCubit(
            oauthClient: mockOAuth,
            authService: mockAuthService,
            analyticsTracker: const AuthAnalyticsTracker.noop(),
          ),
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SecureAccountScreen(),
          ),
        ),
      );
    }

    Future<void> setRegistrationTestSurface(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }

    group('Form Display', () {
      testWidgets('displays email field', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          findsOneWidget,
        );
      });

      testWidgets('displays password field', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
          findsOneWidget,
        );
      });

      testWidgets('displays confirm password field', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
            matching: find.byType(TextField),
          ),
          findsOneWidget,
        );
      });

      testWidgets('displays Secure account button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.widgetWithText(DivineButton, 'Secure account'),
          findsOneWidget,
        );
      });

      testWidgets('displays back button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(_divineIcon(DivineIconName.caretLeft), findsOneWidget);
      });
    });

    group('Form Validation', () {
      testWidgets('shows error for invalid email', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Enter invalid email
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'invalid-email',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
          'password123',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
            matching: find.byType(TextField),
          ),
          'password123',
        );

        // Tap submit
        await tester.tap(find.widgetWithText(DivineButton, 'Secure account'));
        await tester.pumpAndSettle();

        // Should show validation error
        expect(find.textContaining('valid email'), findsOneWidget);
      });

      testWidgets('shows error for malformed email domain', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'person@gmail..com',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );

        await tester.tap(find.widgetWithText(DivineButton, 'Secure account'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter a valid email'), findsOneWidget);
        verifyNever(() => mockAuthService.exportNsec());
      });

      testWidgets('shows error for password mismatch', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'test@example.com',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
            matching: find.byType(TextField),
          ),
          'DifferentPass123!',
        );

        await tester.tap(find.widgetWithText(DivineButton, 'Secure account'));
        await tester.pumpAndSettle();

        expect(find.text("Passwords don't match"), findsOneWidget);
        verifyNever(() => mockAuthService.exportNsec());
      });
    });

    group('Password Visibility Toggle', () {
      testWidgets('toggles password visibility', (tester) async {
        await setRegistrationTestSurface(tester);

        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // DivineAuthTextField uses DivineIcon (SVG) for password visibility
        // toggles. The password and confirmation fields each have one.
        expect(
          find.descendant(
            of: find.byType(DivineAuthTextField),
            matching: find.byType(DivineIcon),
          ),
          findsNWidgets(2),
        );

        // Password should be obscured initially
        final textField = tester.widget<TextField>(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
        );
        expect(textField.obscureText, isTrue);

        // Tap the visibility toggle (GestureDetector wrapping DivineIcon)
        await tester.tap(
          find
              .descendant(
                of: find.byType(DivineAuthTextField),
                matching: find.byType(DivineIcon),
              )
              .first,
        );
        await tester.pumpAndSettle();

        // Password should now be visible
        final textFieldAfter = tester.widget<TextField>(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
        );
        expect(textFieldAfter.obscureText, isFalse);
      });
    });

    void stubPendingAttemptLookup() {
      when(() => mockPendingVerification.loadAttempt(any()))
          .thenAnswer((_) => mockPendingVerification.load());
    }

    group('Registration Flow', () {
      setUp(stubPendingAttemptLookup);
      testWidgets(
        'verification-required registration reaches shared PIN and resend flow '
        'without routing credentials',
        (tester) async {
          await setRegistrationTestSurface(tester);
          await LogCaptureService().clearAllLogs();
          final autofillRecorder = AutofillContextRecorder.install();
          final verificationCubit = _MockEmailVerificationCubit();
          const verificationState = EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'test@example.com',
          );
          when(() => verificationCubit.state).thenReturn(verificationState);
          whenListen(
            verificationCubit,
            const Stream<EmailVerificationState>.empty(),
            initialState: verificationState,
          );
          when(
            () => mockOAuth.headlessRegister(
              email: any(named: 'email'),
              password: any(named: 'password'),
              nsec: any(named: 'nsec'),
              scope: any(named: 'scope'),
            ),
          ).thenAnswer(
            (_) async => (
              HeadlessRegisterResult(
                success: true,
                pubkey: 'test-pubkey',
                verificationRequired: true,
                deviceCode: 'test-device-code',
                email: 'test@example.com',
              ),
              'test-verifier',
            ),
          );
          final records = <String, String>{};
          final storage = _MockSecureStorage();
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
          when(() => storage.delete(key: any(named: 'key')))
              .thenAnswer((call) async {
                records.remove(call.namedArguments[#key]! as String);
              });
          final pendingService = PendingVerificationService(
            storage,
            await SharedPreferences.getInstance(),
            storageQueue: PendingVerificationStorageQueue(),
            newRecordKey: () => 'pending_verification_record_test',
          );

          final router = GoRouter(
            initialLocation: '/welcome',
            routes: [
              GoRoute(path: '/', builder: (_, _) => const Scaffold()),
              GoRoute(
                path: '/welcome',
                builder: (_, _) => const SecureAccountScreen(),
              ),
              GoRoute(
                path: EmailVerificationScreen.path,
                builder: (_, state) {
                  final params = state.uri.queryParameters;
                  return EmailVerificationScreen(
                    attemptId: params['attempt'],
                    deviceCode: params['deviceCode'],
                    verifier: params['verifier'],
                    email: params['email'],
                    restored: params['restored'] == 'true',
                  );
                },
              ),
            ],
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                ...getStandardTestOverrides(),
                oauthClientProvider.overrideWithValue(mockOAuth),
                authServiceProvider.overrideWithValue(mockAuthService),
                pendingVerificationServiceProvider.overrideWithValue(
                  pendingService,
                ),
                goRouterProvider.overrideWithValue(router),
              ],
              child: Consumer(
                builder: (context, ref, _) {
                  ref.watch(routeNormalizationProvider);
                  return BlocProvider<EmailVerificationCubit>.value(
                    value: verificationCubit,
                    child: MaterialApp.router(
                      theme: VineTheme.theme,
                      localizationsDelegates: appLocalizationsDelegates,
                      supportedLocales: AppLocalizations.supportedLocales,
                      routerConfig: router,
                    ),
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.descendant(
              of: find.widgetWithText(DivineAuthTextField, 'Email'),
              matching: find.byType(TextField),
            ),
            'test@example.com',
          );
          await tester.enterText(
            find.descendant(
              of: find.widgetWithText(DivineAuthTextField, 'Password'),
              matching: find.byType(TextField),
            ),
            'SecurePass123!',
          );
          await tester.enterText(
            find.descendant(
              of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
              matching: find.byType(TextField),
            ),
            'SecurePass123!',
          );

          await tester.tap(find.widgetWithText(DivineButton, 'Secure account'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(
            (await pendingService.load())?.ownerPublicKeyHex,
            automaticOwnerPublicKeyHex,
          );
          final location = router.routeInformationProvider.value.uri.toString();
          expect(location, startsWith('/verify-email?'));
          expect(location, isNot(contains('restored=true')));
          expect(location, isNot(contains('test-device-code')));
          expect(location, isNot(contains('test-verifier')));
          final normalizationLogs = LogCaptureService()
              .getRecentLogs()
              .where((entry) => entry.name == 'RouteNormalizationProvider')
              .map((entry) => entry.message)
              .join('\n');
          expect(normalizationLogs, isNotEmpty);
          expect(normalizationLogs, isNot(contains('test-device-code')));
          expect(normalizationLogs, isNot(contains('test-verifier')));
          verify(
            () => verificationCubit.startPolling(
              deviceCode: 'test-device-code',
              verifier: 'test-verifier',
              email: 'test@example.com',
              newlyRegistered: false,
            ),
          ).called(1);
          expect(
            find.text('Or enter the 6-digit code from your email'),
            findsOneWidget,
          );
          expect(find.text('Resend'), findsOneWidget);
          expect(find.text('Continue to App'), findsNothing);
          expect(autofillRecorder.didFinishAutofillContext, isTrue);

          // Closing this fresh, owner-bound registration retains PIN resume.
          await tester.tap(_divineIcon(DivineIconName.x));
          await tester.pumpAndSettle();
          expect((await pendingService.load())?.deviceCode, 'test-device-code');
          clearInteractions(verificationCubit);
          router.go('/welcome');
          await tester.pumpAndSettle();
          final coldStartLocation = pendingEmailVerificationStartupLocation(
            pending: PendingVerification(
              attemptId: 'pending_verification_record_test',
              deviceCode: 'test-device-code',
              verifier: 'test-verifier',
              email: 'test@example.com',
              createdAt: DateTime.now(),
              ownerPublicKeyHex: automaticOwnerPublicKeyHex,
            ),
            authState: AuthState.authenticated,
            isAnonymous: true,
            currentPublicKeyHex: automaticOwnerPublicKeyHex,
            // Startup usually reads the pending record after the router has
            // moved a signed-in account off Welcome to the feed.
            currentPath: '/home/0',
          );
          expect(coldStartLocation, isNotNull);
          expect(coldStartLocation, isNot(contains('test-device-code')));
          expect(coldStartLocation, isNot(contains('test-verifier')));

          router.go(coldStartLocation!);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          verify(
            () => verificationCubit.startPolling(
              deviceCode: 'test-device-code',
              verifier: 'test-verifier',
              email: 'test@example.com',
              newlyRegistered: false,
            ),
          ).called(1);
          await tester.tap(_divineIcon(DivineIconName.x));
          await tester.pumpAndSettle();
          expect(await pendingService.load(), isNull);
        },
      );

      testWidgets('calls headlessRegister on valid form submission', (
        tester,
      ) async {
        // Use verificationRequired: false to avoid triggering polling
        when(
          () => mockOAuth.headlessRegister(
            email: any(named: 'email'),
            password: any(named: 'password'),
            nsec: any(named: 'nsec'),
            scope: any(named: 'scope'),
          ),
        ).thenAnswer(
          (_) async => (
            HeadlessRegisterResult(
              success: true,
              pubkey: 'test-pubkey',
              verificationRequired: false,
              email: 'test@example.com',
            ),
            'test-verifier',
          ),
        );

        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'test@example.com',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );

        await tester.tap(find.widgetWithText(DivineButton, 'Secure account'));
        // Use pump() instead of pumpAndSettle() to avoid timer issues
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        verify(
          () => mockOAuth.headlessRegister(
            email: 'test@example.com',
            password: 'SecurePass123!',
            nsec: any(named: 'nsec'),
            scope: 'policy:full',
          ),
        ).called(1);
      });

      testWidgets('shows error message on registration failure', (
        tester,
      ) async {
        when(
          () => mockOAuth.headlessRegister(
            email: any(named: 'email'),
            password: any(named: 'password'),
            nsec: any(named: 'nsec'),
            scope: any(named: 'scope'),
          ),
        ).thenAnswer(
          (_) async => (
            HeadlessRegisterResult.error('Email already registered'),
            'test-verifier',
          ),
        );

        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'existing@example.com',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );

        await tester.tap(find.widgetWithText(DivineButton, 'Secure account'));
        await tester.pumpAndSettle();

        expect(find.text('Email already registered'), findsOneWidget);
      });

      testWidgets('brings a failure into view on a small phone', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(375, 667)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: 20);
        addTearDown(tester.view.reset);
        when(() => mockAuthService.exportNsec()).thenAnswer((_) async => null);
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        for (final (label, text) in [
          (l10n.authEmailLabel, 'test@example.com'),
          (l10n.authPasswordLabel, 'SecurePass123!'),
          (l10n.authConfirmPasswordLabel, 'SecurePass123!'),
        ]) {
          await tester.enterText(
            find.descendant(
              of: find.widgetWithText(DivineAuthTextField, label),
              matching: find.byType(TextField),
            ),
            text,
          );
        }
        await tester.tap(
          find.widgetWithText(DivineButton, l10n.authSecureAccountTitle),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getRect(find.byType(AuthErrorBox)).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byType(CustomScrollView)).bottom,
          ),
        );
      });

      testWidgets('shows error when nsec export fails', (tester) async {
        when(() => mockAuthService.exportNsec()).thenAnswer((_) async => null);

        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'test@example.com',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );

        await tester.tap(find.widgetWithText(DivineButton, 'Secure account'));
        await tester.pumpAndSettle();

        expect(
          find.text('Unable to access your keys. Please try again.'),
          findsOneWidget,
        );
      });
    });

    group('Key conflict recovery', () {
      setUp(() {
        when(
          () => mockRegisteredKeyConflictStore.record(
            expectedPubkeyHex: any(named: 'expectedPubkeyHex'),
            expectedActivation: any(named: 'expectedActivation'),
          ),
        ).thenReturn(null);
      });

      Future<GoRouter> pumpConflict(
        WidgetTester tester, {
        String errorCode = 'CONFLICT',
        String errorDescription =
            'This Nostr key is already registered. '
            'Please log in instead or use a different key.',
        bool useRealStore = false,
        Future<(HeadlessRegisterResult, String)>? registrationResponse,
        PendingVerificationService? pendingVerification,
      }) async {
        await setRegistrationTestSurface(tester);
        when(
          () => mockOAuth.headlessRegister(
            email: any(named: 'email'),
            password: any(named: 'password'),
            nsec: any(named: 'nsec'),
            scope: any(named: 'scope'),
          ),
        ).thenAnswer((_) async {
          if (registrationResponse != null) return registrationResponse;
          return (
            HeadlessRegisterResult.error(
              errorDescription,
              code: errorCode,
            ),
            'test-verifier',
          );
        });

        final router = GoRouter(
          initialLocation: '/welcome',
          routes: [
            GoRoute(
              path: '/welcome',
              builder: (_, _) => const SecureAccountScreen(),
            ),
            GoRoute(
              path: '/welcome/login-options',
              builder: (_, state) =>
                  Text('login-options:${state.uri.queryParameters['email']}'),
            ),
            GoRoute(
              path: '/support-center',
              builder: (_, _) => const Text('support-center-stub'),
            ),
            GoRoute(
              path: EmailVerificationScreen.path,
              builder: (_, _) => const Text('verification-stub'),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...getStandardTestOverrides(),
              oauthClientProvider.overrideWithValue(mockOAuth),
              authServiceProvider.overrideWithValue(mockAuthService),
              if (pendingVerification != null)
                pendingVerificationServiceProvider.overrideWithValue(
                  pendingVerification,
                ),
              if (!useRealStore)
                registeredKeyConflictStoreProvider.overrideWithValue(
                  mockRegisteredKeyConflictStore,
                ),
            ],
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'existing@example.com',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );

        await tester.tap(
          find.widgetWithText(
            DivineButton,
            lookupAppLocalizations(const Locale('en')).authSecureAccountTitle,
          ),
        );
        // Settle the exportNsec microtask + headlessRegister future without
        // pumpAndSettle (avoids a hang on the loading spinner).
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        return router;
      }

      testWidgets(
        'shows in-place recovery choices instead of navigating away',
        (tester) async {
          final router = await pumpConflict(tester);
          final l10n = lookupAppLocalizations(const Locale('en'));

          // Stays on the screen and offers recovery choices rather than
          // auto-bouncing.
          expect(router.routeInformationProvider.value.uri.path, '/welcome');
          expect(
            find.text(l10n.authSecureAccountAlreadyRegistered),
            findsOneWidget,
          );
          // Retry stays available (form is not locked) alongside the
          // sign-in and contact-support doors.
          expect(
            find.widgetWithText(DivineButton, l10n.authSecureAccountTitle),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(DivineButton, l10n.authSignInButton),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(DivineButton, l10n.authContactSupport),
            findsOneWidget,
          );
          // The form stays editable so a different email can be tried in place.
          final emailField = tester.widget<TextField>(
            find.descendant(
              of: find.widgetWithText(DivineAuthTextField, 'Email'),
              matching: find.byType(TextField),
            ),
          );
          expect(emailField.enabled, isTrue);
          // The raw server sentence never reaches the user.
          expect(find.textContaining('Nostr key'), findsNothing);
          final expectedActivation =
              mockAuthService.committedAccountActivationReceipt;
          verify(
            () => mockRegisteredKeyConflictStore.record(
              expectedPubkeyHex: automaticOwnerPublicKeyHex,
              expectedActivation: expectedActivation,
            ),
          ).called(1);
        },
      );

      testWidgets(
        'disposing during staging preserves another tab pending verification',
        (tester) async {
          const closingAttempt = 'pending_verification_record_closing_form';
          final records = <String, String>{};
          final staged = Completer<void>();
          final release = Completer<void>();
          addTearDown(() {
            if (!release.isCompleted) release.complete();
          });
          final storage = _MockSecureStorage();
          when(() => storage.read(key: any(named: 'key'))).thenAnswer(
            (call) async => records[call.namedArguments[#key]! as String],
          );
          when(() => storage.delete(key: any(named: 'key')))
              .thenAnswer((call) async {
                records.remove(call.namedArguments[#key]! as String);
              });
          when(
            () => storage.write(
              key: any(named: 'key'),
              value: any(named: 'value'),
            ),
          ).thenAnswer((call) async {
            final key = call.namedArguments[#key]! as String;
            final value = call.namedArguments[#value]! as String;
            if (key == closingAttempt) {
              staged.complete();
              await release.future;
            }
            records[key] = value;
          });
          final preferences = await SharedPreferences.getInstance();
          final closingForm = PendingVerificationService(
            storage,
            preferences,
            storageQueue: PendingVerificationStorageQueue(),
            newRecordKey: () => closingAttempt,
          );
          final otherTab = PendingVerificationService(
            storage,
            preferences,
            storageQueue: PendingVerificationStorageQueue(),
          );
          final router = await pumpConflict(
            tester,
            pendingVerification: closingForm,
            registrationResponse: Future.value((
              HeadlessRegisterResult(
                success: true,
                pubkey: automaticOwnerPublicKeyHex,
                verificationRequired: true,
                deviceCode: 'closing-form-device',
                email: 'existing@example.com',
              ),
              'closing-form-verifier',
            )),
          );
          addTearDown(router.dispose);
          expect(staged.isCompleted, isTrue);
          router.go('/support-center');
          await tester.pumpAndSettle();
          expect(find.byType(SecureAccountScreen), findsNothing);
          expect(
            mockAuthService.committedAccountActivationReceipt!.isCurrent,
            isTrue,
          );
          final successor = (await otherTab.save(
            deviceCode: 'newer-tab-device',
            verifier: 'newer-tab-verifier',
            email: 'newer@example.com',
            ownerPublicKeyHex: automaticOwnerPublicKeyHex,
          ))!;
          release.complete();
          await tester.pumpAndSettle();

          expect((await otherTab.load())?.attemptId, successor.attemptId);
          expect(
            (await otherTab.loadAttempt(successor.attemptId!))?.deviceCode,
            'newer-tab-device',
          );
          expect(records[successor.attemptId], contains('newer-tab-verifier'));
          expect(await closingForm.loadAttempt(closingAttempt), isNull);
          expect(records, isNot(contains(closingAttempt)));
        },
      );

      testWidgets(
        'a disposed form still learns a current server key conflict',
        (
          tester,
        ) async {
          final response = Completer<(HeadlessRegisterResult, String)>();
          final router = await pumpConflict(
            tester,
            useRealStore: true,
            registrationResponse: response.future,
          );
          addTearDown(router.dispose);
          final container = ProviderScope.containerOf(
            tester.element(find.byType(SecureAccountScreen)),
          );
          final conflictStore = container.read(
            registeredKeyConflictStoreProvider,
          );
          router.go('/support-center');
          await tester.pumpAndSettle();
          expect(find.byType(SecureAccountScreen), findsNothing);
          expect(
            mockAuthService.committedAccountActivationReceipt!.isCurrent,
            isTrue,
          );
          response.complete((
            HeadlessRegisterResult.error(
              'Already registered',
              code: 'CONFLICT',
            ),
            'fixture-verifier',
          ));
          await tester.pumpAndSettle();
          expect(conflictStore.current?.pubkeyHex, automaticOwnerPublicKeyHex);
        },
      );

      testWidgets(
        'email reuse offers recovery without recording a key conflict',
        (
          tester,
        ) async {
          await pumpConflict(tester, errorCode: 'EMAIL_ALREADY_EXISTS');
          expect(
            find.text(
              lookupAppLocalizations(
                const Locale('en'),
              ).authSecureAccountAlreadyRegistered,
            ),
            findsOneWidget,
          );
          verifyNever(
            () => mockRegisteredKeyConflictStore.record(
              expectedPubkeyHex: any(named: 'expectedPubkeyHex'),
              expectedActivation: any(named: 'expectedActivation'),
            ),
          );
        },
      );

      testWidgets('offers recovery for an existing email', (tester) async {
        await pumpConflict(
          tester,
          errorCode: 'EMAIL_ALREADY_EXISTS',
          errorDescription: 'Email already registered',
        );
        final l10n = lookupAppLocalizations(const Locale('en'));

        expect(
          find.text(l10n.authSecureAccountAlreadyRegistered),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(DivineButton, l10n.authSignInButton),
          findsOneWidget,
        );
        expect(find.text('Email already registered'), findsNothing);
      });

      testWidgets('records into the provider read by later entry points', (
        tester,
      ) async {
        await pumpConflict(tester, useRealStore: true);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SecureAccountScreen)),
        );

        expect(
          container.read(registeredKeyConflictProvider)?.pubkeyHex,
          automaticOwnerPublicKeyHex,
        );
      });

      testWidgets('ignores a conflict from before same-key reactivation', (
        tester,
      ) async {
        final response = Completer<(HeadlessRegisterResult, String)>();
        await pumpConflict(
          tester,
          useRealStore: true,
          registrationResponse: response.future,
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SecureAccountScreen)),
        );
        final store = container.read(registeredKeyConflictStoreProvider);
        final firstActivation =
            mockAuthService.committedAccountActivationReceipt!;
        expect(firstActivation.isCurrent, isTrue);
        verify(
          () => mockOAuth.headlessRegister(
            email: 'existing@example.com',
            password: any(named: 'password'),
            nsec: any(named: 'nsec'),
            scope: any(named: 'scope'),
          ),
        ).called(1);

        when(() => mockAuthService.isAuthenticated).thenReturn(false);
        when(() => mockAuthService.authState)
            .thenReturn(AuthState.unauthenticated);
        authStateController.add(AuthState.unauthenticated);
        await tester.pump();
        expect(firstActivation.isCurrent, isFalse);

        when(() => mockAuthService.isAuthenticated).thenReturn(true);
        when(() => mockAuthService.authState)
            .thenReturn(AuthState.authenticated);
        final nextActivation = await tester.runAsync(
          () async => stubCommittedListAccount(
            auth: mockAuthService,
            preferences: await SharedPreferences.getInstance(),
            replaceLiveAccount: true,
          ),
        );
        expect(nextActivation, isNotNull);
        expect(nextActivation!.isCurrent, isTrue);
        expect(identical(firstActivation, nextActivation), isFalse);
        expect(
          mockAuthService.currentPublicKeyHex,
          automaticOwnerPublicKeyHex,
        );
        authStateController.add(AuthState.authenticated);
        await tester.pump();

        response.complete((
          HeadlessRegisterResult.error('Already registered', code: 'CONFLICT'),
          'test-verifier',
        ));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(store.current, isNull);
        expect(container.read(registeredKeyConflictProvider), isNull);
      });

      testWidgets('does not navigate when activation retires during save', (
        tester,
      ) async {
        final saveEntered = Completer<void>();
        final saveFinished = Completer<PendingVerification?>();
        bool Function()? saveIsCurrent;
        when(
          () => mockPendingVerification.save(
            deviceCode: any(named: 'deviceCode'),
            verifier: any(named: 'verifier'),
            email: any(named: 'email'),
            ownerPublicKeyHex: any(named: 'ownerPublicKeyHex'),
            isCurrentActivation: any(named: 'isCurrentActivation'),
          ),
        ).thenAnswer((invocation) {
          saveIsCurrent =
              invocation.namedArguments[#isCurrentActivation]
                  as bool Function()?;
          saveEntered.complete();
          return saveFinished.future;
        });
        final router = await pumpConflict(
          tester,
          pendingVerification: mockPendingVerification,
          registrationResponse: Future.value((
            HeadlessRegisterResult(
              success: true,
              pubkey: automaticOwnerPublicKeyHex,
              verificationRequired: true,
              deviceCode: 'held-device-code',
              email: 'existing@example.com',
            ),
            'held-verifier',
          )),
        );
        expect(saveEntered.isCompleted, isTrue);
        expect(saveIsCurrent, isNotNull);
        expect(saveIsCurrent!(), isTrue);
        final activation = mockAuthService.committedAccountActivationReceipt!;
        expect(activation.isCurrent, isTrue);
        await tester.runAsync(() async {
          await AccountActivationCoordinator.forPreferences(
            await SharedPreferences.getInstance(),
          ).begin(
            ownerPubkey: automaticOwnerPublicKeyHex,
            replaceLiveAccount: true,
            isCurrent: () => true,
          );
        });
        expect(activation.isCurrent, isFalse);
        expect(saveIsCurrent!(), isFalse);
        expect(mockAuthService.authState, AuthState.authenticated);
        saveFinished.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(router.routeInformationProvider.value.uri.path, '/welcome');
      });

      testWidgets('editing the email clears the conflict for a fresh retry', (
        tester,
      ) async {
        await pumpConflict(tester);
        final l10n = lookupAppLocalizations(const Locale('en'));

        expect(
          find.text(l10n.authSecureAccountAlreadyRegistered),
          findsOneWidget,
        );

        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'different@example.com',
        );
        await tester.pump();

        // The conflict message and its recovery doors clear on edit.
        expect(
          find.text(l10n.authSecureAccountAlreadyRegistered),
          findsNothing,
        );
        expect(
          find.widgetWithText(DivineButton, l10n.authContactSupport),
          findsNothing,
        );
      });

      testWidgets(
        'resubmitting clears stale recovery actions and renders the new result',
        (tester) async {
          await pumpConflict(tester);
          final l10n = lookupAppLocalizations(const Locale('en'));
          final retry = Completer<(HeadlessRegisterResult, String)>();
          when(
            () => mockOAuth.headlessRegister(
              email: any(named: 'email'),
              password: any(named: 'password'),
              nsec: any(named: 'nsec'),
              scope: any(named: 'scope'),
            ),
          ).thenAnswer((_) => retry.future);

          await tester.tap(
            find.widgetWithText(DivineButton, l10n.authSecureAccountTitle),
          );
          await tester.pump();

          expect(
            find.text(l10n.authSecureAccountAlreadyRegistered),
            findsNothing,
          );
          expect(
            find.widgetWithText(DivineButton, l10n.authSignInButton),
            findsNothing,
          );
          expect(
            find.widgetWithText(DivineButton, l10n.authContactSupport),
            findsNothing,
          );

          retry.complete((
            HeadlessRegisterResult(
              success: true,
              pubkey: 'test-pubkey',
              verificationRequired: false,
              email: 'existing@example.com',
            ),
            'test-verifier',
          ));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(find.text(l10n.authRegistrationComplete), findsOneWidget);
          expect(
            find.widgetWithText(DivineButton, l10n.authSignInButton),
            findsNothing,
          );
          expect(
            find.widgetWithText(DivineButton, l10n.authContactSupport),
            findsNothing,
          );
        },
      );

      testWidgets('Sign in routes to the recovery hub with the email', (
        tester,
      ) async {
        await pumpConflict(tester);
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.tap(
          find.widgetWithText(DivineButton, l10n.authSignInButton),
        );
        await tester.pumpAndSettle();

        expect(find.text('login-options:existing@example.com'), findsOneWidget);
      });

      testWidgets('Contact support routes to the support center', (
        tester,
      ) async {
        await pumpConflict(tester);
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.tap(
          find.widgetWithText(DivineButton, l10n.authContactSupport),
        );
        await tester.pumpAndSettle();

        expect(find.text('support-center-stub'), findsOneWidget);
      });
    });
  });
}
