// ABOUTME: Widget tests for the UploadFailureListener success-tracking state machine.
// ABOUTME: Covers: success while authenticated, success buffered during re-auth then
// ABOUTME: flushed on restore, BackgroundPublishVanished not miscounted as success,
// ABOUTME: BackgroundPublishBloc state coverage, and the sheet-vs-snackbar branch.

import 'dart:async';
import 'dart:convert';

import 'package:analytics/analytics.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/nip19/nip19_tlv.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/features/oauth/app_oauth_support.dart';
import 'package:openvine/features/post_publish/post_publish_experiment.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/publish_error_kind_l10n.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/providers/post_publish_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/short_link_provider.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:openvine/router/app_router.dart';
import 'package:openvine/router/navigator_keys.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/crash_reporting_service.dart';
import 'package:openvine/services/crossposting_api_client.dart';
import 'package:openvine/services/short_link_client.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/video_publish_service.dart';
import 'package:openvine/startup/upload_failure_listener.dart' as app;
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:riverpod/misc.dart' show Override;

// ---------------------------------------------------------------------------
// Test doubles
// ---------------------------------------------------------------------------

class _MockBackgroundPublishBloc
    extends MockBloc<BackgroundPublishEvent, BackgroundPublishState>
    implements BackgroundPublishBloc {}

class _MockAuthService extends Mock implements AuthService {}

class _MockCrashReportingService extends Mock
    implements CrashReportingService {}

class _FakeDraft extends Fake implements DivineVideoDraft {
  _FakeDraft(this._id);

  final String _id;

  @override
  String get id => _id;

  @override
  List<DivineVideoClip> get clips => const [];
}

class _MockGoRouter extends Mock implements GoRouter {}

class _MockCrosspostingRepository extends Mock
    implements CrosspostingRepository {}

class _MockCrosspostingApiClient extends Mock
    implements CrosspostingApiClient {}

class _MockRouteInformationProvider extends Mock
    implements GoRouteInformationProvider {}

/// A [GoRouter] mock parked at [location], which is what decides whether the
/// confirmation appears as a sheet or a snackbar.
_MockGoRouter _routerAt(String location) {
  final router = _MockGoRouter();
  final routeInformation = _MockRouteInformationProvider();
  when(
    () => routeInformation.value,
  ).thenReturn(RouteInformation(uri: Uri.parse(location)));
  when(() => router.routeInformationProvider).thenReturn(routeInformation);
  when(() => router.push<void>(any())).thenAnswer((_) async {});
  return router;
}

const _ownHex =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
final String _ownNpub = NostrKeyUtils.encodePubKey(_ownHex);
String get _ownProfileLocation => RoutePaths.profileForNpub(_ownNpub);

class _NoOpAnalytics implements AnalyticsEventSink {
  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {}

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
    Map<String, Object>? parameters,
  }) async {}

  @override
  Future<void> setUserId(String? userId) async {}
}

class _RecordingAnalytics implements AnalyticsEventSink {
  final events = <({String name, Map<String, Object> parameters})>[];

  Iterable<String> get tapNames => events
      .map((event) => event.name)
      .where((name) => name.endsWith('_tapped'));

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    events.add((name: name, parameters: parameters));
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

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Builds a minimal harness matching production topology: [UploadFailureListener]
/// wraps [MaterialApp], while [ProviderScope] and [BlocProvider] remain above
/// the listener.
///
/// The [MaterialApp] is keyed to [NavigatorKeys.root] so that
/// the success confirmation can resolve its [ScaffoldMessenger] via
/// the same key the production code uses.
Widget _buildHarness({
  required _MockBackgroundPublishBloc publishBloc,
  required _MockAuthService authService,
  bool wireRootNavigatorKey = true,
  PostPublishExperiment? experiment,
  GoRouter? router,
  List<Override> extraOverrides = const [],
  ShortLinkClient? shortLinkClient,
}) {
  return ProviderScope(
    overrides: [
      shortLinkClientProvider.overrideWithValue(shortLinkClient),
      authServiceProvider.overrideWithValue(authService),
      if (experiment != null)
        postPublishExperimentProvider.overrideWithValue(experiment),
      if (router != null) goRouterProvider.overrideWithValue(router),
      ...extraOverrides,
    ],
    child: BlocProvider<BackgroundPublishBloc>.value(
      value: publishBloc,
      child: app.UploadFailureListener(
        child: MaterialApp(
          // Wire the real NavigatorKeys.root so the snackbar helper can find
          // the ScaffoldMessenger and Localizations ancestors from
          // NavigatorKeys.root.currentContext.
          navigatorKey: wireRootNavigatorKey ? NavigatorKeys.root : null,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      ),
    ),
  );
}

/// Builds a harness whose [NavigatorKeys.root] navigator sits *outside*
/// [MaterialApp], so the root context is mounted but resolves neither
/// [Localizations] nor [ScaffoldMessenger].
///
/// This is the shape #7289 crashed on: reading l10n off a context that is
/// mounted but has no localization ancestor throws a null check. It stands in
/// for a deactivated root navigator, which resolves the same way only in
/// release builds — under asserts an ancestor lookup on a deactivated element
/// throws instead of returning null.
///
/// Both ancestors are dropped together on purpose. `MaterialApp` nests
/// `Localizations` *above* `ScaffoldMessenger`, so a root context that
/// resolves the messenger but not l10n cannot occur; either the tree is
/// healthy or a deactivated element nulls out both lookups at once.
Widget _buildHarnessWithoutAppAncestors({
  required _MockBackgroundPublishBloc publishBloc,
  required _MockAuthService authService,
  CrashReportingService? crashReporting,
}) {
  return ProviderScope(
    overrides: [
      shortLinkClientProvider.overrideWithValue(null),
      authServiceProvider.overrideWithValue(authService),
      if (crashReporting != null)
        crashReportingServiceProvider.overrideWithValue(crashReporting),
    ],
    child: BlocProvider<BackgroundPublishBloc>.value(
      value: publishBloc,
      child: app.UploadFailureListener(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Navigator(
            key: NavigatorKeys.root,
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Creates a [BackgroundUpload] with result == null (in-progress).
BackgroundUpload _inProgress(String id) =>
    BackgroundUpload(draft: _FakeDraft(id), result: null, progress: 0.5);

BackgroundUpload _failed(String id, PublishErrorKind kind) => BackgroundUpload(
  draft: _FakeDraft(id),
  result: PublishError(kind),
  progress: 1,
);

/// A [BackgroundPublishState] that carries success signals, with no remaining
/// uploads — mirrors what the bloc emits on [PublishSuccess].
BackgroundPublishState _succeededState(
  String id, {
  String? secondId,
  String? stableId = _publishedStableId,
  String? eventId,
  Uint8List? thumbnailBytes,
}) => BackgroundPublishState(
  recentlyPublished: [
    PublishedVideo(
      draftId: id,
      stableId: stableId,
      eventId: eventId,
      thumbnailBytes: thumbnailBytes,
    ),
    if (secondId != null)
      PublishedVideo(draftId: secondId, stableId: 'second-$secondId'),
  ],
);

const _publishedStableId = 'published-d-tag';

final AppLocalizations _l10nEn = lookupAppLocalizations(const Locale('en'));

const _publishedEventId =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

const _instagramConnected = CrosspostingConnection(
  id: 'conn-instagram',
  platform: CrosspostingPlatform.instagram,
  status: CrosspostingConnectionStatus.connected,
);

/// A [BackgroundPublishState] where upload [id] disappeared without a success
/// signal — mirrors what the bloc emits on [BackgroundPublishVanished].
BackgroundPublishState _vanishedState() => const BackgroundPublishState();

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

/// An experiment with [publishId] already assigned to the treatment arm.
Future<PostPublishExperiment> _treatmentExperiment(
  String publishId, {
  AnalyticsEventSink? analytics,
}) async {
  final experiment = PostPublishExperiment(
    analytics: analytics ?? _NoOpAnalytics(),
  );
  await experiment.screenShown(
    publishId: publishId,
    destination: 'profile',
    variant: PostPublishVariant.viewShare,
  );
  return experiment;
}

void main() {
  setUpAll(() {
    registerFallbackValue(Future<void>.value());
  });

  late _MockBackgroundPublishBloc publishBloc;
  late _MockAuthService authService;
  late StreamController<BackgroundPublishState> publishStream;

  setUp(() {
    publishBloc = _MockBackgroundPublishBloc();
    authService = _MockAuthService();
    publishStream = StreamController<BackgroundPublishState>.broadcast();
  });

  tearDown(() async {
    await publishStream.close();
  });

  /// Stubs [publishBloc] with the given initial state and stream.
  void stubPublishBloc(BackgroundPublishState initial) {
    when(() => publishBloc.state).thenReturn(initial);
    whenListen(publishBloc, publishStream.stream, initialState: initial);
  }

  group('UploadFailureListener failure tracking', () {
    testWidgets('queues a later failure behind the visible sheet', (
      tester,
    ) async {
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);

      await tester.pumpWidget(
        _buildHarness(publishBloc: publishBloc, authService: authService),
      );

      publishStream.add(
        BackgroundPublishState(
          uploads: [_failed('draft-1', PublishErrorKind.generic)],
        ),
      );
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.uploadFailureSheetTitle), findsOneWidget);
      expect(
        find.text(l10n.publishErrorMessage(PublishErrorKind.generic)),
        findsOneWidget,
      );

      publishStream.add(
        BackgroundPublishState(
          uploads: [
            _failed('draft-1', PublishErrorKind.generic),
            _failed('draft-2', PublishErrorKind.serverUnreachable),
          ],
        ),
      );
      await tester.pump();

      // The second state must not stack another modal over the first.
      expect(find.text(l10n.uploadFailureSheetTitle), findsOneWidget);
      expect(
        find.text(l10n.publishErrorMessage(PublishErrorKind.serverUnreachable)),
        findsNothing,
      );

      await tester.tap(find.text(l10n.uploadFailureSheetSaveToDraftsButton));
      await tester.pumpAndSettle();

      expect(find.text(l10n.uploadFailureSheetTitle), findsOneWidget);
      expect(
        find.text(l10n.publishErrorMessage(PublishErrorKind.serverUnreachable)),
        findsOneWidget,
      );
    });

    testWidgets(
      'records a presentation failure as a non-fatal instead of dropping it',
      (tester) async {
        // Before the queue, a throw while showing the sheet rejected a
        // discarded future and reached the zone handler, which records it.
        // The queue catches it to stay alive, so it must record explicitly.
        final crashReporting = _MockCrashReportingService();
        when(
          () => crashReporting.recordError(
            any<Object>(),
            any(),
            reason: any(named: 'reason'),
          ),
        ).thenAnswer((_) async {});
        stubPublishBloc(const BackgroundPublishState());
        when(() => authService.isAuthenticated).thenReturn(true);

        await tester.pumpWidget(
          _buildHarnessWithoutAppAncestors(
            publishBloc: publishBloc,
            authService: authService,
            crashReporting: crashReporting,
          ),
        );

        publishStream.add(
          BackgroundPublishState(
            uploads: [_failed('draft-1', PublishErrorKind.generic)],
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        verify(
          () => crashReporting.recordError(
            any<Object>(),
            any(),
            reason: any(named: 'reason'),
          ),
        ).called(1);
      },
    );
  });

  group('UploadFailureListener success tracking', () {
    testWidgets(
      'shows snackbar immediately when upload succeeds while authenticated',
      (tester) async {
        stubPublishBloc(const BackgroundPublishState());
        when(() => authService.isAuthenticated).thenReturn(true);

        await tester.pumpWidget(
          _buildHarness(publishBloc: publishBloc, authService: authService),
        );

        // Bloc emits a state with recentlySucceededIds populated (true success).
        publishStream.add(_succeededState('draft-1'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
      },
    );

    for (final linkStillWorks in [false, true]) {
      testWidgets(
        'says who can see a private upload, link still works: $linkStillWorks',
        (tester) async {
          stubPublishBloc(const BackgroundPublishState());
          when(() => authService.isAuthenticated).thenReturn(true);
          await tester.pumpWidget(
            _buildHarness(publishBloc: publishBloc, authService: authService),
          );

          publishStream.add(
            BackgroundPublishState(
              recentlyKeptPrivate: PublishedPrivately(
                fileLinkStillWorks: linkStillWorks,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            find.text(l10n.privateVideoUploaded),
            linkStillWorks ? findsNothing : findsOneWidget,
          );
          expect(
            find.text(l10n.privateVideoHiddenLinkWorks),
            linkStillWorks ? findsOneWidget : findsNothing,
          );
          expect(find.text(l10n.uploadPublishedCountMessage(1)), findsNothing);
        },
      );
    }

    testWidgets('shows plural snackbar when multiple uploads succeed', (
      tester,
    ) async {
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);

      await tester.pumpWidget(
        _buildHarness(publishBloc: publishBloc, authService: authService),
      );

      publishStream.add(_succeededState('draft-1', secondId: 'draft-2'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.uploadPublishedCountMessage(2)), findsOneWidget);
    });

    testWidgets('shows the confirmation sheet on the treatment arm', (
      tester,
    ) async {
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(_ownHex);
      final experiment = await _treatmentExperiment('draft-treatment');

      await tester.pumpWidget(
        _buildHarness(
          publishBloc: publishBloc,
          authService: authService,
          experiment: experiment,
          router: _routerAt(_ownProfileLocation),
        ),
      );

      publishStream.add(_succeededState('draft-treatment'));
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.postPublishConfirmationTitle), findsOneWidget);
      expect(find.text(l10n.postPublishConfirmationView), findsOneWidget);
      expect(find.text(l10n.postPublishConfirmationShare), findsOneWidget);
      // The sheet replaces the snackbar rather than stacking on it.
      expect(find.text(l10n.uploadPublishedCountMessage(1)), findsNothing);
    });

    testWidgets('view opens the published video over the profile', (
      tester,
    ) async {
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(_ownHex);
      final router = _routerAt(_ownProfileLocation);
      final experiment = await _treatmentExperiment('draft-treatment');

      await tester.pumpWidget(
        _buildHarness(
          publishBloc: publishBloc,
          authService: authService,
          experiment: experiment,
          router: router,
        ),
      );

      publishStream.add(_succeededState('draft-treatment'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(
          lookupAppLocalizations(
            const Locale('en'),
          ).postPublishConfirmationView,
        ),
      );
      await tester.pumpAndSettle();

      // `push`, not `go`: closing the video must pop back to the profile the
      // creator was standing on, not reset to the feed. The route names the
      // creator, so the lookup cannot answer with another account's video
      // under the same d tag (#10929).
      verify(
        () => router.push<void>(
          RoutePaths.videoDetailForId(_publishedStableId, author: _ownHex),
        ),
      ).called(1);
      verifyNever(() => router.go(any()));
    });

    testWidgets('Share preserves the experiment OS-share behavior', (
      tester,
    ) async {
      String? sharedText;
      var creates = 0;
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) async {
              sharedText = (call.arguments as Map)['text'] as String?;
              return '';
            },
          );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      String? requested;
      final transport = MockClient((request) async {
        creates++;
        final url = (jsonDecode(request.body) as Map)['url'] as String;
        requested = url;
        return http.Response(
          jsonEncode({
            'code': 'Abc12345',
            'short_url': 'https://divine.video/l/Abc12345',
            'url': url,
          }),
          201,
        );
      });
      addTearDown(transport.close);
      final shortener = ShortLinkClient(client: transport);
      addTearDown(shortener.close);

      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(_ownHex);
      final experiment = await _treatmentExperiment('draft-treatment');

      await tester.pumpWidget(
        _buildHarness(
          shortLinkClient: shortener,
          publishBloc: publishBloc,
          authService: authService,
          experiment: experiment,
          router: _routerAt(_ownProfileLocation),
        ),
      );

      publishStream.add(_succeededState('draft-treatment'));
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.postPublishConfirmationShare));
      await tester.pumpAndSettle();

      expect(find.text(l10n.shareSheetMoreActions), findsNothing);
      expect(creates, 1);
      // Asserted here, not in the transport: the shortener swallows a throw
      // from its client and would only report a missing short link.
      final address = NIP19Tlv.decodeNaddr(
        Uri.parse(requested!).pathSegments.last,
      )!;
      expect(address.author, _ownHex);
      expect(address.kind, 34236);
      expect(address.id, _publishedStableId);
      expect(sharedText, 'https://divine.video/l/Abc12345');
    });

    testWidgets('a failing OS share does not escape as an unhandled error', (
      tester,
    ) async {
      var shareCalls = 0;
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            shareCalls++;
            throw PlatformException(code: 'share-unavailable');
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(_ownHex);
      final experiment = await _treatmentExperiment('draft-treatment');

      await tester.pumpWidget(
        _buildHarness(
          publishBloc: publishBloc,
          authService: authService,
          experiment: experiment,
          router: _routerAt(_ownProfileLocation),
        ),
      );

      publishStream.add(_succeededState('draft-treatment'));
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.postPublishConfirmationShare));
      await tester.pumpAndSettle();

      expect(shareCalls, 1);
      expect(tester.takeException(), isNull);
    });

    group('crosspost prompt', () {
      late _MockCrosspostingRepository repository;
      late _MockCrosspostingApiClient apiClient;
      late _MockGoRouter router;
      late _RecordingAnalytics analytics;

      setUp(() {
        repository = _MockCrosspostingRepository();
        apiClient = _MockCrosspostingApiClient();
        when(
          () => repository.createCrossposts(
            eventId: any(named: 'eventId'),
            platforms: any(named: 'platforms'),
            cancelled: any(named: 'cancelled'),
          ),
        ).thenAnswer((invocation) {
          return CrosspostingRepository(apiClient).createCrossposts(
            eventId: invocation.namedArguments[#eventId] as String,
            platforms: invocation.namedArguments[#platforms] as List<String>,
            cancelled: invocation.namedArguments[#cancelled] as Future<void>,
          );
        });
        router = _routerAt(_ownProfileLocation);
        analytics = _RecordingAnalytics();
        when(() => repository.loadSettings()).thenAnswer(
          (_) async => const [
            CrosspostingPlatformSettings(
              platform: CrosspostingPlatform.instagram,
              supportsAutomatic: true,
              mode: CrosspostingMode.manual,
              connection: _instagramConnected,
            ),
          ],
        );
        when(() => authService.isAuthenticated).thenReturn(true);
        when(() => authService.currentPublicKeyHex).thenReturn(_ownHex);
      });

      Future<void> pumpPublished(
        WidgetTester tester, {
        required AuthenticationSource source,
        CrosspostingAvailability availability = CrosspostingAvailability.native,
        String? eventId = _publishedEventId,
        List<Override> gateOverrides = const [],
        bool useRealAvailability = false,
        bool protectedMinor = false,
      }) async {
        stubPublishBloc(const BackgroundPublishState());
        when(() => authService.authenticationSource).thenReturn(source);
        final experiment = await _treatmentExperiment(
          'draft-treatment',
          analytics: analytics,
        );

        await tester.pumpWidget(
          _buildHarness(
            publishBloc: publishBloc,
            authService: authService,
            experiment: experiment,
            router: router,
            extraOverrides: [
              if (!useRealAvailability)
                crosspostingAvailabilityProvider.overrideWithValue(
                  availability,
                ),
              crosspostingRepositoryProvider.overrideWithValue(repository),
              crosspostingApiClientProvider.overrideWithValue(apiClient),
              analyticsEventSinkProvider.overrideWithValue(analytics),
              isProtectedMinorProvider.overrideWithValue(protectedMinor),
              ...gateOverrides,
            ],
          ),
        );

        publishStream.add(
          _succeededState('draft-treatment', eventId: eventId),
        );
        await tester.pumpAndSettle();
      }

      /// What `openCrosspostingSetup` reads to pick the native settings route.
      void stubSetupRouting() {
        when(() => authService.authState).thenReturn(AuthState.authenticated);
        when(
          () => authService.authStateStream,
        ).thenAnswer((_) => const Stream<AuthState>.empty());
        when(() => authService.canPublishNostrWritesNow).thenReturn(true);
        when(() => authService.isRegistered).thenReturn(true);
      }

      testWidgets('suggests crossposting above view and share', (
        tester,
      ) async {
        await pumpPublished(tester, source: AuthenticationSource.divineOAuth);

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.postPublishConfirmationShare), findsOneWidget);
        expect(
          find.text(l10n.postPublishCrosspostSuggest('Instagram')),
          findsOneWidget,
        );
      });

      testWidgets('crosspost swaps the confirmation for the crosspost sheet', (
        tester,
      ) async {
        await pumpPublished(tester, source: AuthenticationSource.divineOAuth);

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.crosspostSubmit));
        await tester.pumpAndSettle();

        expect(find.text(l10n.postPublishConfirmationTitle), findsNothing);
        expect(find.text(l10n.crosspostSheetTitle), findsOneWidget);
      });

      testWidgets('stays out of the way of a signer that may prompt', (
        tester,
      ) async {
        await pumpPublished(tester, source: AuthenticationSource.amber);

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.postPublishConfirmationShare), findsOneWidget);
        expect(
          find.text(l10n.postPublishCrosspostSuggest('Instagram')),
          findsNothing,
        );
        verifyNever(() => repository.loadSettings());
      });

      testWidgets('offers nothing to an ineligible account', (tester) async {
        await pumpPublished(
          tester,
          source: AuthenticationSource.divineOAuth,
          availability: CrosspostingAvailability.unavailable,
        );

        expect(
          find.text(_l10nEn.postPublishConfirmationShare),
          findsOneWidget,
        );
        verifyNever(() => repository.loadSettings());
      });

      testWidgets('offers nothing when the publish result has no event id', (
        tester,
      ) async {
        await pumpPublished(
          tester,
          source: AuthenticationSource.divineOAuth,
          eventId: null,
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.postPublishConfirmationShare), findsOneWidget);
        verifyNever(() => repository.loadSettings());
      });

      testWidgets('loads after cold OAuth availability resolves', (
        tester,
      ) async {
        final oauthSupport = Completer<bool>();
        stubSetupRouting();
        when(() => authService.authRpcCapability)
            .thenReturn(AuthRpcCapability.unavailable);
        when(() => authService.authRpcCapabilityStream)
            .thenAnswer((_) => const Stream<AuthRpcCapability>.empty());
        when(() => authService.isRegistered).thenReturn(false);
        await pumpPublished(
          tester,
          source: AuthenticationSource.importedKeys,
          useRealAvailability: true,
          gateOverrides: [
            appOAuthSupportProvider.overrideWith((ref) => oauthSupport.future),
          ],
        );
        verifyNever(() => repository.loadSettings());

        oauthSupport.complete(true);
        await tester.pumpAndSettle();

        expect(
          find.text(_l10nEn.postPublishCrosspostSuggest('Instagram')),
          findsOneWidget,
        );
        verify(() => repository.loadSettings()).called(1);
      });

      testWidgets('keeps View and Share still when the card arrives', (
        tester,
      ) async {
        final settings = Completer<List<CrosspostingPlatformSettings>>();
        when(() => repository.loadSettings())
            .thenAnswer((_) => settings.future);
        await pumpPublished(tester, source: AuthenticationSource.divineOAuth);
        final view = find.text(_l10nEn.postPublishConfirmationView);
        final share = find.text(_l10nEn.postPublishConfirmationShare);
        final beforeView = tester.getCenter(view);
        final beforeShare = tester.getCenter(share);

        settings.complete(const [
          CrosspostingPlatformSettings(
            platform: CrosspostingPlatform.instagram,
            supportsAutomatic: true,
            mode: CrosspostingMode.manual,
            connection: _instagramConnected,
          ),
        ]);
        await tester.pumpAndSettle();

        expect(find.text(_l10nEn.crosspostSubmit), findsOneWidget);
        expect(tester.getCenter(view), beforeView);
        expect(tester.getCenter(share), beforeShare);
      });

      testWidgets('offers no unsolicited prompt to a protected minor', (
        tester,
      ) async {
        await pumpPublished(
          tester,
          source: AuthenticationSource.divineOAuth,
          protectedMinor: true,
        );

        expect(find.text(_l10nEn.postPublishConfirmationShare), findsOneWidget);
        expect(find.text(_l10nEn.crosspostSubmit), findsNothing);
        verifyNever(() => repository.loadSettings());
      });

      testWidgets('crosspost retries the source after the picker closes', (
        tester,
      ) async {
        var attempts = 0;
        when(
          () => apiClient.createCrossposts(
            eventId: _publishedEventId,
            platforms: ['instagram'],
          ),
        ).thenAnswer((_) async {
          if (attempts++ == 0) {
            throw const CrosspostingApiException(
              'video event not found',
              statusCode: 404,
              code: 'not_found',
            );
          }
          return const [
            CrosspostJob(
              id: 'job-instagram',
              platform: 'instagram',
              status: CrosspostJobStatus.posted,
            ),
          ];
        });
        when(
          () => apiClient.createCrossposts(
            eventId: _publishedEventId,
            platforms: ['instagram'],
            allowUserInteraction: false,
          ),
        ).thenAnswer((_) async {
          attempts++;
          return const [
            CrosspostJob(
              id: 'job-instagram',
              platform: 'instagram',
              status: CrosspostJobStatus.posted,
            ),
          ];
        });
        await pumpPublished(tester, source: AuthenticationSource.divineOAuth);

        await tester.tap(find.text(_l10nEn.crosspostSubmit));
        await tester.pumpAndSettle();
        await tester.tap(find.text(_l10nEn.crosspostSubmit));
        await tester.pumpAndSettle();

        expect(find.text(_l10nEn.crosspostStarted), findsOneWidget);
        expect(find.text(_l10nEn.crosspostSheetTitle), findsNothing);
        expect(find.text(_l10nEn.crosspostErrorNetwork), findsNothing);
        expect(attempts, 1);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        expect(find.text(_l10nEn.crosspostSheetTitle), findsNothing);
        expect(find.text(_l10nEn.crosspostErrorNetwork), findsNothing);
        expect(attempts, 2);
      });

      testWidgets('crosspost submits the just-published event', (
        tester,
      ) async {
        when(
          () => apiClient.createCrossposts(
            eventId: any(named: 'eventId'),
            platforms: any(named: 'platforms'),
          ),
        ).thenAnswer(
          (_) async => const [
            CrosspostJob(
              id: 'job-instagram',
              platform: 'instagram',
              status: CrosspostJobStatus.posted,
            ),
          ],
        );
        await pumpPublished(tester, source: AuthenticationSource.divineOAuth);

        final l10n = lookupAppLocalizations(const Locale('en'));
        // The confirmation's Crosspost opens the sheet, whose Crosspost posts.
        await tester.tap(find.text(l10n.crosspostSubmit));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.crosspostSubmit));
        await tester.pumpAndSettle();

        // The event id, not the d tag: crossposting addresses one event.
        verify(
          () => apiClient.createCrossposts(
            eventId: _publishedEventId,
            platforms: ['instagram'],
          ),
        ).called(1);
      });

      testWidgets(
        'connect closes the confirmation and opens crossposting settings',
        (tester) async {
          stubSetupRouting();
          when(() => repository.loadSettings()).thenAnswer(
            (_) async => const [
              CrosspostingPlatformSettings(
                platform: CrosspostingPlatform.instagram,
                supportsAutomatic: true,
                mode: CrosspostingMode.disabled,
              ),
            ],
          );
          await pumpPublished(tester, source: AuthenticationSource.divineOAuth);

          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(
            find.text(l10n.crosspostingBenefitConnect('Instagram')),
          );
          await tester.pumpAndSettle();

          expect(find.text(l10n.postPublishConfirmationTitle), findsNothing);
          verify(
            () => router.push<void>(RoutePaths.crosspostingSettings),
          ).called(1);
        },
      );

      testWidgets(
        'reconnect closes the confirmation and opens crossposting settings',
        (tester) async {
          stubSetupRouting();
          when(() => repository.loadSettings()).thenAnswer(
            (_) async => const [
              CrosspostingPlatformSettings(
                platform: CrosspostingPlatform.instagram,
                supportsAutomatic: true,
                mode: CrosspostingMode.manual,
                connection: CrosspostingConnection(
                  id: 'conn-instagram',
                  platform: CrosspostingPlatform.instagram,
                  status: CrosspostingConnectionStatus.needsReauth,
                ),
              ),
            ],
          );
          await pumpPublished(tester, source: AuthenticationSource.divineOAuth);

          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.crosspostReconnect));
          await tester.pumpAndSettle();

          expect(find.text(l10n.postPublishConfirmationTitle), findsNothing);
          verify(
            () => router.push<void>(RoutePaths.crosspostingSettings),
          ).called(1);
        },
      );

      testWidgets('logs a crosspost tap as a crossposting CTA only', (
        tester,
      ) async {
        await pumpPublished(tester, source: AuthenticationSource.divineOAuth);

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.crosspostSubmit));
        await tester.pumpAndSettle();

        expect(analytics.tapNames, equals(['crosspost_cta_tapped']));
        expect(
          analytics.events
              .singleWhere((event) => event.name == 'crosspost_cta_tapped')
              .parameters,
          equals({'surface': 'post_publish', 'cta': 'crosspost_video'}),
        );
      });

      testWidgets('Share keeps the OS share sheet beside the prompt', (
        tester,
      ) async {
        await pumpPublished(tester, source: AuthenticationSource.divineOAuth);

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.text(l10n.postPublishCrosspostSuggest('Instagram')),
          findsOneWidget,
        );
        await tester.tap(find.text(l10n.postPublishConfirmationShare));
        await tester.pumpAndSettle();

        expect(find.text(l10n.shareSheetMoreActions), findsNothing);
        expect(analytics.tapNames, equals(['post_publish_share_tapped']));
      });
    });

    testWidgets('falls back to the snackbar once the user has moved on', (
      tester,
    ) async {
      // The publish lands in the background and can arrive minutes later. A
      // modal sheet over the feed is an ambush; the snackbar is not.
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(_ownHex);
      final experiment = await _treatmentExperiment('draft-treatment');

      await tester.pumpWidget(
        _buildHarness(
          publishBloc: publishBloc,
          authService: authService,
          experiment: experiment,
          router: _routerAt(RoutePaths.videoFeedForIndex(0)),
        ),
      );

      publishStream.add(_succeededState('draft-treatment'));
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
      expect(find.text(l10n.postPublishConfirmationTitle), findsNothing);
    });

    testWidgets('falls back to the snackbar when the video has no d tag', (
      tester,
    ) async {
      // Without a stable id there is nothing to view or share, so the sheet
      // would offer two dead buttons.
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(_ownHex);
      final experiment = await _treatmentExperiment('draft-treatment');

      await tester.pumpWidget(
        _buildHarness(
          publishBloc: publishBloc,
          authService: authService,
          experiment: experiment,
          router: _routerAt(_ownProfileLocation),
        ),
      );

      publishStream.add(_succeededState('draft-treatment', stableId: null));
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
      expect(find.text(l10n.postPublishConfirmationTitle), findsNothing);
    });

    testWidgets('falls back to the snackbar when a batch lands at once', (
      tester,
    ) async {
      // The sheet previews and navigates to one video; two have no correct
      // single target.
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(_ownHex);
      final experiment = await _treatmentExperiment('draft-treatment');

      await tester.pumpWidget(
        _buildHarness(
          publishBloc: publishBloc,
          authService: authService,
          experiment: experiment,
          router: _routerAt(_ownProfileLocation),
        ),
      );

      publishStream.add(
        _succeededState('draft-treatment', secondId: 'draft-2'),
      );
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.uploadPublishedCountMessage(2)), findsOneWidget);
      expect(find.text(l10n.postPublishConfirmationTitle), findsNothing);
    });

    testWidgets('the control arm keeps a snackbar with no action', (
      tester,
    ) async {
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(_ownHex);
      final experiment = PostPublishExperiment(analytics: _NoOpAnalytics());
      await experiment.screenShown(
        publishId: 'draft-control',
        destination: 'profile',
        variant: PostPublishVariant.control,
      );

      await tester.pumpWidget(
        _buildHarness(
          publishBloc: publishBloc,
          authService: authService,
          experiment: experiment,
          router: _routerAt(_ownProfileLocation),
        ),
      );

      publishStream.add(_succeededState('draft-control'));
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
      expect(find.text(l10n.postPublishConfirmationTitle), findsNothing);
      expect(find.byType(SnackBarAction), findsNothing);
    });

    testWidgets(
      'buffers success while unauthenticated then flushes on re-auth',
      (tester) async {
        stubPublishBloc(const BackgroundPublishState());
        when(() => authService.isAuthenticated).thenReturn(false);

        await tester.pumpWidget(
          _buildHarness(publishBloc: publishBloc, authService: authService),
        );

        // Upload succeeds while user is NOT authenticated.
        publishStream.add(_succeededState('draft-2'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final l10n = lookupAppLocalizations(const Locale('en'));
        // No snackbar yet — auth is not restored.
        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsNothing);

        // Auth is now restored. Emit another state to trigger the listener.
        when(() => authService.isAuthenticated).thenReturn(true);
        publishStream.add(const BackgroundPublishState());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        // Buffered success must now be flushed.
        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
      },
    );

    testWidgets('keeps buffered success when root navigator is unavailable', (
      tester,
    ) async {
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(false);

      await tester.pumpWidget(
        _buildHarness(
          publishBloc: publishBloc,
          authService: authService,
          wireRootNavigatorKey: false,
        ),
      );

      publishStream.add(_succeededState('draft-buffered'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.uploadPublishedCountMessage(1)), findsNothing);

      when(() => authService.isAuthenticated).thenReturn(true);
      publishStream.add(const BackgroundPublishState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      expect(find.text(l10n.uploadPublishedCountMessage(1)), findsNothing);

      await tester.pumpWidget(
        _buildHarness(publishBloc: publishBloc, authService: authService),
      );
      publishStream.add(const BackgroundPublishState());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
    });

    testWidgets(
      'buffers success shown while authenticated when root navigator is '
      'unavailable, then replays it once the context appears',
      (tester) async {
        stubPublishBloc(const BackgroundPublishState());
        when(() => authService.isAuthenticated).thenReturn(true);

        await tester.pumpWidget(
          _buildHarness(
            publishBloc: publishBloc,
            authService: authService,
            wireRootNavigatorKey: false,
          ),
        );

        // Success arrives while authenticated, but the root navigator
        // context is unavailable — the snackbar cannot be shown yet.
        publishStream.add(_succeededState('draft-authed-no-root'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(tester.takeException(), isNull);
        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsNothing);

        // Root navigator context appears; the buffered success replays on
        // the next state emission.
        await tester.pumpWidget(
          _buildHarness(publishBloc: publishBloc, authService: authService),
        );
        publishStream.add(const BackgroundPublishState());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
      },
    );

    testWidgets(
      'does not throw or show snackbar when root navigator is unavailable',
      (tester) async {
        stubPublishBloc(const BackgroundPublishState());
        when(() => authService.isAuthenticated).thenReturn(true);

        await tester.pumpWidget(
          _buildHarness(
            publishBloc: publishBloc,
            authService: authService,
            wireRootNavigatorKey: false,
          ),
        );

        publishStream.add(_succeededState('draft-no-root'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(tester.takeException(), isNull);
        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsNothing);
      },
    );

    testWidgets(
      'buffers the success when the root context resolves neither app '
      'ancestor, then replays it once they appear',
      (tester) async {
        stubPublishBloc(const BackgroundPublishState());
        when(() => authService.isAuthenticated).thenReturn(true);

        await tester.pumpWidget(
          _buildHarnessWithoutAppAncestors(
            publishBloc: publishBloc,
            authService: authService,
          ),
        );

        publishStream.add(_succeededState('draft-no-l10n'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(tester.takeException(), isNull);
        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsNothing);

        // Failing closed must hand the count back, not swallow it: once the
        // ancestors resolve, the buffered success replays on the next state.
        // The key is detached first so the root navigator is rebuilt under
        // [MaterialApp] rather than reparented with its ancestor-less route.
        await tester.pumpWidget(
          _buildHarness(
            publishBloc: publishBloc,
            authService: authService,
            wireRootNavigatorKey: false,
          ),
        );
        await tester.pumpWidget(
          _buildHarness(publishBloc: publishBloc, authService: authService),
        );
        publishStream.add(const BackgroundPublishState());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
      },
    );

    testWidgets('does not duplicate snackbar for replayed success state', (
      tester,
    ) async {
      stubPublishBloc(const BackgroundPublishState());
      when(() => authService.isAuthenticated).thenReturn(true);

      await tester.pumpWidget(
        _buildHarness(publishBloc: publishBloc, authService: authService),
      );

      final succeeded = _succeededState('draft-replayed');
      publishStream.add(succeeded);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      publishStream.add(succeeded);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
    });

    testWidgets(
      'does not show snackbar when upload vanishes via BackgroundPublishVanished',
      (tester) async {
        // BackgroundPublishVanished emits a state with an empty
        // recentlySucceededIds — no success signal should be shown.
        stubPublishBloc(
          BackgroundPublishState(uploads: [_inProgress('draft-vanish')]),
        );
        when(() => authService.isAuthenticated).thenReturn(true);

        await tester.pumpWidget(
          _buildHarness(publishBloc: publishBloc, authService: authService),
        );

        // Upload vanishes — draft removed from state but no success signal.
        publishStream.add(_vanishedState());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // No snackbar must appear for a vanished upload.
        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(tester.takeException(), isNull);
        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsNothing);
        expect(find.text(l10n.uploadPublishedCountMessage(2)), findsNothing);
      },
    );
  });
}
