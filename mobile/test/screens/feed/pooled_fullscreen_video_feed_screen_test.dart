// ABOUTME: Widget tests for PooledFullscreenVideoFeedScreen
// ABOUTME: Tests native feed rendering and BLoC event dispatching

// Permanent: installs native MethodChannel handlers for the pooled video
// player; keep isolated until those channel handlers are per-test fixtures.
@Tags(['skip_very_good_optimization'])
library;

import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart'
    show DivineVideoPlayerController;
import 'package:feed_repository/feed_repository.dart';
import 'package:feed_tuning_repository/feed_tuning_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/fullscreen_feed/fullscreen_feed_bloc.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/config/adaptive_classics.dart';
import 'package:openvine/config/official_accounts.dart' show kHqPubkeyHex;
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/consumption_analytics/consumption_analytics_tracker.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish_format.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/models/viewer_auth_result.dart';
import 'package:openvine/observability/screen_frame_trace.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/shell_obscured_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/app_shell.dart';
import 'package:openvine/screens/comments/comments_panel_scope.dart';
import 'package:openvine/screens/comments/comments_screen.dart';
import 'package:openvine/screens/feed/dm_reply_context.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/screens/feed/feed_immersive_cubit.dart';
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/dead_media_feed_guard.dart';
import 'package:openvine/services/geo_blocking_service.dart';
import 'package:openvine/services/media_auth_interceptor.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/divine_video_metrics_tracker.dart';
import 'package:openvine/widgets/feed_tuning/feed_tuning_swipe_overlay.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:openvine/widgets/screen_frame_trace_scope.dart';
import 'package:openvine/widgets/video_feed_item/actions/actions.dart';
import 'package:openvine/widgets/video_feed_item/feed_immersive_chrome.dart';
import 'package:openvine/widgets/video_feed_item/feed_videos.dart';
import 'package:openvine/widgets/video_feed_item/fullscreen_sponsor_disclosure.dart';
import 'package:openvine/widgets/video_feed_item/inline_comment_composer_bar.dart';
import 'package:openvine/widgets/video_feed_item/moderated_content_overlay.dart';
import 'package:openvine/widgets/video_feed_item/player_gesture_surface.dart';
import 'package:openvine/widgets/video_feed_item/reel_dm_reply_bar.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/recording_consumption_analytics.dart';
import '../../helpers/stub_video_visibility.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';
import '../../test_data/video_test_data.dart';

class _MockDiscoveryVideosRepository extends Mock implements VideosRepository {}

const _classicsViewer =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

/// A signed-in identity, so Classics has a viewer it could send.
class _KnownViewerSession extends NostrSession {
  @override
  NostrSessionReadiness build() =>
      const NostrSessionReadiness.identityKnown(pubkey: _classicsViewer);
}

class _PrivacyChangingAnalytics extends RecordingConsumptionAnalytics {
  final changes = StreamController<void>.broadcast();

  @override
  Stream<void> get privacyChanges => changes.stream;
}

class _ConsentingPlaybackAnalytics extends RecordingConsumptionAnalytics {
  @override
  bool get initializedAnalyticsConsent => true;
}

class _ConsentingPrivacyAnalytics extends _ConsentingPlaybackAnalytics {
  final changes = StreamController<void>.broadcast();

  @override
  Stream<void> get privacyChanges => changes.stream;
}

final String _rankedViewer = testPubkeyFromSeed(11);
final String _otherViewer = testPubkeyFromSeed(12);

/// A signed-in viewer for ranked playback that a test can switch.
class _SwitchableViewerSession extends NostrSession {
  @override
  NostrSessionReadiness build() =>
      NostrSessionReadiness.identityKnown(pubkey: _rankedViewer);

  void switchTo(String pubkey) =>
      state = NostrSessionReadiness.identityKnown(pubkey: pubkey);
}

class _SignedOutSession extends NostrSession {
  @override
  NostrSessionReadiness build() => const NostrSessionReadiness.signedOut();
}

/// Holds the analytics service so a test can replace it, as Nostr-ready does.
class _AnalyticsHolder extends Notifier<AnalyticsService> {
  _AnalyticsHolder(this.initial);

  final AnalyticsService initial;

  @override
  AnalyticsService build() => initial;

  void replace(AnalyticsService next) => state = next;
}

final _analyticsHolderProvider =
    NotifierProvider<_AnalyticsHolder, AnalyticsService>(
      () => throw UnimplementedError('Override with the test analytics'),
    );

/// Answers the country hint when the test says so.
class _GeoHint extends Fake implements GeoBlockingService {
  final answer = Completer<GeoBlockResponse>();

  @override
  Future<GeoBlockResponse> getGeoInfo() => answer.future;

  void complete() => answer.complete(
    GeoBlockResponse(blocked: false, country: '', region: '', city: ''),
  );
}

/// Stands in for the Keycast eligibility answer behind the account gate.
class _Eligibility extends Notifier<bool> {
  _Eligibility({required this.initial});

  final bool initial;

  @override
  bool build() => initial;

  void setEligible(bool value) => state = value;
}

final _eligibilityProvider = NotifierProvider<_Eligibility, bool>(
  () => _Eligibility(initial: true),
);

class MockFullscreenFeedBloc
    extends MockBloc<FullscreenFeedEvent, FullscreenFeedState>
    implements FullscreenFeedBloc {}

class _MockBackgroundPublishBloc
    extends MockBloc<BackgroundPublishEvent, BackgroundPublishState>
    implements BackgroundPublishBloc {}

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

class MockMediaAuthInterceptor extends Mock implements MediaAuthInterceptor {}

class _MockDeadMediaFeedGuard extends Mock implements DeadMediaFeedGuard {}

class _MockBrokenVideoTracker extends Mock implements BrokenVideoTracker {}

/// Captures what [FullscreenFeedBloc] routes through [Bloc.onError] so a test
/// can assert that work finishing after the feed closed reports nothing.
/// Scoped to the feed bloc: the per-item interaction blocs also report their
/// unstubbed count lookups here, and those are not under test.
class _FeedBlocErrorObserver extends BlocObserver {
  final List<Object> errors = <Object>[];

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    if (bloc is FullscreenFeedBloc) errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

class _FakeBuildContext extends Fake implements BuildContext {}

class _NativePlayerHarness {
  _NativePlayerHarness(this.tester);

  final WidgetTester tester;
  final setClipsArguments = <Map<Object?, Object?>>[];
  final playedPlayers = <int>[];
  final pausedPlayers = <int>[];
  final _installedPlayerIds = <int>{};

  static const _globalChannel = MethodChannel('divine_video_player');
  static const _codec = StandardMethodCodec();

  void install({Iterable<int> playerIds = const <int>[0, 1, 2, 3]}) {
    DivineVideoPlayerController.resetIdCounterForTesting();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      (call) async {
        if (call.method == 'create') return <Object?, Object?>{};
        return null;
      },
    );

    for (final playerId in playerIds) {
      _installedPlayerIds.add(playerId);
      final playerChannel = MethodChannel(
        'divine_video_player/player_$playerId',
      );
      final eventChannelName = 'divine_video_player/player_$playerId/events';

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        playerChannel,
        (call) async {
          if (call.method == 'play') playedPlayers.add(playerId);
          if (call.method == 'pause') pausedPlayers.add(playerId);
          if (call.method == 'setClips') {
            setClipsArguments.add(
              (call.arguments as Map).cast<Object?, Object?>(),
            );
          }
          return null;
        },
      );

      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        eventChannelName,
        (message) async {
          final call = _codec.decodeMethodCall(message);
          if (call.method == 'listen') {
            scheduleMicrotask(() async {
              await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
                eventChannelName,
                _codec.encodeSuccessEnvelope(const <Object?, Object?>{
                  'status': 'ready',
                  'videoWidth': 1280,
                  'videoHeight': 720,
                  'isFirstFrameRendered': true,
                }),
                (_) {},
              );
            });
          }
          return _codec.encodeSuccessEnvelope(null);
        },
      );
    }
  }

  Future<void> sendEvent(int playerId, Map<Object?, Object?> event) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'divine_video_player/player_$playerId/events',
      _codec.encodeSuccessEnvelope(event),
      (_) {},
    );
  }

  Future<void> dispose() async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      null,
    );
    for (final playerId in _installedPlayerIds) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel('divine_video_player/player_$playerId'),
        null,
      );
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'divine_video_player/player_$playerId/events',
        null,
      );
    }
    _installedPlayerIds.clear();
  }
}

// Full 64-character test IDs.
const testVideoId1 =
    'a1b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234';
const testVideoId2 =
    'b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1';
const testVideoId3 =
    'c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1b2';
const testPubkey =
    'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3';
const otherPubkey =
    'e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3d4';

class _PopCountingObserver extends NavigatorObserver {
  _PopCountingObserver({required this.onPop});

  final VoidCallback onPop;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    onPop();
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(const ClassicRecommendationsRequest(seed: 'test'));
  });
  group('PooledFullscreenVideoFeedScreen', () {
    group('fullscreen video media alignment', () {
      test('centers contained 1 x 1 / landscape videos in the viewport', () {
        expect(
          fullscreenVideoMediaAlignment(isPortrait: false),
          Alignment.center,
        );
      });

      test('keeps portrait videos centered while they cover the viewport', () {
        expect(
          fullscreenVideoMediaAlignment(isPortrait: true),
          Alignment.center,
        );
      });
    });

    late MockFullscreenFeedBloc mockBloc;
    late MockProfileRepository mockProfileRepository;
    late MockNip05VerificationService mockNip05VerificationService;
    late StreamController<FullscreenFeedState> stateController;
    late _MockVideoVolumeCubit videoVolumeCubit;

    setUpAll(() {
      InfiniteVideoFeed.debugIsSupportedOverride = true;

      registerFallbackValue(const FullscreenFeedStarted());
      registerFallbackValue(const FullscreenFeedIndexChanged(0));
      registerFallbackValue(const FullscreenFeedLoadMoreRequested());
      registerFallbackValue(const FullscreenFeedVideoCacheStarted(index: 0));
      registerFallbackValue(const FullscreenFeedVideoUnavailable('fallback'));
      registerFallbackValue(const FullscreenFeedVideoRemoved('fallback'));
      registerFallbackValue(const FullscreenFeedBlocklistChanged());
      registerFallbackValue(const FullscreenFeedSkipAcknowledged());
      registerFallbackValue(Duration.zero);
      registerFallbackValue(_FakeBuildContext());
      registerFallbackValue(<String, String>{});
      registerFallbackValue(createTestVideoEvent(id: 'fallback_video'));
    });

    setUp(() {
      mockBloc = MockFullscreenFeedBloc();
      mockProfileRepository = createMockProfileRepository();
      mockNip05VerificationService = createMockNip05VerificationService();
      stateController = StreamController<FullscreenFeedState>.broadcast();
      videoVolumeCubit = _MockVideoVolumeCubit();
      when(() => videoVolumeCubit.state).thenReturn(const VideoVolumeState());
      when(() => mockBloc.stream).thenAnswer((_) => stateController.stream);
    });

    tearDown(() async {
      await stateController.close();
    });

    tearDownAll(() {
      InfiniteVideoFeed.debugIsSupportedOverride = null;
    });

    List<VideoEvent> createTestVideos({
      int count = 3,
      String host = 'example.com',
    }) {
      return [
        createTestVideoEvent(
          id: testVideoId1,
          pubkey: testPubkey,
          videoUrl: 'https://$host/video1.mp4',
        ),
        if (count > 1)
          createTestVideoEvent(
            id: testVideoId2,
            pubkey: testPubkey,
            videoUrl: 'https://$host/video2.mp4',
          ),
        if (count > 2)
          createTestVideoEvent(
            id: testVideoId3,
            pubkey: testPubkey,
            videoUrl: 'https://$host/video3.mp4',
          ),
      ];
    }

    Widget buildContent({
      String? contextTitle,
      String? sponsorName,
      ViewTrafficSource trafficSource = ViewTrafficSource.unknown,
      String? sourceDetail,
      bool autoOpenComments = false,
      DmReplyContext? dmReplyContext,
      String? initialVideoKey,
      bool loadMoreOnEndSwipe = false,
      bool fromMessage = false,
      VoidCallback? onBack,
      FullscreenFeedBottomBarBuilder? bottomBarBuilder,
      bool replaceInPlaceOnAdvance = false,
      bool autoAdvance = false,
    }) {
      return MultiBlocProvider(
        providers: [
          BlocProvider<FullscreenFeedBloc>.value(value: mockBloc),
          BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
          BlocProvider<VideoPlaybackStatusCubit>(
            create: (_) => VideoPlaybackStatusCubit(),
          ),
        ],
        child: FullscreenFeedContent(
          contextTitle: contextTitle,
          sponsorName: sponsorName,
          trafficSource: trafficSource,
          sourceDetail: sourceDetail,
          autoOpenComments: autoOpenComments,
          dmReplyContext: dmReplyContext,
          initialVideoKey: initialVideoKey,
          loadMoreOnEndSwipe: loadMoreOnEndSwipe,
          fromMessage: fromMessage,
          onBack: onBack,
          bottomBarBuilder: bottomBarBuilder,
          replaceInPlaceOnAdvance: replaceInPlaceOnAdvance,
          autoAdvance: autoAdvance,
        ),
      );
    }

    Widget buildSubject({
      FullscreenFeedState? state,
      List<Override>? additionalOverrides,
      MockAuthService? mockAuthService,
      MediaCacheManager? mockMediaCacheManager,
      MockNostrClient? mockNostrService,
      String? contextTitle,
      String? sponsorName,
      MediaQueryData? mediaQueryData,
      TargetPlatform? scrollPlatform,
      ViewTrafficSource trafficSource = ViewTrafficSource.unknown,
      String? sourceDetail,
      bool autoOpenComments = false,
      DmReplyContext? dmReplyContext,
      String? initialVideoKey,
      bool loadMoreOnEndSwipe = false,
      bool fromMessage = false,
      VoidCallback? onBack,
      Widget Function(Widget)? wrapContent,
      FullscreenFeedBottomBarBuilder? bottomBarBuilder,
      bool replaceInPlaceOnAdvance = false,
      bool autoAdvance = false,
    }) {
      final effectiveState = state ?? FullscreenFeedState();
      when(() => mockBloc.state).thenReturn(effectiveState);

      final content = buildContent(
        contextTitle: contextTitle,
        sponsorName: sponsorName,
        trafficSource: trafficSource,
        sourceDetail: sourceDetail,
        autoOpenComments: autoOpenComments,
        dmReplyContext: dmReplyContext,
        initialVideoKey: initialVideoKey,
        loadMoreOnEndSwipe: loadMoreOnEndSwipe,
        fromMessage: fromMessage,
        onBack: onBack,
        bottomBarBuilder: bottomBarBuilder,
        replaceInPlaceOnAdvance: replaceInPlaceOnAdvance,
        autoAdvance: autoAdvance,
      );
      Widget subject = content;
      if (scrollPlatform != null) {
        subject = Theme(
          data: VineTheme.theme.copyWith(platform: scrollPlatform),
          child: subject,
        );
      }
      if (mediaQueryData != null) {
        subject = MediaQuery(data: mediaQueryData, child: subject);
      }
      return testMaterialApp(
        additionalOverrides: additionalOverrides,
        mockAuthService: mockAuthService,
        mockMediaCacheManager: mockMediaCacheManager,
        mockNostrService: mockNostrService,
        mockProfileRepository: mockProfileRepository,
        mockNip05VerificationService: mockNip05VerificationService,
        home: wrapContent?.call(subject) ?? subject,
      );
    }

    InfiniteVideoFeed nativeFeed(WidgetTester tester) {
      return tester.widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed));
    }

    group('playback visibility', () {
      Future<_NativePlayerHarness> pumpPlayingFeed(
        WidgetTester tester, {
        Widget Function(Widget)? wrapContent,
      }) async {
        final player = _NativePlayerHarness(tester)
          ..install(playerIds: List.generate(10, (index) => index));
        addTearDown(player.dispose);
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(),
              currentIndex: 1,
            ),
            wrapContent: wrapContent,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(nativeFeed(tester).isActive, isTrue);
        expect(player.playedPlayers, isNotEmpty);
        return player;
      }

      ProviderContainer providers(WidgetTester tester) =>
          ProviderScope.containerOf(
            tester.element(find.byType(FullscreenFeedContent)),
          );

      Set<int> liveIndices(WidgetTester tester, {Finder? feed}) => tester
          .state<InfiniteVideoFeedState>(
            feed ?? find.byType(InfiniteVideoFeed),
          )
          .debugLiveControllerIndices;

      Future<void> removeFeed(WidgetTester tester) async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }

      for (final (index, tab) in [(1, 'Explore'), (3, 'Profile')]) {
        testWidgets('pauses and releases neighbours on leaving the $tab tab', (
          tester,
        ) async {
          final selected = ValueNotifier(index);
          addTearDown(selected.dispose);
          final player = await pumpPlayingFeed(
            tester,
            wrapContent: (feed) => ValueListenableBuilder(
              valueListenable: selected,
              builder: (_, currentIndex, child) => AppShellBranchContainer(
                currentIndex: currentIndex,
                children: [
                  for (var branch = 0; branch < 4; branch++)
                    if (branch == index) child! else const SizedBox.expand(),
                ],
              ),
              child: feed,
            ),
          );
          final current = player.playedPlayers.last;
          expect(liveIndices(tester), {0, 1, 2});
          player.pausedPlayers.clear();

          selected.value = 2;
          await tester.pump();
          await tester.pump();
          expect(nativeFeed(tester).isActive, isFalse);
          expect(player.pausedPlayers, contains(current));
          expect(liveIndices(tester), {1});

          player.playedPlayers.clear();
          selected.value = index;
          await tester.pump();
          await tester.pump();
          expect(nativeFeed(tester).isActive, isTrue);
          expect(player.playedPlayers, contains(current));
          expect(liveIndices(tester), {0, 1, 2});
          await removeFeed(tester);
        });
      }

      testWidgets('pauses a branch feed when a root page covers its shell', (
        tester,
      ) async {
        await pumpPlayingFeed(
          tester,
          wrapContent: (feed) => AppShellBranchContainer(
            currentIndex: 0,
            children: [
              Navigator(
                pages: [MaterialPage<void>(child: feed)],
                onDidRemovePage: (_) {},
              ),
            ],
          ),
        );
        final obscured = providers(tester).read(shellObscuredProvider.notifier);
        final nestedContext = tester.element(
          find.byType(FullscreenFeedContent),
        );
        final root = Navigator.of(nestedContext, rootNavigator: true);
        expect(ModalRoute.isCurrentOf(nestedContext), isTrue);

        root.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Covering page')),
          ),
        );
        obscured.setObscured(obscured: true);
        await tester.pump();

        expect(ModalRoute.isCurrentOf(nestedContext), isTrue);
        expect(nativeFeed(tester).isActive, isFalse);
        expect(nativeFeed(tester).releaseNeighboursWhenInactive, isTrue);

        root.pop();
        obscured.setObscured(obscured: false);
        await tester.pump();
        expect(nativeFeed(tester).isActive, isTrue);
        await removeFeed(tester);
      });

      testWidgets('releases a covered root feed and plays its destination', (
        tester,
      ) async {
        final player = await pumpPlayingFeed(tester);
        final current = player.playedPlayers.last;
        final overlay = providers(
          tester,
        ).read(overlayVisibilityProvider.notifier);
        final owner = Object();
        final source = tester.element(find.byType(FullscreenFeedContent));
        final navigator = Navigator.of(source);
        final underlying = find.byType(InfiniteVideoFeed, skipOffstage: false);

        // Stands in for pushWithVideoPause, which holds a page token until
        // the pop; the feed it opened must still play.
        overlay.setPageOpenForOwner(owner, isOpen: true);
        player.playedPlayers.clear();
        navigator.push<void>(
          MaterialPageRoute(builder: (_) => buildContent()),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();

        expect(underlying, findsNWidgets(2));
        expect(
          tester.widget<InfiniteVideoFeed>(underlying.first).isActive,
          isFalse,
        );
        final destination = underlying.last;
        expect(tester.widget<InfiniteVideoFeed>(destination).isActive, isTrue);
        expect(liveIndices(tester, feed: underlying.first), {1});
        expect(liveIndices(tester, feed: destination), {0, 1, 2});
        expect(player.playedPlayers, isNotEmpty);
        expect(player.playedPlayers, isNot(contains(current)));

        navigator.pop();
        overlay.setPageOpenForOwner(owner, isOpen: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        expect(
          tester.widget<InfiniteVideoFeed>(underlying.first).isActive,
          isTrue,
        );
        await removeFeed(tester);
      });

      testWidgets('releases neighbours behind a page stacked above a sheet', (
        tester,
      ) async {
        await pumpPlayingFeed(tester);
        final context = tester.element(find.byType(FullscreenFeedContent));
        final root = Navigator.of(context, rootNavigator: true);
        unawaited(
          context.showVideoPausingVineBottomSheet<void>(
            title: const Text('Overlay'),
            body: const SizedBox(height: 24),
          ),
        );
        await tester.pump();
        expect(nativeFeed(tester).isActive, isFalse);
        expect(liveIndices(tester), {0, 1, 2});

        root.push<void>(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) =>
                const Scaffold(body: Text('Covering page')),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        );
        await tester.pump();
        await tester.pump();

        final coveredFeed = find.byType(InfiniteVideoFeed, skipOffstage: false);
        expect(liveIndices(tester, feed: coveredFeed), {1});

        root.pop();
        await tester.pump();
        await tester.pump();
        expect(nativeFeed(tester).isActive, isFalse);
        expect(liveIndices(tester), {0, 1, 2});

        root.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        expect(nativeFeed(tester).isActive, isTrue);
        await removeFeed(tester);
      });

      testWidgets(
        'pauses for a sheet, then releases neighbours in background',
        (
          tester,
        ) async {
          final player = await pumpPlayingFeed(tester);
          final current = player.playedPlayers.last;
          final container = providers(tester);
          final context = tester.element(find.byType(FullscreenFeedContent));
          player.pausedPlayers.clear();

          unawaited(
            context.showVideoPausingVineBottomSheet<void>(
              title: const Text('Overlay'),
              body: const SizedBox(height: 24),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(nativeFeed(tester).isActive, isFalse);
          expect(player.pausedPlayers, contains(current));
          expect(liveIndices(tester), {0, 1, 2});

          container.read(appForegroundProvider.notifier).setForeground(false);
          await tester.pump();
          await tester.pump();
          expect(nativeFeed(tester).isActive, isFalse);
          expect(liveIndices(tester), {1});

          container.read(appForegroundProvider.notifier).setForeground(true);
          await tester.pump();
          expect(nativeFeed(tester).isActive, isFalse);
          await tester.pump();
          expect(liveIndices(tester), {0, 1, 2});

          player.playedPlayers.clear();
          Navigator.of(context, rootNavigator: true).pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump();
          expect(nativeFeed(tester).isActive, isTrue);
          expect(player.playedPlayers, contains(current));
          await removeFeed(tester);
        },
      );

      testWidgets(
        'keeps a root feed warm under a sheet while a page token is held',
        (tester) async {
          await pumpPlayingFeed(tester);
          final overlay = providers(
            tester,
          ).read(overlayVisibilityProvider.notifier);
          final owner = Object();
          final context = tester.element(find.byType(FullscreenFeedContent));

          // The pause-aware push that opened this root feed keeps its page
          // token for the feed's whole lifetime.
          overlay.setPageOpenForOwner(owner, isOpen: true);
          await tester.pump();
          expect(nativeFeed(tester).isActive, isTrue);

          unawaited(
            context.showVideoPausingVineBottomSheet<void>(
              title: const Text('Overlay'),
              body: const SizedBox(height: 24),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(nativeFeed(tester).isActive, isFalse);
          expect(liveIndices(tester), {0, 1, 2});

          Navigator.of(context, rootNavigator: true).pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump();
          expect(nativeFeed(tester).isActive, isTrue);
          expect(liveIndices(tester), {0, 1, 2});

          overlay.setPageOpenForOwner(owner, isOpen: false);
          await removeFeed(tester);
        },
      );

      testWidgets('pauses a branch feed while a page token is held', (
        tester,
      ) async {
        final player = await pumpPlayingFeed(
          tester,
          wrapContent: (feed) => AppShellBranchContainer(
            currentIndex: 0,
            children: [
              Navigator(
                pages: [MaterialPage<void>(child: feed)],
                onDidRemovePage: (_) {},
              ),
            ],
          ),
        );
        final current = player.playedPlayers.last;
        final overlay = providers(
          tester,
        ).read(overlayVisibilityProvider.notifier);
        final owner = Object();
        player.pausedPlayers.clear();

        // The shell is not obscured yet: AppShell writes that flag only
        // after the frame, so the page token is what pauses the feed.
        overlay.setPageOpenForOwner(owner, isOpen: true);
        await tester.pump();
        await tester.pump();
        expect(nativeFeed(tester).isActive, isFalse);
        expect(player.pausedPlayers, contains(current));
        expect(liveIndices(tester), {1});

        player.playedPlayers.clear();
        overlay.setPageOpenForOwner(owner, isOpen: false);
        await tester.pump();
        await tester.pump();
        expect(nativeFeed(tester).isActive, isTrue);
        expect(player.playedPlayers, contains(current));
        expect(liveIndices(tester), {0, 1, 2});
        await removeFeed(tester);
      });

      testWidgets('releases neighbours under a sheet that is not pause-aware', (
        tester,
      ) async {
        final player = await pumpPlayingFeed(tester);
        final current = player.playedPlayers.last;
        final context = tester.element(find.byType(FullscreenFeedContent));
        player.pausedPlayers.clear();

        // A plain sheet takes no overlay owner, so it covers the root feed's
        // route like any other route.
        unawaited(
          showModalBottomSheet<void>(
            context: context,
            builder: (_) => const SizedBox(height: 24),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(nativeFeed(tester).isActive, isFalse);
        expect(player.pausedPlayers, contains(current));
        expect(liveIndices(tester), {1});

        player.playedPlayers.clear();
        Navigator.of(context).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        expect(nativeFeed(tester).isActive, isTrue);
        expect(player.playedPlayers, contains(current));
        expect(liveIndices(tester), {0, 1, 2});
        await removeFeed(tester);
      });

      testWidgets('releases neighbours of a visible feed in background', (
        tester,
      ) async {
        final player = await pumpPlayingFeed(tester);
        final current = player.playedPlayers.last;
        final foreground = providers(
          tester,
        ).read(appForegroundProvider.notifier);
        player.pausedPlayers.clear();

        foreground.setForeground(false);
        await tester.pump();
        await tester.pump();
        expect(player.pausedPlayers, contains(current));
        expect(liveIndices(tester), {1});

        player.playedPlayers.clear();
        foreground.setForeground(true);
        await tester.pump();
        await tester.pump();
        expect(player.playedPlayers, contains(current));
        expect(liveIndices(tester), {0, 1, 2});
        await removeFeed(tester);
      });
    });

    DmReplyContext sharedReelDmContext() => DmReplyContext(
      conversationId: 'conversation',
      participantPubkeys: const [testPubkey],
      isGroup: false,
      sharedReelMessageId: 'd' * 64,
      messageAuthorPubkey: testPubkey,
      hintName: 'Friend',
      isOwnMessage: false,
    );

    testWidgets(
      'the original shared DM reel keeps the private reply bar',
      (tester) async {
        final videos = createTestVideos();
        final auth = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: testPubkey,
        );
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
            mockAuthService: auth,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
            ],
            dmReplyContext: sharedReelDmContext(),
            initialVideoKey: videos.first.feedDedupKey,
          ),
        );
        await tester.pump();
        expect(find.byType(ReelDmReplyBarHost), findsOneWidget);
        expect(find.byType(InlineCommentComposerBar), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'discovery videos do not reply to the original shared DM reel',
      (tester) async {
        final videos = createTestVideos();
        final auth = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: testPubkey,
        );
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
              currentIndex: 1,
            ),
            mockAuthService: auth,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
            ],
            dmReplyContext: sharedReelDmContext(),
            initialVideoKey: videos.first.feedDedupKey,
          ),
        );
        await tester.pump();
        expect(find.byType(ReelDmReplyBarHost), findsNothing);
        expect(find.byType(InlineCommentComposerBar), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets(
        'another end swipe retries an anchor-only discovery feed on $platform',
        (
          tester,
        ) async {
          final videos = createTestVideos(count: 1);
          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
                canLoadMore: true,
              ),
              loadMoreOnEndSwipe: true,
              scrollPlatform: platform,
            ),
          );
          await tester.pump();
          await tester.drag(
            find.byType(InfiniteVideoFeed),
            const Offset(0, -160),
          );
          await tester.pump();
          verify(() => mockBloc.add(const FullscreenFeedLoadMoreRequested()))
              .called(1);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }

    for (final useWheel in [false, true]) {
      final input = useWheel ? 'mouse wheel' : 'Next action';
      testWidgets('the $input retries an anchor-only discovery feed', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(count: 1),
              canLoadMore: true,
            ),
            loadMoreOnEndSwipe: true,
          ),
        );
        await tester.pump();

        final feed = find.byType(InfiniteVideoFeed);
        if (useWheel) {
          final pointer = TestPointer(1, PointerDeviceKind.mouse)
            ..hover(tester.getCenter(feed));
          await tester.sendEventToBinding(pointer.scroll(const Offset(0, 80)));
        } else {
          await tester.state<InfiniteVideoFeedState>(feed).nextPage();
        }
        await tester.pump();

        verify(() => mockBloc.add(const FullscreenFeedLoadMoreRequested()))
            .called(1);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    }

    for (final source in const <ViewSource>[
      HashtagViewSource('funny'),
      CategoryViewSource('animals'),
    ]) {
      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        testWidgets(
          'an end swipe on the last ${source.runtimeType} video loads the next '
          'page on $platform',
          (tester) async {
            final videos = createTestVideos(count: 2);
            var loadMoreCalls = 0;
            final repository = _MockDiscoveryVideosRepository();
            stubVideoVisibility(repository);
            await tester.pumpWidget(
              BlocProvider<VideoVolumeCubit>.value(
                value: videoVolumeCubit,
                child: testMaterialApp(
                  mockProfileRepository: mockProfileRepository,
                  mockNip05VerificationService: mockNip05VerificationService,
                  additionalOverrides: [
                    pendingActionServiceProvider.overrideWithValue(null),
                    videosRepositoryProvider.overrideWithValue(repository),
                  ],
                  home: Theme(
                    data: VineTheme.theme.copyWith(platform: platform),
                    child: PooledFullscreenVideoFeedScreen(
                      source: source,
                      // Sources that never complete, like the hashtag/category
                      // blocs': a finished source stream ends the reel's
                      // pagination.
                      feedRepository: StreamFeedRepository(
                        videos: Stream.multi((stream) => stream.add(videos)),
                        hasMore: Stream.multi((stream) => stream.add(true)),
                        onLoadMore: () async => loadMoreCalls++,
                      ),
                      initialIndex: 1,
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();
            await tester.pump();
            final bloc = tester
                .element(find.byType(FullscreenFeedContent))
                .read<FullscreenFeedBloc>();
            expect(bloc.state.currentVideo, videos.last);
            expect(loadMoreCalls, isZero);

            await tester.drag(
              find.byType(InfiniteVideoFeed),
              const Offset(0, -160),
            );
            await tester.pump();

            expect(loadMoreCalls, 1);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      }
    }

    group('permalink playback', () {
      Future<void> pumpSingleVideo(
        WidgetTester tester, {
        required VideoEvent video,
        required bool staticFeed,
      }) async {
        final repository = _MockDiscoveryVideosRepository();
        stubVideoVisibility(repository);
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              additionalOverrides: [
                pendingActionServiceProvider.overrideWithValue(null),
                videosRepositoryProvider.overrideWithValue(repository),
              ],
              home: PooledFullscreenVideoFeedScreen(
                source: SingleVideoViewSource(video),
                feedRepository: staticFeed
                    ? StaticFeedRepository()
                    : StreamFeedRepository(videos: Stream.value([video])),
                initialIndex: 0,
              ),
            ),
          ),
        );
        await tester.pump();
      }

      for (final isolated in [true, false]) {
        testWidgets(
          isolated
              ? 'sends the full HQ film to the native player on its own'
              : 'keeps the native clip end for an HQ film in a scrolling feed',
          (tester) async {
            final player = _NativePlayerHarness(tester)..install();
            addTearDown(player.dispose);
            final video = createTestVideoEvent(
              pubkey: kHqPubkeyHex,
              eventKind: NIP71VideoKinds.addressableShortVideo,
              duration: 136,
            );
            await pumpSingleVideo(tester, video: video, staticFeed: isolated);
            await tester.pump();
            final end = isolated
                ? null
                : AppConstants.maxFeedPlaybackDuration.inMilliseconds;
            expect(
              player.setClipsArguments,
              contains(
                containsPair(
                  'clips',
                  contains(
                    allOf(
                      containsPair('uri', video.videoUrl),
                      containsPair('endMs', end),
                    ),
                  ),
                ),
              ),
            );
            expect(
              tester
                  .widget<FullscreenFeedContent>(
                    find.byType(FullscreenFeedContent),
                  )
                  .loadMoreOnEndSwipe,
              !isolated,
            );
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      }

      const recapTag = [yearInReviewVideoHashtag];
      const feedCap = AppConstants.maxFeedPlaybackDuration;
      for (final (label, kind, hashtags, staticFeed, cap, loadsMore)
          in const <(String, int, List<String>, bool, Duration, bool)>[
            (
              'a recap permalink',
              NIP71VideoKinds.addressableNormalVideo,
              recapTag,
              true,
              yearInReviewMaxPlaybackDuration,
              false,
            ),
            (
              'a recap in a paginated feed',
              NIP71VideoKinds.addressableNormalVideo,
              recapTag,
              false,
              feedCap,
              true,
            ),
            (
              'an untagged normal video',
              NIP71VideoKinds.addressableNormalVideo,
              <String>[],
              true,
              feedCap,
              true,
            ),
            (
              'a tagged short video',
              NIP71VideoKinds.addressableShortVideo,
              recapTag,
              true,
              feedCap,
              true,
            ),
          ]) {
        final video = createTestVideoEvent(
          eventKind: kind,
          hashtags: hashtags,
          duration: 73,
        );

        testWidgets(
          'caps $label at ${cap.inSeconds} seconds',
          (tester) async {
            await pumpSingleVideo(tester, video: video, staticFeed: staticFeed);

            expect(nativeFeed(tester).maxPlaybackDuration, cap);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );

        testWidgets(
          '${loadsMore ? 'loads' : 'does not load'} more after $label on an '
          'end swipe',
          (tester) async {
            await pumpSingleVideo(tester, video: video, staticFeed: staticFeed);

            expect(
              tester
                  .widget<FullscreenFeedContent>(
                    find.byType(FullscreenFeedContent),
                  )
                  .loadMoreOnEndSwipe,
              loadsMore,
            );
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      }
    });

    testWidgets('traces its frames as the fullscreen feed', (tester) async {
      final repository = _MockDiscoveryVideosRepository();
      stubVideoVisibility(repository);
      await tester.pumpWidget(
        BlocProvider<VideoVolumeCubit>.value(
          value: videoVolumeCubit,
          child: testMaterialApp(
            mockProfileRepository: mockProfileRepository,
            mockNip05VerificationService: mockNip05VerificationService,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
              videosRepositoryProvider.overrideWithValue(repository),
            ],
            home: PooledFullscreenVideoFeedScreen(
              source: SingleVideoViewSource(createTestVideos(count: 1).single),
              feedRepository: StaticFeedRepository(),
              initialIndex: 0,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester
            .widget<ScreenFrameTraceScope>(find.byType(ScreenFrameTraceScope))
            .screen,
        TracedScreen.fullscreenFeed,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    for (final removeIndex in [null, 0, 1]) {
      testWidgets(
        switch (removeIndex) {
          0 => 'Popular playback preserves the next clip after active removal',
          1 =>
            'Popular playback preserves the next clip after a direct removal',
          _ => 'Popular playback uses recommendation order within the selected grid',
        },
        (tester) async {
          final nativePlayer = _NativePlayerHarness(tester)..install();
          addTearDown(nativePlayer.dispose);
          final analytics = _ConsentingPlaybackAnalytics();
          addTearDown(analytics.dispose);
          final grid = [
            ...createTestVideos(),
            createTestVideoEvent(
              id: 'd' * 64,
              pubkey: testPubkey,
              videoUrl: 'https://example.com/video4.mp4',
            ),
            createTestVideoEvent(
              id: '9' * 64,
              pubkey: testPubkey,
              videoUrl: 'https://example.com/video5.mp4',
            ),
          ];
          final hidden = createTestVideoEvent(
            id: 'f' * 64,
            pubkey: testPubkey,
            videoUrl: 'https://example.com/hidden.mp4',
          );
          final unrelated = createTestVideoEvent(
            id: 'e' * 64,
            pubkey: testPubkey,
            videoUrl: 'https://example.com/unrelated.mp4',
          );
          final recommendation = Completer<HomeFeedResult>();
          final repository = _MockDiscoveryVideosRepository();
          stubVideoVisibility(
            repository,
            visibilityPolicy: VideoVisibilityPolicy(
              isSourceHidden: (video) => video == hidden,
            ),
          );
          Future<HomeFeedResult> discovery() =>
              repository.getVideoDiscoveryPage(
                userPubkey: _rankedViewer,
                limit: 50,
                seedVideoId: grid.first.id,
                preferredLanguages: any(named: 'preferredLanguages'),
                viewerCountry: any(named: 'viewerCountry'),
              );
          when(discovery).thenAnswer((_) => recommendation.future);
          final mediaCache = createMockMediaCacheManager();
          when(
            () => mediaCache.cacheFileCancellable(
              any(),
              key: any(named: 'key'),
              authHeaders: any(named: 'authHeaders'),
            ),
          ).thenAnswer(
            (_) => CancellableCacheOperation.fromStream(const Stream.empty()),
          );
          await tester.pumpWidget(
            BlocProvider<VideoVolumeCubit>.value(
              value: videoVolumeCubit,
              child: testMaterialApp(
                mockProfileRepository: mockProfileRepository,
                mockNip05VerificationService: mockNip05VerificationService,
                mockMediaCacheManager: mediaCache,
                additionalOverrides: [
                  confirmedNotProtectedMinorProvider.overrideWithValue(true),
                  nostrSessionProvider.overrideWith(
                    _SwitchableViewerSession.new,
                  ),
                  analyticsServiceProvider.overrideWithValue(analytics),
                  geoBlockingServiceProvider.overrideWithValue(
                    _GeoHint()..complete(),
                  ),
                  pendingActionServiceProvider.overrideWithValue(null),
                  videosRepositoryProvider.overrideWithValue(repository),
                ],
                home: PooledFullscreenVideoFeedScreen(
                  source: const PopularViewSource(),
                  feedRepository: StreamFeedRepository(
                    videos: Stream.value([grid.first, hidden, ...grid.skip(1)]),
                  ),
                  initialIndex: 0,
                  initialVideoId: grid.first.id,
                  trafficSource: ViewTrafficSource.discoveryPopular,
                ),
              ),
            ),
          );
          await tester.pump();
          expect(nativeFeed(tester).videos, grid);
          final bloc = tester
              .element(find.byType(FullscreenFeedContent))
              .read<FullscreenFeedBloc>();
          final playable = [...grid];
          if (removeIndex != null) {
            final removed = playable.removeAt(removeIndex);
            bloc.add(FullscreenFeedVideoRemoved(removed.id));
            await tester.pump();
            expect(nativeFeed(tester).videos, playable);
          }
          recommendation.complete(
            HomeFeedResult(videos: [unrelated, grid.last]),
          );
          await tester.pump();
          await tester.pump();
          verify(discovery).called(1);
          // The ranked clip moves up behind the active and prepared clips.
          expect(nativeFeed(tester).videos, [
            playable[0],
            playable[1],
            grid.last,
            ...playable.skip(2).where((video) => video != grid.last),
          ]);
          expect(bloc.state.currentVideo, playable.first);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }

    group('a video the viewer chose to see past a filter', () {
      final opened = createTestVideoEvent(
        id: 'd' * 64,
        pubkey: testPubkeyFromSeed(21),
        videoUrl: 'https://videos.example.com/opened.mp4',
      );
      final recommended = createTestVideoEvent(
        id: 'c' * 64,
        pubkey: testPubkeyFromSeed(22),
        videoUrl: 'https://videos.example.com/recommended.mp4',
      );

      // The viewer's source choices hide both videos, as the shared feed
      // policy reports while the choice is on.
      Future<FullscreenFeedState> openedFeed(
        WidgetTester tester, {
        required bool chosen,
        bool blocked = false,
        bool canUnblock = false,
      }) async {
        final repository = _MockDiscoveryVideosRepository();
        stubVideoVisibility(
          repository,
          visibilityPolicy: VideoVisibilityPolicy(
            isAuthorBlocked: (_) => blocked,
            canUnblock: (_) => canUnblock,
            isSourceHidden: (_) => true,
          ),
        );
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              additionalOverrides: [
                pendingActionServiceProvider.overrideWithValue(null),
                videosRepositoryProvider.overrideWithValue(repository),
              ],
              home: PooledFullscreenVideoFeedScreen(
                source: SingleVideoViewSource(opened),
                feedRepository: StreamFeedRepository(
                  videos: Stream.value([opened, recommended]),
                ),
                initialIndex: 0,
                filterOverriddenVideoId: chosen ? opened.id : null,
              ),
            ),
          ),
        );
        await tester.pump();
        final state = tester
            .element(find.byType(FullscreenFeedContent))
            .read<FullscreenFeedBloc>()
            .state;
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        return state;
      }

      testWidgets('plays, while other hidden videos stay out', (tester) async {
        expect((await openedFeed(tester, chosen: true)).videos, [opened]);
      });

      testWidgets('stays out without that choice', (tester) async {
        expect((await openedFeed(tester, chosen: false)).videos, isEmpty);
      });

      testWidgets('stays out when its author is blocked', (tester) async {
        final feed = await openedFeed(
          tester,
          chosen: true,
          blocked: true,
          canUnblock: true,
        );

        expect(feed.videos, isEmpty);
        expect(feed.hiddenReasons, {FeedHiddenReason.blocked});
      });

      testWidgets('never says that its author blocked the viewer', (
        tester,
      ) async {
        final feed = await openedFeed(tester, chosen: true, blocked: true);

        expect(feed.videos, isEmpty);
        expect(feed.hiddenReasons, {FeedHiddenReason.unavailable});
      });
    });

    testWidgets('series playback leaves out a deleted episode', (tester) async {
      final episodes = createTestVideos(count: 2);
      final repository = _MockDiscoveryVideosRepository();
      stubVideoVisibility(
        repository,
        deletedFilter: (video) => video.id == episodes.first.id,
      );
      await tester.pumpWidget(
        BlocProvider<VideoVolumeCubit>.value(
          value: videoVolumeCubit,
          child: testMaterialApp(
            mockProfileRepository: mockProfileRepository,
            mockNip05VerificationService: mockNip05VerificationService,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
              videosRepositoryProvider.overrideWithValue(repository),
            ],
            home: PooledFullscreenVideoFeedScreen(
              source: VideoListViewSource(episodes),
              feedRepository: StaticFeedRepository(),
              initialIndex: 1,
              replaceInPlaceOnAdvance: true,
            ),
          ),
        ),
      );
      await tester.pump();

      final videos = tester
          .element(find.byType(FullscreenFeedContent))
          .read<FullscreenFeedBloc>()
          .state
          .videos;
      expect(videos, [episodes.last]);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    group('ranked playback gates', () {
      final sources = <ViewSource>[
        const CategoryViewSource('animals'),
        const PopularViewSource(),
        const SearchViewSource('cats'),
        ProfileViewSource(testPubkeyFromSeed(13)),
        const HashtagViewSource('funny'),
      ];

      Future<HomeFeedResult> Function() discoveryRequest(
        VideosRepository repository,
      ) =>
          () => repository.getVideoDiscoveryPage(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            seedVideoId: any(named: 'seedVideoId'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          );

      FullscreenFeedContent feedContent(WidgetTester tester) =>
          tester.widget<FullscreenFeedContent>(
            find.byType(FullscreenFeedContent),
          );

      ProviderContainer containerOf(WidgetTester tester) =>
          ProviderScope.containerOf(
            tester.element(find.byType(FullscreenFeedContent)),
          );

      Future<_MockDiscoveryVideosRepository> pumpRanked(
        WidgetTester tester, {
        required ViewSource source,
        required List<VideoEvent> videos,
        required List<Override> overrides,
        Future<HomeFeedResult>? recommendation,
        _GeoHint? geo,
      }) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final repository = _MockDiscoveryVideosRepository();
        stubVideoVisibility(repository);
        when(
          discoveryRequest(repository),
        ).thenAnswer(
          (_) => recommendation ?? Completer<HomeFeedResult>().future,
        );
        final mediaCache = createMockMediaCacheManager();
        when(
          () => mediaCache.cacheFileCancellable(
            any(),
            key: any(named: 'key'),
            authHeaders: any(named: 'authHeaders'),
          ),
        ).thenAnswer(
          (_) => CancellableCacheOperation.fromStream(const Stream.empty()),
        );
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              mockMediaCacheManager: mediaCache,
              additionalOverrides: [
                ...overrides,
                geoBlockingServiceProvider.overrideWithValue(
                  geo ?? (_GeoHint()..complete()),
                ),
                pendingActionServiceProvider.overrideWithValue(null),
                videosRepositoryProvider.overrideWithValue(repository),
              ],
              home: PooledFullscreenVideoFeedScreen(
                source: source,
                // A live source that, like the screens' blocs, stays open.
                feedRepository: StreamFeedRepository(
                  videos: Stream.multi((stream) => stream.add(videos)),
                ),
                initialIndex: 0,
                initialVideoId: videos.first.id,
              ),
            ),
          ),
        );
        await tester.pump();
        return repository;
      }

      for (final (reason, confirmedAdult, signedIn, consented) in [
        ('a protected minor is not ruled out', false, true, true),
        ('no viewer is signed in', true, false, true),
        ('usage-data consent is off', true, true, false),
      ]) {
        for (final source in sources) {
          testWidgets(
            'sends no ranking request for ${source.runtimeType} when $reason',
            (tester) async {
              final analytics = consented
                  ? _ConsentingPlaybackAnalytics()
                  : RecordingConsumptionAnalytics();
              addTearDown(analytics.dispose);
              final videos = createTestVideos();
              final repository = await pumpRanked(
                tester,
                source: source,
                videos: videos,
                overrides: [
                  confirmedNotProtectedMinorProvider.overrideWithValue(
                    confirmedAdult,
                  ),
                  nostrSessionProvider.overrideWith(
                    signedIn
                        ? _SwitchableViewerSession.new
                        : _SignedOutSession.new,
                  ),
                  analyticsServiceProvider.overrideWithValue(analytics),
                ],
              );
              await tester.pump();

              verifyNever(discoveryRequest(repository));
              expect(nativeFeed(tester).videos, videos);
              // Hashtag and Category page their own source feed on an end swipe
              // even when playback ranking is off.
              expect(
                feedContent(tester).loadMoreOnEndSwipe,
                source is HashtagViewSource || source is CategoryViewSource,
              );
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
            },
          );
        }
      }

      for (final source in sources) {
        testWidgets(
          'ranks ${source.runtimeType} for an eligible consenting viewer',
          (tester) async {
            final analytics = _ConsentingPlaybackAnalytics();
            addTearDown(analytics.dispose);
            final repository = await pumpRanked(
              tester,
              source: source,
              videos: createTestVideos(),
              overrides: [
                confirmedNotProtectedMinorProvider.overrideWithValue(true),
                nostrSessionProvider.overrideWith(
                  _SwitchableViewerSession.new,
                ),
                analyticsServiceProvider.overrideWithValue(analytics),
              ],
            );
            await tester.pump();

            verify(discoveryRequest(repository)).called(1);
            expect(feedContent(tester).loadMoreOnEndSwipe, isTrue);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      }

      List<Override> revocableOverrides(AnalyticsService analytics) => [
        _eligibilityProvider.overrideWith(() => _Eligibility(initial: true)),
        confirmedNotProtectedMinorProvider.overrideWith(
          (ref) => ref.watch(_eligibilityProvider),
        ),
        nostrSessionProvider.overrideWith(_SwitchableViewerSession.new),
        _analyticsHolderProvider.overrideWith(
          () => _AnalyticsHolder(analytics),
        ),
        analyticsServiceProvider.overrideWith(
          (ref) => ref.watch(_analyticsHolderProvider),
        ),
      ];

      testWidgets(
        'sends no ranking request when eligibility is lost during the hint '
        'lookup',
        (tester) async {
          final analytics = _ConsentingPlaybackAnalytics();
          addTearDown(analytics.dispose);
          final geo = _GeoHint();
          final videos = createTestVideos();
          final repository = await pumpRanked(
            tester,
            source: const PopularViewSource(),
            videos: videos,
            overrides: revocableOverrides(analytics),
            geo: geo,
          );
          await tester.pump();
          containerOf(
            tester,
          ).read(_eligibilityProvider.notifier).setEligible(false);
          await tester.pump();

          geo.complete();
          await tester.pump();

          verifyNever(discoveryRequest(repository));
          expect(nativeFeed(tester).videos, videos);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );

      for (final (change, revoke)
          in <
            (String, void Function(WidgetTester, _ConsentingPrivacyAnalytics))
          >[
            (
              'protected-minor eligibility is lost',
              (tester, _) => containerOf(
                tester,
              ).read(_eligibilityProvider.notifier).setEligible(false),
            ),
            (
              'the viewer switches accounts',
              (tester, _) => (containerOf(tester).read(
                nostrSessionProvider.notifier,
              ) as _SwitchableViewerSession).switchTo(_otherViewer),
            ),
            (
              'usage-data consent changes',
              (_, analytics) => analytics.changes.add(null),
            ),
            (
              'the analytics service is replaced',
              (tester, _) {
                final replacement = _ConsentingPlaybackAnalytics();
                addTearDown(replacement.dispose);
                containerOf(
                  tester,
                ).read(_analyticsHolderProvider.notifier).replace(replacement);
              },
            ),
          ]) {
        testWidgets(
          'restores source order when $change',
          (tester) async {
            final analytics = _ConsentingPrivacyAnalytics();
            addTearDown(analytics.dispose);
            final grid = [
              ...createTestVideos(),
              createTestVideoEvent(
                id: 'd' * 64,
                pubkey: testPubkey,
                videoUrl: 'https://example.com/video4.mp4',
              ),
            ];
            final recommendation = Completer<HomeFeedResult>();
            await pumpRanked(
              tester,
              source: const PopularViewSource(),
              videos: grid,
              overrides: revocableOverrides(analytics),
              recommendation: recommendation.future,
            );
            recommendation.complete(HomeFeedResult(videos: [grid.last]));
            await tester.pump();
            await tester.pump();
            expect(nativeFeed(tester).videos, [
              grid[0],
              grid[1],
              grid[3],
              grid[2],
            ]);

            revoke(tester, analytics);
            await tester.pump();
            await tester.pump();

            expect(nativeFeed(tester).videos, grid);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      }
    });

    testWidgets(
      'selected Classics retain Classics attribution after the anchor',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final analytics = _ConsentingPlaybackAnalytics();
        addTearDown(analytics.dispose);
        final videos = createTestVideos(count: 2);
        final page = Completer<HomeFeedResult>();
        final repository = _MockDiscoveryVideosRepository();
        when(
          () => repository.getClassicRecommendations(
            request: any(named: 'request'),
            userPubkey: any(named: 'userPubkey'),
            isCurrent: any(named: 'isCurrent'),
          ),
        ).thenAnswer((_) => page.future);
        when(
          () => repository.getVideoDiscoveryPage(
            userPubkey: _classicsViewer,
            limit: 50,
            seedVideoId: videos.first.id,
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) async => const HomeFeedResult(videos: []));
        stubVideoVisibility(repository);
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              additionalOverrides: [
                adaptiveClassicsEnabledProvider.overrideWithValue(true),
                confirmedNotProtectedMinorProvider.overrideWithValue(true),
                nostrSessionProvider.overrideWith(_KnownViewerSession.new),
                analyticsServiceProvider.overrideWithValue(analytics),
                geoBlockingServiceProvider.overrideWithValue(
                  _GeoHint()..complete(),
                ),
                pendingActionServiceProvider.overrideWithValue(null),
                videosRepositoryProvider.overrideWithValue(repository),
                consumptionAnalyticsTrackerProvider.overrideWithValue(
                  ConsumptionAnalyticsTracker(analytics: () => analytics),
                ),
              ],
              home: PooledFullscreenVideoFeedScreen(
                source: ClassicVinesViewSource(anchor: videos.first),
                feedRepository: StaticFeedRepository(),
                initialIndex: 0,
                trafficSource: ViewTrafficSource.discoveryClassic,
              ),
            ),
          ),
        );
        await tester.pump();
        final bloc = tester
            .element(find.byType(FullscreenFeedContent))
            .read<FullscreenFeedBloc>();
        expect(bloc.state.videos, [videos.first]);
        page.complete(
          HomeFeedResult(
            videos: [videos.last],
            hasMore: false,
            recommendationPageCount: 1,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(nativeFeed(tester).videos, videos);
        await tester.pump();
        verifyNever(
          () => repository.getVideoDiscoveryPage(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            seedVideoId: any(named: 'seedVideoId'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        );
        final trackers = tester.widgetList<DivineVideoMetricsTracker>(
          find.byType(DivineVideoMetricsTracker, skipOffstage: false),
        );
        expect(
          {
            for (final tracker in trackers)
              tracker.video.id: tracker.trafficSource,
          },
          {
            for (final video in videos)
              video.id: ViewTrafficSource.discoveryClassic,
          },
        );
        nativeFeed(tester).onActiveVideoChanged?.call(videos.last, 1);
        await tester.pump();
        expect(
          analytics.events
              .where((event) => event.name == 'feed_depth_recorded')
              .single
              .parameters['feed_type'],
          'classics',
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'selected Classics send no viewer while analytics consent is off',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final videos = createTestVideos(count: 2);
        final viewers = <String?>[];
        final repository = _MockDiscoveryVideosRepository();
        when(
          () => repository.getClassicRecommendations(
            request: any(named: 'request'),
            userPubkey: any(named: 'userPubkey'),
            isCurrent: any(named: 'isCurrent'),
          ),
        ).thenAnswer((call) async {
          viewers.add(call.namedArguments[#userPubkey] as String?);
          return const HomeFeedResult(videos: [], hasMore: false);
        });
        stubVideoVisibility(repository);
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              additionalOverrides: [
                adaptiveClassicsEnabledProvider.overrideWithValue(true),
                pendingActionServiceProvider.overrideWithValue(null),
                videosRepositoryProvider.overrideWithValue(repository),
                nostrSessionProvider.overrideWith(_KnownViewerSession.new),
              ],
              home: PooledFullscreenVideoFeedScreen(
                source: ClassicVinesViewSource(anchor: videos.first),
                feedRepository: StaticFeedRepository(),
                initialIndex: 0,
                trafficSource: ViewTrafficSource.discoveryClassic,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(FullscreenFeedContent)),
        );
        expect(container.read(nostrSessionProvider).pubkey, _classicsViewer);
        expect(viewers, isNotEmpty);
        expect(viewers, everyElement(isNull));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    group('clips behind a selected classic', () {
      Future<void> openFirst(
        WidgetTester tester,
        List<VideoEvent> clips,
        VideosRepository repository,
      ) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        when(
          () => repository.getClassicRecommendations(
            request: any(named: 'request'),
            userPubkey: any(named: 'userPubkey'),
            isCurrent: any(named: 'isCurrent'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(
            videos: clips.skip(1).toList(),
            hasMore: false,
            recommendationPageCount: 1,
          ),
        );
        // The disk prefetcher reaches for the clip after the playing one; keep
        // it off the shared disk cache.
        final mediaCache = createMockMediaCacheManager();
        when(
          () => mediaCache.cacheFileCancellable(
            any(),
            key: any(named: 'key'),
            authHeaders: any(named: 'authHeaders'),
          ),
        ).thenAnswer(
          (_) => CancellableCacheOperation.fromStream(const Stream.empty()),
        );
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              mockMediaCacheManager: mediaCache,
              additionalOverrides: [
                adaptiveClassicsEnabledProvider.overrideWithValue(true),
                pendingActionServiceProvider.overrideWithValue(null),
                videosRepositoryProvider.overrideWithValue(repository),
              ],
              home: PooledFullscreenVideoFeedScreen(
                source: ClassicVinesViewSource(anchor: clips.first),
                feedRepository: StaticFeedRepository(),
                initialIndex: 0,
                trafficSource: ViewTrafficSource.discoveryClassic,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      testWidgets('leave out a deleted one', (tester) async {
        final clips = createTestVideos();
        final repository = _MockDiscoveryVideosRepository();
        stubVideoVisibility(
          repository,
          deletedFilter: (video) => video.id == clips[1].id,
        );

        await openFirst(tester, clips, repository);

        expect(nativeFeed(tester).videos, [clips[0], clips[2]]);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('keep the playing one when it is found gone', (tester) async {
        final clips = createTestVideos();
        final gone = <String>{};
        final repository = _MockDiscoveryVideosRepository();
        stubVideoVisibility(
          repository,
          visibilityPolicy: VideoVisibilityPolicy(isUnavailable: gone.contains),
        );
        await openFirst(tester, clips, repository);

        gone.add(clips[1].id);
        nativeFeed(tester).onActiveVideoChanged?.call(clips[1], 1);
        await tester.pump();
        await tester.pump();

        expect(nativeFeed(tester).videos, clips);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    });

    group('account gate changes on an open Classics route', () {
      List<Override> gateOverrides({
        required bool eligible,
        required VideosRepository repository,
      }) {
        return [
          _eligibilityProvider.overrideWith(
            () => _Eligibility(initial: eligible),
          ),
          confirmedNotProtectedMinorProvider.overrideWith(
            (ref) => ref.watch(_eligibilityProvider),
          ),
          pendingActionServiceProvider.overrideWithValue(null),
          videosRepositoryProvider.overrideWithValue(repository),
        ];
      }

      _MockDiscoveryVideosRepository classicsRepository() {
        final repository = _MockDiscoveryVideosRepository();
        stubVideoVisibility(repository);
        return repository;
      }

      testWidgets(
        'revocation keeps the reached video and continues from the archive',
        (tester) async {
          final nativePlayer = _NativePlayerHarness(tester)..install();
          addTearDown(nativePlayer.dispose);
          final videos = createTestVideos();
          final tapped = videos[0];
          final reached = videos[1];
          final ranked = videos[2];
          final archived = createTestVideoEvent(
            id: 'a' * 64,
            pubkey: testPubkey,
            videoUrl: 'https://example.com/archived.mp4',
          );
          final repository = classicsRepository();
          when(
            () => repository.getClassicRecommendations(
              request: any(named: 'request'),
              userPubkey: any(named: 'userPubkey'),
              isCurrent: any(named: 'isCurrent'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [reached, ranked],
              paginationCursor: 'adaptive',
              hasMore: true,
              recommendationPageCount: 1,
            ),
          );
          when(
            () => repository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: any(named: 'archiveOnly'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: [archived], hasMore: false),
          );
          // The queue holds a clip after the playing one, which the disk
          // prefetcher reaches for; keep it off the shared disk cache.
          final mediaCache = createMockMediaCacheManager();
          when(
            () => mediaCache.cacheFileCancellable(
              any(),
              key: any(named: 'key'),
              authHeaders: any(named: 'authHeaders'),
            ),
          ).thenAnswer(
            (_) => CancellableCacheOperation.fromStream(const Stream.empty()),
          );
          await tester.pumpWidget(
            BlocProvider<VideoVolumeCubit>.value(
              value: videoVolumeCubit,
              child: testMaterialApp(
                mockProfileRepository: mockProfileRepository,
                mockNip05VerificationService: mockNip05VerificationService,
                mockMediaCacheManager: mediaCache,
                additionalOverrides: gateOverrides(
                  eligible: true,
                  repository: repository,
                ),
                home: PooledFullscreenVideoFeedScreen(
                  source: ClassicVinesViewSource(anchor: tapped),
                  feedRepository: StaticFeedRepository(),
                  initialIndex: 0,
                  trafficSource: ViewTrafficSource.discoveryClassic,
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(nativeFeed(tester).videos, [tapped, reached, ranked]);
          nativeFeed(tester).onActiveVideoChanged?.call(reached, 1);
          await tester.pump();
          await tester.pump();
          final bloc = tester
              .element(find.byType(FullscreenFeedContent))
              .read<FullscreenFeedBloc>();
          clearInteractions(repository);

          ProviderScope.containerOf(
            tester.element(find.byType(FullscreenFeedContent)),
          ).read(_eligibilityProvider.notifier).setEligible(false);
          await tester.pump();
          await tester.pump();
          await tester.pump();

          expect(
            tester
                .element(find.byType(FullscreenFeedContent))
                .read<FullscreenFeedBloc>(),
            same(bloc),
          );
          expect(nativeFeed(tester).videos, [tapped, reached, archived]);
          expect(bloc.state.currentVideo, reached);
          verify(
            () => repository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              archiveOnly: true,
            ),
          ).called(1);
          verifyNever(
            () => repository.getClassicRecommendations(
              request: any(named: 'request'),
              userPubkey: any(named: 'userPubkey'),
              isCurrent: any(named: 'isCurrent'),
            ),
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );

      testWidgets('an archive route stays on the archive when eligibility '
          'arrives', (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final videos = createTestVideos(count: 2);
        final repository = classicsRepository();
        final analytics = _PrivacyChangingAnalytics();
        addTearDown(analytics.changes.close);
        final archive = videos[1];
        final ranked = createTestVideoEvent(
          id: 'a' * 64,
          pubkey: testPubkey,
          videoUrl: 'https://example.com/ranked.mp4',
        );
        final gridWindow = StreamController<List<VideoEvent>>.broadcast();
        addTearDown(gridWindow.close);
        when(
          () => repository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            archiveOnly: true,
          ),
        ).thenAnswer(
          (_) async => const HomeFeedResult(videos: [], hasMore: false),
        );
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              additionalOverrides: [
                ...gateOverrides(eligible: false, repository: repository),
                analyticsServiceProvider.overrideWithValue(analytics),
              ],
              home: PooledFullscreenVideoFeedScreen(
                source: ClassicVinesViewSource(
                  anchor: videos.first,
                  archiveSeed: [archive],
                ),
                feedRepository: StreamFeedRepository(
                  videos: gridWindow.stream,
                  hasMore: Stream.value(false),
                  onLoadMore: () async {},
                ),
                initialIndex: 0,
                trafficSource: ViewTrafficSource.discoveryClassic,
              ),
            ),
          ),
        );
        gridWindow.add(videos);
        await tester.pump();
        await tester.pump();
        expect(nativeFeed(tester).videos, videos);
        nativeFeed(tester).onActiveVideoChanged?.call(archive, 1);
        await tester.pump();
        final bloc = tester
            .element(find.byType(FullscreenFeedContent))
            .read<FullscreenFeedBloc>();

        ProviderScope.containerOf(
          tester.element(find.byType(FullscreenFeedContent)),
        ).read(_eligibilityProvider.notifier).setEligible(true);
        gridWindow.add([ranked]);
        analytics.changes.add(null);
        await tester.pump();
        await tester.pump();

        expect(
          tester
              .element(find.byType(FullscreenFeedContent))
              .read<FullscreenFeedBloc>(),
          same(bloc),
        );
        expect(nativeFeed(tester).videos, [videos.first, archive]);
        expect(bloc.state.currentVideo, archive);
        expect(
          tester
              .widget<FullscreenFeedContent>(find.byType(FullscreenFeedContent))
              .loadMoreOnEndSwipe,
          isTrue,
        );
        verify(
          () => repository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            archiveOnly: true,
          ),
        ).called(1);
        verifyNever(
          () => repository.getClassicRecommendations(
            request: any(named: 'request'),
            userPubkey: any(named: 'userPubkey'),
            isCurrent: any(named: 'isCurrent'),
          ),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    });

    testWidgets(
      'a single-video route appends For You without replacing its anchor',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final videos = createTestVideos(
          count: 2,
          host: 'media.divine.video',
        );
        final page = Completer<HomeFeedResult>();
        final repository = _MockDiscoveryVideosRepository();
        stubVideoVisibility(repository);
        when(
          () => repository.getVideoDiscoveryPage(
            userPubkey: any(named: 'userPubkey'),
            cursor: any(named: 'cursor'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) => page.future);
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              additionalOverrides: [
                pendingActionServiceProvider.overrideWithValue(null),
                videosRepositoryProvider.overrideWithValue(repository),
              ],
              home: VideoDetailScreen(
                videoId: videos.first.id,
                initialVideo: videos.first,
              ),
            ),
          ),
        );
        await tester.pump();
        final feedContext = tester.element(find.byType(FullscreenFeedContent));
        final bloc = feedContext.read<FullscreenFeedBloc>();
        expect(bloc.state.videos, [videos.first]);
        page.complete(HomeFeedResult(videos: videos, hasMore: false));
        // Allow the bounded country-hint timeout used by the page loader.
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(bloc.state.videos, videos);
        expect(bloc.state.currentVideo, videos.first);
        expect(nativeFeed(tester).videos, videos);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'a single-video route recovers its anchor before appending For You',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final videos = createTestVideos(
          count: 2,
          host: 'media.divine.video',
        );
        final page = Completer<HomeFeedResult>();
        final repository = _MockDiscoveryVideosRepository();
        stubVideoVisibility(repository);
        var lookups = 0;
        when(
          () => repository.lookupVideoForRouteId(
            any(),
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
            onPlayable: any(named: 'onPlayable'),
          ),
        ).thenAnswer((_) async {
          lookups++;
          return lookups == 1
              ? const VideoRouteMissing()
              : VideoRouteFound(videos.first);
        });
        when(
          () => repository.getVideoDiscoveryPage(
            userPubkey: any(named: 'userPubkey'),
            cursor: any(named: 'cursor'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) => page.future);
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              additionalOverrides: [
                pendingActionServiceProvider.overrideWithValue(null),
                videosRepositoryProvider.overrideWithValue(repository),
              ],
              home: VideoDetailScreen(
                videoId: videos.first.id,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(FullscreenFeedContent), findsNothing);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(lookups, 2);
        final feedContext = tester.element(find.byType(FullscreenFeedContent));
        final bloc = feedContext.read<FullscreenFeedBloc>();
        expect(bloc.state.videos, [videos.first]);
        page.complete(HomeFeedResult(videos: videos, hasMore: false));
        // Allow the bounded country-hint timeout used by the page loader.
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(bloc.state.videos, videos);
        expect(bloc.state.currentVideo, videos.first);
        expect(nativeFeed(tester).videos, videos);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'a single-video route restarts discovery for a newly signed-in viewer',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final videos = createTestVideos(
          count: 2,
          host: 'media.divine.video',
        );
        final requestedFor = <String?>[];
        final repository = _MockDiscoveryVideosRepository();
        stubVideoVisibility(repository);
        when(
          () => repository.getVideoDiscoveryPage(
            userPubkey: any(named: 'userPubkey'),
            cursor: any(named: 'cursor'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((call) async {
          requestedFor.add(call.namedArguments[#userPubkey] as String?);
          return HomeFeedResult(videos: videos, hasMore: false);
        });
        String? viewerPubkey;
        final authStates = StreamController<AuthState>.broadcast();
        addTearDown(authStates.close);
        final auth = createMockAuthService();
        when(() => auth.currentPublicKeyHex).thenAnswer((_) => viewerPubkey);
        when(() => auth.authStateStream).thenAnswer((_) => authStates.stream);
        await tester.pumpWidget(
          BlocProvider<VideoVolumeCubit>.value(
            value: videoVolumeCubit,
            child: testMaterialApp(
              mockAuthService: auth,
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              additionalOverrides: [
                pendingActionServiceProvider.overrideWithValue(null),
                videosRepositoryProvider.overrideWithValue(repository),
              ],
              home: VideoDetailScreen(
                videoId: videos.first.id,
                initialVideo: videos.first,
              ),
            ),
          ),
        );
        // Allow the bounded country-hint timeout used by the page loader.
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(requestedFor, [null]);

        viewerPubkey = testPubkey;
        authStates.add(AuthState.authenticated);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(requestedFor, [null, testPubkey]);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets('changing videos clears composer focus state', (tester) async {
      final nativePlayer = _NativePlayerHarness(tester)..install();
      addTearDown(nativePlayer.dispose);
      final videos = createTestVideos(count: 2);
      final initial = FullscreenFeedState(
        status: FullscreenFeedStatus.ready,
        videos: videos,
      );
      await tester.pumpWidget(
        buildSubject(
          state: initial,
          mockAuthService: createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: testPubkey,
          ),
          additionalOverrides: [
            pendingActionServiceProvider.overrideWithValue(null),
          ],
        ),
      );
      await tester.pump();
      expect(nativeFeed(tester).isActive, isTrue);
      final composerField = find.descendant(
        of: find.byType(InlineCommentComposerBar),
        matching: find.byType(EditableText),
      );
      await tester.showKeyboard(composerField);
      await tester.pump();
      expect(nativeFeed(tester).isActive, isFalse);
      expect(nativeFeed(tester).releaseNeighboursWhenInactive, isFalse);
      expect(
        tester.widget<EditableText>(composerField).focusNode.hasFocus,
        isTrue,
      );
      expect(
        tester
            .widget<Scaffold>(find.byType(Scaffold).first)
            .resizeToAvoidBottomInset,
        isTrue,
      );
      final next = initial.copyWith(currentIndex: 1);
      when(() => mockBloc.state).thenReturn(next);
      stateController.add(next);
      await tester.pump();
      await tester.pump();
      expect(nativeFeed(tester).isActive, isTrue);
      expect(
        tester.widget<EditableText>(composerField).focusNode.hasFocus,
        isFalse,
      );
      expect(
        tester
            .widget<Scaffold>(find.byType(Scaffold).first)
            .resizeToAvoidBottomInset,
        isFalse,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets(
      'leaving the shared DM reel resumes playback paused for a reply',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final videos = createTestVideos(count: 2);
        final initial = FullscreenFeedState(
          status: FullscreenFeedStatus.ready,
          videos: videos,
        );
        await tester.pumpWidget(
          buildSubject(
            state: initial,
            mockAuthService: createMockAuthService(
              authState: AuthState.authenticated,
              currentPublicKeyHex: testPubkey,
            ),
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
            ],
            dmReplyContext: sharedReelDmContext(),
            initialVideoKey: videos.first.feedDedupKey,
          ),
        );
        await tester.pump();
        tester
            .widget<ReelReplyBridge>(find.byType(ReelReplyBridge))
            .setComposerFocused(true);
        await tester.pump();
        expect(
          tester.widget<FeedVideos>(find.byType(FeedVideos)).isActive,
          isFalse,
        );
        final next = initial.copyWith(currentIndex: 1);
        when(() => mockBloc.state).thenReturn(next);
        stateController.add(next);
        await tester.pump();
        // The stream can deliver after the first pump if the feed is idle.
        await tester.pump();
        expect(find.byType(ReelReplyBridge), findsNothing);
        expect(
          tester.widget<FeedVideos>(find.byType(FeedVideos)).isActive,
          isTrue,
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'recommendation swipes record For You rather than share depth',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final analytics = RecordingConsumptionAnalytics();
        addTearDown(analytics.dispose);
        final videos = createTestVideos(count: 2);
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
            trafficSource: ViewTrafficSource.share,
            initialVideoKey: videos.first.feedDedupKey,
            loadMoreOnEndSwipe: true,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
              consumptionAnalyticsTrackerProvider.overrideWithValue(
                ConsumptionAnalyticsTracker(analytics: () => analytics),
              ),
            ],
          ),
        );
        await tester.pump();
        nativeFeed(tester).onActiveVideoChanged?.call(videos.last, 1);
        await tester.pump();
        expect(
          analytics.events
              .where((event) => event.name == 'feed_depth_recorded')
              .single
              .parameters['feed_type'],
          'for_you',
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'views keep share attribution for the opened video only',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final videos = createTestVideos(count: 2);
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
            trafficSource: ViewTrafficSource.share,
            initialVideoKey: videos.first.feedDedupKey,
            loadMoreOnEndSwipe: true,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
            ],
          ),
        );
        await tester.pump();
        final trackers = tester.widgetList<DivineVideoMetricsTracker>(
          find.byType(DivineVideoMetricsTracker, skipOffstage: false),
        );
        expect(
          {
            for (final tracker in trackers)
              tracker.video.id: tracker.trafficSource,
          },
          {
            videos.first.id: ViewTrafficSource.share,
            videos.last.id: ViewTrafficSource.discoveryForYou,
          },
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'a clip opened from a message stays private while discovery clips '
      'after it keep reporting',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final analytics = _SessionedConsumptionAnalytics();
        addTearDown(analytics.dispose);
        final videos = createTestVideos(count: 2);
        final initial = FullscreenFeedState(
          status: FullscreenFeedStatus.ready,
          videos: videos,
        );
        await tester.pumpWidget(
          buildSubject(
            state: initial,
            trafficSource: ViewTrafficSource.share,
            initialVideoKey: videos.first.feedDedupKey,
            loadMoreOnEndSwipe: true,
            fromMessage: true,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
              consumptionAnalyticsTrackerProvider.overrideWithValue(
                ConsumptionAnalyticsTracker(analytics: () => analytics),
              ),
            ],
          ),
        );
        await tester.pump();
        final trackers = tester.widgetList<DivineVideoMetricsTracker>(
          find.byType(DivineVideoMetricsTracker, skipOffstage: false),
        );
        expect(
          {
            for (final tracker in trackers)
              tracker.video.id: tracker.fromMessage,
          },
          {videos.first.id: true, videos.last.id: false},
        );

        nativeFeed(tester).onActiveVideoChanged?.call(videos.last, 1);
        final swiped = initial.copyWith(currentIndex: 1);
        when(() => mockBloc.state).thenReturn(swiped);
        stateController.add(swiped);
        await tester.pump();
        // A new analytics session reseeds the seen set with the discovery
        // clip, so returning to the message clip would count it again.
        analytics.sessionId = 'second';
        nativeFeed(tester).onActiveVideoChanged?.call(videos.first, 0);
        await tester.pump();
        expect(
          analytics.events
              .where((event) => event.name == 'feed_depth_recorded')
              .map((event) => event.parameters['feed_type']),
          ['for_you'],
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'a public open of a shared clip keeps every clip reporting',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final videos = createTestVideos(count: 2);
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
            trafficSource: ViewTrafficSource.share,
            initialVideoKey: videos.first.feedDedupKey,
            loadMoreOnEndSwipe: true,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
            ],
          ),
        );
        await tester.pump();
        final trackers = tester.widgetList<DivineVideoMetricsTracker>(
          find.byType(DivineVideoMetricsTracker, skipOffstage: false),
        );
        expect(trackers, hasLength(2));
        expect(
          trackers.map((tracker) => tracker.fromMessage),
          everyElement(isFalse),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'a paging feed without an opened video keeps its route attribution',
      (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final analytics = RecordingConsumptionAnalytics();
        addTearDown(analytics.dispose);
        final videos = createTestVideos(count: 2);
        final initial = FullscreenFeedState(
          status: FullscreenFeedStatus.ready,
          videos: videos,
        );
        await tester.pumpWidget(
          buildSubject(
            state: initial,
            trafficSource: ViewTrafficSource.search,
            loadMoreOnEndSwipe: true,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
              consumptionAnalyticsTrackerProvider.overrideWithValue(
                ConsumptionAnalyticsTracker(analytics: () => analytics),
              ),
            ],
          ),
        );
        await tester.pump();

        nativeFeed(tester).onActiveVideoChanged?.call(videos.last, 1);
        final swiped = initial.copyWith(currentIndex: 1);
        when(() => mockBloc.state).thenReturn(swiped);
        stateController.add(swiped);
        await tester.pump();

        final trackers = tester.widgetList<DivineVideoMetricsTracker>(
          find.byType(DivineVideoMetricsTracker, skipOffstage: false),
        );
        expect(
          {
            for (final tracker in trackers)
              tracker.video.id: tracker.trafficSource,
          },
          {for (final video in videos) video.id: ViewTrafficSource.search},
        );
        expect(
          analytics.events
              .where((event) => event.name == 'feed_depth_recorded')
              .single
              .parameters['feed_type'],
          'search',
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    group('blocklist version listener', () {
      testWidgets(
        'dispatches FullscreenFeedBlocklistChanged when the version increments',
        (tester) async {
          await tester.pumpWidget(buildSubject());

          // The listener registers on first build with previous == null; it
          // must NOT dispatch until the version actually changes.
          verifyNever(
            () => mockBloc.add(const FullscreenFeedBlocklistChanged()),
          );

          final container = ProviderScope.containerOf(
            tester.element(find.byType(FullscreenFeedContent)),
            listen: false,
          );
          container.read(blocklistVersionProvider.notifier).increment();
          await tester.pump();

          verify(
            () => mockBloc.add(const FullscreenFeedBlocklistChanged()),
          ).called(1);
        },
      );
    });

    group('auto-open comments', () {
      Future<void> deliverFirstVideo(WidgetTester tester) async {
        final ready = FullscreenFeedState(
          status: FullscreenFeedStatus.ready,
          videos: createTestVideos(),
        );
        when(() => mockBloc.state).thenReturn(ready);
        stateController.add(ready);
        await tester.pump();
      }

      testWidgets('opens the comments sheet once the first video arrives', (
        tester,
      ) async {
        // The sheet's comments bloc stops its relay watch when the tree is
        // torn down at the end of the test.
        final nostr = createMockNostrService();
        when(() => nostr.unsubscribe(any())).thenAnswer((_) async {});

        await tester.pumpWidget(
          buildSubject(autoOpenComments: true, mockNostrService: nostr),
        );
        expect(find.byType(OutboxBridges), findsNothing);

        await deliverFirstVideo(tester);
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(OutboxBridges), findsOneWidget);
      });

      testWidgets('logs a comments sheet that fails to open', (tester) async {
        final logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);

        await tester.pumpWidget(
          buildSubject(
            autoOpenComments: true,
            additionalOverrides: [
              surfacePerformanceTrackerProvider.overrideWith(
                (ref) => throw StateError('tracker unavailable'),
              ),
            ],
          ),
        );
        await deliverFirstVideo(tester);

        expect(tester.takeException(), isNull);
        final failures = logCapture
            .getRecentLogs()
            .where(
              (entry) =>
                  entry.name == 'FullscreenFeedContent' &&
                  entry.level == LogLevel.error,
            )
            .toList();
        expect(failures, hasLength(1));
        expect(failures.single.category, equals(LogCategory.video));
        expect(
          failures.single.message,
          startsWith('Failed to open comments from fullscreen feed: '),
        );
        expect(failures.single.message, contains('tracker unavailable'));
      });
    });

    group('comments panel', () {
      /// The iPhone Duo's inner display in landscape.
      const duoLandscape = Size(951, 669);
      const homeIndicator = 34.0;

      /// The column down its right edge that holds the status bar.
      const statusBarColumn = 84.0;

      Finder composer({bool skipOffstage = true}) => find.descendant(
        of: find.byType(
          InlineCommentComposerBar,
          skipOffstage: skipOffstage,
        ),
        matching: find.byType(EditableText, skipOffstage: skipOffstage),
        skipOffstage: skipOffstage,
      );

      Future<void> pumpReel(WidgetTester tester) async {
        tester.view.physicalSize = duoLandscape;
        tester.view.devicePixelRatio = 1;
        const insets = FakeViewPadding(
          right: statusBarColumn,
          bottom: homeIndicator,
        );
        tester.view.padding = insets;
        tester.view.viewPadding = insets;
        addTearDown(tester.view.reset);
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final nostr = createMockNostrService();
        when(() => nostr.unsubscribe(any())).thenAnswer((_) async {});
        // The comments show video replies still being published.
        final publish = _MockBackgroundPublishBloc();
        when(() => publish.state).thenReturn(const BackgroundPublishState());
        addTearDown(publish.close);
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(count: 1),
            ),
            mockAuthService: createMockAuthService(
              authState: AuthState.authenticated,
              currentPublicKeyHex: testPubkey,
            ),
            mockNostrService: nostr,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
            ],
            wrapContent: (child) => AdaptiveLayoutScope(
              child: BlocProvider<BackgroundPublishBloc>.value(
                value: publish,
                child: child,
              ),
            ),
          ),
        );
        await tester.pump();
      }

      CommentsPanelCubit panelOf(WidgetTester tester) =>
          CommentsPanelScope.maybeOf(tester.element(find.byType(FeedVideos)))!;

      Future<void> openPanel(WidgetTester tester) async {
        unawaited(
          panelOf(tester).open(
            CommentsPanelRequest(video: createTestVideos(count: 1).single),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      testWidgets('has the only comment field while it is open', (
        tester,
      ) async {
        await pumpReel(tester);
        final reelHeight = tester.getSize(find.byType(FeedVideos)).height;
        expect(composer(), findsOneWidget);

        await openPanel(tester);

        expect(find.byType(CommentsPanel), findsOneWidget);
        expect(composer(), findsNothing);
        expect(find.byType(EditableText), findsOneWidget);
        // The reel takes the space the field left.
        expect(
          tester.getSize(find.byType(FeedVideos)).height,
          greaterThan(reelHeight),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('leaves room for every action, from the heart down', (
        tester,
      ) async {
        double hiddenActions() => tester
            .state<ScrollableState>(
              find
                  .ancestor(
                    of: find.byType(LikeActionButton),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position
            .maxScrollExtent;

        await pumpReel(tester);
        expect(hiddenActions(), equals(0));

        await openPanel(tester);
        expect(hiddenActions(), equals(0));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('keeps the actions clear of the home indicator', (
        tester,
      ) async {
        double spaceBelowActions() =>
            tester.getRect(find.byType(FeedVideos)).bottom -
            tester.getRect(find.byType(VideoOverlayActionColumn)).bottom;

        await pumpReel(tester);
        // The comment field below the reel keeps clear of it.
        final aboveField = spaceBelowActions();
        expect(aboveField, lessThan(homeIndicator / 2));

        await openPanel(tester);
        expect(
          tester.getRect(find.byType(FeedVideos)).bottom,
          equals(duoLandscape.height),
        );
        expect(spaceBelowActions(), greaterThan(homeIndicator / 2));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('brings the field back with its draft once it closes', (
        tester,
      ) async {
        const draft = 'half a thought';
        await pumpReel(tester);
        await tester.enterText(composer(), draft);
        await tester.pump();

        await openPanel(tester);
        expect(find.text(draft), findsNothing);
        expect(
          tester
              .widget<EditableText>(composer(skipOffstage: false))
              .focusNode
              .hasFocus,
          isFalse,
        );

        panelOf(tester).dismiss();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();

        expect(find.byType(CommentsPanel), findsNothing);
        expect(find.text(draft).hitTestable(), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets(
        'slides without the reel jumping over the status bar column',
        (
          tester,
        ) async {
          Rect reel() => tester.getRect(find.byType(FeedVideos));
          double actionsBottom() =>
              tester.getRect(find.byType(VideoOverlayActionColumn)).bottom;

          /// The reel's right edge and the actions' bottom edge on every frame
          /// of the slide.
          Future<List<(double, double)>> framesOfSlide() async {
            final frames = [(reel().right, actionsBottom())];
            for (var i = 0; i < 30; i++) {
              await tester.pump(const Duration(milliseconds: 16));
              frames.add((reel().right, actionsBottom()));
            }
            return frames;
          }

          await pumpReel(tester);
          final closedRight = reel().right;
          expect(closedRight, equals(duoLandscape.width - statusBarColumn));

          unawaited(
            panelOf(tester).open(
              CommentsPanelRequest(video: createTestVideos(count: 1).single),
            ),
          );
          final opening = await framesOfSlide();
          expect(opening.last.$1, lessThan(closedRight));
          panelOf(tester).dismiss();
          final closing = await framesOfSlide();
          expect(closing.last.$1, equals(closedRight));

          for (final (right, _) in [...opening, ...closing]) {
            expect(right, lessThanOrEqualTo(closedRight));
          }
          // The slide eases out, so its last frames barely move anything.
          final moving = closing.lastIndexWhere(
            (frame) => frame != closing.last,
          );
          expect(
            closing[moving].$2,
            moreOrLessEquals(closing.last.$2, epsilon: 4),
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );

      testWidgets('brings the field back while the window is too narrow for '
          'it', (tester) async {
        await pumpReel(tester);
        await openPanel(tester);
        expect(composer(), findsNothing);

        tester.view.physicalSize = duoLandscape.flipped;
        await tester.pump();
        await tester.pump();

        expect(composer(), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    });

    group('state rendering', () {
      testWidgets('shows a sponsored collection disclosure', (tester) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final expected = lookupAppLocalizations(
          const Locale('en'),
        ).exploreFeaturedSponsoredBy('Acme Bikes');

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(count: 1),
            ),
            sponsorName: 'Acme Bikes',
          ),
        );
        await tester.pump();

        expect(find.text(expected), findsOneWidget);
        expect(find.byType(FullscreenSponsorDisclosure), findsOneWidget);
      });

      testWidgets('keeps the disclosure up while the viewer holds the video', (
        tester,
      ) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final expected = lookupAppLocalizations(
          const Locale('en'),
        ).exploreFeaturedSponsoredBy('Acme Bikes');

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(count: 1),
            ),
            sponsorName: 'Acme Bikes',
          ),
        );
        await tester.pump();

        tester
            .element(find.byType(FullscreenSponsorDisclosure))
            .read<FeedImmersiveCubit>()
            .enter();
        await tester.pump();
        await tester.pump(kFeedImmersiveFadeDuration);

        // The app bar fading proves immersive mode actually engaged, so the
        // disclosure assertion below cannot pass by never entering it.
        final appBarFade = tester.widget<FadeTransition>(
          find
              .ancestor(
                of: find.byType(DiVineAppBar),
                matching: find.byType(FadeTransition),
              )
              .first,
        );
        expect(appBarFade.opacity.value, isZero);

        expect(find.text(expected), findsOneWidget);
        expect(
          find.ancestor(
            of: find.byType(FullscreenSponsorDisclosure),
            matching: find.byType(FeedImmersiveChrome),
          ),
          findsNothing,
        );
      });

      testWidgets('holding the disclosure enters immersive viewing', (
        tester,
      ) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(count: 1),
            ),
            sponsorName: 'Acme Bikes',
          ),
        );
        await tester.pump();

        final disclosureText = find.descendant(
          of: find.byType(FullscreenSponsorDisclosure),
          matching: find.byType(Text),
        );
        final immersiveCubit = tester
            .element(disclosureText)
            .read<FeedImmersiveCubit>();
        final gesture = await tester.startGesture(
          tester.getCenter(disclosureText),
        );
        await tester.pump(
          kFeedHoldToPeekDelay + const Duration(milliseconds: 1),
        );

        expect(immersiveCubit.state.isImmersive, isTrue);

        await gesture.up();
        await tester.pump();
        expect(immersiveCubit.state.isImmersive, isFalse);
      });

      testWidgets('positions the disclosure inside the safe app-bar row', (
        tester,
      ) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        const topPadding = 48.0;

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(count: 1),
            ),
            sponsorName: 'Acme Bikes',
            mediaQueryData: const MediaQueryData(
              padding: EdgeInsets.only(top: topPadding),
            ),
          ),
        );
        await tester.pump();

        final disclosureRect = tester.getRect(
          find.byType(FullscreenSponsorDisclosure),
        );
        final appBarRect = tester.getRect(find.byType(DiVineAppBar));

        expect(disclosureRect.top, greaterThanOrEqualTo(topPadding));
        expect(disclosureRect.center.dy, closeTo(topPadding + 36, 0.01));
        expect(disclosureRect.bottom, lessThanOrEqualTo(appBarRect.bottom));
      });

      for (final textScale in <double>[1, 2, 3]) {
        testWidgets(
          'keeps the disclosure clear of app-bar controls at ${textScale}x',
          (tester) async {
            final nativePlayer = _NativePlayerHarness(tester)..install();
            addTearDown(nativePlayer.dispose);

            await tester.pumpWidget(
              buildSubject(
                state: FullscreenFeedState(
                  status: FullscreenFeedStatus.ready,
                  videos: createTestVideos(count: 1),
                ),
                sponsorName: 'A long sponsor name',
                mediaQueryData: MediaQueryData(
                  textScaler: TextScaler.linear(textScale),
                ),
              ),
            );
            await tester.pump();

            final disclosureRect = tester.getRect(
              find.byType(FullscreenSponsorDisclosure),
            );
            final backButtonRect = tester.getRect(
              find.bySemanticsIdentifier(
                DiVineAppBarLeading.backButtonSemanticId,
              ),
            );
            final settingsRect = tester.getRect(find.byType(FeedSettingsMenu));

            expect(
              disclosureRect.left,
              greaterThanOrEqualTo(backButtonRect.right),
            );
            expect(disclosureRect.right, lessThanOrEqualTo(settingsRect.left));
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets('announces sponsorship before video controls', (
        tester,
      ) async {
        final semanticsHandle = tester.ensureSemantics();
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);
        final disclosureLabel = lookupAppLocalizations(
          const Locale('en'),
        ).exploreFeaturedSponsoredBy('Acme Bikes');

        try {
          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: createTestVideos(count: 1),
              ),
              sponsorName: 'Acme Bikes',
            ),
          );
          await tester.pump();

          final traversal = tester.semantics
              .simulatedAccessibilityTraversal()
              .map((node) => node.getSemanticsData().label)
              .toList();
          final backIndex = traversal.indexOf('Back');
          final disclosureIndex = traversal.indexOf(disclosureLabel);
          final firstVideoControlIndex = traversal.indexWhere(
            (label) => label.contains('Like'),
          );

          expect(backIndex, isNonNegative);
          expect(disclosureIndex, greaterThan(backIndex));
          expect(firstVideoControlIndex, greaterThan(disclosureIndex));
        } finally {
          semanticsHandle.dispose();
        }
      });

      testWidgets('omits the disclosure for an unsponsored feed', (
        tester,
      ) async {
        final nativePlayer = _NativePlayerHarness(tester)..install();
        addTearDown(nativePlayer.dispose);

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(count: 1),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(FullscreenSponsorDisclosure), findsNothing);
      });

      testWidgets('shows loading indicator when status is initial', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(state: FullscreenFeedState()),
        );

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.byType(FeedVideos), findsNothing);
        expect(find.byType(InfiniteVideoFeed), findsNothing);
      });

      testWidgets('shows loading indicator when videos list is empty', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
            ),
          ),
        );

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.byType(FeedVideos), findsNothing);
        expect(find.byType(InfiniteVideoFeed), findsNothing);
      });

      testWidgets('shows the confirmed filter for a hidden feed', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.empty,
              hiddenReasons: const {FeedHiddenReason.camera},
            ),
          ),
        );

        final notice = tester.widget<FilteredFeedNotice>(
          find.byType(FilteredFeedNotice),
        );
        expect(notice.reasons, {FeedHiddenReason.camera});
        expect(
          find.text(
            lookupAppLocalizations(const Locale('en')).feedHiddenCamera,
          ),
          findsOneWidget,
        );
        final retry = find.text(
          lookupAppLocalizations(const Locale('en')).feedRetry,
        );
        await tester.ensureVisible(retry);
        await tester.tap(retry);
        verify(() => mockBloc.add(const FullscreenFeedFiltersChanged()))
            .called(1);
        expect(find.byType(BrandedLoadingIndicator), findsNothing);
      });

      // #6949. Unliking the only video in the Liked feed re-emits an empty
      // list, which used to land on the loading branch above and strand the
      // route on a spinner with no video, no action buttons and no way out
      // but the back button.
      testWidgets(
        'renders the drained empty-state, not the spinner, when status is '
        'empty',
        (tester) async {
          var wentBack = false;
          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.empty,
              ),
              onBack: () => wentBack = true,
              contextTitle: 'Liked',
            ),
          );

          final emptyText = lookupAppLocalizations(
            const Locale('en'),
          ).fullscreenFeedEmptyMessage;
          expect(find.text(emptyText), findsOneWidget);
          expect(find.byType(FilteredFeedNotice), findsNothing);
          await tester.tap(
            find.text(lookupAppLocalizations(const Locale('en')).commonBack),
          );
          expect(wentBack, isTrue);
          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          expect(find.byType(FeedVideos), findsNothing);
          expect(find.byType(InfiniteVideoFeed), findsNothing);
        },
      );

      // The two placeholders are visually near-identical, so E2E needs the
      // identifiers to tell "still loading" from "nothing left to play".
      testWidgets('placeholders carry distinct semantics identifiers', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(state: FullscreenFeedState()),
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.fullscreenFeedLoading),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.fullscreenFeedEmpty),
          findsNothing,
        );

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.empty,
            ),
          ),
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.fullscreenFeedEmpty),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.fullscreenFeedLoading),
          findsNothing,
        );
      });

      testWidgets(
        'renders malformed UTF-16 feed display text without a Flutter exception',
        (tester) async {
          final nativePlayer = _NativePlayerHarness(tester)..install();
          addTearDown(nativePlayer.dispose);

          final malformedTitle = String.fromCharCodes([0xD800, 0x61]);
          final malformedContent = String.fromCharCodes([0x62, 0xDC00]);
          final malformedAuthorName = String.fromCharCodes([
            0xD800,
            0xD83D,
            0xDE00,
          ]);
          final video = VideoEvent(
            id: testVideoId1,
            pubkey: testPubkey,
            createdAt: 1757385263,
            content: malformedContent,
            timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
            title: malformedTitle,
            videoUrl: 'https://example.com/video.mp4',
            authorName: malformedAuthorName,
          );

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: [video],
              ),
              additionalOverrides: [
                userProfileReactiveProvider(testPubkey).overrideWith(
                  (ref) => Stream<UserProfile?>.value(null),
                ),
              ],
            ),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(find.text('\uFFFDa'), findsOneWidget);
          expect(find.text('b\uFFFD'), findsOneWidget);
          expect(find.text('\uFFFD😀'), findsOneWidget);
        },
      );

      testWidgets(
        'renders empty-state when status is emptyAfterRemoval and pop is a '
        'no-op (cold deep-link fallback)',
        (tester) async {
          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.emptyAfterRemoval,
              ),
              contextTitle: 'Saved',
            ),
          );

          final removedText = lookupAppLocalizations(
            const Locale('en'),
          ).fullscreenFeedRemovedMessage;
          expect(find.text(removedText), findsOneWidget);
          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          expect(find.byType(FeedVideos), findsNothing);
        },
      );

      // Was a test that built its own BackButton with the old
      // `canPop ? pop : go('/')` inline and registered its own `/` route, so
      // it asserted a reimplementation rather than _handleBack and could not
      // fail. This pumps the real widget, and registers no `/` route — the
      // app has none either.
      testWidgets(
        'empty-state back button lands on the feed when route cannot pop',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            FullscreenFeedState(
              status: FullscreenFeedStatus.emptyAfterRemoval,
            ),
          );

          final router = GoRouter(
            initialLocation: '/empty-feed',
            routes: [
              GoRoute(
                path: VideoFeedPage.pathForIndex(0),
                builder: (_, _) => const Scaffold(body: Text('feed')),
              ),
              GoRoute(
                path: '/empty-feed',
                builder: (_, _) => buildContent(contextTitle: 'Saved'),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            testProviderScope(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              child: MaterialApp.router(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          final removedText = lookupAppLocalizations(
            const Locale('en'),
          ).fullscreenFeedRemovedMessage;
          expect(find.text(removedText), findsOneWidget);
          expect(router.canPop(), isFalse);

          tester
              .widget<DivineAppBarIconButton>(
                find.byType(DivineAppBarIconButton).first,
              )
              .onPressed
              ?.call();
          await tester.pumpAndSettle();

          expect(find.text('feed'), findsOneWidget);
          expect(find.text(removedText), findsNothing);
        },
      );

      testWidgets('shows native FeedVideos when videos are available', (
        tester,
      ) async {
        final videos = createTestVideos();

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
          ),
        );

        expect(find.byType(FeedVideos), findsOneWidget);
        expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      });

      testWidgets(
        'resizes for the keyboard only while its OWN composer is focused — '
        'not for a modal (e.g. the share sheet) on top (#5758)',
        (tester) async {
          final mockAuth = createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: 'a' * 64,
          );

          final videos = createTestVideos();
          final mediaCache = createMockMediaCacheManager();
          when(
            () => mediaCache.cacheFileCancellable(
              any(),
              key: any(named: 'key'),
              authHeaders: any(named: 'authHeaders'),
            ),
          ).thenAnswer(
            (_) => CancellableCacheOperation.fromStream(const Stream.empty()),
          );

          await tester.pumpWidget(
            buildSubject(
              mockAuthService: mockAuth,
              mockMediaCacheManager: mediaCache,
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
              ),
            ),
          );
          await tester.pump();

          Scaffold feedScaffold() =>
              tester.widget<Scaffold>(find.byType(Scaffold).first);

          // Idle: nothing focused → no resize (the reel never shrinks).
          expect(feedScaffold().resizeToAvoidBottomInset, isFalse);

          // Open the same kind of pause-aware modal the share sheet uses.
          // Its keyboard belongs to the sheet and leaves the feed at full size.
          final feedContext = tester.element(find.byType(FeedVideos));
          unawaited(
            feedContext.showVideoPausingVineBottomSheet<void>(
              builder: (_) => const TextField(autofocus: true),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(nativeFeed(tester).isActive, isFalse);
          expect(feedScaffold().resizeToAvoidBottomInset, isFalse);

          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          // Focusing the feed's OWN inline comment composer DOES resize, so it
          // can lift above the keyboard.
          final composerField = find.descendant(
            of: find.byType(InlineCommentComposerBar),
            matching: find.byType(TextField),
          );
          expect(composerField, findsOneWidget);
          await tester.tap(composerField);
          await tester.pump();
          expect(feedScaffold().resizeToAvoidBottomInset, isTrue);

          // Dispose the feed so its playback timers are cancelled before the
          // per-test pending-timer invariant runs.
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await tester.pump(Duration.zero);
        },
      );

      testWidgets('passes route traffic attribution to FeedVideos', (
        tester,
      ) async {
        final videos = createTestVideos();

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
            trafficSource: ViewTrafficSource.profile,
            sourceDetail: 'npub-profile',
          ),
        );
        await tester.pump();

        final feedVideos = tester.widget<FeedVideos>(find.byType(FeedVideos));
        expect(feedVideos.trafficSource, ViewTrafficSource.profile);
        expect(feedVideos.sourceDetail, 'npub-profile');
      });

      // The fallback used to be `go('/')`, which matches no registered route
      // in the app and rendered RouteErrorScreen. Only this test's own `/`
      // route made it look like it worked, so the sentinel is the feed now.
      testWidgets(
        'ready-state back button lands on the feed when route cannot pop',
        (tester) async {
          final videos = createTestVideos(count: 1);
          final state = FullscreenFeedState(
            status: FullscreenFeedStatus.ready,
            videos: videos,
          );
          when(() => mockBloc.state).thenReturn(state);

          var sentinelBuilt = false;
          late final GoRouter router;

          router = GoRouter(
            initialLocation: '/shared-video',
            routes: [
              GoRoute(
                path: VideoFeedPage.pathForIndex(0),
                builder: (_, _) {
                  sentinelBuilt = true;
                  return const Scaffold(body: Text('home-sentinel'));
                },
              ),
              GoRoute(
                path: '/shared-video',
                builder: (_, _) => buildContent(contextTitle: 'Shared Video'),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            testProviderScope(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              child: MaterialApp.router(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(find.byType(FeedVideos), findsOneWidget);
          expect(sentinelBuilt, isFalse);

          tester
              .widget<DivineAppBarIconButton>(
                find.byType(DivineAppBarIconButton).first,
              )
              .onPressed
              ?.call();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(sentinelBuilt, isTrue);
          expect(find.text('home-sentinel'), findsOneWidget);
        },
      );

      testWidgets(
        'ready-state back button calls onBack instead of popping when the '
        'feed is embedded as a parent screen video mode',
        (tester) async {
          final videos = createTestVideos(count: 1);
          when(() => mockBloc.state).thenReturn(
            FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
          );

          var onBackCalls = 0;
          var popCount = 0;
          final observer = _PopCountingObserver(onPop: () => popCount++);

          await tester.pumpWidget(
            testProviderScope(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                navigatorObservers: [observer],
                home: Builder(
                  builder: (context) => Scaffold(
                    body: ElevatedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => buildContent(
                            contextTitle: 'Embedded',
                            onBack: () => onBackCalls++,
                          ),
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('open'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(FeedVideos), findsOneWidget);

          tester
              .widget<DivineAppBarIconButton>(
                find.byType(DivineAppBarIconButton).first,
              )
              .onPressed
              ?.call();
          await tester.pump();

          expect(onBackCalls, 1);
          // The app-bar back must NOT pop the route in embedded mode — it
          // hands control back to the parent grid via onBack.
          expect(popCount, 0);
          expect(find.byType(FeedVideos), findsOneWidget);
        },
      );

      testWidgets(
        'hands back to onBack instead of popping when status becomes '
        'emptyAfterRemoval in embedded video mode',
        (tester) async {
          final videos = createTestVideos(count: 1);
          final initialState = FullscreenFeedState(
            status: FullscreenFeedStatus.ready,
            videos: videos,
          );
          final emptyState = FullscreenFeedState(
            status: FullscreenFeedStatus.emptyAfterRemoval,
            removedVideoIds: {videos.first.id},
          );
          final controller = StreamController<FullscreenFeedState>();
          addTearDown(controller.close);
          whenListen(mockBloc, controller.stream, initialState: initialState);

          var onBackCalls = 0;
          var popCount = 0;
          final observer = _PopCountingObserver(onPop: () => popCount++);

          await tester.pumpWidget(
            testProviderScope(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                navigatorObservers: [observer],
                home: Builder(
                  builder: (context) => Scaffold(
                    body: ElevatedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => buildContent(
                            contextTitle: 'Embedded',
                            onBack: () => onBackCalls++,
                          ),
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('open'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          controller.add(emptyState);
          await tester.pump();

          expect(onBackCalls, 1);
          // Auto-empty must return to the parent grid, not pop the route.
          expect(popCount, 0);
        },
      );

      testWidgets(
        'shows the category title in the fullscreen app bar when provided',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
              ),
              contextTitle: 'Animals',
            ),
          );

          expect(find.text('Animals'), findsOneWidget);
        },
      );
    });

    group('bottom bar', () {
      testWidgets("takes the comment bar's place and sees the player", (
        tester,
      ) async {
        final videos = createTestVideos();
        final auth = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: testPubkey,
        );
        FullscreenFeedBottomBarState? seen;

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
              currentIndex: 1,
            ),
            mockAuthService: auth,
            additionalOverrides: [
              pendingActionServiceProvider.overrideWithValue(null),
            ],
            bottomBarBuilder: (context, player) {
              seen = player;
              return const SizedBox(key: Key('bottom-bar'), height: 40);
            },
          ),
        );
        await tester.pump();

        expect(find.byKey(const Key('bottom-bar')), findsOneWidget);
        expect(find.byType(InlineCommentComposerBar), findsNothing);
        expect(seen?.videos, equals(videos));
        expect(seen?.currentIndex, equals(1));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('moves the player to the video it asks for', (tester) async {
        final videos = createTestVideos();
        late ValueChanged<int> jumpTo;

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
            bottomBarBuilder: (context, player) {
              jumpTo = player.jumpTo;
              return const SizedBox(height: 40);
            },
          ),
        );
        await tester.pump();

        jumpTo(2);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        verify(
          () => mockBloc.add(const FullscreenFeedIndexChanged(2)),
        ).called(1);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('lets Auto go on from the video it asks for', (tester) async {
        late ValueChanged<int> jumpTo;
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(),
            ),
            autoAdvance: true,
            bottomBarBuilder: (context, player) {
              jumpTo = player.jumpTo;
              return const SizedBox(height: 40);
            },
          ),
        );
        await tester.pump();
        final auto = tester
            .element(find.byType(FeedVideos))
            .read<FeedAutoAdvanceCubit>();
        expect(auto.state.isEffectivelyActive, isTrue);

        auto.suppressForInteraction();
        expect(auto.state.isEffectivelyActive, isFalse);
        jumpTo(2);

        expect(auto.state.isEffectivelyActive, isTrue);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets("counts a move it asks for as the viewer's own", (
        tester,
      ) async {
        final analytics = RecordingConsumptionAnalytics();
        addTearDown(analytics.dispose);
        final videos = createTestVideos();
        late ValueChanged<int> jumpTo;

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
            additionalOverrides: [
              consumptionAnalyticsTrackerProvider.overrideWithValue(
                ConsumptionAnalyticsTracker(analytics: () => analytics),
              ),
            ],
            bottomBarBuilder: (context, player) {
              jumpTo = player.jumpTo;
              return const SizedBox(height: 40);
            },
          ),
        );
        await tester.pump();
        expect(analytics.eventNames, isNot(contains('feed_depth_recorded')));

        jumpTo(2);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        // A move the viewer makes reaches the feed's depth; one the feed
        // makes on its own does not.
        expect(analytics.eventNames, contains('feed_depth_recorded'));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    });

    group('BLoC event dispatching', () {
      testWidgets('dispatches FullscreenFeedIndexChanged when video changes', (
        tester,
      ) async {
        final videos = createTestVideos();

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
          ),
        );

        final feedVideos = tester.widget<FeedVideos>(find.byType(FeedVideos));
        feedVideos.onActiveVideoChanged?.call(videos[1], 1);

        verify(
          () => mockBloc.add(const FullscreenFeedIndexChanged(1)),
        ).called(1);
      });

      testWidgets('dispatches FullscreenFeedLoadMoreRequested on near end', (
        tester,
      ) async {
        final videos = createTestVideos();

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
              canLoadMore: true,
            ),
          ),
        );

        nativeFeed(tester).onNearEnd?.call();

        verify(
          () => mockBloc.add(const FullscreenFeedLoadMoreRequested()),
        ).called(1);
      });

      testWidgets(
        'does not dispatch FullscreenFeedLoadMoreRequested when '
        'canLoadMore is false',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
              ),
            ),
          );

          nativeFeed(tester).onNearEnd?.call();

          verifyNever(
            () => mockBloc.add(const FullscreenFeedLoadMoreRequested()),
          );
        },
      );

      testWidgets('passes nearEndThreshold of 15 to InfiniteVideoFeed', (
        tester,
      ) async {
        final videos = createTestVideos();

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
              canLoadMore: true,
            ),
          ),
        );

        expect(nativeFeed(tester).nearEndThreshold, equals(15));
      });

      testWidgets(
        'shows LoadingMorePill (visible) on last video while loading more',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
                currentIndex: videos.length - 1,
                isLoadingMore: true,
                canLoadMore: true,
              ),
            ),
          );
          await tester.pump();

          final pill = tester.widget<LoadingMorePill>(
            find.byType(LoadingMorePill),
          );
          expect(pill.isVisible, isTrue);
        },
      );

      testWidgets(
        'hides LoadingMorePill when isLoadingMore is false',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
                currentIndex: videos.length - 1,
              ),
            ),
          );
          await tester.pump();

          final pill = tester.widget<LoadingMorePill>(
            find.byType(LoadingMorePill),
          );
          expect(pill.isVisible, isFalse);
        },
      );

      testWidgets(
        'hides LoadingMorePill when not on the last video',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
                isLoadingMore: true,
                canLoadMore: true,
              ),
            ),
          );
          await tester.pump();

          final pill = tester.widget<LoadingMorePill>(
            find.byType(LoadingMorePill),
          );
          expect(pill.isVisible, isFalse);
        },
      );

      testWidgets('a hidden loading pill stops scheduling frames', (
        tester,
      ) async {
        Future<void> pumpPill({required bool visible}) => tester.pumpWidget(
          testMaterialApp(home: LoadingMorePill(isVisible: visible)),
        );

        await pumpPill(visible: true);
        await tester.pump();
        expect(tester.binding.transientCallbackCount, greaterThan(0));

        await pumpPill(visible: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));

        expect(tester.binding.transientCallbackCount, 0);

        await pumpPill(visible: true);
        await tester.pump();
        expect(tester.binding.transientCallbackCount, greaterThan(0));
      });

      testWidgets(
        'LoadingMorePill renders localized feedLoadingMore copy when visible',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
                currentIndex: videos.length - 1,
                isLoadingMore: true,
                canLoadMore: true,
              ),
            ),
          );
          await tester.pump();

          final loadingMoreText = lookupAppLocalizations(
            const Locale('en'),
          ).feedLoadingMore;
          expect(find.text(loadingMoreText), findsOneWidget);
        },
      );

      testWidgets(
        'navigator.maybePop fires when status becomes emptyAfterRemoval',
        (tester) async {
          var popCount = 0;
          final observer = _PopCountingObserver(onPop: () => popCount++);

          final videos = createTestVideos(count: 1);
          final initialState = FullscreenFeedState(
            status: FullscreenFeedStatus.ready,
            videos: videos,
          );
          final emptyState = FullscreenFeedState(
            status: FullscreenFeedStatus.emptyAfterRemoval,
            removedVideoIds: {videos.first.id},
          );
          final controller = StreamController<FullscreenFeedState>();
          addTearDown(controller.close);
          whenListen(mockBloc, controller.stream, initialState: initialState);

          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              navigatorObservers: [observer],
              home: Builder(
                builder: (context) {
                  return Scaffold(
                    body: ElevatedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => MultiBlocProvider(
                            providers: [
                              BlocProvider<FullscreenFeedBloc>.value(
                                value: mockBloc,
                              ),
                              BlocProvider<VideoVolumeCubit>.value(
                                value: videoVolumeCubit,
                              ),
                              BlocProvider<VideoPlaybackStatusCubit>(
                                create: (_) => VideoPlaybackStatusCubit(),
                              ),
                            ],
                            child:
                                BlocListener<
                                  FullscreenFeedBloc,
                                  FullscreenFeedState
                                >(
                                  listenWhen: (prev, curr) =>
                                      prev.status != curr.status &&
                                      curr.status ==
                                          FullscreenFeedStatus
                                              .emptyAfterRemoval,
                                  listener: (ctx, _) {
                                    Navigator.of(ctx).maybePop();
                                  },
                                  child: const Scaffold(body: Text('on-feed')),
                                ),
                          ),
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  );
                },
              ),
            ),
          );

          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
          expect(find.text('on-feed'), findsOneWidget);

          controller.add(emptyState);
          await tester.pumpAndSettle();

          expect(popCount, greaterThanOrEqualTo(1));
          expect(find.text('on-feed'), findsNothing);
        },
      );

      testWidgets(
        'dispatches FullscreenFeedVideoUnavailable when playback status '
        'becomes notFound',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
              ),
            ),
          );

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );

          cubit.report(videos.first.id, PlaybackStatus.notFound);
          await tester.pump();

          verify(
            () => mockBloc.add(FullscreenFeedVideoUnavailable(videos.first.id)),
          ).called(1);
        },
      );

      testWidgets(
        'does not dispatch unavailable event when video is already removed',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
                removedVideoIds: {videos.first.id},
              ),
            ),
          );

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );

          cubit.report(videos.first.id, PlaybackStatus.notFound);
          await tester.pump();

          verifyNever(
            () =>
                mockBloc.add(any(that: isA<FullscreenFeedVideoUnavailable>())),
          );
        },
      );

      testWidgets(
        'does not dispatch unavailable event for non-notFound statuses',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
              ),
            ),
          );

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );

          cubit.report(videos.first.id, PlaybackStatus.forbidden);
          await tester.pump();

          verifyNever(
            () =>
                mockBloc.add(any(that: isA<FullscreenFeedVideoUnavailable>())),
          );
        },
      );

      testWidgets(
        'dispatches FullscreenFeedVideoUnavailable for a preloaded upcoming '
        'video that fails with notFound or generic',
        (tester) async {
          final videos = createTestVideos();

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
              ),
            ),
          );

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );

          cubit.report(videos[1].id, PlaybackStatus.notFound);
          await tester.pump();
          cubit.report(videos[2].id, PlaybackStatus.generic);
          await tester.pump();

          verify(
            () => mockBloc.add(FullscreenFeedVideoUnavailable(videos[1].id)),
          ).called(1);
          verify(
            () => mockBloc.add(FullscreenFeedVideoUnavailable(videos[2].id)),
          ).called(1);
        },
      );

      testWidgets(
        'dispatches FullscreenFeedVideoUnavailable when active video enters '
        'generic error status and deduplicates within the same streak',
        (tester) async {
          final videos = createTestVideos(count: 2);

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
              ),
            ),
          );

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );

          cubit.report(videos.first.id, PlaybackStatus.generic);
          await tester.pump();
          cubit.report(videos.first.id, PlaybackStatus.notFound);
          await tester.pump();

          verify(
            () => mockBloc.add(FullscreenFeedVideoUnavailable(videos.first.id)),
          ).called(1);
        },
      );

      testWidgets(
        're-dispatches FullscreenFeedVideoUnavailable when a previously failed '
        'video heals outside the preload window and fails again',
        (tester) async {
          final videos = [
            ...createTestVideos(),
            createTestVideoEvent(
              id:
                  'd4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9'
                  'b0c1d2e3f4a5b6c7d8e9f0a1b2c3d4e5',
              pubkey: testPubkey,
              videoUrl: 'https://example.com/video4.mp4',
            ),
          ];
          final controller = StreamController<FullscreenFeedState>.broadcast();
          addTearDown(controller.close);
          final stateAtIndex1 = FullscreenFeedState(
            status: FullscreenFeedStatus.ready,
            videos: videos,
            currentIndex: 1,
          );
          final stateAtIndex0 = FullscreenFeedState(
            status: FullscreenFeedStatus.ready,
            videos: videos,
          );
          whenListen(mockBloc, controller.stream, initialState: stateAtIndex1);

          await tester.pumpWidget(
            testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              home: buildContent(),
            ),
          );
          await tester.pump();

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );

          // video4 (index 3) is inside the preload window (1..3) and fails.
          cubit.report(videos[3].id, PlaybackStatus.generic);
          await tester.pump();
          verify(
            () => mockBloc.add(FullscreenFeedVideoUnavailable(videos[3].id)),
          ).called(1);

          // Move back to index 0 so video4 (index 3) sits outside 0..2,
          // then let it heal and fail again while still out of window.
          controller.add(stateAtIndex0);
          await tester.pump();
          cubit.report(videos[3].id, PlaybackStatus.ready);
          await tester.pump();
          cubit.report(videos[3].id, PlaybackStatus.notFound);
          await tester.pump();

          // Return to index 1 so video4 re-enters the window — must dispatch
          // a second time instead of staying suppressed by the prior streak.
          controller.add(stateAtIndex1);
          await tester.pump();

          verify(
            () => mockBloc.add(FullscreenFeedVideoUnavailable(videos[3].id)),
          ).called(1);
        },
      );

      testWidgets(
        'keeps third-party forbidden playback errors retryable in pooled feed',
        (tester) async {
          final nativePlayer = _NativePlayerHarness(tester)..install();
          addTearDown(nativePlayer.dispose);
          final l10n = lookupAppLocalizations(const Locale('en'));
          final video = createTestVideoEvent(
            id: testVideoId1,
            pubkey: testPubkey,
            videoUrl: 'https://cdn.example.com/video.mp4',
          );

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: [video],
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          await nativePlayer.sendEvent(0, const <Object?, Object?>{
            'status': 'error',
            'errorCode': 'network_error',
            'errorMessage': 'HTTP 403 Forbidden',
          });
          await tester.pump();
          await tester.pump();

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );
          expect(cubit.state.statusFor(video.id), PlaybackStatus.generic);
          expect(find.byType(ModeratedContentOverlay), findsNothing);
          expect(find.text(l10n.videoErrorPlayback), findsOneWidget);
          expect(find.text(l10n.videoErrorContentRestricted), findsNothing);
          expect(find.text(l10n.videoErrorRetry), findsOneWidget);

          await tester.tap(find.text(l10n.videoErrorRetry));
          await tester.pump();

          expect(cubit.state.statusFor(video.id), PlaybackStatus.ready);
          expect(find.byType(ModeratedContentOverlay), findsNothing);
        },
      );

      testWidgets(
        'acknowledges pendingSkipTarget when the BLoC signals a skip',
        (tester) async {
          final videos = createTestVideos();
          final initialState = FullscreenFeedState(
            status: FullscreenFeedStatus.ready,
            videos: videos,
          );
          final skipState = FullscreenFeedState(
            status: FullscreenFeedStatus.ready,
            videos: videos,
            removedVideoIds: {videos.first.id},
            pendingSkipTarget: 1,
          );

          whenListen(
            mockBloc,
            Stream.fromIterable([initialState, skipState]),
            initialState: initialState,
          );

          await tester.pumpWidget(buildSubject(state: initialState));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          verify(
            () => mockBloc.add(const FullscreenFeedSkipAcknowledged()),
          ).called(1);
        },
      );

      testWidgets('a series cuts straight to the pending skip target', (
        tester,
      ) async {
        final videos = createTestVideos();
        final initialState = FullscreenFeedState(
          status: FullscreenFeedStatus.ready,
          videos: videos,
        );
        await tester.pumpWidget(
          buildSubject(state: initialState, replaceInPlaceOnAdvance: true),
        );
        await tester.pump();
        final feed = tester.state<InfiniteVideoFeedState>(
          find.byType(InfiniteVideoFeed),
        );
        final positions = <double>[];
        feed.pagePositionListenable.addListener(
          () => positions.add(feed.pagePositionListenable.value),
        );

        stateController.add(
          FullscreenFeedState(
            status: FullscreenFeedStatus.ready,
            videos: videos,
            removedVideoIds: {videos.first.id},
            pendingSkipTarget: 1,
          ),
        );
        await tester.pump();

        expect(feed.currentIndex, equals(1));
        expect(positions, equals([1.0]));
        await tester.pump(const Duration(milliseconds: 400));
        expect(positions, equals([1.0]));
        verify(
          () => mockBloc.add(const FullscreenFeedSkipAcknowledged()),
        ).called(1);
      });

      testWidgets(
        'verify age retries playback with viewer auth headers',
        (tester) async {
          const sha256 =
              'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
          const videoUrl = 'https://media.divine.video/$sha256/720p.mp4';
          const headers = {'Authorization': 'Nostr fullscreen-token'};
          final nativePlayer = _NativePlayerHarness(tester)..install();
          addTearDown(nativePlayer.dispose);
          final mockMediaAuthInterceptor = MockMediaAuthInterceptor();
          final video = createTestVideoEvent(
            id: testVideoId1,
            pubkey: testPubkey,
            videoUrl: videoUrl,
            sha256: sha256,
          );

          when(
            () => mockMediaAuthInterceptor.handleUnauthorizedMedia(
              context: any(named: 'context'),
              sha256Hash: sha256,
              url: videoUrl,
              serverUrl: 'https://media.divine.video',
              category: 'video',
            ),
          ).thenAnswer((_) async => const ViewerAuthAuthorized(headers));

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: [video],
              ),
              additionalOverrides: [
                mediaAuthInterceptorProvider.overrideWithValue(
                  mockMediaAuthInterceptor,
                ),
              ],
            ),
          );
          await tester.pump();

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );
          cubit.report(video.id, PlaybackStatus.ageRestricted);
          await tester.pump();

          final l10n = lookupAppLocalizations(const Locale('en'));

          expect(find.byType(ModeratedContentOverlay), findsOneWidget);
          expect(
            find.text(l10n.videoErrorVerifyAgeButton),
            findsOneWidget,
          );

          await tester.tap(find.text(l10n.videoErrorVerifyAgeButton));
          await tester.pump();
          await tester.pump();

          verify(
            () => mockMediaAuthInterceptor.handleUnauthorizedMedia(
              context: any(named: 'context'),
              sha256Hash: sha256,
              url: videoUrl,
              serverUrl: 'https://media.divine.video',
              category: 'video',
            ),
          ).called(1);
          expect(cubit.state.statusFor(video.id), PlaybackStatus.ready);
          expect(
            nativePlayer.setClipsArguments,
            contains(
              predicate<Map<Object?, Object?>>((arguments) {
                final clips = arguments['clips'];
                if (clips is! List || clips.isEmpty) return false;
                final clip = clips.first;
                if (clip is! Map || clip['uri'] != videoUrl) {
                  return false;
                }
                final httpHeaders = clip['httpHeaders'];
                return httpHeaders is Map &&
                    httpHeaders['Authorization'] == headers['Authorization'];
              }),
            ),
          );
        },
      );

      testWidgets(
        'verify age authenticates the optimized source for a bare-hash URL',
        (tester) async {
          const sha256 =
              'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
          // Production events carry the bare blob URL; the pooled feed resolves
          // playback to the optimized .../720p.mp4 variant. The retry must
          // authenticate that resolved source, not just the bare event URL.
          const videoUrl = 'https://media.divine.video/$sha256';
          const optimizedUrl = 'https://media.divine.video/$sha256/720p.mp4';
          const headers = {'Authorization': 'Nostr fullscreen-token'};
          final nativePlayer = _NativePlayerHarness(tester)..install();
          addTearDown(nativePlayer.dispose);
          final mockMediaAuthInterceptor = MockMediaAuthInterceptor();
          final video = createTestVideoEvent(
            id: testVideoId1,
            pubkey: testPubkey,
            videoUrl: videoUrl,
            sha256: sha256,
          );

          when(
            () => mockMediaAuthInterceptor.handleUnauthorizedMedia(
              context: any(named: 'context'),
              sha256Hash: sha256,
              url: videoUrl,
              serverUrl: 'https://media.divine.video',
              category: 'video',
            ),
          ).thenAnswer((_) async => const ViewerAuthAuthorized(headers));

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: [video],
              ),
              additionalOverrides: [
                mediaAuthInterceptorProvider.overrideWithValue(
                  mockMediaAuthInterceptor,
                ),
              ],
            ),
          );
          await tester.pump();

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );
          cubit.report(video.id, PlaybackStatus.ageRestricted);
          await tester.pump();

          final l10n = lookupAppLocalizations(const Locale('en'));

          await tester.tap(find.text(l10n.videoErrorVerifyAgeButton));
          await tester.pump();
          await tester.pump();

          expect(cubit.state.statusFor(video.id), PlaybackStatus.ready);
          // The resolved optimized source — not the bare event URL — must carry
          // the viewer auth header on retry.
          expect(
            nativePlayer.setClipsArguments,
            contains(
              predicate<Map<Object?, Object?>>((arguments) {
                final clips = arguments['clips'];
                if (clips is! List || clips.isEmpty) return false;
                final clip = clips.first;
                if (clip is! Map || clip['uri'] != optimizedUrl) {
                  return false;
                }
                final httpHeaders = clip['httpHeaders'];
                return httpHeaders is Map &&
                    httpHeaders['Authorization'] == headers['Authorization'];
              }),
            ),
          );
        },
      );
    });

    group('auto advance', () {
      testWidgets('mounts the playback settings popover trigger', (
        tester,
      ) async {
        final videos = createTestVideos();

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(FeedSettingsMenu), findsOneWidget);
      });

      testWidgets('series settings offer Auto under reduced motion', (
        tester,
      ) async {
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(),
            ),
            replaceInPlaceOnAdvance: true,
          ),
        );
        await tester.pump();
        await tester.tap(find.byType(FeedSettingsMenu));
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        final toggle = find.bySemanticsLabel(l10n.videoActionEnableAutoAdvance);
        expect(toggle, findsOneWidget);
        await tester.tap(toggle);
        await tester.pump();
        final cubit = BlocProvider.of<FeedAutoAdvanceCubit>(
          tester.element(find.byType(FeedSettingsMenu)),
        );
        expect(cubit.state.enabled, isTrue);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('only turning reactions on turns Auto off', (tester) async {
        SharedPreferences.setMockInitialValues({
          FeedReactionsCubit.prefsKey: true,
        });
        final reactions = FeedReactionsCubit(
          sharedPreferences: await SharedPreferences.getInstance(),
        );
        addTearDown(reactions.close);
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(),
            ),
            wrapContent: (content) => BlocProvider<FeedReactionsCubit>.value(
              value: reactions,
              child: content,
            ),
          ),
        );
        await tester.pump();
        final auto = BlocProvider.of<FeedAutoAdvanceCubit>(
          tester.element(find.byType(FeedSettingsMenu)),
        )..toggle();

        await reactions.setEnabled(enabled: false);
        await tester.pump();
        expect(auto.state.enabled, isTrue);

        await reactions.setEnabled(enabled: true);
        await tester.pump();
        expect(auto.state.enabled, isFalse);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('shows owner edit and delete actions in the more menu', (
        tester,
      ) async {
        final videos = createTestVideos();
        final mockAuth = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: testPubkey,
        );

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
            mockAuthService: mockAuth,
          ),
        );
        await tester.pump();

        await tester.tap(find.byType(FeedSettingsMenu));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Edit Video'), findsOneWidget);
        expect(find.text('Delete Video'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.pump(Duration.zero);
      });

      testWidgets(
        'hides owner edit and delete actions for non-owned videos in the more menu',
        (tester) async {
          final videos = createTestVideos();
          final mockAuth = createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: otherPubkey,
          );

          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: videos,
              ),
              mockAuthService: mockAuth,
            ),
          );
          await tester.pump();

          await tester.tap(find.byType(FeedSettingsMenu));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(find.text('Edit Video'), findsNothing);
          expect(find.text('Delete Video'), findsNothing);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await tester.pump(Duration.zero);
        },
      );

      testWidgets('requests pagination at the end when more content exists', (
        tester,
      ) async {
        final videos = createTestVideos();

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
              currentIndex: videos.length - 1,
              canLoadMore: true,
            ),
          ),
        );
        await tester.pump();

        final cubit = BlocProvider.of<FeedAutoAdvanceCubit>(
          tester.element(find.byType(FeedSettingsMenu)),
        );
        cubit.toggle();

        nativeFeed(tester).onVideoLoopCompleted?.call(videos.length - 1);
        await tester.pump();

        verify(
          () => mockBloc.add(const FullscreenFeedLoadMoreRequested()),
        ).called(1);
      });

      testWidgets('reduced motion holds a sliding feed opened with Auto on', (
        tester,
      ) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(),
            ),
            autoAdvance: true,
          ),
        );
        await tester.pump();
        nativeFeed(tester).onVideoLoopCompleted!(0);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        verifyNever(() => mockBloc.add(const FullscreenFeedIndexChanged(1)));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets(
        'reduced motion lets an in-place series opened with Auto on advance',
        (tester) async {
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
          await tester.pumpWidget(
            buildSubject(
              state: FullscreenFeedState(
                status: FullscreenFeedStatus.ready,
                videos: createTestVideos(),
              ),
              replaceInPlaceOnAdvance: true,
              autoAdvance: true,
            ),
          );
          await tester.pump();
          nativeFeed(tester).onVideoLoopCompleted!(0);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          verify(
            () => mockBloc.add(const FullscreenFeedIndexChanged(1)),
          ).called(1);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );

      for (final autoAdvance in [true, false]) {
        testWidgets(
          autoAdvance
              ? 'a feed opened with Auto on moves on when a video ends'
              : 'a feed opened without Auto stays on a video that ends',
          (tester) async {
            await tester.pumpWidget(
              buildSubject(
                state: FullscreenFeedState(
                  status: FullscreenFeedStatus.ready,
                  videos: createTestVideos(),
                ),
                autoAdvance: autoAdvance,
              ),
            );
            await tester.pump();

            nativeFeed(tester).onVideoLoopCompleted?.call(0);
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));

            void movedOn() => mockBloc.add(const FullscreenFeedIndexChanged(1));
            if (autoAdvance) {
              verify(movedOn).called(1);
            } else {
              verifyNever(movedOn);
            }
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      }

      testWidgets('Auto holds an episode while its settings menu is open', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: createTestVideos(),
            ),
            replaceInPlaceOnAdvance: true,
            autoAdvance: true,
          ),
        );
        await tester.pump();
        await tester.tap(find.byType(FeedSettingsMenu));
        await tester.pump();

        nativeFeed(tester).onVideoLoopCompleted!(0);
        await tester.pump();
        void movedOn() => mockBloc.add(const FullscreenFeedIndexChanged(1));
        verifyNever(movedOn);

        await tester.tapAt(const Offset(10, 300));
        await tester.pump();
        nativeFeed(tester).onVideoLoopCompleted!(0);
        await tester.pump();
        verify(movedOn).called(1);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('non-swipe interactions suppress auto advance', (
        tester,
      ) async {
        final videos = createTestVideos();

        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
          ),
        );
        await tester.pump();

        final cubit = BlocProvider.of<FeedAutoAdvanceCubit>(
          tester.element(find.byType(FeedSettingsMenu)),
        );
        cubit.toggle();

        await tester.tap(find.byType(LikeActionButton).first);
        await tester.pump();

        nativeFeed(tester).onVideoLoopCompleted?.call(0);
        await tester.pump();

        verifyNever(
          () => mockBloc.add(const FullscreenFeedIndexChanged(1)),
        );
      });
    });

    group('feed-tuning undo', () {
      testWidgets('a fullscreen tuning swipe records deliberate depth', (
        tester,
      ) async {
        final analytics = RecordingConsumptionAnalytics();
        addTearDown(analytics.dispose);
        final videos = createTestVideos(count: 2);
        await tester.pumpWidget(
          buildSubject(
            state: FullscreenFeedState(
              status: FullscreenFeedStatus.ready,
              videos: videos,
            ),
            additionalOverrides: [
              consumptionAnalyticsTrackerProvider.overrideWithValue(
                ConsumptionAnalyticsTracker(analytics: () => analytics),
              ),
              isFeatureEnabledProvider(FeatureFlag.feedTuning)
                  .overrideWith((_) => true),
            ],
          ),
        );
        await tester.pump();
        await tester.drag(
          find.byType(FeedTuningSwipeOverlay),
          const Offset(200, 0),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(analytics.events, hasLength(1));
        expect(analytics.events.single.name, 'feed_depth_recorded');
        expect(analytics.events.single.parameters['depth'], 2);
        verify(
          () => mockBloc.add(
            FullscreenFeedTuningSwipeCommitted(
              videoId: videos.first.id,
              direction: FeedTuningDirection.more,
            ),
          ),
        ).called(1);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      });

      testWidgets(
        'does not crash when Undo is tapped after the screen unmounts',
        (tester) async {
          // Regression for a FATAL Crashlytics crash: the tuning receipt lives
          // in the app-level ScaffoldMessenger and outlives this screen.
          // Popping the feed while the receipt is visible, then tapping Undo,
          // called `context.read` on the unmounted State — a null-check on the
          // dead element.
          final initialState = FullscreenFeedState();
          final controller = StreamController<FullscreenFeedState>();
          addTearDown(controller.close);
          when(() => mockBloc.state).thenReturn(initialState);
          whenListen(mockBloc, controller.stream, initialState: initialState);

          final showContent = ValueNotifier<bool>(true);
          addTearDown(showContent.dispose);

          await tester.pumpWidget(
            testMaterialApp(
              mockProfileRepository: mockProfileRepository,
              mockNip05VerificationService: mockNip05VerificationService,
              // A persistent Scaffold keeps a registered target on the
              // app-level messenger after the feed unmounts — mirroring the
              // underlying route that remains when the fullscreen feed pops.
              home: Scaffold(
                body: ValueListenableBuilder<bool>(
                  valueListenable: showContent,
                  builder: (context, show, _) =>
                      show ? buildContent() : const SizedBox.shrink(),
                ),
              ),
            ),
          );
          await tester.pump();

          controller.add(
            initialState.copyWith(
              lastTuningAction: const FullscreenFeedTuningAction(
                videoId: testVideoId1,
                direction: FeedTuningDirection.less,
                sequence: 1,
                publishedEventId: 'published-tuning-event-id',
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1)); // reveal animation

          final undoLabel = lookupAppLocalizations(
            const Locale('en'),
          ).feedTuningUndo;
          expect(find.text(undoLabel), findsOneWidget);

          // Pop the feed: unmount FullscreenFeedContent while the
          // messenger-owned receipt stays on screen.
          showContent.value = false;
          await tester.pump();
          expect(find.text(undoLabel), findsOneWidget);

          await tester.tap(find.text(undoLabel));
          await tester.pump();

          expect(tester.takeException(), isNull);
        },
      );
    });

    group('leaving while a video is being confirmed unavailable', () {
      for (final verdict in [
        FeedUnavailability.sessionOnly,
        FeedUnavailability.persistent,
      ]) {
        testWidgets(
          'pending $verdict confirmation removes from the replacement service',
          (tester) async {
            final video = createTestVideos(count: 1).single;
            final confirmation = Completer<FeedUnavailability>();
            final guard = _MockDeadMediaFeedGuard();
            when(
              () => guard.isConfirmedUnavailable(
                videoId: any(named: 'videoId'),
                videoUrl: any(named: 'videoUrl'),
                explicitSha256: any(named: 'explicitSha256'),
              ),
            ).thenAnswer((_) => confirmation.future);
            final tracker = _MockBrokenVideoTracker();
            when(() => tracker.isVideoBroken(any())).thenReturn(false);
            when(
              () => tracker.markedVideoIds,
            ).thenAnswer((_) => const Stream<String>.empty());
            when(() => tracker.brokenVideoIds).thenReturn(const []);
            when(() => tracker.markVideoBroken(any(), any()))
                .thenAnswer((_) async {});
            final oldService = createMockVideoEventService();
            final newService = createMockVideoEventService();
            final repository = _MockDiscoveryVideosRepository();
            stubVideoVisibility(repository);
            var currentService = oldService;
            await tester.pumpWidget(
              BlocProvider<VideoVolumeCubit>.value(
                value: videoVolumeCubit,
                child: testMaterialApp(
                  mockProfileRepository: mockProfileRepository,
                  mockNip05VerificationService: mockNip05VerificationService,
                  additionalOverrides: [
                    videosRepositoryProvider.overrideWithValue(repository),
                    videoEventServiceProvider.overrideWith(
                      (ref) => currentService,
                    ),
                    brokenVideoTrackerProvider.overrideWith(
                      (ref) async => tracker,
                    ),
                    deadMediaFeedGuardProvider.overrideWith(
                      (ref) async => guard,
                    ),
                  ],
                  home: PooledFullscreenVideoFeedScreen(
                    source: SingleVideoViewSource(video),
                    feedRepository: StaticFeedRepository(),
                    initialIndex: 0,
                  ),
                ),
              ),
            );
            await tester.pump();
            final element = tester.element(find.byType(FullscreenFeedContent));
            final container = ProviderScope.containerOf(element);
            final bloc = BlocProvider.of<FullscreenFeedBloc>(element);
            bloc.add(FullscreenFeedVideoUnavailable(video.id));
            await tester.pump();
            verify(
              () => guard.isConfirmedUnavailable(
                videoId: video.id,
                videoUrl: video.videoUrl,
                explicitSha256: video.sha256,
              ),
            ).called(1);

            currentService = newService;
            container.invalidate(videoEventServiceProvider);
            expect(container.read(videoEventServiceProvider), same(newService));
            await tester.pump();
            confirmation.complete(verdict);
            await tester.pump();

            verify(() => newService.removeVideoCompletely(video.id)).called(1);
            verifyNever(() => oldService.removeVideoCompletely(any()));
            if (verdict == FeedUnavailability.persistent) {
              verify(() => newService.removeVideoEventCompletely(video))
                  .called(1);
              verifyNever(() => oldService.removeVideoEventCompletely(any()));
            }
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets(
        'a confirmation that lands after the feed is closed reports nothing',
        (tester) async {
          // Regression (#9341): the callbacks handed to the real bloc closed
          // over this widget's `ref`. The guard round trip outlives a popped
          // route, so the resumed handler read `ref` on a dead element and
          // filed a Reportable<StateError> through the bloc observer.
          final observer = _FeedBlocErrorObserver();
          final previousObserver = Bloc.observer;
          Bloc.observer = observer;
          addTearDown(() => Bloc.observer = previousObserver);

          final video = createTestVideos(count: 1).single;
          final confirmation = Completer<FeedUnavailability>();
          final guard = _MockDeadMediaFeedGuard();
          when(
            () => guard.isConfirmedUnavailable(
              videoId: any(named: 'videoId'),
              videoUrl: any(named: 'videoUrl'),
              explicitSha256: any(named: 'explicitSha256'),
            ),
          ).thenAnswer((_) => confirmation.future);
          final tracker = _MockBrokenVideoTracker();
          when(() => tracker.isVideoBroken(any())).thenReturn(false);
          when(
            () => tracker.markedVideoIds,
          ).thenAnswer((_) => const Stream<String>.empty());
          when(() => tracker.brokenVideoIds).thenReturn(const []);
          final videoEventService = createMockVideoEventService();
          final repository = _MockDiscoveryVideosRepository();
          stubVideoVisibility(repository);

          await tester.pumpWidget(
            // The volume cubit lives above the app's navigator; the pushed
            // route reads it from there.
            BlocProvider<VideoVolumeCubit>.value(
              value: videoVolumeCubit,
              child: testMaterialApp(
                mockProfileRepository: mockProfileRepository,
                mockNip05VerificationService: mockNip05VerificationService,
                mockVideoEventService: videoEventService,
                additionalOverrides: [
                  videosRepositoryProvider.overrideWithValue(repository),
                  brokenVideoTrackerProvider.overrideWith(
                    (ref) async => tracker,
                  ),
                  deadMediaFeedGuardProvider.overrideWith((ref) async => guard),
                ],
                home: Builder(
                  builder: (context) => Scaffold(
                    body: ElevatedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PooledFullscreenVideoFeedScreen(
                            source: SingleVideoViewSource(video),
                            feedRepository: StaticFeedRepository(),
                            initialIndex: 0,
                          ),
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('open'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(FeedVideos), findsOneWidget);

          // The player reports the video missing; the bloc asks the guard and
          // waits for its verdict.
          final bloc = BlocProvider.of<FullscreenFeedBloc>(
            tester.element(find.byType(FullscreenFeedContent)),
          );
          bloc.add(FullscreenFeedVideoUnavailable(video.id));
          await tester.pump();
          verify(
            () => guard.isConfirmedUnavailable(
              videoId: video.id,
              videoUrl: video.videoUrl,
              explicitSha256: video.sha256,
            ),
          ).called(1);

          // The user backs out before the guard answers.
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(FullscreenFeedContent), findsNothing);

          confirmation.complete(FeedUnavailability.sessionOnly);
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(observer.errors, isEmpty);
          // The verdict still purges the video from the shared caches.
          verify(
            () => videoEventService.removeVideoCompletely(video.id),
          ).called(1);
        },
      );

      testWidgets(
        'confirms failed fullscreen videos only through FullscreenFeedBloc '
        'without duplicate FeedVideos guard probes',
        (tester) async {
          final videos = createTestVideos(count: 2);
          final guard = _MockDeadMediaFeedGuard();
          when(
            () => guard.isConfirmedUnavailable(
              videoId: any(named: 'videoId'),
              videoUrl: any(named: 'videoUrl'),
              explicitSha256: any(named: 'explicitSha256'),
            ),
          ).thenAnswer((_) async => FeedUnavailability.none);
          when(
            () => guard.confirmAndMarkMissing(
              videoId: any(named: 'videoId'),
              videoUrl: any(named: 'videoUrl'),
              explicitSha256: any(named: 'explicitSha256'),
            ),
          ).thenAnswer((_) async => false);
          final tracker = _MockBrokenVideoTracker();
          when(() => tracker.isVideoBroken(any())).thenReturn(false);
          when(
            () => tracker.markedVideoIds,
          ).thenAnswer((_) => const Stream<String>.empty());
          when(() => tracker.brokenVideoIds).thenReturn(const []);
          final videoEventService = createMockVideoEventService();
          final repository = _MockDiscoveryVideosRepository();
          stubVideoVisibility(repository);

          await tester.pumpWidget(
            BlocProvider<VideoVolumeCubit>.value(
              value: videoVolumeCubit,
              child: testMaterialApp(
                mockProfileRepository: mockProfileRepository,
                mockNip05VerificationService: mockNip05VerificationService,
                mockVideoEventService: videoEventService,
                additionalOverrides: [
                  videosRepositoryProvider.overrideWithValue(repository),
                  brokenVideoTrackerProvider.overrideWith(
                    (ref) async => tracker,
                  ),
                  deadMediaFeedGuardProvider.overrideWith((ref) async => guard),
                ],
                home: PooledFullscreenVideoFeedScreen(
                  source: VideoListViewSource(videos),
                  feedRepository: StaticFeedRepository(),
                  initialIndex: 0,
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(
            tester.element(find.byType(FullscreenFeedContent)),
          );

          cubit.report(videos[0].id, PlaybackStatus.notFound);
          await tester.pump();
          cubit.report(videos[1].id, PlaybackStatus.notFound);
          await tester.pump();

          verify(
            () => guard.isConfirmedUnavailable(
              videoId: videos[0].id,
              videoUrl: videos[0].videoUrl,
              explicitSha256: videos[0].sha256,
            ),
          ).called(1);
          verify(
            () => guard.isConfirmedUnavailable(
              videoId: videos[1].id,
              videoUrl: videos[1].videoUrl,
              explicitSha256: videos[1].sha256,
            ),
          ).called(1);
          verifyNever(
            () => guard.confirmAndMarkMissing(
              videoId: any(named: 'videoId'),
              videoUrl: any(named: 'videoUrl'),
              explicitSha256: any(named: 'explicitSha256'),
            ),
          );
        },
      );

      testWidgets(
        'confirms a preloaded video that failed before the dead-media guard '
        'initialized once the guard resolves',
        (tester) async {
          final videos = createTestVideos(count: 2);
          final guardCompleter = Completer<DeadMediaFeedGuard>();
          final guard = _MockDeadMediaFeedGuard();
          when(
            () => guard.isConfirmedUnavailable(
              videoId: any(named: 'videoId'),
              videoUrl: any(named: 'videoUrl'),
              explicitSha256: any(named: 'explicitSha256'),
            ),
          ).thenAnswer((_) async => FeedUnavailability.persistent);
          when(
            () => guard.confirmAndMarkMissing(
              videoId: any(named: 'videoId'),
              videoUrl: any(named: 'videoUrl'),
              explicitSha256: any(named: 'explicitSha256'),
            ),
          ).thenAnswer((_) async => false);
          final tracker = _MockBrokenVideoTracker();
          when(() => tracker.isVideoBroken(any())).thenReturn(false);
          when(
            () => tracker.markedVideoIds,
          ).thenAnswer((_) => const Stream<String>.empty());
          when(() => tracker.brokenVideoIds).thenReturn(const []);
          when(
            () => tracker.markVideoBroken(any(), any()),
          ).thenAnswer((_) async {});
          final videoEventService = createMockVideoEventService();
          final repository = _MockDiscoveryVideosRepository();
          stubVideoVisibility(repository);

          await tester.pumpWidget(
            BlocProvider<VideoVolumeCubit>.value(
              value: videoVolumeCubit,
              child: testMaterialApp(
                mockProfileRepository: mockProfileRepository,
                mockNip05VerificationService: mockNip05VerificationService,
                mockVideoEventService: videoEventService,
                additionalOverrides: [
                  videosRepositoryProvider.overrideWithValue(repository),
                  brokenVideoTrackerProvider.overrideWith(
                    (ref) async => tracker,
                  ),
                  deadMediaFeedGuardProvider.overrideWith(
                    (ref) => guardCompleter.future,
                  ),
                ],
                home: PooledFullscreenVideoFeedScreen(
                  source: VideoListViewSource(videos),
                  feedRepository: StaticFeedRepository(),
                  initialIndex: 0,
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          final element = tester.element(find.byType(FullscreenFeedContent));
          final cubit = BlocProvider.of<VideoPlaybackStatusCubit>(element);
          final bloc = BlocProvider.of<FullscreenFeedBloc>(element);

          // Preloaded video fails while deadMediaFeedGuardProvider is still
          // initializing; no real confirmation can run yet.
          cubit.report(videos[1].id, PlaybackStatus.notFound);
          await tester.pump();

          verifyNever(
            () => guard.isConfirmedUnavailable(
              videoId: any(named: 'videoId'),
              videoUrl: any(named: 'videoUrl'),
              explicitSha256: any(named: 'explicitSha256'),
            ),
          );
          expect(bloc.state.videos.map((v) => v.id), [
            videos[0].id,
            videos[1].id,
          ]);

          // Guard resolves without any new playback status or index change;
          // the still-failed preload must get one follow-up confirmation and
          // be pruned silently while active video0 stays undisturbed.
          guardCompleter.complete(guard);
          await tester.pump();
          await tester.pump();

          verify(
            () => guard.isConfirmedUnavailable(
              videoId: videos[1].id,
              videoUrl: videos[1].videoUrl,
              explicitSha256: videos[1].sha256,
            ),
          ).called(1);
          verifyNever(
            () => guard.confirmAndMarkMissing(
              videoId: any(named: 'videoId'),
              videoUrl: any(named: 'videoUrl'),
              explicitSha256: any(named: 'explicitSha256'),
            ),
          );
          expect(bloc.state.videos.map((v) => v.id), [videos[0].id]);
          expect(bloc.state.currentIndex, 0);
          expect(bloc.state.pendingSkipTarget, isNull);
        },
      );
    });
  });
}

/// Lets a test start a new analytics session mid-feed.
class _SessionedConsumptionAnalytics extends RecordingConsumptionAnalytics {
  String sessionId = 'first';

  @override
  String get productAnalyticsSessionId => sessionId;
}
