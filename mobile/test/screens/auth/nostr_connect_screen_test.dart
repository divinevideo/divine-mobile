// ABOUTME: Widget tests for NostrConnectScreen.
// ABOUTME: Route constants plus the skeleton-loading vs real-QR state contract.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/auth/nostr_connect_screen.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/widgets/auth_back_button.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrConnectSession extends Mock implements NostrConnectSession {}

class _RecordingAnalyticsSink extends NoOpAnalyticsEventSink {
  final events = <Map<String, Object>>[];

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async => events.add({'name': name, ...parameters});
}

/// The [GestureDetector] wrapping the action-bar button labelled [label].
/// `onTap` is `null` while the session is loading, so this reads the fix that
/// keeps the button inert to both touch and screen readers.
GestureDetector _actionButton(WidgetTester tester, String label) {
  return tester.widget<GestureDetector>(
    find
        .ancestor(of: find.text(label), matching: find.byType(GestureDetector))
        .first,
  );
}

void main() {
  group('NostrConnectScreen route constants', () {
    test('has correct path', () {
      expect(NostrConnectScreen.path, equals('/nostr-connect'));
    });

    test('has correct route name', () {
      expect(NostrConnectScreen.routeName, equals('nostr-connect'));
    });
  });

  group('NostrConnectScreen loading contract', () {
    late _MockAuthService mockAuthService;

    setUp(() {
      mockAuthService = _MockAuthService();
      // dispose() reads this before deciding whether to cancel the session.
      when(
        () => mockAuthService.isNostrConnectCallbackHandoffActive,
      ).thenReturn(false);
    });

    Widget createTestWidget({AuthAnalyticsTracker? analyticsTracker}) {
      return ProviderScope(
        overrides: [
          ...getStandardTestOverrides(mockAuthService: mockAuthService),
          if (analyticsTracker != null)
            authAnalyticsTrackerProvider.overrideWithValue(analyticsTracker),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          routerConfig: GoRouter(
            initialLocation: NostrConnectScreen.path,
            routes: [
              GoRoute(path: '/', builder: (_, _) => const Scaffold()),
              GoRoute(
                path: NostrConnectScreen.path,
                builder: (_, _) => const NostrConnectScreen(),
              ),
            ],
          ),
        ),
      );
    }

    testWidgets('generating state skeletonizes and omits the real QR encoder', (
      tester,
    ) async {
      when(() => mockAuthService.nostrConnectUrl).thenReturn(null);
      when(() => mockAuthService.nostrConnectState).thenReturn(null);
      // Never resolves, so the screen stays in the generating state.
      when(
        () => mockAuthService.initiateNostrConnect(),
      ).thenAnswer((_) => Completer<NostrConnectSession>().future);

      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));

      // Skeleton.replace must swap the QR out entirely — otherwise the
      // encoder would run over the empty placeholder payload.
      expect(find.byType(QrImageView), findsNothing);
      expect(
        tester.widget<Skeletonizer>(find.bySubtype<Skeletonizer>()).enabled,
        isTrue,
      );
      expect(find.text(l10n.authGeneratingConnection), findsOneWidget);

      // The action bar is inert: skeletonizer's ignorePointers stops touch,
      // and the null callbacks stop screen-reader taps.
      expect(_actionButton(tester, l10n.authCopyUrl).onTap, isNull);
      expect(_actionButton(tester, l10n.authShare).onTap, isNull);
      expect(_actionButton(tester, l10n.authAddBunker).onTap, isNull);
      expect(
        tester.getSemantics(find.text(l10n.authCopyUrl)),
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );

      // Unmount to run dispose() and cancel any pending timers.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('listening state renders the real QR and a live action bar', (
      tester,
    ) async {
      const connectUrl =
          'nostrconnect://abc123?relay=wss://relay.example.com&secret=xyz';
      when(() => mockAuthService.nostrConnectUrl).thenReturn(connectUrl);
      when(
        () => mockAuthService.nostrConnectState,
      ).thenReturn(NostrConnectState.listening);
      // Never resolves, so the screen stays in the listening state.
      when(
        () => mockAuthService.waitForNostrConnectResponse(),
      ).thenAnswer((_) => Completer<AuthResult>().future);

      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));

      // Skeleton.replace is off, so the real QR encoder is built (not the
      // shimmer placeholder shown while generating).
      expect(find.byType(QrImageView), findsOneWidget);
      expect(
        tester.widget<Skeletonizer>(find.bySubtype<Skeletonizer>()).enabled,
        isFalse,
      );
      // The action bar is live again once loaded.
      expect(_actionButton(tester, l10n.authCopyUrl).onTap, isNotNull);
      expect(_actionButton(tester, l10n.authAddBunker).onTap, isNotNull);
      expect(
        tester.getSemantics(find.text(l10n.authCopyUrl)),
        isSemantics(
          label: l10n.authCopyUrl,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('does not render bunker service exception text on failure', (
      tester,
    ) async {
      const connectUrl =
          'nostrconnect://abc123?relay=wss://relay.example.com&secret=xyz';
      const bunkerUrl =
          'bunker://aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
          '?relay=wss://relay.example.com';
      const serviceError =
          'Bunker connection failed: SocketException(secret details)';
      when(() => mockAuthService.nostrConnectUrl).thenReturn(connectUrl);
      when(
        () => mockAuthService.nostrConnectState,
      ).thenReturn(NostrConnectState.listening);
      when(
        () => mockAuthService.waitForNostrConnectResponse(),
      ).thenAnswer((_) => Completer<AuthResult>().future);
      when(() => mockAuthService.cancelNostrConnect()).thenReturn(null);
      when(
        () => mockAuthService.connectWithBunker(bunkerUrl),
      ).thenAnswer((_) async => AuthResult.failure(serviceError));

      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.ensureVisible(find.text(l10n.authAddBunker));
      await tester.tap(find.text(l10n.authAddBunker));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byType(TextField), bunkerUrl);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(l10n.authFailedToConnect), findsOneWidget);
      expect(find.text(serviceError), findsNothing);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('QR cleanup failure shows account recovery copy and '
        'a retry clears it before a different failure', (tester) async {
      const connectUrl =
          'nostrconnect://abc123?relay=wss://relay.example.com&secret=xyz';
      when(() => mockAuthService.nostrConnectUrl).thenReturn(connectUrl);
      when(() => mockAuthService.nostrConnectState).thenReturn(
        NostrConnectState.listening,
      );
      when(() => mockAuthService.waitForNostrConnectResponse()).thenAnswer(
        (_) async => const AuthResult(
          success: false,
          failureReason: AuthFailureReason.accountCleanupFailed,
        ),
      );

      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.authAccountCleanupFailed), findsOneWidget);
      expect(find.text(l10n.authNostrConnectSetupFailed), findsNothing);
      expect(find.text(l10n.authUnknownError), findsNothing);
      expect(find.byType(NostrConnectScreen), findsOneWidget);

      final session = _MockNostrConnectSession();
      when(() => session.connectUrl).thenReturn(connectUrl);
      when(() => session.stateStream).thenAnswer(
        (_) => const Stream<NostrConnectState>.empty(),
      );
      when(() => mockAuthService.initiateNostrConnect()).thenAnswer(
        (_) async => session,
      );
      when(() => mockAuthService.waitForNostrConnectResponse()).thenAnswer(
        (_) async => AuthResult.nostrConnectFailure(
          NostrConnectFailureReason.postConnectFailed,
        ),
      );
      await tester.tap(find.text(l10n.authTryAgain));
      await tester.pump();
      await tester.pump();

      expect(find.text(l10n.authAccountCleanupFailed), findsNothing);
      expect(find.text(l10n.authNostrConnectSetupFailed), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('records a pasted bunker URL that fails to connect', (
      tester,
    ) async {
      const connectUrl =
          'nostrconnect://abc123?relay=wss://relay.example.com&secret=xyz';
      const bunkerUrl =
          'bunker://aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
          '?relay=wss://relay.example.com';
      final sink = _RecordingAnalyticsSink();
      when(() => mockAuthService.nostrConnectUrl).thenReturn(connectUrl);
      when(
        () => mockAuthService.nostrConnectState,
      ).thenReturn(NostrConnectState.listening);
      when(
        () => mockAuthService.waitForNostrConnectResponse(),
      ).thenAnswer((_) => Completer<AuthResult>().future);
      when(() => mockAuthService.cancelNostrConnect()).thenReturn(null);
      when(
        () => mockAuthService.connectWithBunker(bunkerUrl),
      ).thenAnswer((_) async => AuthResult.failure('stubbed'));

      await tester.pumpWidget(
        createTestWidget(
          analyticsTracker: AuthAnalyticsTracker(
            analytics: sink,
            collectionAllowed: () => true,
          ),
        ),
      );
      await tester.pump();
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.ensureVisible(find.text(l10n.authAddBunker));
      await tester.tap(find.text(l10n.authAddBunker));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byType(TextField), bunkerUrl);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 500));

      expect(sink.events, [
        {
          'name': 'auth_method_started',
          'method': 'nostr_bunker',
          'flow': 'sign_in',
        },
        {
          'name': 'auth_method_completed',
          'method': 'nostr_bunker',
          'flow': 'sign_in',
          'outcome': 'failure',
          'failure_reason': 'nostr_sign_in_failed',
        },
      ]);
      await tester.pumpWidget(const SizedBox());
    });

    for (final cleanupRefused in [true, false]) {
      testWidgets(
        cleanupRefused
            ? 'records a pasted bunker sign-in whose account cleanup is refused'
            : 'records a pasted bunker sign-in that throws',
        (tester) async {
          const connectUrl =
              'nostrconnect://abc123?relay=wss://relay.example.com&secret=xyz';
          const bunkerUrl =
              'bunker://aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
              '?relay=wss://relay.example.com';
          final sink = _RecordingAnalyticsSink();
          when(() => mockAuthService.nostrConnectUrl).thenReturn(connectUrl);
          when(
            () => mockAuthService.nostrConnectState,
          ).thenReturn(NostrConnectState.listening);
          when(
            () => mockAuthService.waitForNostrConnectResponse(),
          ).thenAnswer((_) => Completer<AuthResult>().future);
          when(() => mockAuthService.cancelNostrConnect()).thenReturn(null);
          when(() => mockAuthService.connectWithBunker(bunkerUrl)).thenAnswer((
            _,
          ) async {
            if (cleanupRefused) {
              throw const UserDataCleanupException('Private storage detail');
            }
            throw Exception('relay unreachable');
          });

          await tester.pumpWidget(
            createTestWidget(
              analyticsTracker: AuthAnalyticsTracker(
                analytics: sink,
                collectionAllowed: () => true,
              ),
            ),
          );
          await tester.pump();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.ensureVisible(find.text(l10n.authAddBunker));
          await tester.tap(find.text(l10n.authAddBunker));
          await tester.pump(const Duration(milliseconds: 500));
          await tester.enterText(find.byType(TextField), bunkerUrl);
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pump(const Duration(milliseconds: 500));

          expect(sink.events, [
            {
              'name': 'auth_method_started',
              'method': 'nostr_bunker',
              'flow': 'sign_in',
            },
            {
              'name': 'auth_method_completed',
              'method': 'nostr_bunker',
              'flow': 'sign_in',
              'outcome': 'failure',
              'failure_reason': cleanupRefused
                  ? 'accountCleanupFailed'
                  : 'unexpected',
            },
          ]);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }

    for (final throwsCleanup in [false, true]) {
      testWidgets('paste-bunker cleanup failure shows account recovery copy '
          '(throws: $throwsCleanup)', (tester) async {
        const connectUrl =
            'nostrconnect://abc123?relay=wss://relay.example.com&secret=xyz';
        const bunkerUrl =
            'bunker://aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
            '?relay=wss://relay.example.com';
        when(() => mockAuthService.nostrConnectUrl).thenReturn(connectUrl);
        when(() => mockAuthService.nostrConnectState).thenReturn(
          NostrConnectState.listening,
        );
        when(() => mockAuthService.waitForNostrConnectResponse()).thenAnswer(
          (_) => Completer<AuthResult>().future,
        );
        when(() => mockAuthService.cancelNostrConnect()).thenReturn(null);
        when(() => mockAuthService.connectWithBunker(bunkerUrl)).thenAnswer(
          (_) async {
            if (throwsCleanup) {
              throw const UserDataCleanupException('Private storage detail');
            }
            return const AuthResult(
              success: false,
              failureReason: AuthFailureReason.accountCleanupFailed,
            );
          },
        );

        await tester.pumpWidget(createTestWidget());
        await tester.pump();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.ensureVisible(find.text(l10n.authAddBunker));
        await tester.tap(find.text(l10n.authAddBunker));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.enterText(find.byType(TextField), bunkerUrl);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text(l10n.authAccountCleanupFailed), findsOneWidget);
        expect(find.text(l10n.authFailedToConnect), findsNothing);
        expect(find.text('Private storage detail'), findsNothing);
        expect(find.byType(NostrConnectScreen), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets(
      'does not set state after disposal while cancelling a signer subscription',
      (tester) async {
        const connectUrl =
            'nostrconnect://abc123?relay=wss://relay.example.com&secret=xyz';
        const bunkerUrl =
            'bunker://aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
            '?relay=wss://relay.example.com';
        final cancellation = Completer<void>();
        final stateController = StreamController<NostrConnectState>(
          onCancel: () => cancellation.future,
        );
        addTearDown(() {
          // Release the gate and don't await close(): after an early failure
          // it would wait on onCancel, or on a controller never listened to.
          if (!cancellation.isCompleted) cancellation.complete();
          stateController.close().ignore();
        });

        when(() => mockAuthService.nostrConnectUrl).thenReturn(connectUrl);
        when(
          () => mockAuthService.nostrConnectState,
        ).thenReturn(NostrConnectState.listening);
        when(
          () => mockAuthService.nostrConnectStateStream,
        ).thenAnswer((_) => stateController.stream);
        when(
          () => mockAuthService.waitForNostrConnectResponse(),
        ).thenAnswer((_) => Completer<AuthResult>().future);
        when(() => mockAuthService.cancelNostrConnect()).thenReturn(null);

        await tester.pumpWidget(createTestWidget());
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.ensureVisible(find.text(l10n.authAddBunker));
        await tester.tap(find.text(l10n.authAddBunker));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.enterText(find.byType(TextField), bunkerUrl);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        // Positive control: the handoff is parked on the awaited cancel.
        verify(() => mockAuthService.cancelNostrConnect()).called(1);
        expect(stateController.hasListener, isFalse);

        await tester.pumpWidget(const SizedBox());
        cancellation.complete();
        await tester.pump();

        expect(tester.takeException(), isNull);
        verifyNever(() => mockAuthService.connectWithBunker(any()));
      },
    );

    testWidgets('connected state stays skeletonized with an inert action bar', (
      tester,
    ) async {
      const connectUrl =
          'nostrconnect://abc123?relay=wss://relay.example.com&secret=xyz';
      when(() => mockAuthService.nostrConnectUrl).thenReturn(connectUrl);
      when(
        () => mockAuthService.nostrConnectState,
      ).thenReturn(NostrConnectState.listening);
      // Resume subscribes to this stream; emitting `connected` drives the
      // screen into the authenticating branch this PR converted.
      when(() => mockAuthService.nostrConnectStateStream).thenAnswer(
        (_) => Stream<NostrConnectState>.value(NostrConnectState.connected),
      );
      when(
        () => mockAuthService.waitForNostrConnectResponse(),
      ).thenAnswer((_) => Completer<AuthResult>().future);

      await tester.pumpWidget(createTestWidget());
      await tester.pump(); // resume -> listening
      await tester.pump(); // stream emits connected -> rebuild
      await tester.pump(const Duration(seconds: 1)); // finish skeleton switch

      final l10n = lookupAppLocalizations(const Locale('en'));

      // The authenticating branch must keep isLoading: true — otherwise the
      // screen paints a live QR (and a tappable action bar) for a session that
      // has already been consumed.
      expect(find.text(l10n.authConnectedAuthenticating), findsOneWidget);
      expect(
        tester.widget<Skeletonizer>(find.bySubtype<Skeletonizer>()).enabled,
        isTrue,
      );
      expect(find.byType(QrImageView), findsNothing);
      // The dangerous one: a screen-reader tap here runs cancelNostrConnect().
      expect(_actionButton(tester, l10n.authAddBunker).onTap, isNull);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('chrome does not shift between loading and loaded', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final header = find.text(l10n.authCompatibleSignerApps);

      // Generating (loading): record the compatibility header offset.
      when(() => mockAuthService.nostrConnectUrl).thenReturn(null);
      when(() => mockAuthService.nostrConnectState).thenReturn(null);
      when(
        () => mockAuthService.initiateNostrConnect(),
      ).thenAnswer((_) => Completer<NostrConnectSession>().future);
      await tester.pumpWidget(createTestWidget());
      await tester.pump();
      final loadingOffset = tester.getTopLeft(header);
      await tester.pumpWidget(const SizedBox());

      // Listening (loaded): the same header must sit at the same offset —
      // the whole point of reusing one layout instead of two.
      when(() => mockAuthService.nostrConnectUrl).thenReturn(
        'nostrconnect://abc123?relay=wss://relay.example.com&secret=xyz',
      );
      when(
        () => mockAuthService.nostrConnectState,
      ).thenReturn(NostrConnectState.listening);
      when(
        () => mockAuthService.waitForNostrConnectResponse(),
      ).thenAnswer((_) => Completer<AuthResult>().future);
      await tester.pumpWidget(createTestWidget());
      await tester.pump();
      final loadedOffset = tester.getTopLeft(header);

      expect(loadedOffset, loadingOffset);

      await tester.pumpWidget(const SizedBox());
    });
  });

  group('NostrConnectScreen Back', () {
    const homeMarker = 'home';
    const welcomeMarker = 'welcome';
    late _MockAuthService mockAuthService;

    setUp(() {
      mockAuthService = _MockAuthService();
      when(
        () => mockAuthService.isNostrConnectCallbackHandoffActive,
      ).thenReturn(false);
      when(() => mockAuthService.nostrConnectUrl).thenReturn(null);
      when(() => mockAuthService.nostrConnectState).thenReturn(null);
      // Never resolves, so the screen stays in the generating state.
      when(
        mockAuthService.initiateNostrConnect,
      ).thenAnswer((_) => Completer<NostrConnectSession>().future);
    });

    Future<GoRouter> pumpRouted(
      WidgetTester tester, {
      required bool pushed,
    }) async {
      final router = GoRouter(
        initialLocation: pushed ? RoutePaths.welcome : NostrConnectScreen.path,
        routes: [
          GoRoute(
            path: RoutePaths.welcome,
            builder: (_, _) => const Scaffold(body: Text(welcomeMarker)),
          ),
          GoRoute(
            path: NostrConnectScreen.path,
            builder: (_, _) => const NostrConnectScreen(),
          ),
          ShellRoute(
            builder: (_, _, child) => child,
            routes: [
              GoRoute(
                path: '/home/:index',
                builder: (_, _) => const Scaffold(body: Text(homeMarker)),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: getStandardTestOverrides(mockAuthService: mockAuthService),
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      if (pushed) {
        unawaited(router.push<void>(NostrConnectScreen.path));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.byType(NostrConnectScreen), findsOneWidget);
      return router;
    }

    for (final pushed in [true, false]) {
      testWidgets('is ignored once sign-in has sent the app home '
          '(${pushed ? 'opened from welcome' : 'opened directly'})', (
        tester,
      ) async {
        final router = await pumpRouted(tester, pushed: pushed);

        router.go(VideoFeedPage.pathForIndex(0));
        // Lets the router accept the navigation without drawing a frame, so
        // the tab shell is current but has no navigator yet.
        await tester.idle();
        await tester.tap(find.byType(AuthBackButton));
        expect(tester.takeException(), isNull);

        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(homeMarker), findsOneWidget);
        expect(find.byType(NostrConnectScreen), findsNothing);
      });
    }

    testWidgets('returns to the page beneath it', (tester) async {
      await pumpRouted(tester, pushed: true);

      await tester.tap(find.byType(AuthBackButton));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(welcomeMarker), findsOneWidget);
      expect(find.byType(NostrConnectScreen), findsNothing);
    });

    testWidgets('opens welcome when nothing is beneath it', (tester) async {
      await pumpRouted(tester, pushed: false);

      await tester.tap(find.byType(AuthBackButton));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
      expect(find.text(welcomeMarker), findsOneWidget);
    });
  });
}
