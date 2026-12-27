// ABOUTME: Widget tests for the repository-backed crossposting settings screen.
// ABOUTME: Covers compact platform controls, OAuth feedback, and lifecycle refresh.

import 'dart:async';
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/crossposting_settings/crossposting_settings_cubit.dart';
import 'package:openvine/features/oauth/app_oauth_support.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:openvine/screens/settings/crossposting_settings_screen.dart';
import 'package:openvine/screens/settings/general_settings_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/crossposting_api_client.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/crossposting/crossposting_benefit_card.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/scroll.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockCrosspostingRepository extends Mock
    implements CrosspostingRepository {}

class _RecordingAnalyticsSink extends NoOpAnalyticsEventSink {
  final events = <({String name, Map<String, Object> parameters})>[];

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    events.add((name: name, parameters: parameters));
  }
}

final _testAuthStateProvider = StateProvider<AuthState>(
  (_) => AuthState.authenticated,
);

class _TestCurrentAuthState extends CurrentAuthState {
  @override
  AuthState build() => ref.watch(_testAuthStateProvider);
}

void main() {
  group(CrosspostingSettingsScreen, () {
    late _MockAuthService authService;
    late _MockCrosspostingRepository repository;
    final benefitButton = find.descendant(
      of: find.byType(CrosspostingBenefitCard),
      matching: find.byType(DivineButton),
    );
    late AppLocalizations l10n;

    setUpAll(() {
      registerFallbackValue(CrosspostingPlatform.instagram);
      registerFallbackValue(CrosspostingMode.disabled);
      registerFallbackValue(Uri());
    });

    setUp(() {
      authService = _MockAuthService();
      repository = _MockCrosspostingRepository();
      l10n = lookupAppLocalizations(const Locale('en'));
      when(() => authService.currentPublicKeyHex).thenReturn('pubkeyhex');
      when(() => authService.isRegistered).thenReturn(false);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      when(
        () => authService.authRpcCapability,
      ).thenReturn(AuthRpcCapability.unavailable);
      when(
        () => authService.authRpcCapabilityStream,
      ).thenAnswer((_) => const Stream<AuthRpcCapability>.empty());
      when(
        () => authService.authenticationSource,
      ).thenReturn(AuthenticationSource.automatic);
      when(repository.loadSettings).thenAnswer((_) async => _defaultEntries);
    });

    Widget buildApp({
      CrosspostingOAuthLauncher launchOAuth = _cancelOAuth,
      TextScaler textScaler = TextScaler.noScaling,
      Locale? locale,
      List<Override> additionalOverrides = const [],
    }) {
      final router = GoRouter(
        initialLocation: CrosspostingSettingsScreen.path,
        routes: [
          GoRoute(
            path: CrosspostingSettingsScreen.path,
            builder: (_, _) => CrosspostingSettingsScreen(
              launchOAuth: launchOAuth,
              nonceGenerator: () => 'test-nonce',
            ),
          ),
        ],
      );

      return ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          currentAuthStateProvider.overrideWith(_TestCurrentAuthState.new),
          crosspostingRepositoryProvider.overrideWithValue(repository),
          ...additionalOverrides,
        ],
        child: MaterialApp.router(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
        ),
      );
    }

    testWidgets('shows a localized signed-out state without loading', (
      tester,
    ) async {
      when(() => authService.currentPublicKeyHex).thenReturn(null);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingSignInRequired), findsOneWidget);
      verifyNever(repository.loadSettings);
    });

    testWidgets('waits for a signer that can sign', (tester) async {
      when(() => authService.canPublishNostrWritesNow).thenReturn(false);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingSignInRequired), findsOneWidget);
      verifyNever(repository.loadSettings);
    });

    testWidgets('loads for an account that is not a Divine OAuth '
        'registration', (tester) async {
      // setUp models a local-key account: isRegistered is false.
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingSignInRequired), findsNothing);
      verify(repository.loadSettings).called(1);
    });

    testWidgets('shows disabled providers without offering a connection', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer(
        (_) async => [
          for (final platform in [
            CrosspostingPlatform.tiktok,
            CrosspostingPlatform.youtube,
          ])
            CrosspostingPlatformSettings(
              platform: platform,
              enabled: false,
              connection: platform == CrosspostingPlatform.youtube
                  ? const CrosspostingConnection(
                      id: 'paused',
                      externalAccountName: 'Linked channel',
                      platform: CrosspostingPlatform.youtube,
                      status: CrosspostingConnectionStatus.connected,
                    )
                  : null,
              supportsAutomatic: false,
              mode: CrosspostingMode.disabled,
            ),
        ],
      );
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      expect(find.text('TikTok'), findsOneWidget);
      expect(find.text('YouTube'), findsOneWidget);
      expect(find.text(l10n.crosspostingUnavailable), findsNWidgets(2));
      expect(find.text('Linked channel'), findsOneWidget);
      expect(find.text(l10n.crosspostingDisconnect), findsOneWidget);
      expect(find.text(l10n.crosspostingConnect), findsNothing);
      expect(find.byType(CrosspostingBenefitCard), findsNothing);
    });

    testWidgets(
      'lets a creator switch from an expired automatic account to a '
      'connected replacement',
      (tester) async {
        when(repository.loadSettings).thenAnswer(
          (_) async => const [
            CrosspostingPlatformSettings(
              platform: CrosspostingPlatform.instagram,
              supportsAutomatic: true,
              connection: CrosspostingConnection(
                id: 'expired',
                platform: CrosspostingPlatform.instagram,
                status: CrosspostingConnectionStatus.needsReauth,
                externalAccountName: 'old.account',
              ),
              activeConnection: CrosspostingConnection(
                id: 'replacement',
                platform: CrosspostingPlatform.instagram,
                status: CrosspostingConnectionStatus.connected,
                externalAccountName: 'new.account',
              ),
              mode: CrosspostingMode.automatic,
            ),
          ],
        );
        when(
          () => repository.setMode(
            CrosspostingPlatform.instagram,
            CrosspostingMode.manual,
          ),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('old.account'), findsOneWidget);
        expect(find.text(l10n.crosspostingReconnect), findsOneWidget);
        expect(find.text(l10n.crosspostingModeManual), findsOneWidget);

        await tester.tap(find.text(l10n.crosspostingModeManual));
        await tester.pumpAndSettle();

        verify(
          () => repository.setMode(
            CrosspostingPlatform.instagram,
            CrosspostingMode.manual,
          ),
        ).called(1);
        expect(find.text('new.account'), findsOneWidget);
        expect(find.text(l10n.crosspostingDisconnect), findsOneWidget);
      },
    );

    testWidgets('reacts to mounted sign-out and sign-in transitions', (
      tester,
    ) async {
      String? publicKey = 'first-pubkey';
      when(() => authService.currentPublicKeyHex).thenAnswer((_) => publicKey);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      expect(find.text('Instagram'), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(CrosspostingSettingsScreen)),
      );
      publicKey = null;
      container.read(_testAuthStateProvider.notifier).state =
          AuthState.unauthenticated;
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingSignInRequired), findsOneWidget);

      publicKey = 'second-pubkey';
      container.read(_testAuthStateProvider.notifier).state =
          AuthState.authenticated;
      await tester.pumpAndSettle();

      expect(find.text('Instagram'), findsOneWidget);
      verify(repository.loadSettings).called(2);
    });

    testWidgets('keeps the @ in front of a handle in Arabic', (tester) async {
      when(repository.loadSettings).thenAnswer(
        (_) async => const [
          CrosspostingPlatformSettings(
            platform: CrosspostingPlatform.instagram,
            supportsAutomatic: true,
            mode: CrosspostingMode.manual,
            connection: CrosspostingConnection(
              id: 'instagram-connection',
              platform: CrosspostingPlatform.instagram,
              status: CrosspostingConnectionStatus.connected,
              externalAccountName: '@creator',
            ),
          ),
        ],
      );

      await tester.pumpWidget(buildApp(locale: const Locale('ar')));
      await tester.pumpAndSettle();

      final line = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('@creator'),
          matching: find.byType(RichText),
        ),
      );
      final at = line.getOffsetForCaret(
        const TextPosition(offset: 0),
        Rect.zero,
      );
      final end = line.getOffsetForCaret(
        const TextPosition(offset: 8),
        Rect.zero,
      );
      expect(at.dx, lessThan(end.dx));
    });

    testWidgets('shows loading while the repository read is pending', (
      tester,
    ) async {
      final load = Completer<List<CrosspostingPlatformSettings>>();
      when(repository.loadSettings).thenAnswer((_) => load.future);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.byType(BrandedLoadingIndicator), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      load.complete(const []);
      await tester.pump();
    });

    testWidgets('renders compact connected, disconnected, and reauth rows', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('X'), findsOneWidget);
      expect(find.text('YouTube'), findsOneWidget);
      expect(find.text('TikTok'), findsNothing);
      expect(find.text('divine.creator'), findsOneWidget);
      expect(find.text('old.creator'), findsOneWidget);
      expect(find.text(l10n.crosspostingNotConnected), findsOneWidget);
      expect(find.text(l10n.crosspostingNeedsReconnect), findsOneWidget);
      expect(find.text(l10n.crosspostingDisconnect), findsOneWidget);
      expect(find.text(l10n.crosspostingConnect), findsOneWidget);
      expect(find.text(l10n.crosspostingReconnect), findsOneWidget);
    });

    testWidgets('fills only the action that needs doing', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      DivineButtonType typeOf(String label) => tester
          .widget<DivineButton>(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(DivineButton),
            ),
          )
          .type;

      expect(
        typeOf(l10n.crosspostingDisconnect),
        DivineButtonType.ghostSecondary,
      );
      expect(typeOf(l10n.crosspostingConnect), DivineButtonType.secondary);
      expect(typeOf(l10n.crosspostingReconnect), DivineButtonType.primary);
    });

    testWidgets('uses external account ID when a connected name is absent', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer(
        (_) async => const [
          CrosspostingPlatformSettings(
            platform: CrosspostingPlatform.x,
            supportsAutomatic: true,
            mode: CrosspostingMode.disabled,
            connection: CrosspostingConnection(
              id: 'x-connection',
              platform: CrosspostingPlatform.x,
              status: CrosspostingConnectionStatus.connected,
              externalAccountId: 'external-x-123',
            ),
          ),
        ],
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('external-x-123'), findsOneWidget);
    });

    testWidgets('uses localized Connected when account identity is absent', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer(
        (_) async => const [
          CrosspostingPlatformSettings(
            platform: CrosspostingPlatform.instagram,
            supportsAutomatic: true,
            mode: CrosspostingMode.disabled,
            connection: CrosspostingConnection(
              id: 'nameless-connection',
              platform: CrosspostingPlatform.instagram,
              status: CrosspostingConnectionStatus.connected,
            ),
          ),
        ],
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingConnected), findsOneWidget);
      expect(find.text(l10n.crosspostingNotConnected), findsNothing);
    });

    testWidgets('shows all modes and only the selected Manual copy', (
      tester,
    ) async {
      when(
        repository.loadSettings,
      ).thenAnswer((_) async => [_connected(mode: CrosspostingMode.manual)]);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingModeOff), findsOneWidget);
      expect(find.text(l10n.crosspostingModeManual), findsOneWidget);
      expect(find.text(l10n.crosspostingModeAutomatic), findsOneWidget);
      expect(find.text(l10n.crosspostingModeManualSubtitle), findsOneWidget);
      expect(find.text(l10n.crosspostingModeAutomaticSubtitle), findsNothing);
    });

    testWidgets('omits Automatic when the platform does not support it', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer(
        (_) async => [
          _connected(
            platform: CrosspostingPlatform.x,
            supportsAutomatic: false,
          ),
        ],
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingModeOff), findsOneWidget);
      expect(find.text(l10n.crosspostingModeManual), findsOneWidget);
      expect(find.text(l10n.crosspostingModeAutomatic), findsNothing);
    });

    testWidgets(
      'clamps stale automatic mode to manual on an unsupported platform',
      (tester) async {
        // The repository guarantees a stale automatic preference degrades to
        // manual before reaching the UI, so the screen surfaces Manual as the
        // selected mode and never offers the unsupported Automatic chip.
        when(repository.loadSettings).thenAnswer(
          (_) async => [
            _connected(
              platform: CrosspostingPlatform.x,
              supportsAutomatic: false,
              mode: CrosspostingMode.manual,
            ),
          ],
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(
          _modeControl(tester, CrosspostingPlatform.x).selected,
          CrosspostingMode.manual,
        );
        expect(find.text(l10n.crosspostingModeManual), findsOneWidget);
        expect(find.text(l10n.crosspostingModeAutomatic), findsNothing);
        expect(find.text(l10n.crosspostingModeAutomaticSubtitle), findsNothing);
      },
    );

    testWidgets('changes selected copy for Automatic and hides it for Off', (
      tester,
    ) async {
      when(
        repository.loadSettings,
      ).thenAnswer((_) async => [_connected(mode: CrosspostingMode.manual)]);
      when(() => repository.setMode(any(), any())).thenAnswer((_) async {});

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.crosspostingModeAutomatic));
      await tester.pumpAndSettle();

      verify(
        () => repository.setMode(
          CrosspostingPlatform.instagram,
          CrosspostingMode.automatic,
        ),
      ).called(1);
      expect(find.text(l10n.crosspostingModeAutomaticSubtitle), findsOneWidget);
      expect(find.text(l10n.crosspostingModeManualSubtitle), findsNothing);

      await tester.tap(find.text(l10n.crosspostingModeOff));
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingModeAutomaticSubtitle), findsNothing);
      expect(find.text(l10n.crosspostingModeManualSubtitle), findsNothing);
    });

    testWidgets('connect launches OAuth and refreshes the row', (tester) async {
      var loadCount = 0;
      when(repository.loadSettings).thenAnswer((_) async {
        loadCount++;
        return loadCount == 1 ? [_disconnected()] : [_connected()];
      });
      when(
        () => repository.startConnection(
          any(),
          returnUrl: any(named: 'returnUrl'),
        ),
      ).thenAnswer(
        (_) async => CrosspostingStart(
          authorizationUrl: Uri.parse('https://provider.example/oauth'),
          state: 'oauth-state',
        ),
      );
      Uri? launchedUrl;

      await tester.pumpWidget(
        buildApp(
          launchOAuth: (url) async {
            launchedUrl = url;
            return Uri.parse(
              'https://divine.video/app/callback'
              '?app_state=test-nonce'
              '&connection=connected&platform=instagram',
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.text(l10n.crosspostingBenefitConnect('Instagram')),
      );
      await tester.pumpAndSettle();

      expect(launchedUrl, Uri.parse('https://provider.example/oauth'));
      verify(
        () => repository.startConnection(
          CrosspostingPlatform.instagram,
          returnUrl: Uri.parse(
            'https://divine.video/app/callback?app_state=test-nonce',
          ),
        ),
      ).called(1);
      expect(find.text(l10n.crosspostingDisconnect), findsOneWidget);
    });

    testWidgets('reconnect uses the same OAuth start flow', (tester) async {
      when(repository.loadSettings).thenAnswer((_) async => [_needsReauth()]);
      when(
        () => repository.startConnection(
          any(),
          returnUrl: any(named: 'returnUrl'),
        ),
      ).thenAnswer(
        (_) async => CrosspostingStart(
          authorizationUrl: Uri.parse('https://provider.example/reauth'),
          state: 'oauth-state',
        ),
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('crossposting-action-youtube')),
      );
      await tester.pumpAndSettle();

      verify(
        () => repository.startConnection(
          CrosspostingPlatform.youtube,
          returnUrl: Uri.parse(
            'https://divine.video/app/callback?app_state=test-nonce',
          ),
        ),
      ).called(1);
    });

    testWidgets('disconnects the current connection and refreshes', (
      tester,
    ) async {
      var loadCount = 0;
      when(repository.loadSettings).thenAnswer((_) async {
        loadCount++;
        return loadCount == 1 ? [_connected()] : [_disconnected()];
      });
      when(() => repository.disconnect(any(), any())).thenAnswer((_) async {});

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('crossposting-action-instagram')),
      );
      await tester.pumpAndSettle();

      verify(
        () => repository.disconnect(
          CrosspostingPlatform.instagram,
          'instagram-connection',
        ),
      ).called(1);
      expect(
        find.text(l10n.crosspostingBenefitConnect('Instagram')),
        findsOneWidget,
      );
    });

    testWidgets('a disconnect does not read as connecting while it refreshes', (
      tester,
    ) async {
      final reload = Completer<List<CrosspostingPlatformSettings>>();
      var loadCount = 0;
      when(repository.loadSettings).thenAnswer((_) {
        loadCount++;
        return loadCount == 1 ? Future.value([_connected()]) : reload.future;
      });
      when(() => repository.disconnect(any(), any())).thenAnswer((_) async {});

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('crossposting-action-instagram')),
      );
      await tester.pump();
      await tester.pump();

      final button = tester.widget<DivineButton>(benefitButton);
      expect(button.onPressed, isNull);
      expect(button.isLoading, isFalse);

      reload.complete([_disconnected()]);
      await tester.pumpAndSettle();
    });

    testWidgets('the invitation shows progress on its own Connect button', (
      tester,
    ) async {
      final start = Completer<CrosspostingStart>();
      when(repository.loadSettings).thenAnswer((_) async => [_disconnected()]);
      when(
        () => repository.startConnection(
          any(),
          returnUrl: any(named: 'returnUrl'),
        ),
      ).thenAnswer((_) => start.future);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      expect(tester.widget<DivineButton>(benefitButton).isLoading, isFalse);

      await tester.tap(benefitButton);
      await tester.pump();
      await tester.pump();

      final button = tester.widget<DivineButton>(benefitButton);
      expect(button.isLoading, isTrue);
      expect(button.onPressed, isNull);

      start.completeError(const CrosspostingApiException('down'));
      await tester.pumpAndSettle();
    });

    testWidgets('shows a clear empty state when no platforms are enabled', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer((_) async => const []);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingNoPlatforms), findsOneWidget);
    });

    testWidgets('shows load failure and Retry reloads settings', (
      tester,
    ) async {
      var loadCount = 0;
      when(repository.loadSettings).thenAnswer((_) async {
        loadCount++;
        if (loadCount == 1) {
          throw const CrosspostingApiException('down', statusCode: 500);
        }
        return [_disconnected()];
      });

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingLoadFailed), findsOneWidget);
      expect(find.text(l10n.crosspostingGenericError), findsNothing);
      await tester.tap(find.text(l10n.crosspostingRetry));
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingBenefitTitle), findsOneWidget);
      verify(repository.loadSettings).called(2);
    });

    for (final scenario in <_OutcomeScenario>[
      _OutcomeScenario(
        name: 'connected',
        callbackQuery: 'connection=connected&platform=instagram',
        expectedMessage: (l10n) =>
            l10n.crosspostingConnectionSuccess('Instagram'),
      ),
      _OutcomeScenario(
        name: 'denied',
        callbackQuery:
            'connection=failed&platform=instagram&reason=provider_denied',
        expectedMessage: (l10n) =>
            l10n.crosspostingConnectionDenied('Instagram'),
      ),
      _OutcomeScenario(
        name: 'failed',
        callbackQuery: 'connection=failed&platform=instagram',
        expectedMessage: (l10n) =>
            l10n.crosspostingConnectionFailed('Instagram'),
      ),
    ]) {
      testWidgets('shows and acknowledges ${scenario.name} OAuth outcome', (
        tester,
      ) async {
        when(
          repository.loadSettings,
        ).thenAnswer((_) async => [_disconnected()]);
        when(
          () => repository.startConnection(
            any(),
            returnUrl: any(named: 'returnUrl'),
          ),
        ).thenAnswer(
          (_) async => CrosspostingStart(
            authorizationUrl: Uri.parse('https://provider.example/oauth'),
            state: 'oauth-state',
          ),
        );

        await tester.pumpWidget(
          buildApp(
            launchOAuth: (_) async => Uri.parse(
              'https://divine.video/app/callback'
              '?app_state=test-nonce&${scenario.callbackQuery}',
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(l10n.crosspostingBenefitConnect('Instagram')),
        );
        await tester.pumpAndSettle();

        expect(find.text(scenario.expectedMessage(l10n)), findsOneWidget);
      });
    }

    testWidgets('shows and acknowledges a localized action error', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer((_) async => [_disconnected()]);
      when(
        () => repository.startConnection(
          any(),
          returnUrl: any(named: 'returnUrl'),
        ),
      ).thenThrow(const CrosspostingApiException('down', statusCode: 500));

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(l10n.crosspostingBenefitConnect('Instagram')),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingGenericError), findsOneWidget);
    });

    testWidgets('a new snackbar replaces the current snackbar', (tester) async {
      var startCount = 0;
      when(repository.loadSettings).thenAnswer((_) async => [_disconnected()]);
      when(
        () => repository.startConnection(
          any(),
          returnUrl: any(named: 'returnUrl'),
        ),
      ).thenAnswer((_) async {
        startCount++;
        if (startCount == 2) {
          throw const CrosspostingApiException('down', statusCode: 500);
        }
        return CrosspostingStart(
          authorizationUrl: Uri.parse('https://provider.example/oauth'),
          state: 'oauth-state',
        );
      });

      await tester.pumpWidget(
        buildApp(
          launchOAuth: (_) async => Uri.parse(
            'https://divine.video/app/callback'
            '?app_state=test-nonce'
            '&connection=failed&platform=instagram&reason=provider_denied',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.text(l10n.crosspostingBenefitConnect('Instagram')),
      );
      await tester.pumpAndSettle();
      final denied = l10n.crosspostingConnectionDenied('Instagram');
      expect(find.text(denied), findsOneWidget);

      await tester.tap(
        find.text(l10n.crosspostingBenefitConnect('Instagram')),
      );
      await tester.pumpAndSettle();

      expect(find.text(denied), findsNothing);
      expect(find.text(l10n.crosspostingGenericError), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('global busy disables every control and marks pending row', (
      tester,
    ) async {
      final disconnect = Completer<void>();
      when(repository.loadSettings).thenAnswer(
        (_) async => [
          _connected(mode: CrosspostingMode.manual),
          _disconnected(platform: CrosspostingPlatform.x),
        ],
      );
      when(
        () => repository.disconnect(any(), any()),
      ).thenAnswer((_) => disconnect.future);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('crossposting-action-instagram')),
      );
      await tester.pump();

      final instagramButton = tester.widget<DivineButton>(
        find.byKey(const ValueKey('crossposting-action-instagram')),
      );
      final xButton = tester.widget<DivineButton>(
        find.byKey(const ValueKey('crossposting-action-x')),
      );
      expect(instagramButton.onPressed, isNull);
      expect(instagramButton.isLoading, isTrue);
      expect(xButton.onPressed, isNull);
      expect(xButton.isLoading, isFalse);
      expect(
        _modeControl(tester, CrosspostingPlatform.instagram).onChanged,
        isNull,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      disconnect.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('resume refresh visibly disables controls until it completes', (
      tester,
    ) async {
      final refreshStarted = Completer<void>();
      final refreshed = Completer<List<CrosspostingPlatformSettings>>();
      var loadCount = 0;
      when(repository.loadSettings).thenAnswer((_) {
        loadCount++;
        if (loadCount == 1) return Future.value(_defaultEntries);
        refreshStarted.complete();
        return refreshed.future;
      });

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      for (final lifecycleState in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycleState);
        await tester.pump();
      }
      await refreshStarted.future;
      await tester.pump();

      final action = tester.widget<DivineButton>(
        find.byKey(const ValueKey('crossposting-action-instagram')),
      );
      expect(action.onPressed, isNull);
      expect(
        _modeControl(tester, CrosspostingPlatform.instagram).onChanged,
        isNull,
      );

      refreshed.complete(_defaultEntries);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<DivineButton>(
              find.byKey(const ValueKey('crossposting-action-instagram')),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('mode save progress stays on the selected mode control', (
      tester,
    ) async {
      final saved = Completer<void>();
      when(
        repository.loadSettings,
      ).thenAnswer((_) async => [_connected(mode: CrosspostingMode.manual)]);
      when(
        () => repository.setMode(any(), any()),
      ).thenAnswer((_) => saved.future);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.crosspostingModeAutomatic));
      await tester.pump();

      expect(
        tester
            .widget<DivineButton>(
              find.byKey(const ValueKey('crossposting-action-instagram')),
            )
            .isLoading,
        isFalse,
      );
      final control = _modeControl(tester, CrosspostingPlatform.instagram);
      expect(control.selected, CrosspostingMode.automatic);
      expect(control.isLoading, isTrue);
      final savingSemantics = tester.getSemantics(
        find.bySemanticsLabel(l10n.crosspostingModeAutomatic),
      );
      expect(savingSemantics.flagsCollection.isEnabled, Tristate.isFalse);
      expect(
        savingSemantics.getSemanticsData().hasAction(SemanticsAction.tap),
        isFalse,
      );

      saved.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('actions and modes use accessible tap targets', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      for (final key in const [
        'crossposting-action-instagram',
        'crossposting-action-x',
        'crossposting-action-youtube',
        'crossposting-mode-instagram',
      ]) {
        expect(
          tester.getSize(find.byKey(ValueKey(key))).height,
          greaterThanOrEqualTo(kMinInteractiveDimension),
          reason: key,
        );
      }

      final semantics = tester.getSemantics(
        find.bySemanticsLabel(l10n.crosspostingModeManual),
      );
      expect(semantics.flagsCollection.isButton, isTrue);
      expect(semantics.flagsCollection.isEnabled, Tristate.isTrue);
      expect(semantics.flagsCollection.isSelected, Tristate.isTrue);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(l10n.crosspostingModeOff))
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
    });

    testWidgets('narrow viewport and enlarged text do not overflow', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildApp(textScaler: const TextScaler.linear(2)));
      await tester.pumpAndSettle();

      final control = find.byKey(const ValueKey('crossposting-mode-instagram'));
      await tester.scrollUntilVisible(control, 100);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(l10n.crosspostingModeOff), findsOneWidget);
      expect(find.text(l10n.crosspostingModeManual), findsOneWidget);
      expect(find.text(l10n.crosspostingModeAutomatic), findsOneWidget);
      expect(
        tester.getSize(control).height,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
    });

    testWidgets('stacks the Malay disconnect action on a narrow card', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 750));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildApp(
          locale: const Locale('ms'),
          textScaler: const TextScaler.linear(1.25),
        ),
      );
      await tester.pumpAndSettle();

      final action = find.byKey(
        const ValueKey('crossposting-action-instagram'),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(action).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.text('divine.creator')).dy,
        ),
      );
    });

    testWidgets('loaded state exposes an in-screen refresh action', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Refresh'));
      await tester.pumpAndSettle();

      verify(repository.loadSettings).called(2);
    });

    testWidgets('refreshes settings when the app resumes', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      for (final lifecycleState in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycleState);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      verify(repository.loadSettings).called(2);
    });

    testWidgets('shows the benefit card when nothing is connected', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer(
        (_) async => const [
          CrosspostingPlatformSettings(
            platform: CrosspostingPlatform.instagram,
            supportsAutomatic: true,
            mode: CrosspostingMode.disabled,
          ),
        ],
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingBenefitTitle), findsOneWidget);
      expect(
        find.text(l10n.crosspostingBenefitConnect('Instagram')),
        findsOneWidget,
      );
    });

    testWidgets('offers each platform once, in the card or in a row', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer(
        (_) async => [
          _disconnected(),
          _disconnected(platform: CrosspostingPlatform.x),
        ],
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.crosspostingBenefitConnect('Instagram')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('crossposting-action-instagram')),
        findsNothing,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('crossposting-action-x')),
        100,
      );
      expect(
        find.byKey(const ValueKey('crossposting-action-x')),
        findsOneWidget,
      );
    });

    testWidgets('hides the benefit card when a platform is connected', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer(
        (_) async => [
          _connected(),
          _disconnected(platform: CrosspostingPlatform.x),
        ],
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingBenefitTitle), findsNothing);
      expect(
        find.text(l10n.crosspostingBenefitConnect('Instagram')),
        findsNothing,
      );
    });

    testWidgets(
      'routes the benefit card connect through the awaited resolver',
      (tester) async {
        when(
          repository.loadSettings,
        ).thenAnswer((_) async => [_disconnected()]);
        when(
          () => repository.startConnection(
            any(),
            returnUrl: any(named: 'returnUrl'),
          ),
        ).thenAnswer(
          (_) async => CrosspostingStart(
            authorizationUrl: Uri.parse('https://provider.example/oauth'),
            state: 'oauth-state',
          ),
        );
        var webOpened = false;
        var oauthLaunched = false;

        await tester.pumpWidget(
          buildApp(
            launchOAuth: (_) async {
              oauthLaunched = true;
              return null;
            },
            additionalOverrides: [
              appOAuthSupportProvider.overrideWith((ref) async => true),
              crosspostingWebOpenerProvider.overrideWithValue((_) async {
                webOpened = true;
                return true;
              }),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.crosspostingBenefitTitle), findsOneWidget);
        await tester.tap(
          find.text(l10n.crosspostingBenefitConnect('Instagram')),
        );
        await tester.pumpAndSettle();

        expect(webOpened, isFalse);
        expect(oauthLaunched, isTrue);
        verify(
          () => repository.startConnection(
            CrosspostingPlatform.instagram,
            returnUrl: any(named: 'returnUrl'),
          ),
        ).called(1);
      },
    );

    testWidgets('sends a platform row connect to the web when in-app OAuth is '
        'unsupported', (tester) async {
      when(() => authService.isRegistered).thenReturn(true);
      when(repository.loadSettings).thenAnswer(
        (_) async => [
          _disconnected(),
          _disconnected(platform: CrosspostingPlatform.x),
        ],
      );
      var webOpened = false;
      var oauthLaunched = false;

      await tester.pumpWidget(
        buildApp(
          launchOAuth: (_) async {
            oauthLaunched = true;
            return null;
          },
          additionalOverrides: [
            appOAuthSupportProvider.overrideWith((ref) async => false),
            crosspostingWebOpenerProvider.overrideWithValue((_) async {
              webOpened = true;
              return true;
            }),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await scrollUntilTappable(
        tester,
        find.byKey(const ValueKey('crossposting-action-x')),
        100,
      );
      await tester.tap(
        find.byKey(const ValueKey('crossposting-action-x')),
      );
      await tester.pumpAndSettle();

      expect(webOpened, isTrue);
      expect(oauthLaunched, isFalse);
      verifyNever(
        () => repository.startConnection(
          any(),
          returnUrl: any(named: 'returnUrl'),
        ),
      );
    });

    testWidgets('encourages automatic mode for a connected manual platform', (
      tester,
    ) async {
      when(repository.loadSettings).thenAnswer(
        (_) async => const [
          CrosspostingPlatformSettings(
            platform: CrosspostingPlatform.instagram,
            supportsAutomatic: true,
            mode: CrosspostingMode.manual,
            connection: CrosspostingConnection(
              id: 'ig',
              platform: CrosspostingPlatform.instagram,
              status: CrosspostingConnectionStatus.connected,
            ),
          ),
        ],
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingAutoTitle), findsOneWidget);
      await tester.tap(find.text(l10n.crosspostingAutoEnable));
      await tester.pump();
      verify(
        () => repository.setMode(
          CrosspostingPlatform.instagram,
          CrosspostingMode.automatic,
        ),
      ).called(1);
    });

    testWidgets('logs which settings CTA was tapped', (tester) async {
      final sink = _RecordingAnalyticsSink();
      when(repository.loadSettings).thenAnswer((_) async => [_disconnected()]);

      await tester.pumpWidget(
        buildApp(
          additionalOverrides: [
            appOAuthSupportProvider.overrideWith((ref) async => true),
            analyticsEventSinkProvider.overrideWithValue(sink),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(sink.events, hasLength(1));
      expect(sink.events.single.name, equals('crosspost_cta_shown'));
      expect(
        sink.events.single.parameters,
        equals({'surface': 'settings', 'cta': 'connect'}),
      );

      await tester.tap(find.text(l10n.crosspostingBenefitConnect('Instagram')));
      await tester.pumpAndSettle();

      final tapEvents = sink.events
          .where((event) => event.name == 'crosspost_cta_tapped')
          .toList();
      expect(tapEvents, hasLength(1));
      expect(
        tapEvents.single.parameters,
        equals({'surface': 'settings', 'cta': 'connect'}),
      );
    });

    testWidgets('logs the automatic-mode card tap as its own CTA', (
      tester,
    ) async {
      final sink = _RecordingAnalyticsSink();
      when(repository.loadSettings).thenAnswer(
        (_) async => const [
          CrosspostingPlatformSettings(
            platform: CrosspostingPlatform.instagram,
            supportsAutomatic: true,
            mode: CrosspostingMode.manual,
            connection: CrosspostingConnection(
              id: 'ig',
              platform: CrosspostingPlatform.instagram,
              status: CrosspostingConnectionStatus.connected,
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        buildApp(
          additionalOverrides: [
            analyticsEventSinkProvider.overrideWithValue(sink),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(sink.events, hasLength(1));
      expect(sink.events.single.name, equals('crosspost_cta_shown'));
      expect(
        sink.events.single.parameters,
        equals({'surface': 'settings', 'cta': 'automatic_mode'}),
      );

      await tester.tap(find.text(l10n.crosspostingAutoEnable));
      await tester.pump();

      expect(sink.events, hasLength(2));
      expect(sink.events.last.name, equals('crosspost_cta_tapped'));
      expect(
        sink.events.last.parameters,
        equals({'surface': 'settings', 'cta': 'automatic_mode'}),
      );
    });

    testWidgets('hides the auto card when the platform is already automatic', (
      tester,
    ) async {
      when(
        repository.loadSettings,
      ).thenAnswer((_) async => [_connected(mode: CrosspostingMode.automatic)]);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostingAutoTitle), findsNothing);
      expect(find.text(l10n.crosspostingAutoEnable), findsNothing);
    });

    testWidgets(
      'hides the auto card when the platform does not support automatic',
      (tester) async {
        when(repository.loadSettings).thenAnswer(
          (_) async => [
            _connected(
              platform: CrosspostingPlatform.x,
              supportsAutomatic: false,
            ),
          ],
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text(l10n.crosspostingAutoTitle), findsNothing);
        expect(find.text(l10n.crosspostingAutoEnable), findsNothing);
      },
    );
  });

  group(GeneralSettingsScreen, () {
    testWidgets('shows Crossposting copy and navigates to its route', (
      tester,
    ) async {
      final authService = _MockAuthService();
      when(() => authService.isRegistered).thenReturn(false);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      when(
        () => authService.authRpcCapability,
      ).thenReturn(AuthRpcCapability.unavailable);
      when(
        () => authService.authRpcCapabilityStream,
      ).thenAnswer((_) => const Stream<AuthRpcCapability>.empty());
      when(
        () => authService.authenticationSource,
      ).thenReturn(AuthenticationSource.automatic);
      when(() => authService.currentPublicKeyHex).thenReturn('pubkeyhex');
      SharedPreferences.setMockInitialValues({});
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.binding.setSurfaceSize(const Size(400, 260));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final l10n = lookupAppLocalizations(const Locale('en'));
      final router = GoRouter(
        initialLocation: GeneralSettingsScreen.path,
        routes: [
          GoRoute(
            path: GeneralSettingsScreen.path,
            builder: (_, _) => const GeneralSettingsScreen(),
          ),
          GoRoute(
            path: CrosspostingSettingsScreen.path,
            builder: (_, _) =>
                const Scaffold(body: Text('crossposting-destination')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            authServiceProvider.overrideWithValue(authService),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsCrosspostingTitle), findsOneWidget);
      expect(find.text(l10n.settingsCrosspostingSubtitle), findsOneWidget);

      await tester.tap(find.text(l10n.settingsCrosspostingTitle));
      await tester.pumpAndSettle();

      expect(find.text('crossposting-destination'), findsOneWidget);
    });
  });
}

DivineSegmentedControl<CrosspostingMode> _modeControl(
  WidgetTester tester,
  CrosspostingPlatform platform,
) => tester.widget(
  find.byKey(ValueKey('crossposting-mode-${platform.wireName}')),
);

const _defaultEntries = <CrosspostingPlatformSettings>[
  CrosspostingPlatformSettings(
    platform: CrosspostingPlatform.instagram,
    supportsAutomatic: true,
    mode: CrosspostingMode.manual,
    connection: CrosspostingConnection(
      id: 'instagram-connection',
      platform: CrosspostingPlatform.instagram,
      status: CrosspostingConnectionStatus.connected,
      externalAccountName: 'divine.creator',
    ),
  ),
  CrosspostingPlatformSettings(
    platform: CrosspostingPlatform.x,
    supportsAutomatic: false,
    mode: CrosspostingMode.disabled,
  ),
  CrosspostingPlatformSettings(
    platform: CrosspostingPlatform.youtube,
    supportsAutomatic: true,
    mode: CrosspostingMode.disabled,
    connection: CrosspostingConnection(
      id: 'youtube-connection',
      platform: CrosspostingPlatform.youtube,
      status: CrosspostingConnectionStatus.needsReauth,
      externalAccountName: 'old.creator',
    ),
  ),
];

CrosspostingPlatformSettings _connected({
  CrosspostingPlatform platform = CrosspostingPlatform.instagram,
  bool supportsAutomatic = true,
  CrosspostingMode mode = CrosspostingMode.disabled,
}) {
  return CrosspostingPlatformSettings(
    platform: platform,
    supportsAutomatic: supportsAutomatic,
    mode: mode,
    connection: CrosspostingConnection(
      id: '${platform.wireName}-connection',
      platform: platform,
      status: CrosspostingConnectionStatus.connected,
      externalAccountName: '${platform.wireName}.creator',
    ),
  );
}

CrosspostingPlatformSettings _disconnected({
  CrosspostingPlatform platform = CrosspostingPlatform.instagram,
}) {
  return CrosspostingPlatformSettings(
    platform: platform,
    supportsAutomatic: true,
    mode: CrosspostingMode.disabled,
  );
}

CrosspostingPlatformSettings _needsReauth() {
  return const CrosspostingPlatformSettings(
    platform: CrosspostingPlatform.youtube,
    supportsAutomatic: true,
    mode: CrosspostingMode.disabled,
    connection: CrosspostingConnection(
      id: 'youtube-connection',
      platform: CrosspostingPlatform.youtube,
      status: CrosspostingConnectionStatus.needsReauth,
      externalAccountName: 'old.creator',
    ),
  );
}

Future<Uri?> _cancelOAuth(Uri _) async => null;

class _OutcomeScenario {
  const _OutcomeScenario({
    required this.name,
    required this.callbackQuery,
    required this.expectedMessage,
  });

  final String name;
  final String callbackQuery;
  final String Function(AppLocalizations l10n) expectedMessage;
}
