// ABOUTME: Tests for CreateAccountScreen
// ABOUTME: Verifies form rendering, submit interaction,
// ABOUTME: and skip button behavior

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/divine_auth/divine_auth_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/generated/product_analytics.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/social_sign_in_providers.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/screens/auth/create_account_screen.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/widgets/auth/auth_error_box.dart';
import 'package:openvine/widgets/auth/auth_terms_notice.dart';
import 'package:openvine/widgets/auth_back_button.dart';

import '../../helpers/autofill_context_mock.dart';
import '../../helpers/test_provider_overrides.dart';

class _MockSocialRepository extends Mock implements SocialSignInRepository {}

class _MockPendingAttempt extends Mock implements PendingAuthAttempt {}

class _MockKeycastOAuth extends Mock implements KeycastOAuth {}

class _MockAuthService extends Mock implements AuthService {}

class _MockPendingVerificationService extends Mock
    implements PendingVerificationService {}

class _RecordingRegistrationAnalyticsService extends AnalyticsService {
  _RecordingRegistrationAnalyticsService()
    : super(backgroundActivityManager: BackgroundActivityManager());

  final entryPoints = <ProductAnalyticsV2RegistrationEntryPoint>[];

  @override
  Future<String?> recordRegistrationStarted({
    required ProductAnalyticsV2RegistrationEntryPoint entryPoint,
  }) async {
    entryPoints.add(entryPoint);
    return 'registration-id';
  }
}

void main() {
  late _MockKeycastOAuth mockOAuth;
  late _MockAuthService mockAuthService;
  late _MockPendingVerificationService mockPendingVerification;

  late _MockSocialRepository social;
  setUpAll(() => registerFallbackValue(SocialProvider.google));
  setUp(() {
    social = _MockSocialRepository();
    when(() => social.isAvailable(any())).thenReturn(false);
    when(social.confirmAvailability).thenAnswer((_) async {});
    mockOAuth = _MockKeycastOAuth();
    mockAuthService = _MockAuthService();
    mockPendingVerification = _MockPendingVerificationService();

    when(
      () => mockAuthService.createAnonymousAccount(),
    ).thenAnswer((_) async {});
  });

  Widget createTestWidget({
    AnalyticsService? analyticsService,
    TextScaler? textScaler,
    Locale? locale,
  }) {
    return ProviderScope(
      overrides: [
        ...getStandardTestOverrides(
          mockAuthService: mockAuthService,
          analyticsService:
              analyticsService ??
              AnalyticsService(
                backgroundActivityManager: BackgroundActivityManager(),
                disableNostrPublishing: true,
              ),
        ),
        socialSignInRepositoryProvider.overrideWithValue(social),
        oauthClientProvider.overrideWithValue(mockOAuth),
        pendingVerificationServiceProvider.overrideWithValue(
          mockPendingVerification,
        ),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: VineTheme.theme,
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
        home: const CreateAccountScreen(),
      ),
    );
  }

  group(CreateAccountScreen, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    testWidgets('records landing registration entry once', (tester) async {
      final analytics = _RecordingRegistrationAnalyticsService();

      await tester.pumpWidget(
        createTestWidget(analyticsService: analytics),
      );
      await tester.pump();

      expect(analytics.entryPoints, [
        ProductAnalyticsV2RegistrationEntryPoint.landing,
      ]);
    });

    group('renders', () {
      testWidgets('providers precede email and lock other signup actions', (
        tester,
      ) async {
        when(() => social.isAvailable(any())).thenReturn(true);
        when(mockAuthService.capturePendingAuthAttempt).thenReturn(
          _MockPendingAttempt(),
        );
        when(mockAuthService.acceptTerms).thenAnswer((_) async {});
        when(
          () => social.signIn(
            SocialProvider.google,
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).thenAnswer((_) => Completer<SocialSignInResult>().future);
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final google = find.text(l10n.authContinueWithGoogle);
        expect(find.byType(AuthTermsNotice), findsOneWidget);
        for (final label in [
          l10n.authContinueWithApple,
          l10n.authContinueWithGoogle,
        ]) {
          expect(
            tester.getBottomLeft(find.text(label)).dy,
            lessThan(
              tester.getTopLeft(find.byType(DivineAuthTextField).first).dy,
            ),
          );
        }
        await tester.tap(google);
        await tester.pump();
        await tester.pump();
        verify(mockAuthService.acceptTerms).called(1);
        verify(
          () => social.signIn(
            SocialProvider.google,
            ensureCurrent: any(named: 'ensureCurrent'),
          ),
        ).called(1);
        expect(
          tester
              .widget<DivineButton>(
                find.widgetWithText(DivineButton, l10n.authContinueWithEmail),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<TextButton>(
                find.widgetWithText(TextButton, l10n.settingsAdvancedSection),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester.widget<AuthBackButton>(find.byType(AuthBackButton)).enabled,
          isFalse,
        );
      });

      testWidgets('displays title', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Text &&
                widget.data == 'Create account' &&
                widget.style?.fontSize == 32,
          ),
          findsOneWidget,
        );
      });

      testWidgets('displays $AuthBackButton', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(find.byType(AuthBackButton), findsOneWidget);
      });

      testWidgets('displays email field', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.widgetWithText(DivineAuthTextField, 'Email'),
          findsOneWidget,
        );
      });

      testWidgets('displays password field', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.widgetWithText(DivineAuthTextField, 'Password'),
          findsOneWidget,
        );
      });

      testWidgets('displays confirm password field', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.widgetWithText(DivineAuthTextField, 'Confirm password'),
          findsOneWidget,
        );
      });

      testWidgets('displays create account button', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.widgetWithText(DivineButton, l10n.authContinueWithEmail),
          findsOneWidget,
        );
      });

      testWidgets('keeps device-only signup behind Advanced', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.widgetWithText(TextButton, l10n.settingsAdvancedSection),
          findsOneWidget,
        );
        expect(find.text(l10n.authUseThisDeviceOnly), findsNothing);
        // The identifier has to sit on the node that also announces and
        // activates the button. A bare Semantics wrapper over a TextButton
        // yields a separate, non-focusable node that iOS never exposes as an
        // accessibility element, so `find.bySemanticsIdentifier` alone would
        // stay green while Maestro's `tapOn: id:` found nothing on device.
        expect(
          tester.getSemantics(
            find.bySemanticsIdentifier(SemanticIds.authUseWithoutBackupButton),
          ),
          isSemantics(
            identifier: SemanticIds.authUseWithoutBackupButton,
            label: l10n.settingsAdvancedSection,
            isButton: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('displays the samoyed sticker', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(
          tester.widget<DivineSticker>(find.byType(DivineSticker)).sticker,
          equals(DivineStickerName.samoyedDog),
        );
      });
    });

    group('interactions', () {
      testWidgets('brings a refused sign-up into view on a phone', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(402, 874)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: 62, bottom: 34);
        addTearDown(tester.view.reset);
        when(() => social.isAvailable(any())).thenReturn(true);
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
            HeadlessRegisterResult.error('Refused by the server'),
            'test-verifier',
          ),
        );
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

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
          find.widgetWithText(DivineButton, l10n.authContinueWithEmail),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getRect(find.byType(AuthErrorBox)).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byType(CustomScrollView)).bottom,
          ),
        );
      });

      testWidgets('Advanced explains the risk and how to add recovery', (
        tester,
      ) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final skipButton = find.widgetWithText(
          TextButton,
          l10n.settingsAdvancedSection,
        );
        await tester.ensureVisible(skipButton);
        await tester.pumpAndSettle();
        await tester.tap(skipButton);
        await tester.pumpAndSettle();

        expect(find.text('No account backup'), findsOneWidget);
        expect(find.text(l10n.authRecoveryReminder), findsOneWidget);
        expect(
          find.text(l10n.authSkipConfirmRecommendEmail),
          findsOneWidget,
        );
        verifyNever(() => mockAuthService.createAnonymousAccount());
        expect(
          tester
              .widgetList<DivineSticker>(find.byType(DivineSticker))
              .map((sticker) => sticker.sticker),
          contains(DivineStickerName.fingerPointing),
        );
        expect(
          find.widgetWithText(DivineButton, 'Add email & password'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(TextButton, 'Use this device only'),
          findsOneWidget,
        );
        expect(
          tester.getSemantics(
            find.bySemanticsIdentifier(SemanticIds.authUseDeviceOnlyButton),
          ),
          isSemantics(
            identifier: SemanticIds.authUseDeviceOnlyButton,
            label: 'Use this device only',
            isButton: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('tapping Use this device only calls createAnonymousAccount', (
        tester,
      ) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        final skipButton = find.widgetWithText(
          TextButton,
          l10n.settingsAdvancedSection,
        );
        await tester.ensureVisible(skipButton);
        await tester.pumpAndSettle();
        await tester.tap(skipButton);
        await tester.pumpAndSettle();

        final deviceOnlyButton = find.widgetWithText(
          TextButton,
          'Use this device only',
        );
        await tester.ensureVisible(deviceOnlyButton);
        await tester.pumpAndSettle();
        await tester.tap(deviceOnlyButton);
        // Use pump() instead of pumpAndSettle() because the loading
        // spinner animates indefinitely after createAnonymousAccount is called.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        verify(() => mockAuthService.createAnonymousAccount()).called(1);
      });

      testWidgets('anonymous cleanup failure displays localized recovery '
          'copy and leaves the form usable', (tester) async {
        when(() => mockAuthService.createAnonymousAccount()).thenThrow(
          const UserDataCleanupException('Private storage detail'),
        );
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();
        final skipButton = find.widgetWithText(
          TextButton,
          l10n.settingsAdvancedSection,
        );
        await tester.ensureVisible(skipButton);
        await tester.tap(skipButton);
        await tester.pumpAndSettle();
        final deviceOnlyButton = find.widgetWithText(
          TextButton,
          'Use this device only',
        );
        await tester.ensureVisible(deviceOnlyButton);
        await tester.tap(deviceOnlyButton);
        await tester.pumpAndSettle();

        expect(find.text(l10n.authAccountCleanupFailed), findsOneWidget);
        expect(find.text('Private storage detail'), findsNothing);
        expect(find.text(l10n.authSignInErrorGeneric), findsNothing);
        expect(tester.widget<TextButton>(skipButton).onPressed, isNotNull);
        expect(find.byType(CreateAccountScreen), findsOneWidget);
      });

      testWidgets(
        'tapping Add email & password dismisses sheet without skipping',
        (tester) async {
          await tester.pumpWidget(createTestWidget());
          await tester.pumpAndSettle();

          final skipButton = find.widgetWithText(
            TextButton,
            l10n.settingsAdvancedSection,
          );
          await tester.ensureVisible(skipButton);
          await tester.pumpAndSettle();
          await tester.tap(skipButton);
          await tester.pumpAndSettle();

          await tester.tap(
            find.widgetWithText(DivineButton, 'Add email & password'),
          );
          await tester.pumpAndSettle();

          expect(find.text(l10n.authSkipConfirmTitle), findsNothing);
          verifyNever(() => mockAuthService.createAnonymousAccount());
        },
      );

      testWidgets(
        'finishes autofill and opens verification on '
        '$DivineAuthEmailVerification',
        (tester) async {
          final recorder = AutofillContextRecorder.install();
          Map<String, String>? verifyEmailQuery;

          // Return verification-required result so the cubit emits
          // DivineAuthEmailVerification.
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
                deviceCode: 'test-device-code',
                email: 'test@example.com',
              ),
              'test-verifier',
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

          // Build with a GoRouter so context.go() in the listener succeeds.
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => ProviderScope(
                  overrides: [
                    ...getStandardTestOverrides(
                      mockAuthService: mockAuthService,
                      analyticsService: AnalyticsService(
                        backgroundActivityManager: BackgroundActivityManager(),
                        disableNostrPublishing: true,
                      ),
                    ),
                    oauthClientProvider.overrideWithValue(mockOAuth),
                    pendingVerificationServiceProvider.overrideWithValue(
                      mockPendingVerification,
                    ),
                  ],
                  child: const CreateAccountScreen(),
                ),
              ),
              GoRoute(
                path: '/verify-email',
                builder: (_, state) {
                  verifyEmailQuery = state.uri.queryParameters;
                  return const Scaffold();
                },
              ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp.router(
              theme: VineTheme.theme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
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

          await tester.tap(
            find.widgetWithText(DivineButton, l10n.authContinueWithEmail),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          await tester.pumpAndSettle();

          expect(recorder.didFinishAutofillContext, isTrue);
          expect(
            verifyEmailQuery,
            equals(<String, String>{
              'attempt': 'pending_verification_record_test',
            }),
          );
        },
      );

      testWidgets(
        'navigates to sign in when registration reports duplicate email',
        (tester) async {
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
              HeadlessRegisterResult.error(
                'This email is already registered.',
                code: 'CONFLICT',
              ),
              'test-verifier',
            ),
          );

          final router = GoRouter(
            initialLocation: '/',
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => ProviderScope(
                  overrides: [
                    ...getStandardTestOverrides(
                      mockAuthService: mockAuthService,
                      analyticsService: AnalyticsService(
                        backgroundActivityManager: BackgroundActivityManager(),
                        disableNostrPublishing: true,
                      ),
                    ),
                    oauthClientProvider.overrideWithValue(mockOAuth),
                    pendingVerificationServiceProvider.overrideWithValue(
                      mockPendingVerification,
                    ),
                  ],
                  child: const CreateAccountScreen(),
                ),
              ),
              GoRoute(
                path: WelcomeScreen.loginOptionsPath,
                builder: (_, state) => Scaffold(
                  body: Text(
                    'login:${state.uri.queryParameters['email'] ?? ''}|'
                    'error:${state.uri.queryParameters['error'] ?? ''}',
                  ),
                ),
              ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp.router(
              theme: VineTheme.theme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.descendant(
              of: find.widgetWithText(DivineAuthTextField, 'Email'),
              matching: find.byType(TextField),
            ),
            'person@example.com',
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
            find.widgetWithText(DivineButton, l10n.authContinueWithEmail),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(
              'login:person@example.com|error:'
              '${WelcomeScreen.emailAlreadyRegisteredError}',
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets('flags empty fields in the app language', (tester) async {
        final german = lookupAppLocalizations(const Locale('de'));
        await tester.pumpWidget(createTestWidget(locale: const Locale('de')));
        await tester.pumpAndSettle();

        final submit = find.widgetWithText(
          DivineButton,
          german.authContinueWithEmail,
        );
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();

        expect(find.text(german.authEmailRequired), findsOneWidget);
        expect(find.text(german.authPasswordRequired), findsOneWidget);
        expect(find.text(german.authConfirmPasswordRequired), findsOneWidget);
      });

      testWidgets('explains a refused password in the app language', (
        tester,
      ) async {
        const serverText = 'Use at least 8 characters.';
        final german = lookupAppLocalizations(const Locale('de'));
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
            HeadlessRegisterResult.error(serverText, code: 'WEAK_PASSWORD'),
            'test-verifier',
          ),
        );
        await tester.pumpWidget(createTestWidget(locale: const Locale('de')));
        await tester.pumpAndSettle();

        final fields = find.byType(DivineAuthTextField);
        await tester.enterText(fields.at(0), 'person@example.com');
        await tester.enterText(fields.at(1), 'password1');
        await tester.enterText(fields.at(2), 'password1');
        final submit = find.widgetWithText(
          DivineButton,
          german.authContinueWithEmail,
        );
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();

        expect(find.text(german.authPasswordTooWeak), findsOneWidget);
        expect(find.text(serverText), findsNothing);
      });

      testWidgets('blocks password mismatch before network submission', (
        tester,
      ) async {
        // Stub headlessRegister so submit proceeds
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
              verificationRequired: false,
              email: 'test@example.com',
            ),
            'test-verifier',
          ),
        );

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        // Enter email
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'test@example.com',
        );

        // Enter password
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

        await tester.tap(
          find.widgetWithText(DivineButton, l10n.authContinueWithEmail),
        );
        await tester.pumpAndSettle();

        expect(find.text("Passwords don't match"), findsOneWidget);
        verifyNever(
          () => mockOAuth.headlessRegister(
            email: any(named: 'email'),
            password: any(named: 'password'),
            scope: any(named: 'scope'),
            marketingConsent: any(named: 'marketingConsent'),
            appVersion: any(named: 'appVersion'),
            instantAccess: any(named: 'instantAccess'),
          ),
        );
      });

      testWidgets('blocks malformed email before network submission', (
        tester,
      ) async {
        await tester.pumpWidget(createTestWidget());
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

        // Tap create account
        await tester.tap(
          find.widgetWithText(DivineButton, l10n.authContinueWithEmail),
        );
        await tester.pumpAndSettle();

        expect(find.text('Please enter a valid email'), findsOneWidget);
        verifyNever(
          () => mockOAuth.headlessRegister(
            email: any(named: 'email'),
            password: any(named: 'password'),
            scope: any(named: 'scope'),
            marketingConsent: any(named: 'marketingConsent'),
            appVersion: any(named: 'appVersion'),
            instantAccess: any(named: 'instantAccess'),
          ),
        );
      });

      testWidgets('calls submit on create account tap', (tester) async {
        // Stub headlessRegister so submit proceeds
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
              verificationRequired: false,
              email: 'test@example.com',
            ),
            'test-verifier',
          ),
        );

        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        // Enter email
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Email'),
            matching: find.byType(TextField),
          ),
          'test@example.com',
        );

        // Enter password
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );

        // Confirm password
        await tester.enterText(
          find.descendant(
            of: find.widgetWithText(DivineAuthTextField, 'Confirm password'),
            matching: find.byType(TextField),
          ),
          'SecurePass123!',
        );

        // Tap create account
        await tester.tap(
          find.widgetWithText(DivineButton, l10n.authContinueWithEmail),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Verify the cubit called headlessRegister (via submit)
        verify(
          () => mockOAuth.headlessRegister(
            email: 'test@example.com',
            password: 'SecurePass123!',
            scope: 'policy:full',
            marketingConsent: false,
            appVersion: 'test',
            instantAccess: true,
          ),
        ).called(1);
      });

      // A duplicate register mints a second pending row with its own token,
      // killing the first email's link and orphaning the first keypair.
      // Measured in prod on 2026-08-10 (two registers 2.9s apart, one signup).
      testWidgets('double-tapping create account registers only once', (
        tester,
      ) async {
        final registered = Completer<(HeadlessRegisterResult, String)>();
        when(
          () => mockOAuth.headlessRegister(
            email: any(named: 'email'),
            password: any(named: 'password'),
            scope: any(named: 'scope'),
            marketingConsent: any(named: 'marketingConsent'),
            appVersion: any(named: 'appVersion'),
            instantAccess: any(named: 'instantAccess'),
          ),
        ).thenAnswer((_) => registered.future);

        await tester.pumpWidget(createTestWidget());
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

        final button = find.widgetWithText(
          DivineButton,
          l10n.authContinueWithEmail,
        );
        await tester.tap(button);
        // No pump between the taps: the request is still in flight, which is
        // exactly when an impatient second tap lands.
        await tester.tap(button, warnIfMissed: false);
        await tester.pump();

        // The button must show it is busy. Without this the cubit guard alone
        // still swallows the second call, so a regression to an always-enabled
        // button would go unnoticed here.
        expect(
          find.descendant(
            of: find.byType(DivineButton),
            matching: find.byType(CircularProgressIndicator),
          ),
          findsOneWidget,
        );

        verify(
          () => mockOAuth.headlessRegister(
            email: 'test@example.com',
            password: 'SecurePass123!',
            scope: 'policy:full',
            marketingConsent: false,
            appVersion: 'test',
            instantAccess: true,
          ),
        ).called(1);

        registered.complete((
          HeadlessRegisterResult(
            success: true,
            pubkey: 'test-pubkey',
            verificationRequired: false,
            email: 'test@example.com',
          ),
          'test-verifier',
        ));
        await tester.pumpAndSettle();
      });
    });

    group('marketing opt-in', () {
      DivineCheckbox optInCheckbox(WidgetTester tester) =>
          tester.widget<DivineCheckbox>(find.byType(DivineCheckbox));

      testWidgets('renders unchecked by default', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.authCreateAccountMarketingOptIn),
          findsOneWidget,
        );
        expect(optInCheckbox(tester).state, DivineCheckboxState.unselected);
      });

      testWidgets('checks when the user taps it', (tester) async {
        await tester.pumpWidget(createTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.authCreateAccountMarketingOptIn));
        await tester.pumpAndSettle();

        expect(optInCheckbox(tester).state, DivineCheckboxState.selected);
      });

      testWidgets('renders without overflow at 2x text scale', (tester) async {
        await tester.pumpWidget(
          createTestWidget(textScaler: const TextScaler.linear(2)),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.authCreateAccountMarketingOptIn),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    });
  });
}
