// ABOUTME: Widget tests for VideoDetailScreen deep link video display
// ABOUTME: Verifies correct video is shown and error/blocked states handled

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/fullscreen_feed/fullscreen_feed_bloc.dart';
import 'package:openvine/blocs/video_detail/video_detail_cubit.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish_format.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/hidden_video_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/repositories/single_video_feed_repository.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/safety_settings_screen.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/services/video_source_visibility_policy.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/synced_viewer.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';
import '../test_data/video_test_data.dart';

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockVideoProvenanceFilterService extends Mock
    implements VideoProvenanceFilterService {}

Finder _divineSticker(DivineStickerName name) =>
    find.byWidgetPredicate((w) => w is DivineSticker && w.sticker == name);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  setUpAll(() {
    registerFallbackValue(createTestVideoEvent(id: 'fallback_video'));
  });

  group(VideoDetailScreen, () {
    late _MockVideoEventService mockVideoEventService;
    late _MockContentBlocklistRepository mockBlocklistRepository;
    late _MockNostrClient mockNostrClient;
    late _MockFollowRepository mockFollowRepository;
    late _MockVideosRepository mockVideosRepository;
    late StreamController<Map<String, RelayConnectionStatus>>
    relayStatusController;

    setUp(() {
      mockVideoEventService = _MockVideoEventService();
      mockNostrClient = _MockNostrClient();
      mockBlocklistRepository = _MockContentBlocklistRepository();
      mockFollowRepository = _MockFollowRepository();
      mockVideosRepository = _MockVideosRepository();
      relayStatusController =
          StreamController<Map<String, RelayConnectionStatus>>.broadcast();

      when(() => mockFollowRepository.followingPubkeys).thenReturn([]);

      when(() => mockNostrClient.configuredRelays).thenReturn(<String>[]);
      when(() => mockNostrClient.publicKey).thenReturn('');
      when(() => mockNostrClient.isInitialized).thenReturn(true);
      when(() => mockNostrClient.hasKeys).thenReturn(false);
      when(() => mockNostrClient.connectedRelayCount).thenReturn(1);
      when(
        () => mockNostrClient.relayStatusStream,
      ).thenAnswer((_) => relayStatusController.stream);
      when(
        () => mockNostrClient.subscribe(any()),
      ).thenAnswer((_) => const Stream<Event>.empty());
      when(
        () => mockNostrClient.queryEvents(any()),
      ).thenAnswer((_) async => <Event>[]);

      // Default: no authors blocked
      when(
        () => mockBlocklistRepository.shouldFilterFromFeeds(any()),
      ).thenReturn(false);
      when(() => mockBlocklistRepository.hasMutedUs(any())).thenReturn(false);
      when(() => mockBlocklistRepository.hasBlockedUs(any())).thenReturn(false);
      when(
        () => mockVideoEventService.shouldHideVideo(any()),
      ).thenReturn(false);
      when(
        () => mockVideoEventService.isVideoEventKnownDeleted(any()),
      ).thenReturn(false);
    });

    tearDown(() async {
      await relayStatusController.close();
    });

    void stubHostingAllows() => when(
      () => mockVideoEventService.isHiddenByHostingPreference(any()),
    ).thenReturn(false);

    Widget buildSubject({
      String videoId = 'test_video_id',
      String? authorPubkey,
      List<String> fallbackVideoIds = const [],
      Override? videoEventServiceOverride,
      List<Override> extraOverrides = const <Override>[],
      bool realPlayer = false,
      VideoEvent? initialVideo,
      ValueChanged<VideoEvent>? onPlayed,
      ModerationLabelService? labelService,
    }) {
      final app = testMaterialApp(
        mockModerationLabelService: labelService,
        mockNostrService: mockNostrClient,
        mockFollowRepository: mockFollowRepository,
        additionalOverrides: [
          videoEventServiceOverride ??
              videoEventServiceProvider.overrideWithValue(
                mockVideoEventService,
              ),
          contentBlocklistRepositoryProvider.overrideWithValue(
            mockBlocklistRepository,
          ),
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          ...extraOverrides,
        ],
        home: VideoDetailScreen(
          videoId: videoId,
          authorPubkey: authorPubkey,
          fallbackVideoIds: fallbackVideoIds,
          initialVideo: initialVideo,
          videoFeedBuilder: realPlayer
              ? null
              : (video) {
                  onPlayed?.call(video);
                  return const SizedBox(key: Key('video-feed-placeholder'));
                },
        ),
      );
      if (!realPlayer) return app;
      return BlocProvider(
        create: (_) => VideoVolumeCubit(
          sharedPreferences: createMockSharedPreferences(),
        ),
        child: app,
      );
    }

    group('loading state', () {
      testWidgets('renders $BrandedLoadingIndicator while fetching video', (
        tester,
      ) async {
        // fetchVideoWithStatsForRouteId stays pending
        final completer = Completer<VideoRouteLookupResult>();
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer((_) => completer.future);

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });

      testWidgets(
        'leaves the screen via the close button while still fetching',
        (tester) async {
          // A lookup that never resolves — cold start before the relays are
          // queryable — used to strand the user on the spinner with no exit.
          final completer = Completer<VideoRouteLookupResult>();
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer((_) => completer.future);
          addTearDown(() => completer.complete(const VideoRouteMissing()));

          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Scaffold(body: Text('caller screen')),
              ),
              GoRoute(
                path: VideoDetailScreen.path,
                builder: (_, state) => VideoDetailScreen(
                  videoId: state.pathParameters['id']!,
                ),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            testProviderScope(
              mockNostrService: mockNostrClient,
              mockFollowRepository: mockFollowRepository,
              additionalOverrides: [
                videoEventServiceProvider.overrideWithValue(
                  mockVideoEventService,
                ),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  mockBlocklistRepository,
                ),
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
              child: MaterialApp.router(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              ),
            ),
          );

          unawaited(router.push(VideoDetailScreen.pathForId('test_video_id')));
          // The branded indicator animates forever, so settle would time out.
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(find.byType(BrandedLoadingIndicator), findsOneWidget);

          await tester.tap(
            find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          expect(find.text('caller screen'), findsOneWidget);
        },
      );

      // A divine:///video/<id> or https://divine.video/video/<id> deep link
      // lands on this flat top-level route with a one-entry stack. The exit
      // used to fall back to `go('/')`, and no `path: '/'` route is registered
      // anywhere in the app, so leaving rendered RouteErrorScreen instead of
      // the feed. Note this router deliberately has no `/` route either.
      testWidgets('exit lands on the feed when there is nothing to pop', (
        tester,
      ) async {
        final completer = Completer<VideoRouteLookupResult>();
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer((_) => completer.future);
        addTearDown(() => completer.complete(const VideoRouteMissing()));

        final router = GoRouter(
          initialLocation: VideoDetailScreen.pathForId('test_video_id'),
          routes: [
            GoRoute(
              path: VideoFeedPage.pathForIndex(0),
              builder: (_, _) => const Scaffold(body: Text('feed')),
            ),
            GoRoute(
              path: VideoDetailScreen.path,
              builder: (_, state) =>
                  VideoDetailScreen(videoId: state.pathParameters['id']!),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          testProviderScope(
            mockNostrService: mockNostrClient,
            mockFollowRepository: mockFollowRepository,
            additionalOverrides: [
              videoEventServiceProvider.overrideWithValue(
                mockVideoEventService,
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                mockBlocklistRepository,
              ),
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            ],
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        // The branded indicator animates forever, so settle would time out.
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        // Precondition: cold entry really does leave a one-entry stack, so a
        // raw context.pop() here would throw GoError.
        expect(router.canPop(), isFalse);

        await tester.tap(
          find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.text('feed'), findsOneWidget);
      });

      testWidgets(
        'does not resume the lookup after leaving a deferred cold start',
        (tester) async {
          // Cold start: no relay is queryable yet, so the first lookup defers
          // until one connects. The user leaves before that happens.
          when(() => mockNostrClient.connectedRelayCount).thenReturn(0);
          var attempts = 0;
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer((_) async {
            attempts++;
            return const VideoRouteMissing();
          });

          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Scaffold(body: Text('caller screen')),
              ),
              GoRoute(
                path: VideoDetailScreen.path,
                builder: (_, state) => VideoDetailScreen(
                  videoId: state.pathParameters['id']!,
                ),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            testProviderScope(
              mockNostrService: mockNostrClient,
              mockFollowRepository: mockFollowRepository,
              additionalOverrides: [
                videoEventServiceProvider.overrideWithValue(
                  mockVideoEventService,
                ),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  mockBlocklistRepository,
                ),
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
              child: MaterialApp.router(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              ),
            ),
          );

          unawaited(router.push(VideoDetailScreen.pathForId('test_video_id')));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(attempts, equals(1));

          await tester.tap(
            find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
          );
          // A relay comes up mid-transition, while the popped route's State is
          // still alive and its listener has not yet been disposed.
          await tester.pump();
          when(() => mockNostrClient.connectedRelayCount).thenReturn(1);
          relayStatusController.add({
            'wss://relay.divine.video': RelayConnectionStatus.connected(
              'wss://relay.divine.video',
            ),
          });
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(attempts, equals(1));
          expect(find.text('caller screen'), findsOneWidget);
        },
      );
    });

    group('hidden by a content filter', () {
      VideoEvent offHostVideo() => createTestVideoEvent(
        id: 'off_host_video',
        videoUrl: 'https://separately-robust-roughy.edgecompute.app/abc123',
      );

      void stubHidden(VideoEvent video) {
        when(() => mockVideoEventService.isHiddenByHostingPreference(any()))
            .thenAnswer(
              (i) => VideoSourceVisibilityPolicy.isHiddenByHostingPreference(
                i.positionalArguments[0] as VideoEvent,
                divineHostedOnly: true,
                viewerPubkey: mockNostrClient.publicKey,
              ),
            );
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => VideoRouteHiddenByFilter(video));
      }

      testWidgets('explains the filter instead of claiming "not found"', (
        tester,
      ) async {
        stubHidden(offHostVideo());

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(
          find.text(l10n.videoDetailHiddenBySettingsTitle),
          findsOneWidget,
        );
        // The old behaviour — the lie this exists to stop.
        expect(find.text(l10n.videoErrorNotFound), findsNothing);
      });

      testWidgets('names the media host that triggered the host filter', (
        tester,
      ) async {
        stubHidden(offHostVideo());

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(
          find.text(
            l10n.videoDetailHiddenByHostFilterBody(
              'separately-robust-roughy.edgecompute.app',
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('does not blame hosting for an owner hidden by provenance', (
        tester,
      ) async {
        final video = offHostVideo().copyWith(pubkey: 'a' * 64);
        when(() => mockNostrClient.publicKey).thenReturn(video.pubkey);
        stubHidden(video);
        final provenance = _MockVideoProvenanceFilterService();
        when(() => provenance.showVerifiedOnly).thenReturn(true);
        await tester.pumpWidget(
          buildSubject(
            extraOverrides: [
              videoProvenanceFilterServiceProvider.overrideWithValue(
                provenance,
              ),
            ],
          ),
        );
        await tester.pump();
        expect(
          find.text(l10n.videoDetailHiddenByProvenanceFilterBody),
          findsOneWidget,
        );
        expect(
          find.text(
            l10n.videoDetailHiddenByHostFilterBody(
              'separately-robust-roughy.edgecompute.app',
            ),
          ),
          findsNothing,
        );
      });

      testWidgets('names the provenance setting for a proof the backend '
          'rejected', (tester) async {
        stubHidden(
          createTestVideoEvent(
            id: 'rejected_video',
            videoUrl: 'https://cdn.divine.video/abc.mp4',
            rawTags: const {'verification': 'verified_mobile'},
          ).copyWith(
            proofSummary: const ProofVerificationSummary(
              status: 'invalid',
              version: 1,
            ),
          ),
        );
        final provenanceFilter = _MockVideoProvenanceFilterService();
        when(() => provenanceFilter.showVerifiedOnly).thenReturn(true);

        await tester.pumpWidget(
          buildSubject(
            extraOverrides: [
              videoProvenanceFilterServiceProvider.overrideWithValue(
                provenanceFilter,
              ),
            ],
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.videoDetailHiddenByProvenanceFilterBody),
          findsOneWidget,
        );
      });

      testWidgets('names the provenance setting when that is the cause', (
        tester,
      ) async {
        // Divine-hosted, so the hosting axis is satisfied — only the
        // capture-chain preference can be responsible.
        stubHidden(
          createTestVideoEvent(
            id: 'unverified_video',
            videoUrl: 'https://cdn.divine.video/abc.mp4',
          ),
        );
        final provenanceFilter = _MockVideoProvenanceFilterService();
        when(() => provenanceFilter.showVerifiedOnly).thenReturn(true);

        await tester.pumpWidget(
          buildSubject(
            extraOverrides: [
              videoProvenanceFilterServiceProvider.overrideWithValue(
                provenanceFilter,
              ),
            ],
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.videoDetailHiddenByProvenanceFilterBody),
          findsOneWidget,
        );
        // Must not blame the hosting setting for a Divine-hosted video.
        expect(
          find.text(
            l10n.videoDetailHiddenByHostFilterBody('cdn.divine.video'),
          ),
          findsNothing,
        );
      });

      testWidgets(
        'blames the provenance setting for a video that only tags itself '
        'a Vine',
        (tester) async {
          stubHidden(
            createTestVideoEvent(
              id: 'self_tagged_video',
              videoUrl: 'https://cdn.divine.video/abc.mp4',
              rawTags: const {'platform': 'vine'},
            ),
          );
          final provenanceFilter = _MockVideoProvenanceFilterService();
          when(() => provenanceFilter.showVerifiedOnly).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(
              extraOverrides: [
                videoProvenanceFilterServiceProvider.overrideWithValue(
                  provenanceFilter,
                ),
              ],
            ),
          );
          await tester.pump();

          expect(
            find.text(l10n.videoDetailHiddenByProvenanceFilterBody),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'does not blame the provenance setting for a tagged Vine funnelcake '
        'could not check',
        (tester) async {
          stubHidden(
            createTestVideoEvent(
              id: 'unchecked_vine',
              videoUrl: 'https://cdn.divine.video/abc.mp4',
              rawTags: const {'platform': 'vine'},
            ).copyWith(isArchiveVerificationUnknown: true),
          );
          final provenanceFilter = _MockVideoProvenanceFilterService();
          when(() => provenanceFilter.showVerifiedOnly).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(
              extraOverrides: [
                videoProvenanceFilterServiceProvider.overrideWithValue(
                  provenanceFilter,
                ),
              ],
            ),
          );
          await tester.pump();

          expect(
            find.text(l10n.videoDetailHiddenByProvenanceFilterBody),
            findsNothing,
          );
          expect(
            find.text(l10n.videoDetailHiddenShowAnyway),
            findsNothing,
          );
        },
      );

      testWidgets('offers both a settings route and a per-video override', (
        tester,
      ) async {
        stubHidden(offHostVideo());

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.text(l10n.videoDetailHiddenShowAnyway), findsOneWidget);
        expect(find.text(l10n.videoDetailHiddenOpenSettings), findsOneWidget);
      });

      testWidgets('"show it anyway" plays the video without a refetch', (
        tester,
      ) async {
        stubHidden(offHostVideo());

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
        expect(
          find.text(l10n.videoDetailHiddenBySettingsTitle),
          findsNothing,
        );
        // The lookup already carried the video; overriding must not refetch.
        verify(
          () => mockVideosRepository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).called(1);
      });

      for (final (reason, divineHostedOnly, verifiedOnly) in [
        ('hosting', true, false),
        ('camera-verified', false, true),
      ]) {
        // The shared feed policy keeps hiding the video after the override,
        // so the stub answers as the real service does.
        Future<void> overrideSourceFilter(
          WidgetTester tester, {
          bool realPlayer = false,
        }) async {
          final video = offHostVideo();
          stubHidden(video);
          when(
            () => mockVideoEventService.isHiddenByHostingPreference(any()),
          ).thenReturn(divineHostedOnly);
          when(() => mockVideoEventService.shouldHideVideo(any())).thenAnswer(
            (i) => VideoSourceVisibilityPolicy.isHiddenBySourcePreferences(
              i.positionalArguments[0] as VideoEvent,
              divineHostedOnly: divineHostedOnly,
              verifiedOnly: verifiedOnly,
              viewerPubkey: mockNostrClient.publicKey,
            ),
          );
          when(
            () => mockVideoEventService.filterVideoList(any()),
          ).thenReturn(const []);
          when(
            () => mockVideoEventService.removedVideoIds,
          ).thenAnswer((_) => const Stream.empty());
          when(
            () => mockBlocklistRepository.currentState,
          ).thenReturn(ContentPolicyState.empty());
          final provenance = _MockVideoProvenanceFilterService();
          when(() => provenance.showVerifiedOnly).thenReturn(verifiedOnly);
          await tester.pumpWidget(
            buildSubject(
              realPlayer: realPlayer,
              extraOverrides: [
                videoProvenanceFilterServiceProvider.overrideWithValue(
                  provenance,
                ),
              ],
            ),
          );
          await tester.pump();
          await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        }

        testWidgets('"show it anyway" plays past the $reason choice that is '
            'still on', (tester) async {
          await overrideSourceFilter(tester);
          await tester.pump();

          expect(find.text(l10n.videoErrorNotFound), findsNothing);
          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
        });

        testWidgets('the player learns which video to show past the $reason '
            'choice', (tester) async {
          await overrideSourceFilter(tester, realPlayer: true);
          await tester.pump();

          final player = tester.widget<PooledFullscreenVideoFeedScreen>(
            find.byType(PooledFullscreenVideoFeedScreen),
          );
          expect(player.filterOverriddenVideoId, offHostVideo().id);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });

        testWidgets('a block still hides a video shown past the $reason '
            'choice', (tester) async {
          await overrideSourceFilter(tester);
          when(
            () => mockBlocklistRepository.shouldFilterFromFeeds(any()),
          ).thenReturn(true);
          when(
            () => mockBlocklistRepository.canUnblock(any()),
          ).thenReturn(false);
          await tester.pump();

          expect(find.byKey(const Key('video-feed-placeholder')), findsNothing);
          expect(find.text(l10n.videoErrorNotFound), findsOneWidget);
        });
      }
    });

    group('hidden by a content label', () {
      late AgeVerificationService ageVerification;
      late ContentFilterService contentFilters;

      Future<void> setUpViewer({
        bool protectedMinor = false,
        bool verifiedAdult = false,
      }) async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        ageVerification = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
          currentPubkeyHex: () => testPubkeyFromSeed(7),
          isProtectedMinor: () => protectedMinor,
        );
        await ageVerification.initialize();
        if (verifiedAdult) {
          expect(await ageVerification.setAdultContentVerified(true), isTrue);
        }
        contentFilters = ContentFilterService(
          ageVerificationService: ageVerification,
        );
        addTearDown(contentFilters.dispose);
        await contentFilters.initialize();
      }

      // Apple builds take the verification from the account's synced settings.
      Future<SyncedViewer> setUpSyncedViewer({
        bool protectedMinor = false,
      }) async {
        final viewer = await createSyncedViewer(
          pubkey: testPubkeyFromSeed(7),
          protectedMinor: protectedMinor,
        );
        contentFilters = viewer.filters;
        return viewer;
      }

      const applePlatforms = TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      });

      VideoEvent labeledVideo({
        List<String> contentWarningLabels = const [],
        List<String> moderationLabels = const [],
        String videoUrl = 'https://cdn.divine.video/labeled.mp4',
      }) =>
          createTestVideoEvent(
            id: 'labeled_video',
            videoUrl: videoUrl,
          ).copyWith(
            contentWarningLabels: contentWarningLabels,
            moderationLabels: moderationLabels,
          );

      Future<void> openHidden(
        WidgetTester tester,
        VideoEvent video, {
        bool hostingHides = false,
        List<Override> extraOverrides = const [],
      }) async {
        when(
          () => mockVideoEventService.isHiddenByHostingPreference(any()),
        ).thenReturn(hostingHides);
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => VideoRouteHiddenByFilter(video));
        await tester.pumpWidget(
          buildSubject(
            extraOverrides: [
              contentFilterServiceProvider.overrideWithValue(contentFilters),
              ...extraOverrides,
            ],
          ),
        );
        await tester.pump();
      }

      void expectNoOverride() {
        expect(find.text(l10n.videoDetailHiddenShowAnyway), findsNothing);
        expect(find.text(l10n.videoDetailHiddenOpenSettings), findsNothing);
      }

      testWidgets('a protected minor gets only Close for an adult label', (
        tester,
      ) async {
        await setUpViewer(protectedMinor: true);

        await openHidden(
          tester,
          labeledVideo(contentWarningLabels: const ['nudity']),
        );

        expect(find.text(l10n.videoErrorAgeRestricted), findsOneWidget);
        expect(find.text(l10n.videoErrorAdultContentLocked), findsOneWidget);
        expect(find.text(l10n.videoErrorVerifyAgeButton), findsNothing);
        expectNoOverride();
        expect(
          find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
          findsOneWidget,
        );

        // The cubit refuses too, not just the missing button.
        tester
            .element(find.text(l10n.videoErrorAgeRestricted))
            .read<VideoDetailCubit>()
            .showHiddenVideoAnyway();
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsNothing);
        expect(find.text(l10n.videoErrorAdultContentLocked), findsOneWidget);
      });

      for (final label in const ['nudity', 'sexual']) {
        testWidgets('an unverified viewer is asked to verify their age for a '
            '$label label', (tester) async {
          await setUpViewer();

          await openHidden(
            tester,
            labeledVideo(contentWarningLabels: [label]),
          );

          expect(find.text(l10n.videoErrorAgeRestricted), findsOneWidget);
          expect(find.text(l10n.videoErrorVerifyAgeBody), findsOneWidget);
          expect(find.text(l10n.videoErrorVerifyAgeButton), findsOneWidget);
          expectNoOverride();
        });
      }

      testWidgets('Verify age opens Safety settings, and the video plays on '
          'return', (tester) async {
        await setUpViewer();
        when(
          () => mockVideoEventService.isHiddenByHostingPreference(any()),
        ).thenReturn(false);
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async {
          final video = labeledVideo(contentWarningLabels: const ['alcohol']);
          return ageVerification.isAdultContentVerified
              ? VideoRouteFound(video)
              : VideoRouteHiddenByFilter(video);
        });
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => VideoDetailScreen(
                videoId: 'labeled',
                videoFeedBuilder: (_) =>
                    const SizedBox(key: Key('video-feed-placeholder')),
              ),
            ),
            GoRoute(
              path: SafetySettingsScreen.path,
              builder: (_, _) =>
                  const Scaffold(body: Text('safety settings route')),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          testProviderScope(
            mockNostrService: mockNostrClient,
            mockFollowRepository: mockFollowRepository,
            additionalOverrides: [
              videoEventServiceProvider.overrideWithValue(
                mockVideoEventService,
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                mockBlocklistRepository,
              ),
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
              contentFilterServiceProvider.overrideWithValue(contentFilters),
            ],
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text(l10n.videoErrorVerifyAgeButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('safety settings route'), findsOneWidget);

        expect(await ageVerification.setAdultContentVerified(true), isTrue);
        ProviderScope.containerOf(
          tester.element(find.text('safety settings route')),
        ).read(adultContentVerificationVersionProvider.notifier).increment();
        await tester.pump();
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      });

      testWidgets('the age gate wins over a hosting filter on the same '
          'video', (tester) async {
        await setUpViewer();

        await openHidden(
          tester,
          labeledVideo(
            contentWarningLabels: const ['nudity'],
            videoUrl: 'https://separately-robust-roughy.edgecompute.app/a',
          ),
          hostingHides: true,
        );

        expect(find.text(l10n.videoErrorVerifyAgeButton), findsOneWidget);
        expectNoOverride();
      });

      testWidgets('offers the override once the viewer has verified their '
          'age', (tester) async {
        await setUpViewer();
        await openHidden(
          tester,
          labeledVideo(contentWarningLabels: const ['nudity']),
        );
        expect(find.text(l10n.videoErrorVerifyAgeButton), findsOneWidget);

        expect(await ageVerification.setAdultContentVerified(true), isTrue);
        // The service's provider reports a verification this way; no
        // preference changes with it.
        ProviderScope.containerOf(
          tester.element(find.byType(VideoDetailScreen)),
        ).read(adultContentVerificationVersionProvider.notifier).increment();
        await tester.pump();

        // Nudity stays hidden until the adult opts in, so the notice now
        // names the viewer's own filter and lets them override it.
        expect(find.text(l10n.videoErrorVerifyAgeButton), findsNothing);
        expect(find.text(l10n.videoDetailHiddenShowAnyway), findsOneWidget);
      });

      testWidgets('a verified adult who hides nudity can still show it '
          'anyway', (tester) async {
        await setUpViewer(verifiedAdult: true);

        await openHidden(
          tester,
          labeledVideo(contentWarningLabels: const ['nudity']),
        );

        expect(
          find.text(l10n.videoDetailHiddenByContentFilterBody),
          findsOneWidget,
        );
        expect(find.text(l10n.videoDetailHiddenOpenSettings), findsOneWidget);
        await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      });

      for (final viewer in const [
        'an unverified',
        'a verified adult',
        'a protected minor',
      ]) {
        testWidgets('$viewer viewer gets no override for a label Divine '
            'always filters', (tester) async {
          await setUpViewer(
            protectedMinor: viewer == 'a protected minor',
            verifiedAdult: viewer == 'a verified adult',
          );

          await openHidden(
            tester,
            labeledVideo(
              contentWarningLabels: const ['nudity'],
              moderationLabels: const ['porn'],
            ),
          );

          expect(find.text(l10n.videoErrorContentRestricted), findsOneWidget);
          expect(find.text(l10n.videoErrorUnavailableBody), findsOneWidget);
          expect(find.text(l10n.videoErrorVerifyAgeButton), findsNothing);
          expectNoOverride();
        });
      }

      for (final label in const ['nudity', 'sexual']) {
        testWidgets(
          'on Apple platforms an unverified viewer is pointed to the website '
          'for a $label label',
          (tester) async {
            await tester.runAsync(setUpSyncedViewer);

            await openHidden(
              tester,
              labeledVideo(contentWarningLabels: [label]),
            );

            expect(find.text(l10n.videoErrorAgeRestricted), findsOneWidget);
            expect(
              find.text(l10n.videoErrorAgeRestrictedWebOnlyBody),
              findsOneWidget,
            );
            expect(find.text(l10n.videoErrorVerifyAgeButton), findsNothing);
            expectNoOverride();

            tester
                .element(find.text(l10n.videoErrorAgeRestricted))
                .read<VideoDetailCubit>()
                .showHiddenVideoAnyway();
            await tester.pump();

            expect(
              find.byKey(const Key('video-feed-placeholder')),
              findsNothing,
            );
          },
          variant: applePlatforms,
        );
      }

      testWidgets(
        'on Apple platforms a protected minor is not pointed to the website, '
        'even with a synced verification',
        (tester) async {
          await tester.runAsync(() async {
            final viewer = await setUpSyncedViewer(protectedMinor: true);
            await viewer.receive({'adult_content_verified': true});
          });

          await openHidden(
            tester,
            labeledVideo(contentWarningLabels: const ['nudity']),
          );

          expect(find.text(l10n.videoErrorAdultContentLocked), findsOneWidget);
          expect(
            find.text(l10n.videoErrorAgeRestrictedWebOnlyBody),
            findsNothing,
          );
          expect(find.text(l10n.videoErrorVerifyAgeButton), findsNothing);
          expectNoOverride();
        },
        variant: applePlatforms,
      );

      void expectWebsiteNotice(WidgetTester tester) {
        expect(find.text(l10n.videoErrorAgeRestricted), findsOneWidget);
        expect(
          find.text(l10n.videoErrorAgeRestrictedWebOnlyBody),
          findsOneWidget,
        );
        expect(find.text(l10n.videoErrorVerifyAgeButton), findsNothing);
        expectNoOverride();
        expect(
          find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
          findsOneWidget,
        );
      }

      for (final (name, video, hostingHides) in [
        (
          'a nudity label',
          () => labeledVideo(contentWarningLabels: const ['nudity']),
          false,
        ),
        (
          'a sexual label from the server',
          () => labeledVideo(moderationLabels: const ['sexual']),
          false,
        ),
        (
          'an #nsfw hashtag',
          () => labeledVideo().copyWith(hashtags: const ['nsfw']),
          false,
        ),
        (
          'an #adult hashtag',
          () => labeledVideo().copyWith(hashtags: const ['Adult']),
          false,
        ),
        (
          'a label that names no category',
          () => labeledVideo(contentWarningLabels: const ['unlisted words']),
          false,
        ),
        (
          'a nudity label on a video another choice hides too',
          () => labeledVideo(
            contentWarningLabels: const ['alcohol', 'nudity'],
            videoUrl: 'https://separately-robust-roughy.edgecompute.app/a',
          ),
          true,
        ),
      ]) {
        testWidgets(
          'on Apple platforms a verified adult who hides adult content is '
          'pointed to the website for $name',
          (tester) async {
            await tester.runAsync(() async {
              final viewer = await setUpSyncedViewer();
              await viewer.receive({
                'adult_content_verified': true,
                'content_filter/nudity': 'hide',
                'content_filter/alcohol': 'hide',
              });
            });

            await openHidden(tester, video(), hostingHides: hostingHides);

            expectWebsiteNotice(tester);

            // The cubit refuses too, not just the missing button.
            tester
                .element(find.text(l10n.videoErrorAgeRestricted))
                .read<VideoDetailCubit>()
                .showHiddenVideoAnyway();
            await tester.pump();

            expectWebsiteNotice(tester);
            expect(
              find.byKey(const Key('video-feed-placeholder')),
              findsNothing,
            );
          },
          variant: applePlatforms,
        );
      }

      testWidgets(
        'on Apple platforms a verified adult can still show a video another '
        'category hides',
        (tester) async {
          await tester.runAsync(() async {
            final viewer = await setUpSyncedViewer();
            await viewer.receive({
              'adult_content_verified': true,
              'content_filter/alcohol': 'hide',
            });
          });

          await openHidden(
            tester,
            labeledVideo(contentWarningLabels: const ['alcohol']),
          );

          expect(
            find.text(l10n.videoDetailHiddenByContentFilterBody),
            findsOneWidget,
          );
          expect(find.text(l10n.videoDetailHiddenOpenSettings), findsOneWidget);
          await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
          await tester.pump();

          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
        },
        variant: applePlatforms,
      );

      testWidgets(
        'a creator can override their own choice on a video they labeled',
        (tester) async {
          await setUpViewer();
          final viewer = testPubkeyFromSeed(7);
          final provenance = _MockVideoProvenanceFilterService();
          when(() => provenance.showVerifiedOnly).thenReturn(true);

          await openHidden(
            tester,
            labeledVideo(
              contentWarningLabels: const ['alcohol'],
            ).copyWith(pubkey: viewer),
            extraOverrides: [
              nostrSessionProvider.overrideWith(
                () => FixedNostrSession(
                  NostrSessionReadiness.identityKnown(pubkey: viewer),
                ),
              ),
              videoProvenanceFilterServiceProvider.overrideWithValue(
                provenance,
              ),
            ],
          );

          expect(
            find.text(l10n.videoDetailHiddenByProvenanceFilterBody),
            findsOneWidget,
          );
          expect(find.text(l10n.videoDetailHiddenShowAnyway), findsOneWidget);
        },
      );

      // "Show it anyway" plays the video, so the viewer has to learn first that
      // their content filters hide it.
      Future<void> expectContentChoiceNamed(
        WidgetTester tester,
        String label, {
        bool hostingHides = false,
        bool verifiedOnly = false,
      }) async {
        final provenance = _MockVideoProvenanceFilterService();
        when(() => provenance.showVerifiedOnly).thenReturn(verifiedOnly);
        await openHidden(
          tester,
          labeledVideo(
            contentWarningLabels: [label],
            videoUrl: 'https://media.example/a.mp4',
          ),
          hostingHides: hostingHides,
          extraOverrides: [
            videoProvenanceFilterServiceProvider.overrideWithValue(provenance),
          ],
        );

        expect(
          find.text(l10n.videoDetailHiddenByContentFilterBody),
          findsOneWidget,
        );
        await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        await tester.pump();
        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      }

      for (final (source, hostingHides) in [
        ('hosting', true),
        ('camera-verified', false),
      ]) {
        testWidgets('names the content choice when the $source choice hides a '
            'nudity label too', (tester) async {
          await setUpViewer(verifiedAdult: true);

          await expectContentChoiceNamed(
            tester,
            'nudity',
            hostingHides: hostingHides,
            verifiedOnly: !hostingHides,
          );
        });
      }

      testWidgets(
        'on Apple platforms names the content choice when the hosting choice '
        'hides an alcohol label too',
        (tester) async {
          await tester.runAsync(() async {
            final viewer = await setUpSyncedViewer();
            await viewer.receive({
              'adult_content_verified': true,
              'content_filter/alcohol': 'hide',
            });
          });

          await expectContentChoiceNamed(tester, 'alcohol', hostingHides: true);
        },
        variant: applePlatforms,
      );

      testWidgets('a hosting filter alone keeps the override', (tester) async {
        await setUpViewer();

        await openHidden(
          tester,
          labeledVideo(
            videoUrl: 'https://separately-robust-roughy.edgecompute.app/a',
          ),
          hostingHides: true,
        );

        expect(
          find.text(
            l10n.videoDetailHiddenByHostFilterBody(
              'separately-robust-roughy.edgecompute.app',
            ),
          ),
          findsOneWidget,
        );
        await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      });
    });

    group('while the video is open', () {
      setUp(stubHostingAllows);

      late VideoEvent? played;
      late MockModerationLabelService labelService;
      late StreamController<void> labelChanges;
      late List<ModerationLabel> trustedLabels;

      setUp(() {
        played = null;
        trustedLabels = [];
        labelService = createMockModerationLabelService();
        labelChanges = StreamController<void>.broadcast();
        addTearDown(labelChanges.close);
        when(
          () => labelService.labelChanges,
        ).thenAnswer((_) => labelChanges.stream);
        when(
          () => labelService.getContentWarnings(any()),
        ).thenAnswer((_) => trustedLabels);
      });

      Future<({AgeVerificationService age, ContentFilterService filters})>
      setUpViewer({
        bool verifiedAdult = false,
        bool protectedMinor = false,
      }) async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final age = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
          currentPubkeyHex: () => testPubkeyFromSeed(7),
          isProtectedMinor: () => protectedMinor,
        );
        await age.initialize();
        if (verifiedAdult) {
          expect(await age.setAdultContentVerified(true), isTrue);
        }
        final filters = ContentFilterService(ageVerificationService: age);
        addTearDown(filters.dispose);
        await filters.initialize();
        return (age: age, filters: filters);
      }

      VideoEvent video({
        List<String> labels = const [],
        String videoUrl = 'https://cdn.divine.video/open.mp4',
      }) => createTestVideoEvent(
        id: 'open_video',
        videoUrl: videoUrl,
      ).copyWith(contentWarningLabels: labels);

      void arrive(String value) {
        trustedLabels = [
          ...trustedLabels,
          ModerationLabel(
            labelValue: value,
            labelerPubkey: testPubkeyFromSeed(3),
            targetEventId: 'open_video',
          ),
        ];
        labelChanges.add(null);
      }

      // A replaced service starts without labels until it loads them again.
      Future<void> loseLabels(WidgetTester tester) async {
        trustedLabels = [];
        labelChanges.add(null);
        await tester.pump();
        await tester.pump();
      }

      void stubLookups(List<VideoRouteLookupResult> results) {
        final remaining = [...results];
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer(
          (_) async =>
              remaining.length > 1 ? remaining.removeAt(0) : remaining.single,
        );
      }

      Future<void> open(
        WidgetTester tester,
        ContentFilterService filters, {
        VideoEvent? handedOver,
        List<VideoRouteLookupResult> lookups = const [],
        bool realPlayer = false,
        List<Override> extraOverrides = const [],
      }) async {
        if (lookups.isNotEmpty) stubLookups(lookups);
        await tester.pumpWidget(
          buildSubject(
            realPlayer: realPlayer,
            initialVideo: handedOver,
            onPlayed: (video) => played = video,
            labelService: labelService,
            extraOverrides: [
              contentFilterServiceProvider.overrideWithValue(filters),
              ...extraOverrides,
            ],
          ),
        );
        await tester.pump();
      }

      // The age service's own provider reports a change this way.
      void reportVerificationChange(WidgetTester tester) =>
          ProviderScope.containerOf(
            tester.element(find.byType(VideoDetailScreen)),
          ).read(adultContentVerificationVersionProvider.notifier).increment();

      final player = find.byKey(const Key('video-feed-placeholder'));

      testWidgets('the age notice returns when verification ends after an '
          'override', (tester) async {
        final viewer = await setUpViewer(verifiedAdult: true);
        await open(
          tester,
          viewer.filters,
          lookups: [
            VideoRouteHiddenByFilter(video(labels: const ['nudity'])),
          ],
        );
        await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        await tester.pump();
        expect(player, findsOneWidget);

        expect(await viewer.age.setAdultContentVerified(false), isTrue);
        reportVerificationChange(tester);
        await tester.pump();

        expect(player, findsNothing);
        expect(find.text(l10n.videoErrorVerifyAgeBody), findsOneWidget);
        expect(find.text(l10n.videoDetailHiddenShowAnyway), findsNothing);
      });

      testWidgets('a video another screen hands over meets the age '
          'gate', (tester) async {
        final viewer = await setUpViewer();

        await open(
          tester,
          viewer.filters,
          handedOver: video(labels: const ['nudity']),
        );

        expect(player, findsNothing);
        expect(find.text(l10n.videoErrorVerifyAgeBody), findsOneWidget);
      });

      testWidgets('verifying does not play a handed-over video the adult '
          'still hides', (tester) async {
        final viewer = await setUpViewer();
        await open(
          tester,
          viewer.filters,
          handedOver: video(labels: const ['nudity']),
        );

        expect(await viewer.age.setAdultContentVerified(true), isTrue);
        reportVerificationChange(tester);
        await tester.pump();

        expect(player, findsNothing);
        await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        await tester.pump();
        expect(player, findsOneWidget);
      });

      testWidgets('a label that arrives later hides the video', (tester) async {
        final viewer = await setUpViewer();
        await open(tester, viewer.filters, lookups: [VideoRouteFound(video())]);
        expect(player, findsOneWidget);

        arrive('nudity');
        await tester.pump();
        await tester.pump();

        expect(player, findsNothing);
        expect(find.text(l10n.videoErrorVerifyAgeBody), findsOneWidget);
      });

      testWidgets('a label only a labeler applied asks for age '
          'verification', (tester) async {
        final viewer = await setUpViewer();
        arrive('nudity');

        await open(
          tester,
          viewer.filters,
          lookups: [VideoRouteHiddenByFilter(video())],
        );

        expect(find.text(l10n.videoErrorVerifyAgeBody), findsOneWidget);
        expect(find.text(l10n.videoDetailHiddenShowAnyway), findsNothing);
      });

      testWidgets('an override does not cover a label that arrives '
          'later', (tester) async {
        final viewer = await setUpViewer(verifiedAdult: true);
        await viewer.filters.setPreference(
          ContentLabel.alcohol,
          ContentFilterPreference.hide,
        );
        await open(
          tester,
          viewer.filters,
          lookups: [
            VideoRouteHiddenByFilter(video(labels: const ['alcohol'])),
          ],
        );
        await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        await tester.pump();
        expect(player, findsOneWidget);

        arrive('nudity');
        await tester.pump();
        await tester.pump();

        expect(player, findsNothing);
        await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        await tester.pump();
        expect(player, findsOneWidget);
      });

      testWidgets('a label that arrives later adds its warning', (
        tester,
      ) async {
        final viewer = await setUpViewer(verifiedAdult: true);
        await viewer.filters.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.warn,
        );
        await open(tester, viewer.filters, lookups: [VideoRouteFound(video())]);
        expect(played?.warnLabels, isEmpty);

        arrive('nudity');
        await tester.pump();
        await tester.pump();

        expect(player, findsOneWidget);
        expect(played?.warnLabels, ['nudity']);
      });

      testWidgets('the player takes up a warning that arrives later without '
          'leaving the video the viewer is on', (tester) async {
        final next = createTestVideoEvent(
          id: 'next_video',
          videoUrl: 'https://cdn.divine.video/next.mp4',
        );
        when(() => mockVideoEventService.filterVideoList(any())).thenAnswer(
          (i) => i.positionalArguments[0] as List<VideoEvent>,
        );
        when(
          () => mockVideoEventService.removedVideoIds,
        ).thenAnswer((_) => const Stream.empty());
        when(
          () => mockBlocklistRepository.currentState,
        ).thenReturn(ContentPolicyState.empty());
        when(() => mockFollowRepository.isFollowing(any())).thenReturn(false);
        when(
          () => mockFollowRepository.followingStream,
        ).thenAnswer((_) => const Stream.empty());
        when(
          () => mockVideosRepository.getVideoDiscoveryPage(
            userPubkey: any(named: 'userPubkey'),
            cursor: any(named: 'cursor'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(videos: [next], hasMore: false),
        );
        final viewer = await setUpViewer(verifiedAdult: true);
        await viewer.filters.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.warn,
        );
        await open(
          tester,
          viewer.filters,
          lookups: [VideoRouteFound(video())],
          realPlayer: true,
        );
        await tester.pump();
        await tester.pump();
        FullscreenFeedBloc feed() => tester
            .element(find.byType(FullscreenFeedContent))
            .read<FullscreenFeedBloc>();
        final opened = feed();
        expect(opened.state.videos, [video(), next]);
        expect(opened.state.videos.first.warnLabels, isEmpty);
        expect(find.byType(ContentWarningBlurOverlay), findsNothing);

        arrive('nudity');
        await tester.pump();
        await tester.pump();
        await tester.pump();
        expect(feed(), same(opened));
        expect(opened.state.videos.first.warnLabels, ['nudity']);
        expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);

        // The same holds once the viewer has moved on.
        opened.add(const FullscreenFeedIndexChanged(1));
        await tester.pump();
        await tester.pump();
        expect(opened.state.currentVideo, next);
        arrive('alcohol');
        await tester.pump();
        await tester.pump();
        await tester.pump();
        expect(feed(), same(opened));
        expect(opened.state.currentVideo, next);
        expect(opened.state.videos.first.warnLabels, ['nudity', 'alcohol']);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('the camera-verified setting filters the recommendations '
          'already loaded behind the video', (tester) async {
        final viewer = await setUpViewer(verifiedAdult: true);
        final setting = VideoProvenanceFilterService(
          await SharedPreferences.getInstance(),
        );
        addTearDown(setting.dispose);
        final verified = video().copyWith(
          proofSummary: const ProofVerificationSummary(
            status: 'verified',
            version: 1,
          ),
        );
        final unverified = createTestVideoEvent(
          id: 'next_video',
          videoUrl: 'https://cdn.divine.video/next.mp4',
        );
        when(() => mockVideoEventService.filterVideoList(any())).thenAnswer(
          (i) => [
            for (final video in i.positionalArguments[0] as List<VideoEvent>)
              if (!setting.showVerifiedOnly || video.hasAcceptedProof) video,
          ],
        );
        when(
          () => mockVideoEventService.removedVideoIds,
        ).thenAnswer((_) => const Stream.empty());
        when(
          () => mockBlocklistRepository.currentState,
        ).thenReturn(ContentPolicyState.empty());
        when(() => mockFollowRepository.isFollowing(any())).thenReturn(false);
        when(
          () => mockFollowRepository.followingStream,
        ).thenAnswer((_) => const Stream.empty());
        when(
          () => mockVideosRepository.getVideoDiscoveryPage(
            userPubkey: any(named: 'userPubkey'),
            cursor: any(named: 'cursor'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(videos: [unverified], hasMore: false),
        );
        await open(
          tester,
          viewer.filters,
          lookups: [VideoRouteFound(verified)],
          realPlayer: true,
          extraOverrides: [
            videoProvenanceFilterServiceProvider.overrideWithValue(setting),
          ],
        );
        await tester.pump();
        await tester.pump();
        List<VideoEvent> feedVideos() => tester
            .element(find.byType(FullscreenFeedContent))
            .read<FullscreenFeedBloc>()
            .state
            .videos;
        expect(feedVideos(), [verified, unverified]);

        await setting.setShowVerifiedOnly(true);
        await tester.pump();
        await tester.pump();
        expect(feedVideos(), [verified]);

        await setting.setShowVerifiedOnly(false);
        await tester.pump();
        await tester.pump();
        expect(feedVideos(), [verified, unverified]);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('showing a video past the hosting choice keeps its content '
          'warning', (tester) async {
        final viewer = await setUpViewer(verifiedAdult: true);
        await viewer.filters.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.warn,
        );
        when(
          () => mockVideoEventService.isHiddenByHostingPreference(any()),
        ).thenReturn(true);
        await open(
          tester,
          viewer.filters,
          lookups: [
            VideoRouteHiddenByFilter(
              video(
                labels: const ['nudity'],
                videoUrl: 'https://media.example/open.mp4',
              ),
            ),
          ],
        );

        await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
        await tester.pump();

        expect(player, findsOneWidget);
        expect(played?.warnLabels, ['nudity']);
      });

      for (final choice in const ['hosting', 'camera-verified']) {
        group('the $choice choice', () {
          const url = 'https://media.example/open.mp4';
          final hosting = choice == 'hosting';
          final body = find.text(
            hosting
                ? l10n.videoDetailHiddenByHostFilterBody('media.example')
                : l10n.videoDetailHiddenByProvenanceFilterBody,
          );
          late _MockVideoProvenanceFilterService provenance;

          // The shared feed policy follows the same choice.
          void stubChoice({required bool on}) {
            when(
              () => mockVideoEventService.isHiddenByHostingPreference(any()),
            ).thenReturn(hosting && on);
            when(() => provenance.showVerifiedOnly).thenReturn(!hosting && on);
            when(
              () => mockVideoEventService.shouldHideVideo(any()),
            ).thenReturn(on);
          }

          // The services' providers report a change this way.
          Future<void> turn(WidgetTester tester, {required bool on}) async {
            stubChoice(on: on);
            final container = ProviderScope.containerOf(
              tester.element(find.byType(VideoDetailScreen)),
            );
            if (hosting) {
              container
                  .read(divineHostFilterVersionProvider.notifier)
                  .increment();
            } else {
              container
                  .read(videoProvenanceFilterVersionProvider.notifier)
                  .increment();
            }
            await tester.pump();
            await tester.pump();
          }

          Future<void> openWith(
            WidgetTester tester,
            List<VideoRouteLookupResult> lookups, {
            bool on = false,
            ContentFilterService? filters,
          }) async {
            provenance = _MockVideoProvenanceFilterService();
            stubChoice(on: on);
            final viewerFilters =
                filters ?? (await setUpViewer(verifiedAdult: true)).filters;
            if (filters == null) {
              await viewerFilters.setPreference(
                ContentLabel.alcohol,
                ContentFilterPreference.hide,
              );
            }
            await open(
              tester,
              viewerFilters,
              lookups: lookups,
              extraOverrides: [
                videoProvenanceFilterServiceProvider.overrideWithValue(
                  provenance,
                ),
              ],
            );
          }

          testWidgets('shows its notice when turned on while the video '
              'plays', (tester) async {
            await openWith(tester, [VideoRouteFound(video(videoUrl: url))]);
            expect(player, findsOneWidget);

            await turn(tester, on: true);
            expect(player, findsNothing);
            expect(body, findsOneWidget);

            await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
            await tester.pump();
            expect(player, findsOneWidget);
          });

          testWidgets('plays the video again when turned back '
              'off', (tester) async {
            await openWith(tester, [VideoRouteFound(video(videoUrl: url))]);
            await turn(tester, on: true);
            expect(player, findsNothing);

            await turn(tester, on: false);

            expect(player, findsOneWidget);
          });

          testWidgets('is not covered by an earlier override for a '
              'label', (tester) async {
            await openWith(tester, [
              VideoRouteHiddenByFilter(
                video(labels: const ['alcohol'], videoUrl: url),
              ),
            ]);
            await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
            await tester.pump();
            expect(player, findsOneWidget);

            await turn(tester, on: true);

            expect(player, findsNothing);
            expect(body, findsOneWidget);
            await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
            await tester.pump();
            expect(player, findsOneWidget);
          });

          for (final (who, protectedMinor, notice) in [
            ('an unverified viewer', false, l10n.videoErrorVerifyAgeBody),
            ('a protected minor', true, l10n.videoErrorAdultContentLocked),
          ]) {
            for (final playing in const [false, true]) {
              testWidgets('does not take over from the age notice of '
                  '${playing ? 'an open' : 'a linked'} video while labels '
                  'reload for $who', (tester) async {
                final viewer = await setUpViewer(
                  protectedMinor: protectedMinor,
                );
                final hosted = video(videoUrl: url);
                if (!playing) arrive('nudity');
                await openWith(
                  tester,
                  [
                    if (playing)
                      VideoRouteFound(hosted)
                    else
                      VideoRouteHiddenByFilter(hosted),
                  ],
                  on: !playing,
                  filters: viewer.filters,
                );
                if (playing) {
                  expect(player, findsOneWidget);
                  arrive('nudity');
                  await turn(tester, on: true);
                }
                expect(find.text(notice), findsOneWidget);

                await loseLabels(tester);
                expect(player, findsNothing);
                expect(body, findsNothing);
                expect(
                  find.text(l10n.videoDetailHiddenShowAnyway),
                  findsNothing,
                );
                expect(find.text(l10n.videoDetailLoadError), findsOneWidget);

                arrive('nudity');
                await tester.pump();
                await tester.pump();
                expect(find.text(notice), findsOneWidget);
              });
            }
          }

          testWidgets('takes over once the settings allow the label that is '
              'reloading', (tester) async {
            final viewer = await setUpViewer();
            arrive('alcohol');
            await openWith(
              tester,
              [VideoRouteHiddenByFilter(video(videoUrl: url))],
              on: true,
              filters: viewer.filters,
            );
            await loseLabels(tester);
            expect(body, findsNothing);

            expect(await viewer.age.setAdultContentVerified(true), isTrue);
            reportVerificationChange(tester);
            await tester.pump();
            await tester.pump();

            expect(body, findsOneWidget);
          });

          testWidgets('stays overridden once the settings allow the label that '
              'is reloading', (tester) async {
            final viewer = await setUpViewer();
            await openWith(
              tester,
              [VideoRouteHiddenByFilter(video(videoUrl: url))],
              on: true,
              filters: viewer.filters,
            );
            await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
            await tester.pump();
            expect(player, findsOneWidget);
            arrive('alcohol');
            await tester.pump();
            await tester.pump();
            expect(find.text(l10n.videoErrorVerifyAgeBody), findsOneWidget);
            await loseLabels(tester);
            expect(player, findsNothing);

            expect(await viewer.age.setAdultContentVerified(true), isTrue);
            reportVerificationChange(tester);
            await tester.pump();
            await tester.pump();

            expect(player, findsOneWidget);
          });

          testWidgets('gives way when turned off from its '
              'notice', (tester) async {
            final hosted = video(videoUrl: url);
            await openWith(tester, [
              VideoRouteHiddenByFilter(hosted),
              VideoRouteFound(hosted),
            ], on: true);
            expect(body, findsOneWidget);

            await turn(tester, on: false);

            expect(player, findsOneWidget);
          });
        });
      }

      testWidgets('looks the video up again once verification allows '
          'it', (tester) async {
        final viewer = await setUpViewer();
        await open(
          tester,
          viewer.filters,
          lookups: [
            VideoRouteHiddenByFilter(video(labels: const ['alcohol'])),
            VideoRouteFound(video(labels: const ['alcohol'])),
          ],
        );
        expect(find.text(l10n.videoErrorVerifyAgeBody), findsOneWidget);

        // Alcohol warns by default once the viewer is verified.
        expect(await viewer.age.setAdultContentVerified(true), isTrue);
        reportVerificationChange(tester);
        await tester.pump();
        await tester.pump();

        expect(
          find.text(l10n.videoDetailHiddenByContentFilterBody),
          findsNothing,
        );
        expect(player, findsOneWidget);
        expect(played?.warnLabels, ['alcohol']);
      });

      testWidgets('acts on a change made outside a frame without waiting for '
          'one', (tester) async {
        final viewer = await setUpViewer();
        await open(
          tester,
          viewer.filters,
          lookups: [
            VideoRouteHiddenByFilter(video(labels: const ['alcohol'])),
            VideoRouteFound(video(labels: const ['alcohol'])),
          ],
        );
        final notice = find.text(l10n.videoErrorVerifyAgeBody);
        expect(notice, findsOneWidget);
        final cubit = tester.element(notice).read<VideoDetailCubit>();

        expect(await viewer.age.setAdultContentVerified(true), isTrue);
        reportVerificationChange(tester);
        // Between frames: whatever reads the visibility next recomputes it.
        ProviderScope.containerOf(
          tester.element(find.byType(VideoDetailScreen)),
        ).read(videoVisibilityProvider);

        // No frame has run, yet the video is already being looked up again.
        expect(cubit.state.status, isNot(VideoDetailStatus.hiddenBySettings));
      });

      testWidgets('offers a retry, not an override, when nothing explains why '
          'the video is hidden', (tester) async {
        final viewer = await setUpViewer();
        await open(
          tester,
          viewer.filters,
          lookups: [
            VideoRouteHiddenByFilter(video()),
            VideoRouteHiddenByFilter(video()),
            VideoRouteFound(video()),
          ],
        );

        expect(find.text(l10n.videoDetailHiddenShowAnyway), findsNothing);
        expect(
          find.text(l10n.videoDetailHiddenByContentFilterBody),
          findsNothing,
        );
        tester
            .element(find.text(l10n.videoDetailLoadError))
            .read<VideoDetailCubit>()
            .showHiddenVideoAnyway();
        await tester.pump();
        expect(player, findsNothing);

        await tester.tap(find.text(l10n.videoErrorRetry));
        await tester.pump();
        await tester.pump();
        expect(player, findsOneWidget);
      });

      int lookupCount() => verify(
        () => mockVideosRepository.lookupVideoForRouteId(
          any(),
          fallbackRouteIds: any(named: 'fallbackRouteIds'),
        ),
      ).callCount;

      testWidgets('does not look a video up over and over when nothing '
          'explains why it is hidden', (tester) async {
        final viewer = await setUpViewer();
        await open(
          tester,
          viewer.filters,
          lookups: [VideoRouteHiddenByFilter(video())],
        );
        expect(lookupCount(), 2);

        for (var i = 0; i < 3; i++) {
          labelChanges.add(null);
          await tester.pump();
          await tester.pump();
        }

        verifyNever(
          () => mockVideosRepository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        );
      });

      testWidgets('does not look a video up at each change once its notice '
          'gave way', (tester) async {
        final viewer = await setUpViewer();
        await open(
          tester,
          viewer.filters,
          lookups: [
            VideoRouteHiddenByFilter(video(labels: const ['alcohol'])),
          ],
        );
        expect(lookupCount(), 1);

        expect(await viewer.age.setAdultContentVerified(true), isTrue);
        for (var i = 0; i < 4; i++) {
          reportVerificationChange(tester);
          await tester.pump();
          await tester.pump();
        }

        expect(lookupCount(), 2);
        expect(find.text(l10n.videoDetailLoadError), findsOneWidget);
      });

      testWidgets('plays a video that a change during its lookup '
          'allowed', (tester) async {
        final viewer = await setUpViewer();
        final labeled = video(labels: const ['alcohol']);
        final first = Completer<VideoRouteLookupResult>();
        final answers = [first.future, Future.value(VideoRouteFound(labeled))];
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) => answers.removeAt(0));
        await open(tester, viewer.filters);

        expect(await viewer.age.setAdultContentVerified(true), isTrue);
        reportVerificationChange(tester);
        await tester.pump();
        first.complete(VideoRouteHiddenByFilter(labeled));
        await tester.pump();
        await tester.pump();

        expect(player, findsOneWidget);
      });

      group('when the label service loses the label that hid the '
          'video', () {
        final ageNotice = find.text(l10n.videoErrorVerifyAgeBody);
        final loadError = find.text(l10n.videoDetailLoadError);

        testWidgets('waits behind Retry until the label is '
            'back', (tester) async {
          final viewer = await setUpViewer();
          arrive('nudity');
          await open(
            tester,
            viewer.filters,
            lookups: [
              VideoRouteHiddenByFilter(video()),
              VideoRouteFound(video()),
            ],
          );
          expect(ageNotice, findsOneWidget);

          await loseLabels(tester);
          expect(player, findsNothing);
          expect(loadError, findsOneWidget);

          arrive('nudity');
          await tester.pump();
          await tester.pump();
          expect(player, findsNothing);
          expect(ageNotice, findsOneWidget);
          expect(lookupCount(), 1);
        });

        testWidgets('does not resume a video its notice '
            'stopped', (tester) async {
          final viewer = await setUpViewer();
          await open(
            tester,
            viewer.filters,
            lookups: [VideoRouteFound(video())],
          );
          arrive('nudity');
          await tester.pump();
          await tester.pump();
          expect(ageNotice, findsOneWidget);

          await loseLabels(tester);
          expect(player, findsNothing);

          await tester.tap(find.text(l10n.videoErrorRetry));
          await tester.pump();
          await tester.pump();
          expect(player, findsOneWidget);
        });

        testWidgets('does not start the video while the screen '
            'closes', (tester) async {
          final viewer = await setUpViewer();
          await open(
            tester,
            viewer.filters,
            lookups: [VideoRouteFound(video())],
          );
          arrive('nudity');
          await tester.pump();
          await tester.pump();
          await loseLabels(tester);

          // What the close button does before the route leaves.
          tester.element(loadError).read<VideoDetailCubit>().cancelSearch();
          await tester.pump();

          expect(player, findsNothing);
        });

        testWidgets('does not hold back the next video another screen hands '
            'over', (tester) async {
          final viewer = await setUpViewer();
          arrive('nudity');
          await open(tester, viewer.filters, handedOver: video());
          expect(ageNotice, findsOneWidget);

          trustedLabels = [];
          final next = createTestVideoEvent(
            id: 'next_video',
            videoUrl: 'https://cdn.divine.video/next.mp4',
          );
          await open(tester, viewer.filters, handedOver: next);

          expect(player, findsOneWidget);
          expect(played?.id, next.id);
        });

        for (final playing in const [false, true]) {
          testWidgets('plays ${playing ? 'an open' : 'a linked'} video once '
              'the settings allow the label', (tester) async {
            final viewer = await setUpViewer();
            if (!playing) arrive('alcohol');
            await open(
              tester,
              viewer.filters,
              lookups: [
                if (!playing) VideoRouteHiddenByFilter(video()),
                VideoRouteFound(video()),
              ],
            );
            if (playing) {
              expect(player, findsOneWidget);
              arrive('alcohol');
              await tester.pump();
              await tester.pump();
            }
            expect(ageNotice, findsOneWidget);
            await loseLabels(tester);
            expect(player, findsNothing);

            expect(await viewer.age.setAdultContentVerified(true), isTrue);
            reportVerificationChange(tester);
            await tester.pump();
            await tester.pump();

            expect(player, findsOneWidget);
          });
        }

        testWidgets('forgets the label once the video '
            'plays', (tester) async {
          final viewer = await setUpViewer();
          await open(
            tester,
            viewer.filters,
            lookups: [VideoRouteFound(video())],
          );
          arrive('alcohol');
          await tester.pump();
          await tester.pump();
          expect(ageNotice, findsOneWidget);
          expect(await viewer.age.setAdultContentVerified(true), isTrue);
          reportVerificationChange(tester);
          await tester.pump();
          expect(player, findsOneWidget);

          // The labeler withdraws the label, so nothing is left to hide.
          await loseLabels(tester);
          expect(await viewer.age.setAdultContentVerified(false), isTrue);
          reportVerificationChange(tester);
          await tester.pump();

          expect(player, findsOneWidget);
        });

        testWidgets('keeps playing a video the viewer chose to '
            'see', (tester) async {
          final viewer = await setUpViewer(verifiedAdult: true);
          arrive('nudity');
          await open(
            tester,
            viewer.filters,
            lookups: [VideoRouteHiddenByFilter(video())],
          );
          await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
          await loseLabels(tester);

          expect(player, findsOneWidget);
        });
      });

      for (final (setting, warnLabels) in const [
        ('warn', ['nudity']),
        ('show', <String>[]),
      ]) {
        testWidgets(
          'on Apple platforms the notice gives way when the website sets adult '
          'content to $setting',
          (tester) async {
            late SyncedViewer viewer;
            await tester.runAsync(() async {
              viewer = await createSyncedViewer(pubkey: testPubkeyFromSeed(7));
              await viewer.receive({
                'adult_content_verified': true,
                'content_filter/nudity': 'hide',
              });
            });
            final labeled = video(labels: const ['nudity']);
            await open(
              tester,
              viewer.filters,
              lookups: [
                VideoRouteHiddenByFilter(labeled),
                VideoRouteFound(labeled),
              ],
            );
            expect(
              find.text(l10n.videoErrorAgeRestrictedWebOnlyBody),
              findsOneWidget,
            );

            await tester.runAsync(
              () => viewer.receive({'content_filter/nudity': setting}),
            );
            await tester.pump();
            await tester.pump();

            expect(player, findsOneWidget);
            expect(played?.warnLabels, warnLabels);
          },
          variant: const TargetPlatformVariant({
            TargetPlatform.iOS,
            TargetPlatform.macOS,
          }),
        );
      }

      testWidgets(
        'on Apple platforms an overridden video follows the adult content '
        'setting on the website',
        (tester) async {
          late SyncedViewer viewer;
          await tester.runAsync(() async {
            viewer = await createSyncedViewer(pubkey: testPubkeyFromSeed(7));
            await viewer.receive({
              'adult_content_verified': true,
              'content_filter/nudity': 'show',
            });
          });
          when(
            () => mockVideoEventService.isHiddenByHostingPreference(any()),
          ).thenReturn(true);
          await open(
            tester,
            viewer.filters,
            lookups: [
              VideoRouteHiddenByFilter(
                video(
                  labels: const ['nudity'],
                  videoUrl: 'https://media.example/open.mp4',
                ),
              ),
            ],
          );
          await tester.tap(find.text(l10n.videoDetailHiddenShowAnyway));
          await tester.pump();
          expect(player, findsOneWidget);
          expect(played?.warnLabels, isEmpty);

          await tester.runAsync(
            () => viewer.receive({'content_filter/nudity': 'hide'}),
          );
          await tester.pump();
          expect(player, findsNothing);
          expect(
            find.text(l10n.videoErrorAgeRestrictedWebOnlyBody),
            findsOneWidget,
          );
          expect(find.text(l10n.videoDetailHiddenShowAnyway), findsNothing);

          await tester.runAsync(
            () => viewer.receive({'content_filter/nudity': 'warn'}),
          );
          await tester.pump();
          expect(player, findsOneWidget);
          expect(played?.warnLabels, ['nudity']);

          await tester.runAsync(
            () => viewer.receive({'adult_content_verified': false}),
          );
          await tester.pump();
          expect(player, findsNothing);
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.iOS,
          TargetPlatform.macOS,
        }),
      );
    });

    group('video found', () {
      setUp(stubHostingAllows);

      testWidgets('preserves the player when the repository is replaced', (
        tester,
      ) async {
        final video = createTestVideoEvent(id: 'a' * 64);
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer((_) async => VideoRouteFound(video));
        final replacement = _MockVideosRepository();
        when(
          () => replacement.lookupVideoForRouteId(any()),
        ).thenAnswer((_) async => VideoRouteFound(video));

        await tester.pumpWidget(buildSubject());
        await tester.pump();
        final player = tester.element(
          find.byKey(const Key('video-feed-placeholder')),
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(VideoDetailScreen)),
        );
        container.updateOverrides([
          ...getStandardTestOverrides(
            mockNostrService: mockNostrClient,
            mockFollowRepository: mockFollowRepository,
          ),
          videoEventServiceProvider.overrideWithValue(mockVideoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            mockBlocklistRepository,
          ),
          videosRepositoryProvider.overrideWithValue(replacement),
        ]);
        await tester.pump();
        await tester.pump();

        expect(
          tester.element(find.byKey(const Key('video-feed-placeholder'))),
          same(player),
        );
        verifyNever(() => replacement.lookupVideoForRouteId(any()));
      });

      testWidgets('renders supplied route video without fetching it again', (
        tester,
      ) async {
        final initialVideo = createTestVideoEvent(
          id: 'reply_video_id',
          pubkey: 'reply_pubkey',
          title: 'Reply Video',
          videoUrl: 'https://example.com/reply.mp4',
        );

        VideoEvent? capturedVideo;

        await tester.pumpWidget(
          testMaterialApp(
            mockNostrService: mockNostrClient,
            mockFollowRepository: mockFollowRepository,
            additionalOverrides: [
              videoEventServiceProvider.overrideWithValue(
                mockVideoEventService,
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                mockBlocklistRepository,
              ),
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            ],
            home: VideoDetailScreen(
              videoId: 'reply_video_id',
              initialVideo: initialVideo,
              videoFeedBuilder: (video) {
                capturedVideo = video;
                return const SizedBox(key: Key('video-feed-placeholder'));
              },
            ),
          ),
        );
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
        expect(capturedVideo, same(initialVideo));
        verifyNever(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        );
      });

      testWidgets(
        'renders player once fetchVideoWithStatsForRouteId resolves',
        (tester) async {
          final video = createTestVideoEvent(
            id: 'test_video_id',
            pubkey: 'test_pubkey',
            title: 'Deep Link Video',
          );

          when(
            () => mockVideosRepository.lookupVideoForRouteId(
              'test_video_id',
            ),
          ).thenAnswer((_) async => VideoRouteFound(video));

          await tester.pumpWidget(buildSubject());
          await tester.pump();

          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'passes fallback route ids to fetchVideoWithStatsForRouteId',
        (tester) async {
          final video = createTestVideoEvent(
            id: 'raw_video_id',
            pubkey: 'test_pubkey',
            title: 'Fallback Video',
          );

          when(
            () => mockVideosRepository.lookupVideoForRouteId(
              '34236:test_pubkey:stable_id',
              fallbackRouteIds: const ['raw_video_id'],
            ),
          ).thenAnswer((_) async => VideoRouteFound(video));

          await tester.pumpWidget(
            buildSubject(
              videoId: '34236:test_pubkey:stable_id',
              fallbackVideoIds: const ['raw_video_id'],
            ),
          );
          await tester.pump();

          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
          verify(
            () => mockVideosRepository.lookupVideoForRouteId(
              '34236:test_pubkey:stable_id',
              fallbackRouteIds: const ['raw_video_id'],
            ),
          ).called(1);
        },
      );

      // #10929: a d tag can name videos from more than one account, so a
      // link that names the author holds the lookup to that author.
      testWidgets('holds the lookup to the author a link names', (
        tester,
      ) async {
        const author =
            'e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3';
        final video = createTestVideoEvent(id: 'c' * 64, pubkey: author);
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'stable_id',
            expectedAuthor: author,
          ),
        ).thenAnswer((_) async => VideoRouteFound(video));

        await tester.pumpWidget(
          buildSubject(videoId: 'stable_id', authorPubkey: author),
        );
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
        verify(
          () => mockVideosRepository.lookupVideoForRouteId(
            'stable_id',
            expectedAuthor: author,
          ),
        ).called(1);
      });

      testWidgets(
        'stats are hydrated before player renders (regression #3768)',
        (tester) async {
          // Simulate a video returned with loop counts already populated
          // by fetchVideoWithStatsForRouteId — this is the contract we pin.
          final videoWithStats =
              createTestVideoEvent(
                id: 'test_video_id',
                pubkey: 'test_pubkey',
                title: 'Notif Video',
              ).copyWith(
                originalLoops: 99,
                rawTags: const {'loops': '99', 'views': '1234'},
              );

          VideoEvent? capturedVideo;
          when(
            () => mockVideosRepository.lookupVideoForRouteId(
              'test_video_id',
            ),
          ).thenAnswer((_) async => VideoRouteFound(videoWithStats));

          await tester.pumpWidget(
            testMaterialApp(
              mockNostrService: mockNostrClient,
              mockFollowRepository: mockFollowRepository,
              additionalOverrides: [
                videoEventServiceProvider.overrideWithValue(
                  mockVideoEventService,
                ),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  mockBlocklistRepository,
                ),
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
              home: VideoDetailScreen(
                videoId: 'test_video_id',
                videoFeedBuilder: (video) {
                  capturedVideo = video;
                  return const SizedBox(key: Key('video-feed-placeholder'));
                },
              ),
            ),
          );
          await tester.pump();

          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
          // The video passed to the builder must already have hydrated stats.
          expect(capturedVideo?.originalLoops, equals(99));
          expect(capturedVideo?.rawTags['loops'], equals('99'));
        },
      );

      testWidgets('reloads when the route videoId changes', (tester) async {
        final firstVideo = createTestVideoEvent(
          id: 'first_video_id',
          pubkey: 'first_pubkey',
          title: 'First Video',
        );
        final secondVideo = createTestVideoEvent(
          id: 'second_video_id',
          pubkey: 'second_pubkey',
          title: 'Second Video',
        );

        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'first_video_id',
          ),
        ).thenAnswer((_) async => VideoRouteFound(firstVideo));
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'second_video_id',
          ),
        ).thenAnswer((_) async => VideoRouteFound(secondVideo));

        VideoEvent? capturedVideo;

        await tester.pumpWidget(
          testMaterialApp(
            mockNostrService: mockNostrClient,
            mockFollowRepository: mockFollowRepository,
            additionalOverrides: [
              videoEventServiceProvider.overrideWithValue(
                mockVideoEventService,
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                mockBlocklistRepository,
              ),
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            ],
            home: VideoDetailScreen(
              videoId: 'first_video_id',
              videoFeedBuilder: (video) {
                capturedVideo = video;
                return const SizedBox(key: Key('video-feed-placeholder'));
              },
            ),
          ),
        );
        await tester.pump();

        expect(capturedVideo?.id, equals('first_video_id'));

        await tester.pumpWidget(
          testMaterialApp(
            mockNostrService: mockNostrClient,
            mockFollowRepository: mockFollowRepository,
            additionalOverrides: [
              videoEventServiceProvider.overrideWithValue(
                mockVideoEventService,
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                mockBlocklistRepository,
              ),
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            ],
            home: VideoDetailScreen(
              videoId: 'second_video_id',
              videoFeedBuilder: (video) {
                capturedVideo = video;
                return const SizedBox(key: Key('video-feed-placeholder'));
              },
            ),
          ),
        );
        await tester.pump();

        expect(capturedVideo?.id, equals('second_video_id'));
      });
    });

    group('video not found', () {
      setUp(stubHostingAllows);

      testWidgets('scheduled retries use the replacement repository', (
        tester,
      ) async {
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer((_) async => const VideoRouteMissing());
        final replacement = _MockVideosRepository();
        final video = createTestVideoEvent(id: 'b' * 64);
        when(
          () => replacement.lookupVideoForRouteId(any()),
        ).thenAnswer((_) async => VideoRouteFound(video));

        await tester.pumpWidget(buildSubject());
        await tester.pump();
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(VideoDetailScreen)),
        );
        container.updateOverrides([
          ...getStandardTestOverrides(
            mockNostrService: mockNostrClient,
            mockFollowRepository: mockFollowRepository,
          ),
          videoEventServiceProvider.overrideWithValue(mockVideoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            mockBlocklistRepository,
          ),
          videosRepositoryProvider.overrideWithValue(replacement),
        ]);
        await tester.pump();
        verifyNever(() => replacement.lookupVideoForRouteId(any()));
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
        verify(() => mockVideosRepository.lookupVideoForRouteId(any()))
            .called(1);
        verify(() => replacement.lookupVideoForRouteId(any())).called(1);
      });

      Future<void> exhaustSearch(WidgetTester tester) async {
        for (final seconds in [2, 4, 8]) {
          await tester.pump(Duration(seconds: seconds));
          await tester.pump();
        }
      }

      for (final error in <Exception>[
        const FunnelcakeTimeoutException('https://example.com'),
        TimeoutException('relay read timed out'),
        const RelayReadUnavailableException('no relay answered'),
      ]) {
        testWidgets('recovers automatically after ${error.runtimeType}', (
          tester,
        ) async {
          final video = createTestVideoEvent(id: 'e' * 64);
          var attempts = 0;
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer((_) async {
            if (attempts++ == 0) throw error;
            return VideoRouteFound(video);
          });

          await tester.pumpWidget(buildSubject());
          await tester.pump();
          expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
          expect(find.text(l10n.videoErrorRetry), findsNothing);

          await tester.pump(const Duration(seconds: 2));
          await tester.pump();
          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
        });
      }

      testWidgets('repeated timeouts end with Retry instead of missing', (
        tester,
      ) async {
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenThrow(TimeoutException('relay read timed out'));

        await tester.pumpWidget(buildSubject());
        await tester.pump();
        await exhaustSearch(tester);

        expect(find.byType(BrandedLoadingIndicator), findsNothing);
        expect(find.text(l10n.videoErrorNotFound), findsNothing);
        expect(find.text(l10n.videoErrorRetry), findsOneWidget);
      });

      testWidgets('retargeting cancels a scheduled retry for the old video', (
        tester,
      ) async {
        var oldAttempts = 0;
        when(
          () => mockVideosRepository.lookupVideoForRouteId('old-video'),
        ).thenAnswer((_) async {
          oldAttempts++;
          return const VideoRouteMissing();
        });
        when(
          () => mockVideosRepository.lookupVideoForRouteId('new-video'),
        ).thenAnswer(
          (_) async => VideoRouteFound(createTestVideoEvent(id: 'f' * 64)),
        );

        await tester.pumpWidget(buildSubject(videoId: 'old-video'));
        await tester.pump();
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        await tester.pumpWidget(buildSubject(videoId: 'new-video'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 30));

        expect(oldAttempts, 1);
        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      });

      testWidgets('ignores a previous lookup error after retargeting', (
        tester,
      ) async {
        final oldLookup = Completer<VideoRouteLookupResult>();
        when(
          () => mockVideosRepository.lookupVideoForRouteId('old-video'),
        ).thenAnswer((_) => oldLookup.future);
        when(
          () => mockVideosRepository.lookupVideoForRouteId('new-video'),
        ).thenAnswer(
          (_) async => VideoRouteFound(createTestVideoEvent(id: '1' * 64)),
        );

        await tester.pumpWidget(buildSubject(videoId: 'old-video'));
        await tester.pumpWidget(buildSubject(videoId: 'new-video'));
        await tester.pump();
        oldLookup.completeError(TimeoutException('old read failed'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 30));

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
        expect(find.text(l10n.videoErrorRetry), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('keeps searching while a notified video becomes available', (
        tester,
      ) async {
        final video = createTestVideoEvent(id: 'a' * 64);
        var available = false;
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer(
          (_) async =>
              available ? VideoRouteFound(video) : const VideoRouteMissing(),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.text(l10n.videoErrorNotFound), findsNothing);

        // The first retry still misses; the next read sees the indexed video.
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        available = true;
        await tester.pump(const Duration(seconds: 4));
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
        expect(find.text(l10n.videoErrorNotFound), findsNothing);
      });

      testWidgets(
        'offers retry after the search is exhausted and can recover',
        (
          tester,
        ) async {
          final video = createTestVideoEvent(id: 'b' * 64);
          var available = false;
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer(
            (_) async =>
                available ? VideoRouteFound(video) : const VideoRouteMissing(),
          );

          await tester.pumpWidget(buildSubject());
          await tester.pump();
          await exhaustSearch(tester);

          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          expect(find.text(l10n.videoErrorNotFound), findsNothing);
          expect(find.text(l10n.videoErrorRetry), findsOneWidget);

          available = true;
          await tester.tap(find.text(l10n.videoErrorRetry));
          await tester.pump();
          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
        },
      );

      testWidgets('a retry keeps holding the lookup to the named author', (
        tester,
      ) async {
        const author =
            'e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3';
        final video = createTestVideoEvent(id: 'b' * 64, pubkey: author);
        var available = false;
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            any(),
            expectedAuthor: any(named: 'expectedAuthor'),
          ),
        ).thenAnswer((_) async => const VideoRouteMissing());
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'stable_id',
            expectedAuthor: author,
          ),
        ).thenAnswer(
          (_) async =>
              available ? VideoRouteFound(video) : const VideoRouteMissing(),
        );

        await tester.pumpWidget(
          buildSubject(videoId: 'stable_id', authorPubkey: author),
        );
        await tester.pump();
        await exhaustSearch(tester);
        expect(find.text(l10n.videoErrorRetry), findsOneWidget);

        available = true;
        await tester.tap(find.text(l10n.videoErrorRetry));
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      });

      testWidgets('bounds an offline search even if no relay reconnects', (
        tester,
      ) async {
        when(() => mockNostrClient.connectedRelayCount).thenReturn(0);
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer((_) async => const VideoRouteMissing());

        await tester.pumpWidget(buildSubject());
        await tester.pump();
        await exhaustSearch(tester);

        expect(find.byType(BrandedLoadingIndicator), findsNothing);
        expect(find.text(l10n.videoErrorRetry), findsOneWidget);
      });

      testWidgets('bounds a stalled search and ignores its late result', (
        tester,
      ) async {
        final lookup = Completer<VideoRouteLookupResult>();
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer((_) => lookup.future);

        await tester.pumpWidget(buildSubject());
        await tester.pump(const Duration(seconds: 30));
        await tester.pump();

        expect(find.byType(BrandedLoadingIndicator), findsNothing);
        expect(find.text(l10n.videoErrorRetry), findsOneWidget);

        lookup.complete(VideoRouteFound(createTestVideoEvent(id: 'c' * 64)));
        await tester.pump();
        expect(find.text(l10n.videoErrorRetry), findsOneWidget);
        expect(find.byKey(const Key('video-feed-placeholder')), findsNothing);
      });

      testWidgets('ignores a previous video lookup after retargeting', (
        tester,
      ) async {
        final oldLookup = Completer<VideoRouteLookupResult>();
        final video = createTestVideoEvent(id: 'd' * 64);
        when(
          () => mockVideosRepository.lookupVideoForRouteId('old-video'),
        ).thenAnswer((_) => oldLookup.future);
        when(
          () => mockVideosRepository.lookupVideoForRouteId('new-video'),
        ).thenAnswer((_) async => VideoRouteFound(video));

        await tester.pumpWidget(buildSubject(videoId: 'old-video'));
        await tester.pumpWidget(buildSubject(videoId: 'new-video'));
        await tester.pump();
        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);

        oldLookup.complete(const VideoRouteMissing());
        await tester.pump();
        await tester.pump(const Duration(seconds: 30));
        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
        expect(find.text(l10n.videoErrorRetry), findsNothing);
      });

      testWidgets(
        'cancels pending search retries when the screen is disposed',
        (
          tester,
        ) async {
          var attempts = 0;
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer((_) async {
            attempts++;
            return const VideoRouteMissing();
          });
          await tester.pumpWidget(buildSubject());
          await tester.pump();
          expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 30));
          expect(attempts, 1);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'renders a retryable error after repeated empty lookups',
        (tester) async {
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer((_) async => const VideoRouteMissing());

          await tester.pumpWidget(buildSubject());
          await tester.pump();
          await exhaustSearch(tester);

          expect(find.text(l10n.videoDetailLoadError), findsOneWidget);
          expect(find.text(l10n.videoDetailLoadErrorBody), findsOneWidget);
          // Prove the copy resolves through l10n rather than a hardcoded
          // English string (#5125).
          expect(
            find.text(
              lookupAppLocalizations(const Locale('de')).videoDetailLoadError,
            ),
            findsNothing,
          );
          expect(_divineSticker(DivineStickerName.alert), findsOneWidget);
          expect(
            find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'keeps an unfetchable notification coordinate on a retryable video '
        'screen with an exit affordance',
        (tester) async {
          // Push taps carrying an authoritative referencedAddress push the
          // raw kind:pubkey:d-tag coordinate straight to this route with no
          // pre-fetch. An empty lookup can be indexing lag, so search before
          // offering Retry on the intended video screen.
          const coordinate = '34236:owner_pubkey_hex:my-vine-id';
          when(
            () => mockVideosRepository.lookupVideoForRouteId(coordinate),
          ).thenAnswer((_) async => const VideoRouteMissing());

          await tester.pumpWidget(buildSubject(videoId: coordinate));
          await tester.pump();
          await exhaustSearch(tester);

          expect(find.text(l10n.videoDetailLoadError), findsOneWidget);
          expect(find.text(l10n.videoErrorRetry), findsOneWidget);
          expect(_divineSticker(DivineStickerName.alert), findsOneWidget);
          expect(
            find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'retries once when relays become ready after cold-start miss',
        (tester) async {
          var connectedRelayCount = 0;
          var isInitialized = false;
          when(
            () => mockNostrClient.isInitialized,
          ).thenAnswer((_) => isInitialized);
          when(
            () => mockNostrClient.connectedRelayCount,
          ).thenAnswer((_) => connectedRelayCount);

          final video = createTestVideoEvent(
            id: 'cold_start_video',
            pubkey: 'test_pubkey',
            title: 'Cold Start Video',
          );

          when(
            () => mockVideosRepository.lookupVideoForRouteId(
              'cold_start_video',
            ),
          ).thenAnswer((_) async {
            if (!isInitialized || connectedRelayCount == 0) {
              return const VideoRouteMissing();
            }
            return VideoRouteFound(video);
          });

          await tester.pumpWidget(buildSubject(videoId: 'cold_start_video'));
          await tester.pump();

          expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
          expect(find.text(l10n.videoErrorNotFound), findsNothing);

          isInitialized = true;
          connectedRelayCount = 1;
          relayStatusController.add({
            'wss://relay.divine.video': RelayConnectionStatus.connected(
              'wss://relay.divine.video',
            ),
          });

          await tester.pump();
          await tester.pump();

          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
        },
      );

      testWidgets('retries when the relay connection drops mid-fetch', (
        tester,
      ) async {
        // Resume case: the lookup starts with a relay that is gone by the
        // time the per-query timeout fires. The empty result never
        // established absence, so it must not surface a permanent
        // "not found".
        var connectedRelayCount = 1;
        when(
          () => mockNostrClient.connectedRelayCount,
        ).thenAnswer((_) => connectedRelayCount);

        final video = createTestVideoEvent(
          id: 'dropped_relay_video',
          pubkey: 'test_pubkey',
          title: 'Dropped Relay Video',
        );

        var attempts = 0;
        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'dropped_relay_video',
          ),
        ).thenAnswer((_) async {
          attempts++;
          if (attempts == 1) {
            connectedRelayCount = 0;
            return const VideoRouteMissing();
          }
          return VideoRouteFound(video);
        });

        await tester.pumpWidget(buildSubject(videoId: 'dropped_relay_video'));
        await tester.pump();

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.text(l10n.videoErrorNotFound), findsNothing);

        connectedRelayCount = 1;
        relayStatusController.add({
          'wss://relay.divine.video': RelayConnectionStatus.connected(
            'wss://relay.divine.video',
          ),
        });

        await tester.pump();
        await tester.pump();

        expect(attempts, 2);
        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      });
    });

    group('fetch error', () {
      setUp(stubHostingAllows);

      testWidgets(
        'renders error message when fetchVideoWithStatsForRouteId throws',
        (tester) async {
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer((_) => Future.error(Exception('Network error')));

          await tester.pumpWidget(buildSubject());
          await tester.pump();

          expect(find.text(l10n.videoDetailLoadError), findsOneWidget);
          expect(find.text(l10n.videoDetailLoadErrorBody), findsOneWidget);
          expect(_divineSticker(DivineStickerName.alert), findsOneWidget);
          expect(
            find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
            findsOneWidget,
          );
        },
      );

      testWidgets('does not render the raw exception', (tester) async {
        // Regression: the screen interpolated the caught error into its
        // message, so a corrupt local database showed the user the raw
        // SqliteException — SQL, parameters and all.
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer(
          (_) => Future.error(
            Exception(
              'SqliteException(11): while selecting from statement, database '
              'disk image is malformed (code 11) Causing statement: '
              'SELECT * FROM event e WHERE kind = ?',
            ),
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.text(l10n.videoDetailLoadError), findsOneWidget);
        expect(find.textContaining('SqliteException'), findsNothing);
        expect(find.textContaining('SELECT'), findsNothing);
      });

      testWidgets('refetches the video when retry is tapped', (tester) async {
        final video = createTestVideoEvent(
          id: 'test_video_id',
          pubkey: 'test_pubkey',
          title: 'Deep Link Video',
        );
        var attempts = 0;
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer((_) {
          attempts++;
          return attempts == 1
              ? Future<VideoRouteLookupResult>.error(Exception('Network error'))
              : Future<VideoRouteLookupResult>.value(VideoRouteFound(video));
        });

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.text(l10n.videoDetailLoadError), findsOneWidget);

        await tester.tap(find.text(l10n.videoErrorRetry));
        await tester.pump();
        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
        expect(attempts, equals(2));
      });

      testWidgets('shows the loading state while the retry is in flight', (
        tester,
      ) async {
        final refetch = Completer<VideoRouteLookupResult>();
        var attempts = 0;
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer((_) {
          attempts++;
          return attempts == 1
              ? Future<VideoRouteLookupResult>.error(Exception('Network error'))
              : refetch.future;
        });
        addTearDown(() => refetch.complete(const VideoRouteMissing()));

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.text(l10n.videoDetailLoadError), findsOneWidget);

        await tester.tap(find.text(l10n.videoErrorRetry));
        await tester.pump();

        // The error takeover must give way to the spinner immediately, rather
        // than sitting there unchanged for the length of the refetch.
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.text(l10n.videoDetailLoadError), findsNothing);
      });

      testWidgets(
        'retry surfaces the error again when the relays are unreachable',
        (tester) async {
          // Regression: a retry that deferred to the relay-ready listener left
          // the user on an unbounded spinner with no way back to Retry.
          var attempts = 0;
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer((_) {
            attempts++;
            return Future<VideoRouteLookupResult>.error(
              Exception('Network error'),
            );
          });

          await tester.pumpWidget(buildSubject());
          await tester.pump();

          expect(find.text(l10n.videoErrorRetry), findsOneWidget);

          // The last relay drops while the user sits on the error screen.
          when(() => mockNostrClient.connectedRelayCount).thenReturn(0);

          await tester.tap(find.text(l10n.videoErrorRetry));
          await tester.pump();
          await tester.pump();

          expect(attempts, equals(2));
          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          expect(find.text(l10n.videoDetailLoadError), findsOneWidget);
          expect(find.text(l10n.videoErrorRetry), findsOneWidget);
        },
      );

      testWidgets(
        'shows a lookup error when the replacement client is already ready',
        (tester) async {
          final lookup = Completer<VideoRouteLookupResult>();
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer((_) => lookup.future);
          await tester.pumpWidget(buildSubject());
          final container = ProviderScope.containerOf(
            tester.element(find.byType(VideoDetailScreen)),
          );
          final replacement = createMockNostrService();
          when(() => replacement.isInitialized).thenReturn(true);
          when(() => replacement.connectedRelayCount).thenReturn(1);
          // Recovery disposes the old client and closes its relay stream.
          when(() => mockNostrClient.isInitialized).thenReturn(false);
          when(() => mockNostrClient.connectedRelayCount).thenReturn(0);
          when(() => mockNostrClient.relayStatusStream).thenAnswer(
            (_) => const Stream<Map<String, RelayConnectionStatus>>.empty(),
          );
          container.updateOverrides([
            ...getStandardTestOverrides(
              mockNostrService: replacement,
              mockFollowRepository: mockFollowRepository,
            ),
            videoEventServiceProvider.overrideWithValue(mockVideoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          ]);
          expect(container.read(nostrServiceProvider), same(replacement));
          lookup.completeError(Exception('Old client disposed'));
          await tester.pump();

          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          expect(find.text(l10n.videoErrorRetry), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'stays quiet when the lookup fails after the screen was closed',
        (tester) async {
          // Regression (#9341): the catch read `ref` after the await with no
          // mounted check, so a failure that landed after the user backed out
          // threw a second, uncaught error from an already-unmounted screen.
          final lookup = Completer<VideoRouteLookupResult>();
          when(
            () => mockVideosRepository.lookupVideoForRouteId(any()),
          ).thenAnswer((_) => lookup.future);

          await tester.pumpWidget(buildSubject());
          expect(find.byType(BrandedLoadingIndicator), findsOneWidget);

          await tester.pumpWidget(const SizedBox.shrink());
          expect(find.byType(VideoDetailScreen), findsNothing);

          lookup.completeError(Exception('Network error'));
          await tester.pump();

          expect(tester.takeException(), isNull);
        },
      );
    });

    group('explicit route block filtering', () {
      setUp(stubHostingAllows);

      testWidgets('renders player for author filtered only from feeds', (
        tester,
      ) async {
        final video = createTestVideoEvent(
          id: 'blocked_video_id',
          pubkey: 'blocked_pubkey',
          title: 'Blocked Video',
          videoUrl: 'https://example.com/blocked.mp4',
        );

        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'blocked_video_id',
          ),
        ).thenAnswer((_) async => VideoRouteFound(video));
        when(
          () => mockBlocklistRepository.shouldFilterFromFeeds('blocked_pubkey'),
        ).thenReturn(true);

        await tester.pumpWidget(buildSubject(videoId: 'blocked_video_id'));
        await tester.pump();

        expect(find.text('This account is not available'), findsNothing);
        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      });

      testWidgets('renders player when author has blocked us', (tester) async {
        final video = createTestVideoEvent(
          id: 'blocked_video_id',
          pubkey: 'blocked_pubkey',
          title: 'Blocked Video',
          videoUrl: 'https://example.com/blocked.mp4',
        );

        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'blocked_video_id',
          ),
        ).thenAnswer((_) async => VideoRouteFound(video));
        when(
          () => mockBlocklistRepository.hasBlockedUs('blocked_pubkey'),
        ).thenReturn(true);

        await tester.pumpWidget(buildSubject(videoId: 'blocked_video_id'));
        await tester.pump();

        expect(find.text('This account is not available'), findsNothing);
        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      });

      testWidgets('renders exit button when video is hidden after load', (
        tester,
      ) async {
        final video = createTestVideoEvent(
          id: 'hidden_video_id',
          pubkey: 'hidden_pubkey',
          title: 'Hidden Video',
        );

        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'hidden_video_id',
          ),
        ).thenAnswer((_) async => VideoRouteFound(video));
        when(
          () => mockVideoEventService.shouldHideVideo(video),
        ).thenReturn(true);
        when(
          () => mockBlocklistRepository.canUnblock('hidden_pubkey'),
        ).thenReturn(false);

        await tester.pumpWidget(buildSubject(videoId: 'hidden_video_id'));
        await tester.pump();

        expect(find.text(l10n.videoErrorNotFound), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
          findsOneWidget,
        );
      });

      testWidgets('renders exit button when video was locally deleted', (
        tester,
      ) async {
        final video = createTestVideoEvent(
          id: 'deleted_video_id',
          pubkey: 'deleted_pubkey',
          title: 'Deleted Video',
        );

        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'deleted_video_id',
          ),
        ).thenAnswer((_) async => VideoRouteFound(video));
        when(
          () => mockVideoEventService.isVideoEventKnownDeleted(video),
        ).thenReturn(true);

        await tester.pumpWidget(buildSubject(videoId: 'deleted_video_id'));
        await tester.pump();

        expect(find.text(l10n.videoErrorNotFound), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
          findsOneWidget,
        );
      });

      testWidgets('renders the player once an unblock clears the filter', (
        tester,
      ) async {
        // The hide filters are view-time state, not a lookup result: build()
        // watches the moderation version providers so unblocking the author
        // brings the video back without a refetch. Latching the load-time
        // verdict into the error state would strand the screen on not-found.
        final video = createTestVideoEvent(
          id: 'unblocked_video_id',
          pubkey: 'unblocked_pubkey',
          title: 'Unblocked Video',
        );

        when(
          () => mockVideosRepository.lookupVideoForRouteId(
            'unblocked_video_id',
          ),
        ).thenAnswer((_) async => VideoRouteFound(video));
        when(
          () => mockVideoEventService.shouldHideVideo(video),
        ).thenReturn(true);
        when(
          () => mockBlocklistRepository.canUnblock('unblocked_pubkey'),
        ).thenReturn(false);

        await tester.pumpWidget(buildSubject(videoId: 'unblocked_video_id'));
        await tester.pump();

        expect(find.text(l10n.videoErrorNotFound), findsOneWidget);

        when(
          () => mockVideoEventService.shouldHideVideo(video),
        ).thenReturn(false);
        ProviderScope.containerOf(
          tester.element(find.byType(VideoDetailScreen)),
        ).read(blocklistVersionProvider.notifier).increment();

        await tester.pump();

        expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
        expect(find.text(l10n.videoErrorNotFound), findsNothing);
      });

      testWidgets(
        'shows blocked-author message instead of not-found when viewer '
        'blocked the author',
        (tester) async {
          final authorPubkey = testPubkeyFromSeed(1);
          final video = createTestVideoEvent(
            id: 'viewer_blocked_video_id',
            pubkey: authorPubkey,
            title: 'Blocked Author Video',
          );

          when(
            () => mockVideosRepository.lookupVideoForRouteId(
              'viewer_blocked_video_id',
            ),
          ).thenAnswer((_) async => VideoRouteFound(video));
          when(
            () => mockVideoEventService.shouldHideVideo(video),
          ).thenReturn(true);
          when(
            () => mockBlocklistRepository.canUnblock(authorPubkey),
          ).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(videoId: 'viewer_blocked_video_id'),
          );
          await tester.pump();

          expect(_divineSticker(DivineStickerName.blocked), findsOneWidget);
          expect(find.text(l10n.videoDetailBlockedAuthorTitle), findsOneWidget);
          expect(find.text(l10n.videoDetailBlockedAuthorBody), findsOneWidget);
          expect(
            find.text(l10n.videoDetailBlockedAuthorViewProfile),
            findsOneWidget,
          );
          expect(find.text(l10n.videoErrorNotFound), findsNothing);
          expect(
            find.bySemanticsLabel(l10n.videoDetailCloseSemanticLabel),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'opens the author profile when View profile is tapped on the '
        'blocked-author screen',
        (tester) async {
          final authorPubkey = testPubkeyFromSeed(2);
          final expectedNpub = NostrKeyUtils.encodePubKey(authorPubkey);
          final video = createTestVideoEvent(
            id: 'viewer_blocked_profile_video_id',
            pubkey: authorPubkey,
            title: 'Blocked Author Video',
          );

          when(
            () => mockVideosRepository.lookupVideoForRouteId(
              'viewer_blocked_profile_video_id',
            ),
          ).thenAnswer((_) async => VideoRouteFound(video));
          when(
            () => mockVideoEventService.shouldHideVideo(video),
          ).thenReturn(true);
          when(
            () => mockBlocklistRepository.canUnblock(authorPubkey),
          ).thenReturn(true);

          String? openedNpub;
          final router = GoRouter(
            initialLocation: VideoDetailScreen.pathForId(
              'viewer_blocked_profile_video_id',
            ),
            routes: [
              GoRoute(
                path: VideoDetailScreen.path,
                builder: (_, state) => VideoDetailScreen(
                  videoId: state.pathParameters['id']!,
                  videoFeedBuilder: (_) =>
                      const SizedBox(key: Key('video-feed-placeholder')),
                ),
              ),
              GoRoute(
                path: OtherProfileScreen.pathWithNpub,
                builder: (_, state) {
                  openedNpub = state.pathParameters['npub'];
                  return const Scaffold(body: Text('author profile'));
                },
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            testProviderScope(
              mockNostrService: mockNostrClient,
              mockFollowRepository: mockFollowRepository,
              additionalOverrides: [
                videoEventServiceProvider.overrideWithValue(
                  mockVideoEventService,
                ),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  mockBlocklistRepository,
                ),
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
              ],
              child: MaterialApp.router(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await tester.tap(
            find.text(l10n.videoDetailBlockedAuthorViewProfile),
          );
          await tester.pumpAndSettle();

          expect(find.text('author profile'), findsOneWidget);
          expect(openedNpub, equals(expectedNpub));
        },
      );

      testWidgets(
        'keeps generic video not found message when the author blocked the '
        'viewer',
        (tester) async {
          final authorPubkey = testPubkeyFromSeed(3);
          final video = createTestVideoEvent(
            id: 'blocked_us_video_id',
            pubkey: authorPubkey,
            title: 'Blocked Us Video',
          );

          when(
            () => mockVideosRepository.lookupVideoForRouteId(
              'blocked_us_video_id',
            ),
          ).thenAnswer((_) async => VideoRouteFound(video));
          when(
            () => mockVideoEventService.shouldHideVideo(video),
          ).thenReturn(true);
          when(
            () => mockBlocklistRepository.canUnblock(authorPubkey),
          ).thenReturn(false);
          when(
            () => mockBlocklistRepository.hasBlockedUs(authorPubkey),
          ).thenReturn(true);

          await tester.pumpWidget(buildSubject(videoId: 'blocked_us_video_id'));
          await tester.pump();

          expect(find.text(l10n.videoErrorNotFound), findsOneWidget);
          expect(find.text(l10n.videoDetailNotFoundBody), findsOneWidget);
          expect(find.text(l10n.videoDetailBlockedAuthorTitle), findsNothing);
        },
      );

      testWidgets(
        'keeps generic video not found message when a blocked author video '
        'was locally deleted',
        (tester) async {
          final authorPubkey = testPubkeyFromSeed(4);
          final video = createTestVideoEvent(
            id: 'deleted_blocked_video_id',
            pubkey: authorPubkey,
            title: 'Deleted Blocked Video',
          );

          when(
            () => mockVideosRepository.lookupVideoForRouteId(
              'deleted_blocked_video_id',
            ),
          ).thenAnswer((_) async => VideoRouteFound(video));
          when(
            () => mockVideoEventService.shouldHideVideo(video),
          ).thenReturn(true);
          when(
            () => mockVideoEventService.isVideoEventKnownDeleted(video),
          ).thenReturn(true);
          when(
            () => mockBlocklistRepository.canUnblock(authorPubkey),
          ).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(videoId: 'deleted_blocked_video_id'),
          );
          await tester.pump();

          expect(find.text(l10n.videoErrorNotFound), findsOneWidget);
          expect(find.text(l10n.videoDetailBlockedAuthorTitle), findsNothing);
        },
      );

      testWidgets(
        'switches from blocked-author screen to player after unblocking',
        (tester) async {
          final authorPubkey = testPubkeyFromSeed(5);
          final video = createTestVideoEvent(
            id: 'unblock_author_video_id',
            pubkey: authorPubkey,
            title: 'Unblock Author Video',
          );

          when(
            () => mockVideosRepository.lookupVideoForRouteId(
              'unblock_author_video_id',
            ),
          ).thenAnswer((_) async => VideoRouteFound(video));
          when(
            () => mockVideoEventService.shouldHideVideo(video),
          ).thenReturn(true);
          when(
            () => mockBlocklistRepository.canUnblock(authorPubkey),
          ).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(videoId: 'unblock_author_video_id'),
          );
          await tester.pump();

          expect(find.text(l10n.videoDetailBlockedAuthorTitle), findsOneWidget);

          when(
            () => mockVideoEventService.shouldHideVideo(video),
          ).thenReturn(false);
          when(
            () => mockBlocklistRepository.canUnblock(authorPubkey),
          ).thenReturn(false);
          ProviderScope.containerOf(
            tester.element(find.byType(VideoDetailScreen)),
          ).read(blocklistVersionProvider.notifier).increment();
          await tester.pump();

          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
          expect(find.text(l10n.videoDetailBlockedAuthorTitle), findsNothing);
        },
      );
    });

    group('session-scoped dependency refresh', () {
      setUp(stubHostingAllows);

      testWidgets(
        'rebuilds without refreshing the video event service mid-build',
        (tester) async {
          // Stands in for a session-scoped dependency of the service, such as
          // the likes repository, that is replaced once deferred startup
          // signs in while a notification tap already shows this screen.
          final sessionVersion = NotifierProvider<_SessionVersion, int>(
            _SessionVersion.new,
          );
          final sessionDependency = Provider<Object>((ref) {
            ref.watch(sessionVersion);
            return Object();
          });
          final video = createTestVideoEvent(id: 'session_video_id');
          when(
            () =>
                mockVideosRepository.lookupVideoForRouteId('session_video_id'),
          ).thenAnswer((_) async => VideoRouteFound(video));

          await tester.pumpWidget(
            buildSubject(
              videoId: 'session_video_id',
              videoEventServiceOverride: videoEventServiceProvider.overrideWith(
                (ref) {
                  ref.watch(sessionDependency);
                  return mockVideoEventService;
                },
              ),
            ),
          );
          await tester.pump();
          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );

          final container = ProviderScope.containerOf(
            tester.element(find.byType(VideoDetailScreen)),
          );
          container.read(sessionVersion.notifier).bump();
          await tester.pump();

          // Any watched provider change rebuilds the screen; a stale service
          // would then be rebuilt inside build() and schedule a provider
          // refresh on the ProviderScope while the tree is building.
          container.read(blocklistVersionProvider.notifier).increment();
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('video-feed-placeholder')),
            findsOneWidget,
          );
        },
      );
    });

    group('year in review', () {
      Future<FeedRepository> pumpResolvedVideo(
        WidgetTester tester,
        VideoEvent video,
      ) async {
        when(
          () => mockVideosRepository.lookupVideoForRouteId(any()),
        ).thenAnswer((_) async => VideoRouteFound(video));
        await tester.pumpWidget(
          testMaterialApp(
            mockNostrService: mockNostrClient,
            mockFollowRepository: mockFollowRepository,
            mockAuthService: createMockAuthService(),
            additionalOverrides: [
              videoEventServiceProvider.overrideWithValue(
                _PlayableVideoEventService(),
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                mockBlocklistRepository,
              ),
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            ],
            home: VideoDetailScreen(videoId: video.id),
          ),
        );
        await tester.pump();

        return tester
            .widget<PooledFullscreenVideoFeedScreen>(
              find.byType(PooledFullscreenVideoFeedScreen),
            )
            .feedRepository;
      }

      testWidgets('plays a resolved recap from its own static feed', (
        tester,
      ) async {
        final repository = await pumpResolvedVideo(
          tester,
          createTestVideoEvent(
            id: 'a' * 64,
            eventKind: NIP71VideoKinds.addressableNormalVideo,
            hashtags: const [yearInReviewVideoHashtag],
            duration: 73,
          ),
        );

        expect(repository, isA<StaticFeedRepository>());
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('plays a short video with discovery after it', (
        tester,
      ) async {
        final repository = await pumpResolvedVideo(
          tester,
          createTestVideoEvent(
            id: 'a' * 64,
            eventKind: NIP71VideoKinds.addressableShortVideo,
            hashtags: const [yearInReviewVideoHashtag],
          ),
        );

        expect(repository, isA<SingleVideoFeedRepository>());
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    });
  });
}

/// Shows every video and leaves discovery recommendations unfiltered.
class _PlayableVideoEventService extends VisibleTestVideoEventService {
  @override
  bool isHiddenByHostingPreference(VideoEvent video) => false;

  @override
  List<VideoEvent> filterVideoList(
    List<VideoEvent> videos, {
    bool includeFeedShape = true,
  }) => videos;
}

class _SessionVersion extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}
