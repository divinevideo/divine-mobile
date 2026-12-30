// ABOUTME: Tests for EmailVerificationScreen
// ABOUTME: Verifies polling, success, and error state rendering

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/email_confirmation/email_confirmation_cubit.dart';
import 'package:openvine/blocs/email_verification/email_verification_cubit.dart';
import 'package:openvine/blocs/saved_sounds/saved_sounds_scope.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/auth/email_verification_screen.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/geo_blocking_service.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/widgets/geo_blocking_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockEmailVerificationCubit extends MockCubit<EmailVerificationState>
    implements EmailVerificationCubit {}

class _MockAuthService extends Mock implements AuthService {}

class _MockKeycastOAuth extends Mock implements KeycastOAuth {}

class _MockGeoBlockingService extends Mock implements GeoBlockingService {}

class _MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockPendingVerificationService extends Mock
    implements PendingVerificationService {}

Finder _divineIcon(DivineIconName name) =>
    find.byWidgetPredicate((w) => w is DivineIcon && w.icon == name);

class _MockEmailConfirmationCubit extends MockCubit<EmailConfirmationState>
    implements EmailConfirmationCubit {}

Widget _withConfirmation(EmailConfirmationCubit? cubit, Widget app) =>
    cubit == null
    ? app
    : BlocProvider<EmailConfirmationCubit>.value(value: cubit, child: app);

void main() {
  late _MockEmailVerificationCubit mockCubit;
  late _MockAuthService mockAuthService;
  late _MockKeycastOAuth mockOAuth;
  late _MockPendingVerificationService mockPendingVerification;
  late StreamController<AuthState> authStateController;

  setUpAll(() {
    registerFallbackValue(
      PendingVerification(
        deviceCode: 'fallback-device',
        verifier: 'fallback-verifier',
        email: 'fallback@example.com',
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
  });

  setUp(() {
    mockCubit = _MockEmailVerificationCubit();
    mockAuthService = _MockAuthService();
    mockOAuth = _MockKeycastOAuth();
    mockPendingVerification = _MockPendingVerificationService();
    authStateController = StreamController<AuthState>.broadcast();

    // Stub authService stream
    when(
      () => mockAuthService.authStateStream,
    ).thenAnswer((_) => authStateController.stream);
    when(() => mockAuthService.isAuthenticated).thenReturn(false);
    when(() => mockAuthService.authState).thenReturn(AuthState.unauthenticated);
    when(() => mockAuthService.isAnonymous).thenReturn(false);
    when(() => mockAuthService.currentPublicKeyHex).thenReturn(null);

    when(() => mockPendingVerification.loadAttempt(any()))
        .thenAnswer((_) => mockPendingVerification.load());

    // Stub pending verification service
    when(() => mockPendingVerification.clearAttempt(any()))
        .thenAnswer((_) async {});
    when(() => mockPendingVerification.load()).thenAnswer((_) async => null);
    when(
      () => mockCubit.verifyEmailToken(
        token: any(named: 'token'),
        pendingEmail: any(named: 'pendingEmail'),
        keepPollingOnTransient: any(named: 'keepPollingOnTransient'),
      ),
    ).thenAnswer((_) async => const EmailTokenVerificationResult.success());
  });

  tearDown(() async {
    await authStateController.close();
  });

  void stubSavedRegistration() {
    when(() => mockPendingVerification.load()).thenAnswer(
      (_) async => PendingVerification(
        deviceCode: 'test-device-code',
        verifier: 'test-verifier',
        email: 'user@example.com',
        createdAt: DateTime.now(),
      ),
    );
  }

  Widget createTestWidget({
    String? deviceCode,
    String? verifier,
    String? email,
    String? token,
    bool restored = false,
    String? attemptId,
    TargetPlatform? platform,
    EmailVerificationState initialState = const EmailVerificationState(),
    Stream<EmailVerificationState>? stateStream,
    EmailConfirmationCubit? emailConfirmationCubit,
    SharedPreferences? prefs,
    PendingVerificationService? pendingVerification,
  }) {
    // Set up cubit state
    when(() => mockCubit.state).thenReturn(initialState);
    whenListen(
      mockCubit,
      stateStream ?? const Stream<EmailVerificationState>.empty(),
      initialState: initialState,
    );

    return ProviderScope(
      overrides: [
        ...getStandardTestOverrides(
          mockAuthService: mockAuthService,
          mockSharedPreferences: prefs,
        ),
        oauthClientProvider.overrideWithValue(mockOAuth),
        pendingVerificationServiceProvider.overrideWithValue(
          pendingVerification ?? mockPendingVerification,
        ),
      ],
      child: _withConfirmation(
        emailConfirmationCubit,
        MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme.copyWith(platform: platform),
          routerConfig: GoRouter(
            initialLocation: '/verify-email',
            routes: [
              GoRoute(path: '/', builder: (_, _) => const Scaffold()),
              GoRoute(
                path: '/verify-email',
                builder: (_, _) => BlocProvider<EmailVerificationCubit>.value(
                  value: mockCubit,
                  child: EmailVerificationScreen(
                    deviceCode: deviceCode,
                    verifier: verifier,
                    email: email,
                    token: token,
                    restored: restored,
                    attemptId:
                        attemptId ??
                        (restored && pendingVerification == null
                            ? 'pending_verification_record_test'
                            : null),
                  ),
                ),
              ),
              GoRoute(
                path: '/login-options',
                builder: (_, _) => const Scaffold(body: Text('Login Options')),
              ),
              GoRoute(
                path: '/welcome/login-options',
                builder: (_, state) => Scaffold(
                  body: Text(
                    'Login Options ${state.uri.queryParameters['email'] ?? ''}'
                    ' error:${state.uri.queryParameters['error'] ?? ''}',
                  ),
                ),
              ),
              GoRoute(
                path: '/home/0',
                builder: (_, _) => const Scaffold(body: Text('Home feed')),
              ),
              GoRoute(
                path: '/explore',
                builder: (_, _) => const Scaffold(body: Text('Explore')),
              ),
              GoRoute(
                path: '/explore/tab/:tab',
                builder: (_, state) => Scaffold(
                  body: Text('Explore ${state.pathParameters['tab']}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> pumpVerificationScreen(
    WidgetTester tester, {
    String? deviceCode,
    String? verifier,
    String? email,
    String? token,
    bool restored = false,
    String? attemptId,
    TargetPlatform? platform,
    Size surfaceSize = const Size(800, 1200),
    EmailVerificationState initialState = const EmailVerificationState(),
    Stream<EmailVerificationState>? stateStream,
    EmailConfirmationCubit? emailConfirmationCubit,
  }) async {
    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      createTestWidget(
        deviceCode: deviceCode,
        verifier: verifier,
        email: email,
        token: token,
        restored: restored,
        attemptId: attemptId,
        platform: platform,
        initialState: initialState,
        stateStream: stateStream,
        emailConfirmationCubit: emailConfirmationCubit,
      ),
    );
  }

  group('attempt-scoped verification exits', () {
    for (final origin in ['captured', 'queued', 'unbound']) {
      final beforeSelection = origin == 'queued';
      final missingIdentity = origin == 'unbound';
      for (final exit in ['close', 'success', 'start over', 'sign in']) {
        testWidgets(
          'older tab $exit preserves a newer verification attempt (origin $origin)',
          (
            tester,
          ) async {
            SharedPreferences.setMockInitialValues({});
            final firstPreferences = await SharedPreferences.getInstance();
            final storage = _MockFlutterSecureStorage();
            final records = <String, String>{};
            when(
              () => storage.write(
                key: any(named: 'key'),
                value: any(named: 'value'),
              ),
            ).thenAnswer((invocation) async {
              records[invocation.namedArguments[#key]! as String] =
                  invocation.namedArguments[#value]! as String;
            });
            when(() => storage.read(key: any(named: 'key'))).thenAnswer(
              (invocation) async =>
                  records[invocation.namedArguments[#key]! as String],
            );
            when(() => storage.delete(key: any(named: 'key')))
                .thenAnswer((invocation) async {
                  records.remove(invocation.namedArguments[#key]! as String);
                });
            final firstQueue = PendingVerificationStorageQueue();
            final attemptEmail = (beforeSelection || missingIdentity)
                ? 'shared@example.com'
                : 'older@example.com';
            final newerEmail = (beforeSelection || missingIdentity)
                ? attemptEmail
                : 'newer@example.com';
            final first = PendingVerificationService(
              storage,
              firstPreferences,
              storageQueue: firstQueue,
            );
            final older = await first.save(
              deviceCode: 'older-device',
              verifier: 'older-verifier',
              email: attemptEmail,
            );
            SharedPreferences.resetStatic();
            final otherPreferences = await SharedPreferences.getInstance();
            expect(identical(firstPreferences, otherPreferences), isFalse);
            final other = PendingVerificationService(
              storage,
              otherPreferences,
              storageQueue: PendingVerificationStorageQueue(),
            );
            final release = Completer<void>();
            final blocked = beforeSelection
                ? firstQueue.run(() => release.future)
                : null;
            if (missingIdentity) {
              await other.save(
                deviceCode: 'newer-device',
                verifier: 'newer-verifier',
                email: newerEmail,
              );
            }
            final terminal = exit == 'start over' || exit == 'sign in';
            await tester.pumpWidget(
              createTestWidget(
                restored: true,
                attemptId: missingIdentity ? null : older!.attemptId,
                email: attemptEmail,
                prefs: firstPreferences,
                pendingVerification: first,
                initialState: terminal
                    ? EmailVerificationState(
                        status: EmailVerificationStatus.failure,
                        pendingEmail: attemptEmail,
                        errorCode: exit == 'sign in'
                            ? EmailVerificationError.emailAlreadyRegistered
                            : EmailVerificationError.pollFailed,
                      )
                    : const EmailVerificationState(),
              ),
            );
            await tester.pump();
            await tester.pump();
            if (!beforeSelection && !missingIdentity) {
              verify(
                () => mockCubit.startPolling(
                  deviceCode: 'older-device',
                  verifier: 'older-verifier',
                  email: attemptEmail,
                ),
              ).called(1);
            }
            if (!missingIdentity) {
              await other.save(
                deviceCode: 'newer-device',
                verifier: 'newer-verifier',
                email: newerEmail,
              );
            }
            if (beforeSelection) {
              release.complete();
              await blocked;
              await tester.pump();
              await tester.pump();
              verifyNever(
                () => mockCubit.startPolling(
                  deviceCode: any(named: 'deviceCode'),
                  verifier: any(named: 'verifier'),
                  email: any(named: 'email'),
                  newlyRegistered: any(named: 'newlyRegistered'),
                ),
              );
            }
            if (missingIdentity) {
              verifyNever(
                () => mockCubit.startPolling(
                  deviceCode: any(named: 'deviceCode'),
                  verifier: any(named: 'verifier'),
                  email: any(named: 'email'),
                  newlyRegistered: any(named: 'newlyRegistered'),
                ),
              );
              verify(
                () => mockCubit.emitFailure(
                  EmailVerificationError.verificationLinkExpired,
                ),
              ).called(1);
            }
            if (exit == 'success') {
              authStateController.add(AuthState.authenticated);
            } else {
              await tester.tap(
                exit == 'close'
                    ? _divineIcon(DivineIconName.x)
                    : find.widgetWithText(
                        DivineButton,
                        exit == 'start over' ? 'Start over' : 'Sign in',
                      ),
              );
            }
            await tester.pumpAndSettle();
            expect(find.byType(EmailVerificationScreen), findsNothing);
            final pending = await other.load();
            expect(pending?.deviceCode, 'newer-device');
            expect(pending?.verifier, 'newer-verifier');
            expect(pending?.email, newerEmail);
          },
        );
      }
    }
  });

  group(EmailVerificationScreen, () {
    group('polling mode', () {
      testWidgets('renders polling content with email', (tester) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
          ),
        );
        await tester.pump();

        expect(find.text('Complete your registration'), findsOneWidget);
        expect(find.text('user@example.com'), findsOneWidget);
        expect(find.text('Waiting for verification'), findsOneWidget);
      });

      testWidgets('renders Open email app button', (tester) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
          ),
        );
        await tester.pump();

        expect(
          find.widgetWithText(DivineButton, 'Open email app'),
          findsOneWidget,
        );
      });

      testWidgets('renders close button', (tester) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
          ),
        );
        await tester.pump();

        expect(_divineIcon(DivineIconName.x), findsOneWidget);
      });

      testWidgets('renders verification link instruction text', (tester) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
          ),
        );
        await tester.pump();

        expect(find.text('We sent a verification link to:'), findsOneWidget);
      });
    });

    // A location can carry any codes; only the codes this device saved when
    // it registered may be polled (#10936).
    group("polling only for this device's registration", () {
      PendingVerification saved({String? ownerPublicKeyHex}) =>
          PendingVerification(
            deviceCode: 'saved-device-code',
            verifier: 'saved-verifier',
            email: 'user@example.com',
            createdAt: DateTime.now(),
            ownerPublicKeyHex: ownerPublicKeyHex,
          );

      void verifyPolledSavedCodes() => verify(
        () => mockCubit.startPolling(
          deviceCode: 'saved-device-code',
          verifier: 'saved-verifier',
          email: 'user@example.com',
        ),
      ).called(1);

      void verifyNeverPolled() => verifyNever(
        () => mockCubit.startPolling(
          deviceCode: any(named: 'deviceCode'),
          verifier: any(named: 'verifier'),
          email: any(named: 'email'),
          newlyRegistered: any(named: 'newlyRegistered'),
        ),
      );

      void verifyNeverPolledOther() => verifyNever(
        () => mockCubit.startPolling(
          deviceCode: 'other-device-code',
          verifier: any(named: 'verifier'),
          email: any(named: 'email'),
          newlyRegistered: any(named: 'newlyRegistered'),
        ),
      );

      void verifyShowedExpiredLink() => verify(
        () => mockCubit.emitFailure(
          EmailVerificationError.verificationLinkExpired,
        ),
      ).called(1);

      testWidgets('polls when the codes match the saved registration', (
        tester,
      ) async {
        when(
          () => mockPendingVerification.load(),
        ).thenAnswer((_) async => saved());

        await pumpVerificationScreen(
          tester,
          deviceCode: 'saved-device-code',
          verifier: 'saved-verifier',
          email: 'user@example.com',
        );
        await tester.pump();

        verifyPolledSavedCodes();
      });

      testWidgets(
        'rejects unmatched legacy codes instead of adopting another attempt',
        (
          tester,
        ) async {
          when(
            () => mockPendingVerification.load(),
          ).thenAnswer((_) async => saved());

          await pumpVerificationScreen(
            tester,
            deviceCode: 'other-device-code',
            verifier: 'other-verifier',
            email: 'other@example.com',
          );
          await tester.pump();

          verifyNeverPolled();
          verifyShowedExpiredLink();
          verifyNeverPolledOther();
        },
      );

      testWidgets('refuses a verifier it did not save', (tester) async {
        when(() => mockPendingVerification.load()).thenAnswer(
          (_) async => saved(ownerPublicKeyHex: testPubkeyFromSeed(1)),
        );

        await pumpVerificationScreen(
          tester,
          deviceCode: 'saved-device-code',
          verifier: 'other-verifier',
          email: 'user@example.com',
        );
        await tester.pump();

        verifyNeverPolled();
        verifyShowedExpiredLink();
      });

      testWidgets('shows the expired-link error with no saved registration', (
        tester,
      ) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'other-device-code',
          verifier: 'other-verifier',
          email: 'user@example.com',
        );
        await tester.pump();

        verifyNeverPolled();
        verifyShowedExpiredLink();
      });

      testWidgets(
        'shows the expired-link error when its registration cannot resume',
        (tester) async {
          when(() => mockPendingVerification.load()).thenAnswer(
            (_) async => saved(ownerPublicKeyHex: testPubkeyFromSeed(1)),
          );

          await pumpVerificationScreen(
            tester,
            deviceCode: 'other-device-code',
            verifier: 'other-verifier',
            email: 'user@example.com',
          );
          await tester.pump();

          verifyNeverPolled();
          verifyShowedExpiredLink();
        },
      );

      testWidgets('verifies the token instead when the codes are not its own', (
        tester,
      ) async {
        await pumpVerificationScreen(
          tester,
          token: 'link-token',
          deviceCode: 'other-device-code',
          verifier: 'other-verifier',
        );
        await tester.pump();

        verifyNeverPolled();
        verify(
          () => mockCubit.verifyEmailToken(
            token: 'link-token',
            pendingEmail: any(named: 'pendingEmail'),
            keepPollingOnTransient: any(named: 'keepPollingOnTransient'),
          ),
        ).called(1);
      });

      testWidgets(
        'verifies an unmatched legacy token without adopting saved codes',
        (
          tester,
        ) async {
          when(
            () => mockPendingVerification.load(),
          ).thenAnswer((_) async => saved());

          await pumpVerificationScreen(
            tester,
            token: 'link-token',
            deviceCode: 'other-device-code',
            verifier: 'other-verifier',
          );
          await tester.pump();
          await tester.pump();

          verify(
            () => mockCubit.verifyEmailToken(
              token: 'link-token',
              keepPollingOnTransient: any(named: 'keepPollingOnTransient'),
            ),
          ).called(1);
          verifyNeverPolled();
          verifyNeverPolledOther();
        },
      );

      testWidgets('does not poll once the screen is left during the load', (
        tester,
      ) async {
        final load = Completer<PendingVerification?>();
        when(
          () => mockPendingVerification.load(),
        ).thenAnswer((_) => load.future);

        await pumpVerificationScreen(
          tester,
          deviceCode: 'saved-device-code',
          verifier: 'saved-verifier',
          email: 'user@example.com',
        );
        await tester.pump();
        await tester.tap(_divineIcon(DivineIconName.x));
        load.complete(saved());
        await tester.pump();

        verifyNeverPolled();
      });
    });

    group('initial state', () {
      testWidgets('renders waiting content in initial state', (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
          ),
        );
        await tester.pump();

        expect(find.text('Waiting for verification'), findsOneWidget);
      });
    });

    group('success state', () {
      testWidgets('anonymous authentication waits for account upgrade', (
        tester,
      ) async {
        final states = StreamController<EmailVerificationState>.broadcast();
        addTearDown(states.close);
        when(() => mockAuthService.authState)
            .thenReturn(AuthState.authenticated);
        when(() => mockAuthService.isAnonymous).thenReturn(true);
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
          ),
          stateStream: states.stream,
        );
        await tester.pump();
        expect(find.byType(EmailVerificationScreen), findsOneWidget);
        expect(find.text('Explore popular'), findsNothing);

        authStateController.add(AuthState.authenticated);
        await tester.pump();
        expect(find.byType(EmailVerificationScreen), findsOneWidget);
        expect(find.text('Explore popular'), findsNothing);

        states.add(
          const EmailVerificationState(status: EmailVerificationStatus.success),
        );
        // The success UI animates while waiting for the registered identity.
        await tester.pump();
        await tester.pump();
        expect(find.byType(EmailVerificationScreen), findsOneWidget);
        expect(find.text('Explore popular'), findsNothing);

        when(() => mockAuthService.isAnonymous).thenReturn(false);
        authStateController.add(AuthState.authenticated);
        await tester.pumpAndSettle();
        expect(find.text('Explore popular'), findsOneWidget);
      });

      testWidgets('already authenticated when mounted navigates to explore', (
        tester,
      ) async {
        stubSavedRegistration();
        when(() => mockAuthService.authState)
            .thenReturn(AuthState.authenticated);
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Explore popular'), findsOneWidget);
        verify(() => mockPendingVerification.clearAttempt(any())).called(1);
      });

      testWidgets('polling success recovers a missed authenticated event', (
        tester,
      ) async {
        stubSavedRegistration();
        final states = StreamController<EmailVerificationState>.broadcast();
        addTearDown(states.close);
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
          ),
          stateStream: states.stream,
        );
        await tester.pump();

        // Authentication completed without another event reaching this screen.
        when(() => mockAuthService.authState)
            .thenReturn(AuthState.authenticated);
        states.add(
          const EmailVerificationState(status: EmailVerificationStatus.success),
        );
        await tester.pumpAndSettle();

        expect(find.text('Explore popular'), findsOneWidget);
        verify(() => mockPendingVerification.clearAttempt(any())).called(1);
      });

      testWidgets('renders success content', (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            email: 'user@example.com',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.success,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Welcome to Divine!'), findsOneWidget);
        expect(find.text('Your email has been verified.'), findsOneWidget);
      });

      testWidgets('renders Signing you in status', (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.success,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Signing you in'), findsOneWidget);
      });

      testWidgets('hides close button on success', (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.success,
            ),
          ),
        );
        await tester.pump();

        expect(_divineIcon(DivineIconName.x), findsNothing);
      });

      testWidgets('new account verification lands on Home', (tester) async {
        final viewer = 'a' * 64;
        final prefs = createMockSharedPreferences();
        when(() => prefs.containsKey(ClassicsWarmup.storageKey(viewer)))
            .thenReturn(true);
        when(() => mockAuthService.currentPublicKeyHex).thenReturn(viewer);
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            prefs: prefs,
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.success,
            ),
          ),
        );
        await tester.pump();

        authStateController.add(AuthState.authenticated);
        await tester.pumpAndSettle();

        expect(find.text('Home feed'), findsOneWidget);
      });

      for (final useLink in [false, true]) {
        final entry = useLink ? 'linked' : 'restored';
        testWidgets('$entry new signup lands on Home after sign-in', (
          tester,
        ) async {
          final viewer = 'a' * 64;
          final prefs = createMockSharedPreferences();
          when(() => prefs.containsKey(ClassicsWarmup.storageKey(viewer)))
              .thenReturn(true);
          PendingVerification? pending = PendingVerification(
            deviceCode: 'signup-device-code',
            verifier: 'signup-verifier',
            email: 'user@example.com',
            createdAt: DateTime.now(),
          );
          when(() => mockPendingVerification.load()).thenAnswer(
            (_) async => pending,
          );
          when(() => mockPendingVerification.clearAttempt(any()))
              .thenAnswer((_) async {
                pending = null;
              });
          final states = StreamController<EmailVerificationState>.broadcast();
          addTearDown(states.close);
          await tester.pumpWidget(
            createTestWidget(
              restored: !useLink,
              token: useLink ? 'verification-token' : null,
              prefs: prefs,
              initialState: const EmailVerificationState(
                status: EmailVerificationStatus.polling,
              ),
              stateStream: states.stream,
            ),
          );
          await tester.pump();
          verify(
            () => mockCubit.startPolling(
              deviceCode: 'signup-device-code',
              verifier: 'signup-verifier',
              email: 'user@example.com',
            ),
          ).called(1);

          states.add(
            const EmailVerificationState(
              status: EmailVerificationStatus.success,
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(find.byType(EmailVerificationScreen), findsOneWidget);

          when(() => mockAuthService.currentPublicKeyHex).thenReturn(viewer);
          when(() => mockAuthService.authState)
              .thenReturn(AuthState.authenticated);
          authStateController.add(AuthState.authenticated);
          await tester.pumpAndSettle();

          expect(find.text('Home feed'), findsOneWidget);
          expect(pending, isNull);
        });
      }

      testWidgets('owner-bound verification keeps the Explore destination', (
        tester,
      ) async {
        final viewer = 'a' * 64;
        final prefs = createMockSharedPreferences();
        when(() => prefs.containsKey(ClassicsWarmup.storageKey(viewer)))
            .thenReturn(true);
        when(() => mockAuthService.currentPublicKeyHex).thenReturn(viewer);
        when(() => mockAuthService.isAnonymous).thenReturn(true);
        when(() => mockAuthService.authState)
            .thenReturn(AuthState.authenticated);
        when(() => mockPendingVerification.load()).thenAnswer(
          (_) async => PendingVerification(
            deviceCode: 'secure-device-code',
            verifier: 'secure-verifier',
            email: 'user@example.com',
            createdAt: DateTime.now(),
            ownerPublicKeyHex: viewer,
          ),
        );
        await tester.pumpWidget(
          createTestWidget(restored: true, prefs: prefs),
        );
        await tester.pump();
        verify(
          () => mockCubit.startPolling(
            deviceCode: 'secure-device-code',
            verifier: 'secure-verifier',
            email: 'user@example.com',
            newlyRegistered: false,
          ),
        ).called(1);

        when(() => mockAuthService.isAnonymous).thenReturn(false);
        authStateController.add(AuthState.authenticated);
        await tester.pumpAndSettle();

        expect(find.text('Explore popular'), findsOneWidget);
      });

      testWidgets('auth success navigates to the Popular explore tab by URL', (
        tester,
      ) async {
        stubSavedRegistration();
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            email: 'user@example.com',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.success,
            ),
          ),
        );
        await tester.pump();

        authStateController.add(AuthState.authenticated);
        await tester.pumpAndSettle();

        expect(find.text('Explore popular'), findsOneWidget);
        verify(() => mockCubit.stopPolling()).called(greaterThan(0));
        verify(() => mockPendingVerification.clearAttempt(any()))
            .called(greaterThan(0));
      });
    });

    group('failure state', () {
      testWidgets('renders error content', (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.failure,
              errorCode: EmailVerificationError.timeout,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Uh oh.'), findsOneWidget);
      });

      testWidgets('renders Start over button', (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.failure,
              errorCode: EmailVerificationError.pollFailed,
            ),
          ),
        );
        await tester.pump();

        expect(find.widgetWithText(DivineButton, 'Start over'), findsOneWidget);
      });

      testWidgets('renders close button on failure', (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.failure,
              errorCode: EmailVerificationError.pollFailed,
            ),
          ),
        );
        await tester.pump();

        expect(_divineIcon(DivineIconName.x), findsOneWidget);
      });

      testWidgets('renders failure instruction text', (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.failure,
              errorCode: EmailVerificationError.pollFailed,
            ),
          ),
        );
        await tester.pump();

        // The screen should render the localized message for pollFailed.
        // Source of truth is app_en.arb — this assertion protects the wiring
        // between state codes and the l10n mapping.
        expect(
          find.text('Verification failed. Please try again.'),
          findsOneWidget,
        );
      });

      testWidgets('renders sign-in recovery for duplicate email conflicts', (
        tester,
      ) async {
        stubSavedRegistration();
        await tester.pumpWidget(
          createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.failure,
              pendingEmail: 'user@example.com',
              errorCode: EmailVerificationError.emailAlreadyRegistered,
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text('This email is already registered. Sign in instead.'),
          findsOneWidget,
        );
        expect(find.widgetWithText(DivineButton, 'Sign in'), findsOneWidget);

        await tester.tap(find.widgetWithText(DivineButton, 'Sign in'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Login Options user@example.com'
            ' error:${WelcomeScreen.emailAlreadyRegisteredError}',
          ),
          findsOneWidget,
        );
        verify(() => mockPendingVerification.clearAttempt(any()))
            .called(greaterThan(0));
        verify(() => mockCubit.stopPolling()).called(greaterThan(0));
      });
    });

    group('interactions', () {
      testWidgets('calls stopPolling on dispose', (tester) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
          ),
        );
        await tester.pump();

        // Navigate away to dispose the screen
        final router = GoRouter.of(
          tester.element(find.byType(EmailVerificationScreen)),
        );
        router.go('/');
        await tester.pumpAndSettle();

        verify(() => mockCubit.stopPolling()).called(greaterThan(0));
      });

      testWidgets(
        'calls stopPolling when widget is removed from tree without nav',
        (tester) async {
          // Distinct from the go_router-driven test above: this pins the
          // contract that the screen's own dispose() cancels polling, so a
          // future refactor that drops the GoRouter teardown path still
          // keeps zombie timers from surviving the screen.
          await pumpVerificationScreen(
            tester,
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.polling,
              pendingEmail: 'user@example.com',
            ),
          );
          await tester.pump();

          // Replace the widget tree entirely so the screen unmounts without
          // GoRouter being involved.
          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SizedBox.shrink(),
            ),
          );
          await tester.pump();

          verify(() => mockCubit.stopPolling()).called(greaterThan(0));
        },
      );

      testWidgets('redacts persisted pending email in auto-login logs', (
        tester,
      ) async {
        await LogCaptureService().clearAllLogs();
        when(() => mockPendingVerification.load()).thenAnswer(
          (_) async => PendingVerification(
            deviceCode: 'persisted-device-code',
            verifier: 'persisted-verifier',
            email: 'user@example.com',
            createdAt: DateTime(2026),
          ),
        );
        when(
          () => mockCubit.startPolling(
            deviceCode: any(named: 'deviceCode'),
            verifier: any(named: 'verifier'),
            email: any(named: 'email'),
          ),
        ).thenReturn(null);

        await tester.pumpWidget(createTestWidget(token: 'persisted-token'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 10));

        final logMessage = LogCaptureService()
            .getRecentLogs()
            .map((entry) => entry.message)
            .lastWhere(
              (message) =>
                  message.startsWith('Found persisted verification data for '),
            );

        expect(logMessage, contains('u***@example.com'));
        expect(logMessage, isNot(contains('user@example.com')));
        verify(
          () => mockCubit.verifyEmailToken(
            token: 'persisted-token',
            pendingEmail: 'user@example.com',
          ),
        ).called(1);
        verify(
          () => mockCubit.startPolling(
            deviceCode: 'persisted-device-code',
            verifier: 'persisted-verifier',
            email: 'user@example.com',
          ),
        ).called(1);
      });

      testWidgets(
        'does not start polling after duplicate-email verify failure',
        (tester) async {
          when(() => mockPendingVerification.load()).thenAnswer(
            (_) async => PendingVerification(
              deviceCode: 'persisted-device-code',
              verifier: 'persisted-verifier',
              email: 'user@example.com',
              createdAt: DateTime(2026),
            ),
          );
          when(
            () => mockCubit.verifyEmailToken(
              token: any(named: 'token'),
              pendingEmail: any(named: 'pendingEmail'),
              keepPollingOnTransient: any(named: 'keepPollingOnTransient'),
            ),
          ).thenAnswer(
            (_) async => const EmailTokenVerificationResult.terminalFailure(
              EmailVerificationError.emailAlreadyRegistered,
            ),
          );

          await tester.pumpWidget(createTestWidget(token: 'persisted-token'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));

          verify(
            () => mockCubit.verifyEmailToken(
              token: 'persisted-token',
              pendingEmail: 'user@example.com',
            ),
          ).called(1);
          verifyNever(
            () => mockCubit.startPolling(
              deviceCode: any(named: 'deviceCode'),
              verifier: any(named: 'verifier'),
              email: any(named: 'email'),
            ),
          );
          verify(() => mockPendingVerification.clearAttempt(any()))
              .called(greaterThan(0));
        },
      );

      testWidgets(
        'does not start polling when disposed during persistence load',
        (tester) async {
          final loadCompleter = Completer<PendingVerification?>();
          when(
            () => mockPendingVerification.load(),
          ).thenAnswer((_) => loadCompleter.future);
          when(
            () => mockOAuth.verifyEmail(token: any(named: 'token')),
          ).thenAnswer((_) async => VerifyEmailResult(success: true));
          when(
            () => mockCubit.startPolling(
              deviceCode: any(named: 'deviceCode'),
              verifier: any(named: 'verifier'),
              email: any(named: 'email'),
            ),
          ).thenReturn(null);

          await tester.pumpWidget(createTestWidget(token: 'persisted-token'));
          await tester.pump();

          // Unmount the screen while the persistence load is still in flight.
          await tester.pumpWidget(
            const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SizedBox.shrink(),
            ),
          );
          await tester.pump();

          // Resolve the load after dispose — the mounted guard must stop the
          // resumed async path from re-arming polling on a dead widget.
          loadCompleter.complete(
            PendingVerification(
              deviceCode: 'persisted-device-code',
              verifier: 'persisted-verifier',
              email: 'user@example.com',
              createdAt: DateTime(2026),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));

          verifyNever(
            () => mockCubit.startPolling(
              deviceCode: any(named: 'deviceCode'),
              verifier: any(named: 'verifier'),
              email: any(named: 'email'),
            ),
          );
        },
      );

      testWidgets(
        're-verifies when token changes while already in token mode',
        (tester) async {
          when(() => mockPendingVerification.load()).thenAnswer(
            (_) async => PendingVerification(
              attemptId: 'pending_verification_record_a',
              deviceCode: 'saved-device',
              verifier: 'saved-verifier',
              email: 'stored@example.com',
              createdAt: DateTime.now(),
            ),
          );
          final tokenNotifier = ValueNotifier<String>('token-1');
          const initialState = EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'stored@example.com',
          );

          when(() => mockCubit.state).thenReturn(initialState);
          whenListen(
            mockCubit,
            const Stream<EmailVerificationState>.empty(),
            initialState: initialState,
          );
          when(
            () => mockCubit.verifyEmailToken(
              token: 'token-1',
              pendingEmail: 'stored@example.com',
            ),
          ).thenAnswer(
            (_) async => const EmailTokenVerificationResult.terminalFailure(
              EmailVerificationError.verificationLinkExpired,
            ),
          );
          when(
            () => mockCubit.verifyEmailToken(
              token: 'token-2',
              pendingEmail: 'stored@example.com',
              keepPollingOnTransient: true,
            ),
          ).thenAnswer(
            (_) async => const EmailTokenVerificationResult.success(),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                ...getStandardTestOverrides(mockAuthService: mockAuthService),
                oauthClientProvider.overrideWithValue(mockOAuth),
                pendingVerificationServiceProvider.overrideWithValue(
                  mockPendingVerification,
                ),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                home: BlocProvider<EmailVerificationCubit>.value(
                  value: mockCubit,
                  child: ValueListenableBuilder<String>(
                    valueListenable: tokenNotifier,
                    builder: (context, token, _) => EmailVerificationScreen(
                      attemptId: 'pending_verification_record_a',
                      token: token,
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));

          verify(
            () => mockCubit.verifyEmailToken(
              token: 'token-1',
              pendingEmail: 'stored@example.com',
            ),
          ).called(1);

          when(() => mockPendingVerification.load()).thenAnswer(
            (_) async => PendingVerification(
              attemptId: 'pending_verification_record_b',
              deviceCode: 'newer-device',
              verifier: 'newer-verifier',
              email: 'newer@example.com',
              createdAt: DateTime.now(),
            ),
          );
          tokenNotifier.value = 'token-2';
          await tester.pump();

          verify(
            () => mockCubit.verifyEmailToken(
              token: 'token-2',
              pendingEmail: 'stored@example.com',
              keepPollingOnTransient: true,
            ),
          ).called(1);
        },
      );

      testWidgets(
        'late link click after timeout re-arms polling on verifyEmail success',
        (tester) async {
          // Start with no token: the link click below delivers the first
          // token to an already-open, timed-out screen (the real late-click).
          final tokenNotifier = ValueNotifier<String>('');
          const timedOutState = EmailVerificationState(
            status: EmailVerificationStatus.pollingTimedOut,
            pendingEmail: 'user@example.com',
          );

          when(() => mockCubit.state).thenReturn(timedOutState);
          whenListen(
            mockCubit,
            const Stream<EmailVerificationState>.empty(),
            initialState: timedOutState,
          );
          when(() => mockCubit.resumePollingAfterTimeout()).thenReturn(null);
          when(
            () => mockCubit.verifyEmailToken(
              token: any(named: 'token'),
              pendingEmail: any(named: 'pendingEmail'),
              keepPollingOnTransient: any(named: 'keepPollingOnTransient'),
            ),
          ).thenAnswer(
            (_) async => const EmailTokenVerificationResult.success(),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                ...getStandardTestOverrides(mockAuthService: mockAuthService),
                oauthClientProvider.overrideWithValue(mockOAuth),
                pendingVerificationServiceProvider.overrideWithValue(
                  mockPendingVerification,
                ),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                home: BlocProvider<EmailVerificationCubit>.value(
                  value: mockCubit,
                  child: ValueListenableBuilder<String>(
                    valueListenable: tokenNotifier,
                    builder: (context, token, _) =>
                        EmailVerificationScreen(token: token),
                  ),
                ),
              ),
            ),
          );

          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));

          // A late link click arrives while the screen sits in pollingTimedOut.
          tokenNotifier.value = 'token-2';
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));

          verify(
            () => mockCubit.verifyEmailToken(
              token: 'token-2',
              pendingEmail: 'user@example.com',
              keepPollingOnTransient: true,
            ),
          ).called(1);
          verify(() => mockCubit.resumePollingAfterTimeout()).called(1);
        },
      );
    });

    group('concurrent exit handling', () {
      testWidgets(
        'sign-in completes when saved-sound storage switches accounts',
        (tester) async {
          stubSavedRegistration();
          SharedPreferences.setMockInitialValues({});
          final preferences = await SharedPreferences.getInstance();
          final service = ValueNotifier(SavedSoundsService(preferences));
          addTearDown(service.dispose);
          final geoBlocking = _MockGeoBlockingService();
          when(geoBlocking.checkGeoBlock).thenAnswer(
            (_) async => GeoBlockResponse(
              blocked: false,
              country: '',
              region: '',
              city: '',
            ),
          );
          final clearCompleter = Completer<void>();
          when(
            () => mockPendingVerification.clearAttempt(any()),
          ).thenAnswer((_) => clearCompleter.future);

          await tester.binding.setSurfaceSize(const Size(800, 1200));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                geoBlockingServiceProvider.overrideWithValue(geoBlocking),
              ],
              child: ValueListenableBuilder<SavedSoundsService>(
                valueListenable: service,
                builder: (_, service, child) => SavedSoundsScope(
                  service: service,
                  child: GeoBlockingGate(child: child!),
                ),
                child: createTestWidget(
                  deviceCode: 'test-device-code',
                  verifier: 'test-verifier',
                  initialState: const EmailVerificationState(
                    status: EmailVerificationStatus.polling,
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          when(() => mockAuthService.authState)
              .thenReturn(AuthState.authenticated);
          authStateController.add(AuthState.authenticated);
          await tester.pump();
          // The account bucket changes while navigation awaits secure storage.
          // Re-keying the scope here disposes the screen that owns that await.
          service.value = SavedSoundsService(
            preferences,
            pubkeyHex: '1111111111111111111111111111111111111111111111111111111111111111',
          );
          await tester.pump();
          clearCompleter.complete();
          for (var frame = 0; frame < 8; frame++) {
            await tester.pump(const Duration(milliseconds: 250));
          }

          expect(find.byType(EmailVerificationScreen), findsNothing);
          expect(find.text('Explore popular'), findsOneWidget);
        },
      );

      // Two independent signals can each decide to leave this screen: the
      // auth-state listener and the user's own Cancel tap. `mounted` alone
      // doesn't close the race, because `context.go`/`context.pop` don't
      // unmount the screen until the next frame — a second handler resuming
      // from its own await in that window still reads `mounted == true`.
      testWidgets(
        'authenticated navigation racing a Cancel tap navigates only once',
        (tester) async {
          stubSavedRegistration();
          final clearCompleter = Completer<void>();
          when(
            () => mockPendingVerification.clearAttempt(any()),
          ).thenAnswer((_) => clearCompleter.future);

          await pumpVerificationScreen(
            tester,
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            email: 'user@example.com',
            restored: true,
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.polling,
              pendingEmail: 'user@example.com',
            ),
          );
          await tester.pump();

          // Both handlers start and block on the same in-flight clear()
          // call, before either has claimed the exit or navigated.
          authStateController.add(AuthState.authenticated);
          await tester.pump();
          await tester.tap(_divineIcon(DivineIconName.x));
          await tester.pump();

          expect(find.byType(EmailVerificationScreen), findsOneWidget);

          // Release both continuations together.
          clearCompleter.complete();
          await tester.pumpAndSettle();

          // Only the handler that claimed the exit first cleared the
          // pending record and navigated; the second is a no-op.
          verify(() => mockPendingVerification.clearAttempt(any())).called(1);
          expect(find.byType(EmailVerificationScreen), findsNothing);
        },
      );
    });

    group('PIN entry fallback', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      const pollingState = EmailVerificationState(
        status: EmailVerificationStatus.polling,
        pendingEmail: 'user@example.com',
      );

      testWidgets('renders the PIN field, prompt, and submit in polling mode', (
        tester,
      ) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: pollingState,
        );
        await tester.pump();

        expect(find.text(l10n.authVerificationPinPrompt), findsOneWidget);
        expect(find.byType(TextFormField), findsOneWidget);
        expect(
          find.widgetWithText(DivineButton, l10n.authVerificationPinSubmit),
          findsOneWidget,
        );
      });

      testWidgets('submitting a 6-digit PIN dispatches submitPin', (
        tester,
      ) async {
        when(() => mockCubit.submitPin(any())).thenAnswer((_) async {});

        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: pollingState,
        );
        await tester.pump();

        await tester.enterText(find.byType(TextFormField), '123456');
        await tester.pump();

        expect(
          tester
              .widget<EditableText>(find.byType(EditableText))
              .focusNode
              .hasFocus,
          isTrue,
          reason:
              'the button tap must be exercised while the PIN field is focused',
        );
        await tester.tap(
          find.widgetWithText(DivineButton, l10n.authVerificationPinSubmit),
        );
        await tester.pump();

        verify(() => mockCubit.submitPin('123456')).called(1);
      });

      testWidgets('shows the localized error when a PIN submission failed', (
        tester,
      ) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
            pinStatus: PinSubmissionStatus.failure,
            pinErrorCode: EmailVerificationError.pinInvalid,
          ),
        );
        await tester.pump();

        expect(find.text(l10n.authVerificationErrorPinInvalid), findsOneWidget);
      });

      testWidgets('announces a PIN failure to assistive tech', (tester) async {
        final announcements = <Map<Object?, Object?>>[];
        tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (Object? message) async {
                if (message is Map) announcements.add(message);
                return null;
              },
            );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                null,
              ),
        );

        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: pollingState,
          stateStream: Stream<EmailVerificationState>.fromIterable(const [
            EmailVerificationState(
              status: EmailVerificationStatus.polling,
              pendingEmail: 'user@example.com',
              pinStatus: PinSubmissionStatus.failure,
              pinErrorCode: EmailVerificationError.pinInvalid,
            ),
          ]),
        );
        await tester.pump();
        await tester.pump();

        expect(
          announcements.any((message) {
            final data = message['data'];
            return message['type'] == 'announce' &&
                data is Map &&
                data['message'] == l10n.authVerificationErrorPinInvalid;
          }),
          isTrue,
        );
      });

      testWidgets('surfaces the resend cooldown countdown', (tester) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
            resendStatus: ResendStatus.cooldown,
            resendCooldownSeconds: 299,
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.authVerificationResendCooldown('4:59')),
          findsOneWidget,
        );
      });

      testWidgets('surfaces a retryable resend failure', (tester) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
            resendStatus: ResendStatus.failure,
          ),
        );
        await tester.pump();

        expect(find.text(l10n.authVerificationResendFailed), findsOneWidget);
        expect(find.text(l10n.authVerificationResend), findsOneWidget);
      });

      testWidgets('tapping resend dispatches resendVerification', (
        tester,
      ) async {
        when(() => mockCubit.resendVerification()).thenAnswer((_) async {});

        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: pollingState,
        );
        await tester.pump();

        await tester.tap(find.text(l10n.authVerificationResend));
        await tester.pump();

        verify(() => mockCubit.resendVerification()).called(1);
      });

      testWidgets(
        'an unavailable resend endpoint says so but stays retryable',
        (tester) async {
          when(() => mockCubit.resendVerification()).thenAnswer((_) async {});

          await pumpVerificationScreen(
            tester,
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            email: 'user@example.com',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.polling,
              pendingEmail: 'user@example.com',
              resendStatus: ResendStatus.unavailable,
            ),
          );
          await tester.pump();

          expect(
            find.text(l10n.authVerificationResendUnavailable),
            findsOneWidget,
          );
          // Not the generic "try again" copy — retrying cannot help here.
          expect(find.text(l10n.authVerificationResendFailed), findsNothing);

          // The route is missing from this server build, not from the app.
          // A session spanning the deploy that adds it must be able to retry.
          await tester.tap(find.text(l10n.authVerificationResend));
          await tester.pump();

          verify(() => mockCubit.resendVerification()).called(1);
        },
      );

      testWidgets('an expired registration says to start again', (
        tester,
      ) async {
        when(() => mockCubit.resendVerification()).thenAnswer((_) async {});

        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
            resendStatus: ResendStatus.expired,
          ),
        );
        await tester.pump();

        expect(find.text(l10n.authVerificationResendExpired), findsOneWidget);
        expect(find.text(l10n.authVerificationResendFailed), findsNothing);

        await tester.tap(find.text(l10n.authVerificationResend));
        await tester.pump();

        verifyNever(() => mockCubit.resendVerification());
      });

      testWidgets('pollingTimedOut keeps PIN entry but drops the spinner', (
        tester,
      ) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.pollingTimedOut,
            pendingEmail: 'user@example.com',
          ),
        );
        await tester.pump();

        expect(find.text(l10n.authVerificationPinPrompt), findsOneWidget);
        expect(find.text(l10n.authWaitingForVerification), findsNothing);
      });

      // Without this the spinner just vanishes at the 15-minute mark and the
      // screen looks identical to one that is still working.
      testWidgets('pollingTimedOut explains why the spinner disappeared', (
        tester,
      ) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.pollingTimedOut,
            pendingEmail: 'user@example.com',
          ),
        );
        await tester.pump();

        expect(find.text(l10n.authVerificationPollingStopped), findsOneWidget);
      });

      testWidgets(
        'token-mode polling timeout still explains the stopped poll',
        (tester) async {
          await pumpVerificationScreen(
            tester,
            token: 'verification-token',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.pollingTimedOut,
              pendingEmail: 'user@example.com',
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));

          expect(find.text(l10n.authWaitingForVerification), findsNothing);
          expect(
            find.text(l10n.authVerificationPollingStopped),
            findsOneWidget,
          );
        },
      );
    });

    group('cold-start restore escape hatch', () {
      const pollingState = EmailVerificationState(
        status: EmailVerificationStatus.polling,
        pendingEmail: 'user@example.com',
      );

      testWidgets('restored polling mode shows the PIN field', (tester) async {
        await pumpVerificationScreen(
          tester,
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          restored: true,
          initialState: pollingState,
        );
        await tester.pump();

        expect(
          find.text(
            lookupAppLocalizations(
              const Locale('en'),
            ).authVerificationPinPrompt,
          ),
          findsOneWidget,
        );
      });

      testWidgets(
        'closing in restored mode clears the pending record and returns home',
        (tester) async {
          stubSavedRegistration();
          await pumpVerificationScreen(
            tester,
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            email: 'user@example.com',
            restored: true,
            initialState: pollingState,
          );
          await tester.pump();

          await tester.tap(_divineIcon(DivineIconName.x));
          await tester.pumpAndSettle();

          verify(() => mockPendingVerification.clearAttempt(any())).called(1);
          expect(find.byType(EmailVerificationScreen), findsNothing);
        },
      );

      testWidgets(
        'closing in normal (non-restored) mode keeps the pending record',
        (tester) async {
          stubSavedRegistration();
          await pumpVerificationScreen(
            tester,
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            email: 'user@example.com',
            initialState: pollingState,
          );
          await tester.pump();

          await tester.tap(_divineIcon(DivineIconName.x));
          await tester.pumpAndSettle();

          verifyNever(() => mockPendingVerification.clearAttempt(any()));
        },
      );

      testWidgets(
        'Start Over from a terminal failure clears the pending record',
        (tester) async {
          stubSavedRegistration();
          await pumpVerificationScreen(
            tester,
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.failure,
              errorCode: EmailVerificationError.pollFailed,
            ),
          );
          await tester.pump();

          await tester.tap(find.widgetWithText(DivineButton, 'Start over'));
          await tester.pumpAndSettle();

          verify(() => mockPendingVerification.clearAttempt(any()))
              .called(greaterThan(0));
        },
      );

      testWidgets(
        'restore rehydrates deviceCode/verifier from the record, not the URL',
        (tester) async {
          when(() => mockPendingVerification.load()).thenAnswer(
            (_) async => PendingVerification(
              deviceCode: 'record-device',
              verifier: 'record-verifier',
              email: 'user@example.com',
              createdAt: DateTime.now(),
            ),
          );
          when(
            () => mockCubit.startPolling(
              deviceCode: any(named: 'deviceCode'),
              verifier: any(named: 'verifier'),
              email: any(named: 'email'),
            ),
          ).thenReturn(null);

          // The restore URL carries only email + restored=true; the secrets
          // must come from the persisted record.
          await pumpVerificationScreen(
            tester,
            email: 'user@example.com',
            restored: true,
            initialState: pollingState,
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));

          verify(
            () => mockCubit.startPolling(
              deviceCode: 'record-device',
              verifier: 'record-verifier',
              email: 'user@example.com',
            ),
          ).called(1);
        },
      );

      testWidgets(
        'restore does not poll an owner-bound record for another identity',
        (tester) async {
          const recordOwner =
              '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
          const activeOwner =
              'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
          when(
            () => mockAuthService.authState,
          ).thenReturn(AuthState.authenticated);
          when(() => mockAuthService.isAnonymous).thenReturn(true);
          when(
            () => mockAuthService.currentPublicKeyHex,
          ).thenReturn(activeOwner);
          when(() => mockPendingVerification.load()).thenAnswer(
            (_) async => PendingVerification(
              deviceCode: 'record-device',
              verifier: 'record-verifier',
              email: 'user@example.com',
              createdAt: DateTime.now(),
              ownerPublicKeyHex: recordOwner,
            ),
          );
          when(
            () => mockCubit.startPolling(
              deviceCode: any(named: 'deviceCode'),
              verifier: any(named: 'verifier'),
              email: any(named: 'email'),
            ),
          ).thenReturn(null);

          await pumpVerificationScreen(
            tester,
            email: 'user@example.com',
            restored: true,
            initialState: pollingState,
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 10));

          verifyNever(
            () => mockCubit.startPolling(
              deviceCode: any(named: 'deviceCode'),
              verifier: any(named: 'verifier'),
              email: any(named: 'email'),
            ),
          );
        },
      );
    });
  });

  group('screen-reader announcements', () {
    // Regression for a level-triggered listener: a single listener over the
    // union of status, pinStatus and resendStatus re-announced every message
    // that happened to be true whenever any one field moved. A resend after
    // polling had already stopped therefore repeated "we stopped checking"
    // on each resend transition and then interrupted itself.
    testWidgets(
      'announces polling-stopped once, not again on later resend transitions',
      (tester) async {
        final announced = <String>[];
        tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (Object? message) async {
                if (message is Map) {
                  final data = message['data'];
                  if (data is Map && data['message'] is String) {
                    announced.add(data['message'] as String);
                  }
                }
                return null;
              },
            );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                null,
              ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));

        await pumpVerificationScreen(
          tester,
          deviceCode: 'device-code',
          verifier: 'verifier',
          email: 'someone@example.test',
          stateStream: Stream<EmailVerificationState>.fromIterable(const [
            EmailVerificationState(status: EmailVerificationStatus.polling),
            EmailVerificationState(
              status: EmailVerificationStatus.pollingTimedOut,
            ),
            EmailVerificationState(
              status: EmailVerificationStatus.pollingTimedOut,
              resendStatus: ResendStatus.sending,
            ),
            EmailVerificationState(
              status: EmailVerificationStatus.pollingTimedOut,
              resendStatus: ResendStatus.unavailable,
            ),
          ]),
        );
        await tester.pumpAndSettle();

        expect(
          announced.where((m) => m == l10n.authVerificationPollingStopped),
          hasLength(1),
          reason:
              'polling-stopped must announce on entry only, not on every '
              'later resend transition while the status is unchanged',
        );
        expect(
          announced.where((m) => m == l10n.authVerificationResendUnavailable),
          hasLength(1),
        );
      },
    );

    // `failure` and `expired` both render red error text after the same async
    // resend, so both need the announcement `unavailable` already gets.
    // Otherwise the mildest outcome is the only one spoken.
    for (final (status, label) in <(ResendStatus, String)>[
      (ResendStatus.failure, 'failure'),
      (ResendStatus.expired, 'expired'),
    ]) {
      testWidgets('announces a resend $label to screen readers', (
        tester,
      ) async {
        final announced = <String>[];
        tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (Object? message) async {
                if (message is Map) {
                  final data = message['data'];
                  if (data is Map && data['message'] is String) {
                    announced.add(data['message'] as String);
                  }
                }
                return null;
              },
            );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                null,
              ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        final expected = status == ResendStatus.failure
            ? l10n.authVerificationResendFailed
            : l10n.authVerificationResendExpired;

        await pumpVerificationScreen(
          tester,
          deviceCode: 'device-code',
          verifier: 'verifier',
          email: 'someone@example.test',
          // Ends on pollingTimedOut so the polling spinner is gone and
          // pumpAndSettle can settle.
          stateStream: Stream<EmailVerificationState>.fromIterable([
            const EmailVerificationState(
              status: EmailVerificationStatus.pollingTimedOut,
            ),
            const EmailVerificationState(
              status: EmailVerificationStatus.pollingTimedOut,
              resendStatus: ResendStatus.sending,
            ),
            EmailVerificationState(
              status: EmailVerificationStatus.pollingTimedOut,
              resendStatus: status,
            ),
          ]),
        );
        await tester.pumpAndSettle();

        expect(
          announced.where((m) => m == expected),
          hasLength(1),
          reason:
              'a resend $label swaps in red error text after an async '
              'transition that moves no focus, so it must be announced',
        );
      });
    }

    // Guards the edge trigger specifically: widening listenWhen to a union of
    // fields would re-announce the failure every time any unrelated field
    // moved while resendStatus stayed put. That regression already happened
    // once on this branch.
    testWidgets('does not repeat the failure announcement while the status '
        'stays failure', (tester) async {
      final announced = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            (Object? message) async {
              if (message is Map) {
                final data = message['data'];
                if (data is Map && data['message'] is String) {
                  announced.add(data['message'] as String);
                }
              }
              return null;
            },
          );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );

      final l10n = lookupAppLocalizations(const Locale('en'));

      await pumpVerificationScreen(
        tester,
        deviceCode: 'device-code',
        verifier: 'verifier',
        email: 'someone@example.test',
        stateStream: Stream<EmailVerificationState>.fromIterable(const [
          EmailVerificationState(
            status: EmailVerificationStatus.pollingTimedOut,
            resendStatus: ResendStatus.sending,
          ),
          EmailVerificationState(
            status: EmailVerificationStatus.pollingTimedOut,
            resendStatus: ResendStatus.failure,
          ),
          EmailVerificationState(
            status: EmailVerificationStatus.pollingTimedOut,
            resendStatus: ResendStatus.failure,
            resendCooldownSeconds: 42,
          ),
          EmailVerificationState(
            status: EmailVerificationStatus.pollingTimedOut,
            resendStatus: ResendStatus.failure,
            resendCooldownSeconds: 41,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(
        announced.where((m) => m == l10n.authVerificationResendFailed),
        hasLength(1),
        reason:
            'the resend listeners must be edge-triggered on resendStatus '
            'alone, not on any field of the state',
      );
    });
  });

  group('close affordance', () {
    // The only exit from the polling screen, and the expired-resend copy tells
    // the user to start again without an icon-only X being able to say which
    // control does that.
    testWidgets('names the close action for assistive tech', (tester) async {
      final handle = tester.ensureSemantics();
      final l10n = lookupAppLocalizations(const Locale('en'));

      await pumpVerificationScreen(
        tester,
        deviceCode: 'device-code',
        verifier: 'verifier',
        email: 'someone@example.test',
        initialState: const EmailVerificationState(
          status: EmailVerificationStatus.polling,
        ),
      );
      await tester.pump();

      expect(
        find.ancestor(
          of: _divineIcon(DivineIconName.x),
          matching: find.bySemanticsLabel(l10n.commonClose),
        ),
        findsOneWidget,
        reason:
            'an icon-only X carries no meaning on its own; without '
            '`semanticLabel` a screen reader reaches an unnamed tap target',
      );
      handle.dispose();
    });

    testWidgets('names it Start over once verification has failed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final l10n = lookupAppLocalizations(const Locale('en'));

      await pumpVerificationScreen(
        tester,
        deviceCode: 'device-code',
        verifier: 'verifier',
        email: 'someone@example.test',
        initialState: const EmailVerificationState(
          status: EmailVerificationStatus.failure,
          errorCode: EmailVerificationError.pinFailed,
        ),
      );
      await tester.pump();

      // Scoped to the X: the failure screen also renders a labelled "Start
      // over" button, so an unscoped finder passes with the icon unlabeled.
      expect(
        find.ancestor(
          of: _divineIcon(DivineIconName.x),
          matching: find.bySemanticsLabel(l10n.authStartOver),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('keyboard reachability', () {
    // The screen sets `resizeToAvoidBottomInset: false`, so the layout does
    // not shrink when the keyboard opens. Unless the scroll view owns the
    // inset itself, the PIN field's submit button sits under the keyboard
    // with no gesture that can reach it.
    testWidgets('scrolls the PIN submit button clear of the keyboard', (
      tester,
    ) async {
      const viewport = Size(390, 760);
      const keyboardExtent = 300.0;
      final l10n = lookupAppLocalizations(const Locale('en'));

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = viewport;
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboardExtent);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        createTestWidget(
          deviceCode: 'test-device-code',
          verifier: 'test-verifier',
          email: 'user@example.com',
          initialState: const EmailVerificationState(
            status: EmailVerificationStatus.polling,
            pendingEmail: 'user@example.com',
          ),
        ),
      );
      await tester.pump();

      final submit = find.widgetWithText(
        DivineButton,
        l10n.authVerificationPinSubmit,
      );
      expect(submit, findsOneWidget);

      await tester.dragUntilVisible(
        submit,
        find.byType(CustomScrollView),
        const Offset(0, -80),
      );
      await tester.pump();

      expect(
        tester.getRect(submit).bottom,
        lessThanOrEqualTo(viewport.height - keyboardExtent),
        reason: 'the submit button must come to rest above the keyboard',
      );
    });

    // The floating close button clears the content by a padding derived from
    // the button's own box, which follows the icon text scale. A fixed value
    // lets the button sit on the content once the scale grows.
    testWidgets('keeps the close button clear of the content at large text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 560);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            email: 'user@example.com',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.polling,
              pendingEmail: 'user@example.com',
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester.getRect(find.byType(DivineIconButton)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(DivineSticker)).top),
        reason: 'the close button must not overlap the content it floats over',
      );
    });

    // Success and error are `Spacer`-centred columns. Before the screen owned
    // the scrolling they had no scroll view at all, so a short viewport at a
    // large text scale overflowed instead of scrolling.
    testWidgets('scrolls the failure state instead of overflowing', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 480);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: createTestWidget(
            deviceCode: 'test-device-code',
            verifier: 'test-verifier',
            initialState: const EmailVerificationState(
              status: EmailVerificationStatus.failure,
              errorCode: EmailVerificationError.pollFailed,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(CustomScrollView), findsOneWidget);
    });
  });

  group('keyboard dismissal', () {
    const pollingState = EmailVerificationState(
      status: EmailVerificationStatus.polling,
      pendingEmail: 'user@example.com',
    );

    testWidgets('unfocuses the PIN field when tapping the content outside it', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));

      await pumpVerificationScreen(
        tester,
        deviceCode: 'test-device-code',
        verifier: 'test-verifier',
        email: 'user@example.com',
        initialState: pollingState,
      );
      await tester.pump();

      final editable = find.byType(EditableText);
      await tester.tap(editable);
      await tester.pump();
      expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);

      await tester.tap(find.text(l10n.authVerificationPinPrompt));
      await tester.pump();

      expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isFalse);
    });

    testWidgets('unfocuses the PIN field when dragging the screen', (
      tester,
    ) async {
      await pumpVerificationScreen(
        tester,
        deviceCode: 'test-device-code',
        verifier: 'test-verifier',
        email: 'user@example.com',
        platform: TargetPlatform.iOS,
        surfaceSize: const Size(1200, 2600),
        initialState: pollingState,
      );
      await tester.pump();

      final editable = find.byType(EditableText);
      await tester.tap(editable);
      await tester.pump();
      expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -80));
      await tester.pump();

      expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isFalse);
    });
  });

  group('token mode', () {
    testWidgets(
      'signed-in accounts verify an incoming token and stay signed in',
      (tester) async {
        // An account that signed up without waiting for confirmation opens
        // the link later: it is already in, so it lands back in the app
        // rather than on a sign-in screen.
        when(
          () => mockAuthService.authState,
        ).thenReturn(AuthState.authenticated);
        await pumpVerificationScreen(tester, token: 'verification-token');
        await tester.pumpAndSettle();

        verify(
          () => mockCubit.verifyEmailToken(token: 'verification-token'),
        ).called(1);
        expect(find.text('Explore popular'), findsOneWidget);
        expect(find.textContaining('Login Options'), findsNothing);
      },
    );

    testWidgets(
      'announces unlocked DMs when the signed-in account becomes confirmed',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final confirmation = _MockEmailConfirmationCubit();
        const account =
            'a3c1e0b6f7d2948e5c1b0a9f8e7d6c5b4a3928170f6e5d4c3b2a19087f6e5d4c';
        var status = EmailConfirmationStatus.unconfirmed;
        when(() => confirmation.state).thenAnswer(
          (_) => EmailConfirmationState(
            account: account,
            status: status,
            email: 'you@example.com',
          ),
        );
        when(confirmation.refresh).thenAnswer((_) async {
          status = EmailConfirmationStatus.confirmed;
        });
        when(
          () => mockAuthService.authState,
        ).thenReturn(AuthState.authenticated);

        await pumpVerificationScreen(
          tester,
          token: 'verification-token',
          emailConfirmationCubit: confirmation,
        );
        await tester.pumpAndSettle();

        verify(confirmation.refresh).called(1);
        expect(find.text(l10n.emailConfirmationDone), findsOneWidget);
      },
    );

    testWidgets(
      'uses neutral copy when the signed-in account was already confirmed',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final confirmation = _MockEmailConfirmationCubit();
        when(confirmation.refresh).thenAnswer((_) async {});
        when(() => confirmation.state).thenReturn(
          const EmailConfirmationState(
            account: 'a3c1e0b6f7d2948e5c1b0a9f8e7d6c5b4a3928170f6e5d4c3b2a19087f6e5d4c',
            status: EmailConfirmationStatus.confirmed,
            email: 'you@example.com',
          ),
        );
        when(
          () => mockAuthService.authState,
        ).thenReturn(AuthState.authenticated);

        await pumpVerificationScreen(
          tester,
          token: 'verification-token',
          emailConfirmationCubit: confirmation,
        );
        await tester.pumpAndSettle();

        verify(confirmation.refresh).called(1);
        expect(find.text(l10n.emailConfirmationDone), findsNothing);
        expect(find.text(l10n.emailConfirmationLinkConfirmed), findsOneWidget);
      },
    );

    testWidgets(
      'uses neutral copy when the link confirmed some other address',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final confirmation = _MockEmailConfirmationCubit();
        when(confirmation.refresh).thenAnswer((_) async {});
        when(() => confirmation.state).thenReturn(
          const EmailConfirmationState(
            account: 'a3c1e0b6f7d2948e5c1b0a9f8e7d6c5b4a3928170f6e5d4c3b2a19087f6e5d4c',
            status: EmailConfirmationStatus.unconfirmed,
            email: 'you@example.com',
          ),
        );
        when(
          () => mockAuthService.authState,
        ).thenReturn(AuthState.authenticated);

        await pumpVerificationScreen(
          tester,
          token: 'verification-token',
          emailConfirmationCubit: confirmation,
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.emailConfirmationDone), findsNothing);
        expect(find.text(l10n.emailConfirmationLinkConfirmed), findsOneWidget);
      },
    );

    testWidgets('anonymous accounts securing an email still go to sign-in', (
      tester,
    ) async {
      when(() => mockAuthService.authState).thenReturn(AuthState.authenticated);
      when(() => mockAuthService.isAnonymous).thenReturn(true);
      await pumpVerificationScreen(tester, token: 'verification-token');
      await tester.pumpAndSettle();

      verify(
        () => mockCubit.verifyEmailToken(token: 'verification-token'),
      ).called(1);
      expect(find.textContaining('Login Options'), findsOneWidget);
    });

    // Reachable via token + persisted record: the screen latches token mode,
    // then `_initTokenModeWithPersistenceCheck` calls `startPolling`, arming
    // the 15-minute timeout. The URL carries no deviceCode, so `isPollingMode`
    // is false and the timed-out screen used to render nothing at all.
    testWidgets('explains why polling stopped in token mode', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      when(() => mockPendingVerification.load()).thenAnswer(
        (_) async => PendingVerification(
          deviceCode: 'persisted-device-code',
          verifier: 'persisted-verifier',
          email: 'someone@example.test',
          createdAt: DateTime.utc(2026),
        ),
      );

      await pumpVerificationScreen(
        tester,
        token: 'verification-token',
        stateStream: Stream<EmailVerificationState>.fromIterable(const [
          EmailVerificationState(status: EmailVerificationStatus.polling),
          EmailVerificationState(
            status: EmailVerificationStatus.pollingTimedOut,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.authVerificationPollingStopped), findsOneWidget);
    });

    testWidgets(
      'clears the pending record exactly once when success lands after '
      'polling',
      (tester) async {
        // _handleSuccess clears the pending record itself, then calls
        // _handleTokenModeSuccess(clearPending: false) — pins that dedup so
        // a token-mode success never clears twice in the same flow.
        when(() => mockPendingVerification.load()).thenAnswer(
          (_) async => PendingVerification(
            deviceCode: 'persisted-device-code',
            verifier: 'persisted-verifier',
            email: 'user@example.com',
            createdAt: DateTime.utc(2026),
          ),
        );
        when(
          () => mockCubit.startPolling(
            deviceCode: any(named: 'deviceCode'),
            verifier: any(named: 'verifier'),
            email: any(named: 'email'),
          ),
        ).thenReturn(null);

        await pumpVerificationScreen(
          tester,
          token: 'verification-token',
          stateStream: Stream<EmailVerificationState>.fromIterable(const [
            EmailVerificationState(status: EmailVerificationStatus.polling),
            EmailVerificationState(status: EmailVerificationStatus.success),
          ]),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Login Options'), findsOneWidget);
        verify(() => mockPendingVerification.clearAttempt(any())).called(1);
      },
    );
  });

  group('resend affordance', () {
    // `Semantics(button: true)` wrapping `ExcludeSemantics(child:
    // GestureDetector(onTap: ...))` drops the detector's own
    // `SemanticsAction.tap` along with the subtree, so the node announces a
    // button VoiceOver cannot activate. `tester.tap` does not catch it — a
    // real touch still reaches the handler — so assert the action itself.
    testWidgets('exposes a tap action to assistive tech', (tester) async {
      final handle = tester.ensureSemantics();
      final l10n = lookupAppLocalizations(const Locale('en'));

      await pumpVerificationScreen(
        tester,
        deviceCode: 'device-code',
        verifier: 'verifier',
        email: 'someone@example.test',
        initialState: const EmailVerificationState(
          status: EmailVerificationStatus.polling,
          pendingEmail: 'someone@example.test',
        ),
      );
      await tester.pump();

      final resend = tester.getSemantics(
        find.bySemanticsLabel(l10n.authVerificationResend),
      );
      expect(
        resend.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
        reason:
            'the resend link announces itself as a button, so it has to carry '
            'the tap action that activating it depends on',
      );
      handle.dispose();
    });

    // The cooldown state deliberately drops the action: the node stays
    // labelled and flagged disabled rather than silently tappable.
    testWidgets('drops the tap action while cooling down', (tester) async {
      final handle = tester.ensureSemantics();
      final l10n = lookupAppLocalizations(const Locale('en'));

      await pumpVerificationScreen(
        tester,
        deviceCode: 'device-code',
        verifier: 'verifier',
        email: 'someone@example.test',
        initialState: const EmailVerificationState(
          status: EmailVerificationStatus.polling,
          pendingEmail: 'someone@example.test',
          resendStatus: ResendStatus.cooldown,
          resendCooldownSeconds: 120,
        ),
      );
      await tester.pump();

      final resend = tester.getSemantics(
        find.bySemanticsLabel(l10n.authVerificationResendCooldown('2:00')),
      );
      expect(
        resend.getSemanticsData().hasAction(SemanticsAction.tap),
        isFalse,
      );
      handle.dispose();
    });
  });
}
