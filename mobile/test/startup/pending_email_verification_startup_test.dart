// ABOUTME: Startup-level regression tests for persisted email verification restore
// ABOUTME: Exercises matching automatic identity routing through the real GoRouter

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/minor_account_review_status.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/router/router_refresh_listenable.dart';
import 'package:openvine/screens/auth/email_verification_screen.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/screens/explore/explore_screen.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/settings/support_center_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/startup/startup_phases.dart' as app;

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockPendingVerificationService extends Mock
    implements PendingVerificationService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(resetNavigationState);

  group('restorePendingEmailVerificationOnStartup', () {
    test(
      'matching automatic identity restores owner-bound pending before first frame',
      () async {
        const publicKeyHex =
            '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
        final authService = createMockAuthService();
        final pendingService = _MockPendingVerificationService();
        when(() => authService.authState).thenReturn(AuthState.authenticated);
        when(() => authService.isAuthenticated).thenReturn(true);
        when(() => authService.isAnonymous).thenReturn(true);
        when(() => authService.currentPublicKeyHex).thenReturn(publicKeyHex);
        when(() => authService.hasExpiredOAuthSession).thenReturn(false);
        when(pendingService.load).thenAnswer(
          (_) async => PendingVerification(
            attemptId: 'pending_verification_record_test',
            deviceCode: 'device-code',
            verifier: 'verifier',
            email: 'user@example.com',
            createdAt: DateTime.now(),
            ownerPublicKeyHex: publicKeyHex,
          ),
        );

        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(mockAuthService: authService),
            pendingVerificationServiceProvider.overrideWithValue(
              pendingService,
            ),
            currentMinorAccountReviewStatusProvider.overrideWith(
              (ref) async => MinorAccountReviewStatus.active(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await app.restorePendingEmailVerificationOnStartup(container);

        final uri = container
            .read(goRouterProvider)
            .routeInformationProvider
            .value
            .uri;
        expect(uri.path, '/verify-email');
        expect(uri.queryParameters, {
          'attempt': 'pending_verification_record_test',
          'restored': 'true',
        });
      },
    );

    test(
      'registered identity skips loading pending verification',
      () async {
        final authService = createMockAuthService();
        final pendingService = _MockPendingVerificationService();
        when(() => authService.authState).thenReturn(AuthState.authenticated);
        when(() => authService.isAuthenticated).thenReturn(true);
        when(() => authService.isAnonymous).thenReturn(false);
        when(
          () => authService.currentPublicKeyHex,
        ).thenReturn(testPubkeyFromSeed(1));
        when(() => authService.hasExpiredOAuthSession).thenReturn(false);
        when(pendingService.load).thenAnswer((_) async => null);

        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(mockAuthService: authService),
            pendingVerificationServiceProvider.overrideWithValue(
              pendingService,
            ),
          ],
        );
        addTearDown(container.dispose);

        await app.restorePendingEmailVerificationOnStartup(container);

        verifyNever(pendingService.load);
      },
    );

    // The order seen on device: a frame runs between auth reporting
    // `authenticated` and the pending record being read, so the router
    // already reports the feed or Explore instead of Welcome.
    group('after the router has left Welcome', () {
      final ownerPublicKeyHex = testPubkeyFromSeed(1);

      late AuthState authState;
      late StreamController<AuthState> authStates;
      late MockAuthService authService;
      late _MockPendingVerificationService pendingService;
      late ProviderContainer container;

      setUp(() {
        authState = AuthState.checking;
        authStates = StreamController<AuthState>.broadcast();
        addTearDown(authStates.close);
        authService = createMockAuthService();
        when(() => authService.authState).thenAnswer((_) => authState);
        when(
          () => authService.isAuthenticated,
        ).thenAnswer((_) => authState == AuthState.authenticated);
        when(() => authService.isAnonymous).thenReturn(true);
        when(
          () => authService.currentPublicKeyHex,
        ).thenReturn(ownerPublicKeyHex);
        when(() => authService.hasExpiredOAuthSession).thenReturn(false);
        when(
          () => authService.authStateStream,
        ).thenAnswer((_) => authStates.stream);
        pendingService = _MockPendingVerificationService();
        when(pendingService.load).thenAnswer(
          (_) async => PendingVerification(
            attemptId: 'pending_verification_record_test',
            deviceCode: 'device-code',
            verifier: 'verifier',
            email: 'user@example.com',
            createdAt: DateTime.now(),
            ownerPublicKeyHex: ownerPublicKeyHex,
          ),
        );
      });

      /// Mounts a router with the app's redirect and auth refresh on its
      /// cold-start location, then finishes auth restore the way AuthService
      /// does, so the redirect moves the account off Welcome before the
      /// startup restore runs. Pages are placeholders: only locations matter.
      Future<GoRouter> coldStart(
        WidgetTester tester, {
        required bool hasFollowing,
        bool classicsEnrolled = false,
      }) async {
        final prefs = createMockSharedPreferences();
        when(
          () => prefs.containsKey(ClassicsWarmup.storageKey(ownerPublicKeyHex)),
        ).thenReturn(classicsEnrolled);
        container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(
              mockAuthService: authService,
              mockSharedPreferences: prefs,
            ),
            pendingVerificationServiceProvider.overrideWithValue(
              pendingService,
            ),
            currentMinorAccountReviewStatusProvider.overrideWith(
              (ref) async => MinorAccountReviewStatus.active(),
            ),
            currentAccountDeletionAttemptProvider.overrideWith(
              (ref) async => null,
            ),
            hasFollowingInCacheProvider.overrideWithValue(hasFollowing),
            goRouterProvider.overrideWith((ref) {
              final refresh = RouterRefreshListenable(
                authService.authStateStream,
              );
              final router = GoRouter(
                initialLocation: WelcomeScreen.path,
                refreshListenable: refresh,
                redirect: (_, state) => appRouterRedirect(ref, state),
                routes: [
                  for (final path in [
                    WelcomeScreen.path,
                    VideoFeedPage.pathWithIndex,
                    ExploreScreen.pathTabSubpath,
                    EmailVerificationScreen.path,
                    SupportCenterScreen.path,
                  ])
                    GoRoute(
                      path: path,
                      builder: (_, _) => Scaffold(body: Text(path)),
                    ),
                ],
              );
              ref.onDispose(() {
                router.dispose();
                unawaited(refresh.dispose());
              });
              return router;
            }),
          ],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          container.dispose();
        });
        await container.read(currentAccountDeletionAttemptProvider.future);
        await container.read(currentMinorAccountReviewStatusProvider.future);
        final router = container.read(goRouterProvider);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();
        expect(_path(router), WelcomeScreen.path);

        authState = AuthState.authenticated;
        authStates.add(AuthState.authenticated);
        await tester.pump();
        await tester.pump();
        return router;
      }

      for (final (hasFollowing, classicsEnrolled, landing) in [
        (true, false, VideoFeedPage.pathForIndex(0)),
        (false, false, ExploreScreen.pathForTab('popular')),
        // Generated keys join the Classics warm-up, so this is where most
        // app-created accounts land.
        (false, true, VideoFeedPage.pathForIndex(0)),
      ]) {
        testWidgets(
          'restores the owning automatic identity from the $landing landing'
          '${classicsEnrolled ? ' of a Classics warm-up account' : ''}',
          (tester) async {
            final router = await coldStart(
              tester,
              hasFollowing: hasFollowing,
              classicsEnrolled: classicsEnrolled,
            );
            expect(_path(router), landing);

            await app.restorePendingEmailVerificationOnStartup(container);
            await tester.pump();

            final uri = router.routeInformationProvider.value.uri;
            expect(uri.path, EmailVerificationScreen.path);
            expect(uri.queryParameters, {
              'attempt': 'pending_verification_record_test',
              'restored': 'true',
            });
          },
        );
      }

      testWidgets('keeps a screen something else opened', (tester) async {
        final router = await coldStart(tester, hasFollowing: true);
        router.go(SupportCenterScreen.path);
        await tester.pump();
        expect(_path(router), SupportCenterScreen.path);

        await app.restorePendingEmailVerificationOnStartup(container);
        await tester.pump();

        expect(_path(router), SupportCenterScreen.path);
      });
    });
  });
}

String _path(GoRouter router) => router.routeInformationProvider.value.uri.path;
