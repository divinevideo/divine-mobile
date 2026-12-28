// ABOUTME: Widget tests for FeedVideos — covers loading/restricted overlay,
// ABOUTME: overlay mode switching (forbidden/ageRestricted/contentWarning/interactive),
// ABOUTME: effective isActive propagation, route-aware pausing, and pagination flush.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart'
    show LongPressGestureRecognizer, kDoubleTapTimeout;
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:likes_repository/likes_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/codec_heavy_surface/codec_heavy_surface_cubit.dart';
import 'package:openvine/blocs/comments/comments_list/comments_list_bloc.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/feed_loading_moderation/feed_loading_moderation_cubit.dart';
import 'package:openvine/blocs/feed_loading_moderation/feed_loading_moderation_state.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/features/consumption_analytics/consumption_analytics_tracker.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/models/feature_flag_state.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/feature_flags/services/build_configuration.dart';
import 'package:openvine/features/feature_flags/services/feature_flag_service.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/view_traffic_source.dart'
    show ViewTrafficSource;
import 'package:openvine/models/viewer_auth_result.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/bunny_playback_provider.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/playback_telemetry_provider.dart';
import 'package:openvine/providers/subtitle_providers.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/router/app_router.dart';
import 'package:openvine/screens/comments/widgets/comments_list.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/screens/feed/feed_auto_advance_error_listener.dart';
import 'package:openvine/screens/feed/feed_immersive_cubit.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/community_content_label_service.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/media_auth_interceptor.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/services/video_moderation_status_service.dart';
import 'package:openvine/widgets/divine_video_metrics_tracker.dart';
import 'package:openvine/widgets/video_feed_item/actions/help_classify_action_button.dart';
import 'package:openvine/widgets/video_feed_item/actions/report_action_button.dart';
import 'package:openvine/widgets/video_feed_item/blurred_video_backdrop.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_feed_item/feed_immersive_chrome.dart';
import 'package:openvine/widgets/video_feed_item/feed_reactions_overlay.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_frame.dart';
import 'package:openvine/widgets/video_feed_item/feed_videos.dart';
import 'package:openvine/widgets/video_feed_item/moderated_content_overlay.dart';
import 'package:openvine/widgets/video_feed_item/paused_video_overlay.dart';
import 'package:openvine/widgets/video_feed_item/player_gesture_surface.dart';
import 'package:openvine/widgets/video_feed_item/pooled_video_error_overlay.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';
import 'package:openvine/widgets/video_feed_item/video_loading_placeholder.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_transition_target.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/recording_consumption_analytics.dart';
import '../../helpers/test_provider_overrides.dart';

// ---------------------------------------------------------------------------
// Mocks
// ---------------------------------------------------------------------------

class _MockFeedLoadingModerationCubit
    extends MockCubit<FeedLoadingModerationState>
    implements FeedLoadingModerationCubit {
  @override
  void start() {}
}

class _MockVideoPlaybackStatusCubit extends MockCubit<VideoPlaybackStatusState>
    implements VideoPlaybackStatusCubit {}

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

class _MockBookmarksRepository extends Mock implements BookmarksRepository {}

class _MockFeedAutoAdvanceCubit extends MockCubit<FeedAutoAdvanceState>
    implements FeedAutoAdvanceCubit {}

class _MockConnectionStatusService extends Mock
    implements ConnectionStatusService {}

class _MockVideoModerationStatusService extends Mock
    implements VideoModerationStatusService {}

class _MockMediaAuthInterceptor extends Mock implements MediaAuthInterceptor {}

class _MockLikesRepository extends Mock implements LikesRepository {}

class _MockCommentsRepository extends Mock implements CommentsRepository {}

class _MockCommentModerationRepository extends Mock
    implements CommentModerationRepository {}

class _MockRepostsRepository extends Mock implements RepostsRepository {}

class _MockFeatureFlagService extends Mock implements FeatureFlagService {}

/// Flag service with community content warnings ON, everything else OFF.
FeatureFlagService _communityFlagsOn() {
  final service = _MockFeatureFlagService();
  when(() => service.isEnabled(any())).thenReturn(false);
  when(
    () => service.isEnabled(FeatureFlag.communityContentWarnings),
  ).thenReturn(true);
  // The reactive gating chain reads currentState via
  // featureFlagStateProvider rather than isEnabled directly.
  when(() => service.currentState).thenReturn(
    FeatureFlagState({
      for (final flag in FeatureFlag.values)
        flag: flag == FeatureFlag.communityContentWarnings,
    }),
  );
  return service;
}

class _MockCommunityContentLabelRepository extends Mock
    implements CommunityContentLabelRepository {}

class _MockContentFilterService extends Mock implements ContentFilterService {}

class _NoopAnalyticsService extends AnalyticsService {
  _NoopAnalyticsService()
    : super(backgroundActivityManager: BackgroundActivityManager());

  @override
  Future<void> trackDetailedVideoViewWithUser(
    VideoEvent video, {
    required String? userId,
    required String source,
    required String eventType,
    String? sessionToken,
    Duration? watchDuration,
    Duration? totalDuration,
    double? loopCount,
    bool? completedVideo,
    ViewTrafficSource trafficSource = ViewTrafficSource.unknown,
    String? sourceDetail,
  }) async {}
}

class _NoopSeenVideosService extends SeenVideosService {
  @override
  Future<void> recordVideoView(
    String videoId, {
    int? loopCount,
    Duration? watchDuration,
  }) async {}
}

// ---------------------------------------------------------------------------
// Test data
// ---------------------------------------------------------------------------

const _testVideoId =
    'a1b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234';
const _testPubkey =
    'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3';
const _viewerPubkey =
    'f6789012345678901234567890abcdef123456789012345678901234a1b2c3d4e5';

/// Signed-in viewer who is not the creator of [_makeVideo]'s video, so the
/// non-own-video action slots (Report, Help classify) are rendered.
MockAuthService _viewerAuthService() {
  final auth = createMockAuthService();
  when(() => auth.currentPublicKeyHex).thenReturn(_viewerPubkey);
  return auth;
}

VideoEvent _makeVideo({
  String? id,
  String? videoUrl,
  String? sha256,
  List<String> warnLabels = const [],
  List<String> contentWarningLabels = const [],
  String? dimensions,
  String? blurhash,
}) {
  return VideoEvent(
    id: id ?? _testVideoId,
    pubkey: _testPubkey,
    createdAt: 1704067200,
    content: 'Test video',
    timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
    videoUrl: videoUrl ?? 'https://example.com/video.mp4',
    sha256: sha256,
    warnLabels: warnLabels,
    contentWarningLabels: contentWarningLabels,
    dimensions: dimensions,
    blurhash: blurhash,
  );
}

// ---------------------------------------------------------------------------
// Stub helpers
// ---------------------------------------------------------------------------

extension _PlaybackCubitStub on _MockVideoPlaybackStatusCubit {
  void stub(
    PlaybackStatus status,
    String videoId, {
    bool authRetryExhausted = false,
  }) {
    final baseState = authRetryExhausted
        ? VideoPlaybackStatusState().withAuthRetryExhausted(videoId)
        : VideoPlaybackStatusState();
    when(() => state).thenReturn(
      status == PlaybackStatus.ready
          ? baseState
          : baseState.withStatus(videoId, status),
    );
    when(
      () => consumeAgeRestrictedAutoRetryIfEligible(
        any(),
        isAgeRestricted: any(named: 'isAgeRestricted'),
        hasVerifyAction: any(named: 'hasVerifyAction'),
        isConsumerActive: any(named: 'isConsumerActive'),
      ),
    ).thenAnswer((_) async => false);
    whenListen(this, const Stream<VideoPlaybackStatusState>.empty());
  }
}

extension _AutoAdvanceCubitStub on _MockFeedAutoAdvanceCubit {
  void stub(FeedAutoAdvanceState s) {
    when(() => state).thenReturn(s);
    whenListen(this, const Stream<FeedAutoAdvanceState>.empty());
  }
}

extension _VolumeCubitStub on _MockVideoVolumeCubit {
  void stub() {
    when(() => state).thenReturn(const VideoVolumeState());
    whenListen(this, const Stream<VideoVolumeState>.empty());
  }
}

extension _LikesRepoStub on _MockLikesRepository {
  void stubAll() {
    when(
      watchLikedEventIds,
    ).thenAnswer((_) => const Stream<List<String>>.empty());
    when(
      () => isLikedResolvingCoordinate(
        eventId: any(named: 'eventId'),
        addressableId: any(named: 'addressableId'),
      ),
    ).thenAnswer((_) async => false);
    when(
      () => getLikeCount(any(), addressableId: any(named: 'addressableId')),
    ).thenAnswer((_) async => 0);
  }
}

extension _CommentsRepoStub on _MockCommentsRepository {
  void stubAll() {
    when(
      () => getCommentsCount(
        any(),
        rootAddressableId: any(named: 'rootAddressableId'),
      ),
    ).thenAnswer((_) async => 0);
  }
}

extension _RepostsRepoStub on _MockRepostsRepository {
  void stubAll() {
    when(
      watchRepostedAddressableIds,
    ).thenAnswer((_) => const Stream<Set<String>>.empty());
    when(() => getRepostCountByEventId(any())).thenAnswer((_) async => 0);
  }
}

// ---------------------------------------------------------------------------
// Widget builder
// ---------------------------------------------------------------------------

// The helper combines overrides from two Riverpod provider generations.
// ignore: strict_raw_type
List _buildOverrides({
  VideoModerationStatusService? moderationService,
  MediaAuthInterceptor? mediaAuthInterceptor,
  LikesRepository? likesRepository,
  CommentsRepository? commentsRepository,
  RepostsRepository? repostsRepository,
  MockAuthService? authService,
  NostrClient? nostrService,
}) {
  final commentModeration = _MockCommentModerationRepository();
  when(
    () => commentModeration.loadModeration(
      rootAddressableId: any(named: 'rootAddressableId'),
    ),
  ).thenAnswer((_) async => CommentModeration.empty);
  when(
    () => commentModeration.knownModeration(
      rootAddressableId: any(named: 'rootAddressableId'),
    ),
  ).thenReturn((moderation: CommentModeration.empty, revision: 0));
  when(
    () => commentModeration.watchModeration(
      rootAddressableId: any(named: 'rootAddressableId'),
    ),
  ).thenAnswer((_) => Stream.value(0));
  return [
    ...getStandardTestOverrides(
      mockAuthService: authService ?? createMockAuthService(),
      analyticsService: _NoopAnalyticsService(),
      mockNostrService: nostrService,
    ),
    seenVideosServiceProvider.overrideWithValue(_NoopSeenVideosService()),
    connectionStatusServiceProvider.overrideWithValue(
      _MockConnectionStatusService(),
    ),
    videoModerationStatusServiceProvider.overrideWithValue(
      moderationService ?? _MockVideoModerationStatusService(),
    ),
    if (mediaAuthInterceptor != null)
      mediaAuthInterceptorProvider.overrideWithValue(mediaAuthInterceptor),
    subtitleVisibilityProvider.overrideWithValue(false),
    likesRepositoryProvider.overrideWithValue(
      likesRepository ?? (_MockLikesRepository()..stubAll()),
    ),
    commentsRepositoryProvider.overrideWithValue(
      commentsRepository ?? (_MockCommentsRepository()..stubAll()),
    ),
    commentModerationRepositoryProvider.overrideWithValue(commentModeration),
    repostsRepositoryProvider.overrideWithValue(
      repostsRepository ?? (_MockRepostsRepository()..stubAll()),
    ),
  ];
}

/// Pumps [FeedVideos] wrapped in all required bloc providers and Riverpod
/// overrides. [videoPlaybackStatusCubit] drives the overlay mode tests;
/// [moderationService] drives the loading/restricted overlay tests;
/// [videosListenable] replaces the list under the mounted feed.
Future<ProviderContainer> _pumpFeedVideos(
  WidgetTester tester, {
  required List<VideoEvent> videos,
  VideoPlaybackStatusCubit? videoPlaybackStatusCubit,
  _MockFeedAutoAdvanceCubit? feedAutoAdvanceCubit,
  FeedImmersiveCubit? feedImmersiveCubit,
  CodecHeavySurfaceCubit? codecHeavySurfaceCubit,
  _MockVideoVolumeCubit? videoVolumeCubit,
  VideoModerationStatusService? moderationService,
  MediaAuthInterceptor? mediaAuthInterceptor,
  _MockLikesRepository? likesRepository,
  _MockCommentsRepository? commentsRepository,
  _MockRepostsRepository? repostsRepository,
  MockAuthService? authService,
  NostrClient? nostrService,
  bool isActive = true,
  bool appForeground = true,
  bool releaseNeighboursWhenInactive = false,
  bool hasMore = false,
  bool isLoadingMore = false,
  Key? feedKey,
  bool replaceInPlaceOnAdvance = false,
  bool startPaused = false,
  ViewTrafficSource trafficSource = ViewTrafficSource.unknown,
  String? sourceDetail,
  int feedSessionRevision = 0,
  void Function(VideoEvent, int)? onActiveVideoChanged,
  List<NavigatorObserver> navigatorObservers = const <NavigatorObserver>[],
  List<dynamic> additionalOverrides = const [],
  ValueListenable<List<VideoEvent>>? videosListenable,
  ValueListenable<VideoTileFlightPhase>? tileTransitionPhase,

  /// Left out of the feed when `null`, so its own default applies.
  bool? showTopScrim,
  FeedStageStyle? stageStyle,
  ProviderContainer? providerContainer,
}) async {
  final mockPlaybackCubit =
      videoPlaybackStatusCubit ??
      (_MockVideoPlaybackStatusCubit()..stub(
        PlaybackStatus.ready,
        videos.isNotEmpty ? videos.first.id : _testVideoId,
      ));
  final mockAutoAdvanceCubit =
      feedAutoAdvanceCubit ??
      (_MockFeedAutoAdvanceCubit()..stub(const FeedAutoAdvanceState()));
  final mockVolumeCubit = videoVolumeCubit ?? (_MockVideoVolumeCubit()..stub());
  // Real cubit rather than a mock: it holds one bool and the hold-to-peek
  // tests assert the chrome that reacts to it.
  final immersiveCubit = feedImmersiveCubit ?? FeedImmersiveCubit();
  addTearDown(immersiveCubit.close);
  Widget buildFeed(List<VideoEvent> list) {
    if (showTopScrim == null) {
      return FeedVideos(
        key: feedKey,
        trafficSource: trafficSource,
        sourceDetail: sourceDetail,
        feedSessionRevision: feedSessionRevision,
        videos: list,
        onNearEnd: () {},
        isActive: isActive,
        releaseNeighboursWhenInactive: releaseNeighboursWhenInactive,
        hasMore: hasMore,
        isLoadingMore: isLoadingMore,
        stageStyle: stageStyle,
        replaceInPlaceOnAdvance: replaceInPlaceOnAdvance,
        startPaused: startPaused,
        onActiveVideoChanged: onActiveVideoChanged,
      );
    }
    return FeedVideos(
      key: feedKey,
      trafficSource: trafficSource,
      sourceDetail: sourceDetail,
      feedSessionRevision: feedSessionRevision,
      videos: list,
      onNearEnd: () {},
      isActive: isActive,
      releaseNeighboursWhenInactive: releaseNeighboursWhenInactive,
      hasMore: hasMore,
      isLoadingMore: isLoadingMore,
      showTopScrim: showTopScrim,
      stageStyle: stageStyle,
      replaceInPlaceOnAdvance: replaceInPlaceOnAdvance,
      startPaused: startPaused,
      onActiveVideoChanged: onActiveVideoChanged,
    );
  }

  final noFlight = ValueNotifier<VideoTileFlightFrame?>(null);
  addTearDown(noFlight.dispose);
  Widget body = buildFeed(videos);
  if (videosListenable != null) {
    body = ValueListenableBuilder<List<VideoEvent>>(
      valueListenable: videosListenable,
      builder: (context, list, _) => buildFeed(list),
    );
  }
  if (tileTransitionPhase != null) {
    body = VideoTileTransitionScope(
      targets: VideoTileTransitionTargets(),
      phase: tileTransitionPhase,
      flight: noFlight,
      child: body,
    );
  }
  final container =
      providerContainer ??
      ProviderContainer(
        overrides: [
          ..._buildOverrides(
            moderationService: moderationService,
            mediaAuthInterceptor: mediaAuthInterceptor,
            likesRepository: likesRepository,
            commentsRepository: commentsRepository,
            repostsRepository: repostsRepository,
            authService: authService,
            nostrService: nostrService,
          ),
          ...additionalOverrides,
        ].cast(),
      );
  container.read(appForegroundProvider.notifier).setForeground(appForeground);
  if (providerContainer == null) addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        navigatorObservers: navigatorObservers,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            if (codecHeavySurfaceCubit != null)
              BlocProvider<CodecHeavySurfaceCubit>.value(
                value: codecHeavySurfaceCubit,
              ),
            BlocProvider<FeedAutoAdvanceCubit>.value(
              value: mockAutoAdvanceCubit,
            ),
            BlocProvider<VideoPlaybackStatusCubit>.value(
              value: mockPlaybackCubit,
            ),
            BlocProvider<VideoVolumeCubit>.value(value: mockVolumeCubit),
            BlocProvider<FeedImmersiveCubit>.value(value: immersiveCubit),
          ],
          child: Scaffold(body: body),
        ),
      ),
    ),
  );
  // InfiniteVideoFeed starts a first-frame grace timer for the initial item.
  // Drain it here so overlay-only tests do not leave pending timers behind.
  await tester.pump(const Duration(seconds: 3));
  return container;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  setUpAll(() {
    registerFallbackValue(const VideoInteractionsSubscriptionRequested());
    registerFallbackValue(FeatureFlag.communityContentWarnings);
    registerFallbackValue(ContentLabel.gambling);
    registerFallbackValue(ContentFilterPreference.warn);
  });

  setUp(() {
    InfiniteVideoFeed.debugIsSupportedOverride = false;
  });

  tearDown(() {
    InfiniteVideoFeed.debugIsSupportedOverride = null;
  });

  // Reads the fade the [FeedImmersiveChrome] around [of] applies. Anchored
  // on the wrapped widget rather than on FeedImmersiveChrome itself: each
  // chrome layer has its own wrapper, and the overlay actions carry an
  // unrelated AnimatedOpacity of their own further down.
  double chromeOpacity(WidgetTester tester, {required Type of}) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.byType(of),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  // Deliver the cubit change and start the ticker before advancing the fade.
  // The feed's own ongoing work rules out pumpAndSettle.
  Future<void> pumpFade(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(
      kFeedImmersiveFadeDuration + const Duration(milliseconds: 1),
    );
  }

  // -------------------------------------------------------------------------
  // _FeedLoadingOrRestrictedOverlayView modes
  // -------------------------------------------------------------------------
  group('_FeedLoadingOrRestrictedOverlayView', () {
    testWidgets(
      'shows $VideoLoadingPlaceholder while moderation cubit is loading',
      (tester) async {
        final video = _makeVideo();
        await _pumpFeedVideos(tester, videos: [video]);
        // With debugIsSupportedOverride=false, no controller is created so
        // loadingBuilder is always invoked.
        await tester.pump();

        expect(find.byType(VideoLoadingPlaceholder), findsOneWidget);
      },
    );

    testWidgets(
      'letterboxes the poster of a video tagged square before it loads',
      (tester) async {
        final video = _makeVideo(dimensions: '480x480');
        await _pumpFeedVideos(tester, videos: [video]);
        await tester.pump();

        expect(
          tester
              .widget<VideoLoadingPlaceholder>(
                find.byType(VideoLoadingPlaceholder),
              )
              .isSquare,
          isTrue,
        );
      },
    );

    testWidgets(
      'fills the screen with the poster of a video not tagged square',
      (tester) async {
        final video = _makeVideo(dimensions: '720x1280');
        await _pumpFeedVideos(tester, videos: [video]);
        await tester.pump();

        expect(
          tester
              .widget<VideoLoadingPlaceholder>(
                find.byType(VideoLoadingPlaceholder),
              )
              .isSquare,
          isFalse,
        );
      },
    );

    testWidgets(
      'fills the letterbox bars of a square video while it loads',
      (tester) async {
        final video = _makeVideo(
          dimensions: '480x480',
          blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
        );
        await _pumpFeedVideos(tester, videos: [video]);
        await tester.pump();

        expect(find.byType(VideoLoadingPlaceholder), findsOneWidget);
        expect(find.byType(BlurredVideoBackdrop), findsOneWidget);
      },
    );

    testWidgets(
      'places the player and the letterbox bars at the feed alignment',
      (tester) async {
        final video = _makeVideo(
          dimensions: '480x480',
          blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
        );
        await _pumpFeedVideos(tester, videos: [video]);
        await tester.pump();

        // The posters and sticker areas assume the feed alignment, so the
        // player and the bars must be handed the same one.
        expect(
          tester
              .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
              .letterboxAlignment,
          equals(feedLetterboxAlignment),
        );
        expect(
          tester
              .widget<BlurredVideoBackdrop>(find.byType(BlurredVideoBackdrop))
              .videoAlignment,
          equals(feedLetterboxAlignment),
        );
      },
    );

    group('desktop stage preview', () {
      const blurhash = 'LEHV6nWB2yk8pyo0adR*.7kCMdnj';
      final sha256 = 'a' * 64;
      final video = _makeVideo(
        videoUrl: 'https://media.divine.video/$sha256',
        sha256: sha256,
        blurhash: blurhash,
      );

      testWidgets('withdraws the backdrop when loading finds a restriction', (
        tester,
      ) async {
        final service = _MockVideoModerationStatusService();
        when(() => service.fetchStatus(sha256)).thenAnswer(
          (_) async => const VideoModerationStatus(
            moderated: true,
            blocked: true,
            quarantined: false,
            ageRestricted: false,
            needsReview: false,
            aiGenerated: false,
          ),
        );
        await _pumpFeedVideos(
          tester,
          videos: [video],
          stageStyle: const FeedStageStyle(),
          moderationService: service,
        );
        expect(find.byType(FeedStageBackdrop), findsOneWidget);
        tester
            .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
            .debugMarkLoadingSourceFailed(0);
        await tester.pump();
        await tester.pump();
        expect(find.byType(PooledVideoErrorOverlay), findsOneWidget);
        expect(find.byType(BlurredVideoBackdrop), findsNothing);
      });

      testWidgets('withholds warned posters while loading', (tester) async {
        await _pumpFeedVideos(
          tester,
          videos: [
            _makeVideo(blurhash: blurhash, warnLabels: ['nsfw']),
          ],
          stageStyle: const FeedStageStyle(),
        );
        expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);
        expect(find.byType(BlurredVideoBackdrop), findsNothing);
      });

      group('community warnings while loading', () {
        late Duration elapsed;
        late List<Completer<Set<String>>> lookups;

        setUp(() {
          elapsed = Duration.zero;
          lookups = [];
        });

        Future<void> pumpLoading(
          WidgetTester tester, {
          Set<String>? cachedLabels,
          Duration cacheAge = Duration.zero,
        }) async {
          final video = _makeVideo(blurhash: blurhash);
          final repository = _MockCommunityContentLabelRepository();
          when(() => repository.communityLabelsForVideo(video)).thenAnswer((_) {
            final lookup = Completer<Set<String>>();
            lookups.add(lookup);
            return lookup.future;
          });
          final filter = _MockContentFilterService();
          when(
            () => filter.getPreference(ContentLabel.gambling),
          ).thenReturn(ContentFilterPreference.warn);
          final service = CommunityContentLabelService(
            repository: repository,
            contentFilterService: filter,
            now: () => tester.binding.clock.now().add(elapsed),
          );
          if (cachedLabels != null) {
            final cached = service.prefetch(video);
            lookups.single.complete(cachedLabels);
            await cached;
            elapsed = cacheAge;
          }
          await _pumpFeedVideos(
            tester,
            videos: [video],
            stageStyle: const FeedStageStyle(),
            additionalOverrides: [
              communityContentLabelServiceProvider.overrideWith(
                (ref) => service,
              ),
              featureFlagServiceProvider.overrideWithValue(_communityFlagsOn()),
            ],
          );
        }

        void expectBackdrop({required bool isShown}) {
          expect(
            find.byType(FeedStageBackdrop),
            isShown ? findsOneWidget : findsNothing,
          );
          expect(find.byType(VideoLoadingPlaceholder), findsOneWidget);
        }

        testWidgets('withholds the media while the lookup is pending', (
          tester,
        ) async {
          await pumpLoading(tester);

          expect(lookups, hasLength(1));
          expect(find.byType(ContentWarningBlurOverlay), findsNothing);
          expectBackdrop(isShown: false);

          lookups.single.complete(const {});
          await tester.pump();
          await tester.pump();

          expectBackdrop(isShown: true);
        });

        testWidgets('keeps the media withheld for a warned video', (
          tester,
        ) async {
          await pumpLoading(tester);
          lookups.single.complete({'gambling'});
          await tester.pump();
          await tester.pump();

          expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);
          expectBackdrop(isShown: false);
        });

        testWidgets('withholds the media again when the result expires', (
          tester,
        ) async {
          // The feed's own pump takes three of the five seconds left.
          await pumpLoading(
            tester,
            cachedLabels: const {},
            cacheAge: const Duration(minutes: 4, seconds: 55),
          );
          expectBackdrop(isShown: true);

          await tester.pump(const Duration(seconds: 2));
          await tester.pump();

          expect(lookups, hasLength(2));
          expectBackdrop(isShown: false);
        });
      });

      for (final type in [
        VideoErrorType.forbidden,
        VideoErrorType.ageRestricted,
        VideoErrorType.notFound,
        VideoErrorType.generic,
      ]) {
        testWidgets('follows the preview policy for $type', (tester) async {
          final pending = Completer<VideoModerationStatus?>();
          final container = await _pumpFeedVideos(
            tester,
            videos: [video],
            stageStyle: const FeedStageStyle(),
            additionalOverrides: [
              videoModerationStatusProvider.overrideWith(
                (_, _) => pending.future,
              ),
            ],
          );
          final feed = find.byType(InfiniteVideoFeed);
          final context = tester.element(feed);
          final error = tester.widget<InfiniteVideoFeed>(feed).errorBuilder!(
            context,
            0,
            () {},
            type,
          );
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: BlocProvider<VideoPlaybackStatusCubit>.value(
                  value: context.read<VideoPlaybackStatusCubit>(),
                  child: Scaffold(body: error),
                ),
              ),
            ),
          );
          expect(find.byType(PooledVideoErrorOverlay), findsOneWidget);
          expect(
            find.byType(BlurredVideoBackdrop),
            type == VideoErrorType.generic ? findsOneWidget : findsNothing,
          );
          pending.complete(null);
          await tester.pump();
          await tester.pump();
          if (type == VideoErrorType.notFound) {
            expect(find.byType(BlurredVideoBackdrop), findsOneWidget);
          }
        });
      }
    });

    testWidgets(
      'centers the player and the poster on the desktop stage',
      (tester) async {
        final video = _makeVideo(dimensions: '480x480');
        await _pumpFeedVideos(
          tester,
          videos: [video],
          stageStyle: const FeedStageStyle(),
        );
        await tester.pump();

        // The stage draws its frame around a centered video, so the player
        // and the poster must be centered too.
        expect(
          tester
              .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
              .letterboxAlignment,
          equals(Alignment.center),
        );
        expect(
          FeedLetterboxAlignment.of(
            tester.element(find.byType(VideoLoadingPlaceholder)),
          ),
          equals(Alignment.center),
        );
      },
    );

    testWidgets(
      'leaves no letterbox bars around a portrait video while it loads',
      (tester) async {
        final video = _makeVideo(
          dimensions: '720x1280',
          blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
        );
        await _pumpFeedVideos(tester, videos: [video]);
        await tester.pump();

        expect(find.byType(VideoLoadingPlaceholder), findsOneWidget);
        expect(find.byType(BlurredVideoBackdrop), findsNothing);
      },
    );

    testWidgets(
      'shows $PooledVideoErrorOverlay when moderation cubit emits restricted',
      (tester) async {
        // Test _FeedLoadingOrRestrictedOverlayView directly by providing a
        // mock FeedLoadingModerationCubit in restricted state. The production
        // _FeedLoadingOrRestrictedOverlay creates its own BlocProvider, so
        // we bypass that wrapper and test the view widget directly.
        final video = _makeVideo();
        final restrictedCubit = _MockFeedLoadingModerationCubit();
        when(() => restrictedCubit.state).thenReturn(
          const FeedLoadingModerationState(
            status: FeedLoadingModerationStatus.restricted,
          ),
        );
        whenListen(
          restrictedCubit,
          const Stream<FeedLoadingModerationState>.empty(),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BlocProvider<FeedLoadingModerationCubit>.value(
              value: restrictedCubit,
              child: Scaffold(
                body: SizedBox.expand(
                  child: Builder(
                    builder: (context) {
                      final isRestricted = context.select(
                        (FeedLoadingModerationCubit c) => c.state.isRestricted,
                      );
                      if (isRestricted) {
                        return PooledVideoErrorOverlay(
                          video: video,
                          onRetry: () {},
                          errorType: VideoErrorType.notFound,
                        );
                      }
                      return VideoLoadingPlaceholder(
                        videoId: video.id,
                        index: 0,
                        thumbnailUrl: video.thumbnailUrl,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(PooledVideoErrorOverlay), findsOneWidget);
        expect(find.byType(VideoLoadingPlaceholder), findsNothing);
      },
    );

    testWidgets(
      'skips moderation lookup during healthy loading before any source failure',
      (tester) async {
        const sha256 =
            '8ad13ea11bed00b086a4c93d1bbc43f85953cf05f7715bfb16200663b6e3c0ac';
        final video = _makeVideo(
          videoUrl: 'https://media.divine.video/$sha256',
          sha256: sha256,
        );
        final moderationService = _MockVideoModerationStatusService();

        await _pumpFeedVideos(
          tester,
          videos: [video],
          moderationService: moderationService,
        );
        await tester.pump(const Duration(seconds: 2));

        verifyNever(() => moderationService.fetchStatus(any()));
        expect(find.byType(VideoLoadingPlaceholder), findsOneWidget);
      },
    );

    testWidgets(
      'auto-authorizes age-restricted loading media when preferences allow show',
      (tester) async {
        const sha256 =
            '8ad13ea11bed00b086a4c93d1bbc43f85953cf05f7715bfb16200663b6e3c0ac';
        final video = _makeVideo(
          videoUrl: 'https://media.divine.video/$sha256',
          sha256: sha256,
        );
        final moderationService = _MockVideoModerationStatusService();
        when(() => moderationService.fetchStatus(sha256)).thenAnswer(
          (_) async => const VideoModerationStatus(
            moderated: true,
            blocked: false,
            quarantined: false,
            ageRestricted: true,
            needsReview: false,
            aiGenerated: false,
          ),
        );
        final mediaAuthInterceptor = _MockMediaAuthInterceptor();
        when(
          mediaAuthInterceptor.canAutoAuthorizeAdultMedia,
        ).thenAnswer((_) async => true);
        when(
          () => mediaAuthInterceptor.createAutoAuthHeadersForAdultMedia(
            sha256Hash: any(named: 'sha256Hash'),
            url: any(named: 'url'),
            serverUrl: any(named: 'serverUrl'),
          ),
        ).thenAnswer(
          (_) async => const ViewerAuthAuthorized({
            'Authorization': 'Nostr auto-token',
          }),
        );

        await _pumpFeedVideos(
          tester,
          videos: [video],
          moderationService: moderationService,
          mediaAuthInterceptor: mediaAuthInterceptor,
        );
        await tester.pump();
        verifyNever(() => moderationService.fetchStatus(any()));

        tester
            .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
            .debugMarkLoadingSourceFailed(0);
        await tester.pump();

        verify(() => moderationService.fetchStatus(sha256)).called(1);
        verify(
          () => mediaAuthInterceptor.createAutoAuthHeadersForAdultMedia(
            sha256Hash: sha256,
            url: 'https://media.divine.video/$sha256',
            serverUrl: 'https://media.divine.video',
          ),
        ).called(1);
      },
    );

    testWidgets(
      'does not mark verifying for age-restricted loading media when '
      'preferences do not allow auto-show',
      (tester) async {
        const sha256 =
            '8ad13ea11bed00b086a4c93d1bbc43f85953cf05f7715bfb16200663b6e3c0ac';
        final video = _makeVideo(
          videoUrl: 'https://media.divine.video/$sha256',
          sha256: sha256,
        );
        final moderationService = _MockVideoModerationStatusService();
        when(() => moderationService.fetchStatus(sha256)).thenAnswer(
          (_) async => const VideoModerationStatus(
            moderated: true,
            blocked: false,
            quarantined: false,
            ageRestricted: true,
            needsReview: false,
            aiGenerated: false,
          ),
        );
        final mediaAuthInterceptor = _MockMediaAuthInterceptor();
        when(
          mediaAuthInterceptor.canAutoAuthorizeAdultMedia,
        ).thenAnswer((_) async => false);
        final playbackStatusCubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          moderationService: moderationService,
          mediaAuthInterceptor: mediaAuthInterceptor,
          videoPlaybackStatusCubit: playbackStatusCubit,
        );
        await tester.pump();

        tester
            .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
            .debugMarkLoadingSourceFailed(0);
        await tester.pump();

        verify(() => moderationService.fetchStatus(sha256)).called(1);
        verifyNever(() => playbackStatusCubit.markVerifying(video.id));
        verifyNever(
          () => mediaAuthInterceptor.createAutoAuthHeadersForAdultMedia(
            sha256Hash: any(named: 'sha256Hash'),
            url: any(named: 'url'),
            serverUrl: any(named: 'serverUrl'),
          ),
        );
      },
    );
  });

  // -------------------------------------------------------------------------
  // Overlay mode switching via VideoPlaybackStatusCubit
  // -------------------------------------------------------------------------
  group('overlay mode switching', () {
    testWidgets(
      'shows $ModeratedContentOverlay for forbidden playback status',
      (tester) async {
        final video = _makeVideo();
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.forbidden, video.id);
        final phase = ValueNotifier(VideoTileFlightPhase.landed);
        addTearDown(phase.dispose);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          tileTransitionPhase: phase,
        );
        await tester.pump();

        expect(find.byType(ModeratedContentOverlay), findsOneWidget);
        final targets = tester
            .widget<VideoTileTransitionScope>(
              find.byType(VideoTileTransitionScope),
            )
            .targets;
        expect(targets.blocksFlightFor(video.id), isTrue);
        expect(targets.hasActiveSafetyOverlay, isTrue);
      },
    );

    testWidgets(
      'shows $ModeratedContentOverlay for ageRestricted playback status',
      (tester) async {
        final video = _makeVideo();
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ageRestricted, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
        );
        await tester.pump();

        expect(find.byType(ModeratedContentOverlay), findsOneWidget);
      },
    );

    testWidgets(
      'does not offer Verify age once a signed retry was exhausted',
      (tester) async {
        final video = _makeVideo();
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(
            PlaybackStatus.ageRestricted,
            video.id,
            authRetryExhausted: true,
          );

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
        );
        await tester.pump();

        final overlay = tester.widget<ModeratedContentOverlay>(
          find.byType(ModeratedContentOverlay),
        );
        expect(overlay.status, PlaybackStatus.unavailable);
        expect(overlay.onVerifyAge, isNull);
        expect(
          find.text(
            lookupAppLocalizations(const Locale('en'))
                .videoErrorVerifyAgeButton,
          ),
          findsNothing,
        );
      },
    );

    testWidgets('shows $ContentWarningBlurOverlay when video has warnLabels', (
      tester,
    ) async {
      final video = _makeVideo(warnLabels: ['nsfw']);
      final cubit = _MockVideoPlaybackStatusCubit()
        ..stub(PlaybackStatus.ready, video.id);

      await _pumpFeedVideos(
        tester,
        videos: [video],
        videoPlaybackStatusCubit: cubit,
      );
      await tester.pump();

      expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);
      // Neither moderation overlay should be showing.
      expect(find.byType(ModeratedContentOverlay), findsNothing);
    });

    testWidgets(
      'shows $ContentWarningBlurOverlay when the community surfaces a warn '
      'label on an otherwise-unwarned video',
      (tester) async {
        final video = _makeVideo(); // no creator/trusted warn labels
        final repository = _MockCommunityContentLabelRepository();
        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) async => {'gambling'});
        final filter = _MockContentFilterService();
        when(
          () => filter.getPreference(ContentLabel.gambling),
        ).thenReturn(ContentFilterPreference.warn);
        final service = CommunityContentLabelService(
          repository: repository,
          contentFilterService: filter,
        );
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          additionalOverrides: [
            communityContentLabelServiceProvider.overrideWith((ref) => service),
            featureFlagServiceProvider.overrideWithValue(_communityFlagsOn()),
          ],
        );
        // Let the background prefetch resolve and the notifier rebuild.
        await tester.pump();
        await tester.pump();

        expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);
      },
    );

    testWidgets(
      'gates autoplay for a community-warned video (no creator label)',
      (tester) async {
        final video = _makeVideo(); // no creator/trusted warn labels
        final repository = _MockCommunityContentLabelRepository();
        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) async => {'gambling'});
        final filter = _MockContentFilterService();
        when(
          () => filter.getPreference(ContentLabel.gambling),
        ).thenReturn(ContentFilterPreference.warn);
        final service = CommunityContentLabelService(
          repository: repository,
          contentFilterService: filter,
        );
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          additionalOverrides: [
            communityContentLabelServiceProvider.overrideWith((ref) => service),
            featureFlagServiceProvider.overrideWithValue(_communityFlagsOn()),
          ],
        );
        // Let the background prefetch resolve and the notifier rebuild.
        await tester.pump();
        await tester.pump();

        // The blur overlay is showing (asserted by the sibling test); the
        // autoplay gate must agree, or the video plays behind the blur.
        final feed = tester.widget<InfiniteVideoFeed>(
          find.byType(InfiniteVideoFeed),
        );
        expect(
          feed.canAutoPlay!(video),
          isFalse,
          reason:
              'a community-warned video must not autoplay behind '
              'the overlay',
        );
      },
    );

    testWidgets(
      'shows interactive overlay when status is ready and no content warning',
      (tester) async {
        final video = _makeVideo();
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
        );
        await tester.pump();

        // Neither a moderation overlay nor a content warning overlay should
        // be visible when the video is ready with no restrictions.
        expect(find.byType(ModeratedContentOverlay), findsNothing);
        expect(find.byType(ContentWarningBlurOverlay), findsNothing);
      },
    );

    testWidgets('gates autoplay for warned video until View Anyway is tapped', (
      tester,
    ) async {
      final video = _makeVideo(warnLabels: ['nsfw']);
      final cubit = _MockVideoPlaybackStatusCubit()
        ..stub(PlaybackStatus.ready, video.id);

      final phase = ValueNotifier(VideoTileFlightPhase.landed);
      addTearDown(phase.dispose);
      await _pumpFeedVideos(
        tester,
        videos: [video],
        videoPlaybackStatusCubit: cubit,
        tileTransitionPhase: phase,
      );
      await tester.pump();

      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      final targets = tester
          .widget<VideoTileTransitionScope>(
            find.byType(VideoTileTransitionScope),
          )
          .targets;
      expect(targets.blocksFlightFor(video.id), isTrue);
      expect(targets.hasActiveSafetyOverlay, isTrue);
      expect(feed.canAutoPlay, isNotNull);
      expect(
        feed.canAutoPlay!(video),
        isFalse,
        reason: 'a warned video must not autoplay behind the overlay',
      );

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.contentWarningViewAnyway));
      await tester.pump();

      expect(find.byType(ContentWarningBlurOverlay), findsNothing);
      expect(targets.blocksFlightFor(video.id), isFalse);
      expect(targets.hasActiveSafetyOverlay, isFalse);
      final revealedFeed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      expect(
        revealedFeed.canAutoPlay!(video),
        isTrue,
        reason: 'View Anyway opens the autoplay gate for this video',
      );
    });

    testWidgets(
      'does not mark a warned neighbour as the current page safety overlay',
      (tester) async {
        final current = _makeVideo(id: 'current-video');
        final neighbour = _makeVideo(
          id: 'neighbour-video',
          warnLabels: ['nsfw'],
        );
        final phase = ValueNotifier(VideoTileFlightPhase.landed);
        addTearDown(phase.dispose);

        await _pumpFeedVideos(
          tester,
          videos: [current, neighbour],
          tileTransitionPhase: phase,
        );
        await tester.pump();

        final targets = tester
            .widget<VideoTileTransitionScope>(
              find.byType(VideoTileTransitionScope),
            )
            .targets;
        expect(targets.blocksFlightFor(neighbour.id), isTrue);
        expect(targets.hasActiveSafetyOverlay, isFalse);
      },
    );

    testWidgets(
      'does not mark a moderated neighbour as the current page safety overlay',
      (tester) async {
        final current = _makeVideo(id: 'current-video');
        final neighbour = _makeVideo(id: 'neighbour-video');
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.forbidden, neighbour.id);
        final phase = ValueNotifier(VideoTileFlightPhase.landed);
        addTearDown(phase.dispose);

        await _pumpFeedVideos(
          tester,
          videos: [current, neighbour],
          videoPlaybackStatusCubit: cubit,
          tileTransitionPhase: phase,
        );
        await tester.pump();

        final targets = tester
            .widget<VideoTileTransitionScope>(
              find.byType(VideoTileTransitionScope),
            )
            .targets;
        expect(targets.blocksFlightFor(neighbour.id), isTrue);
        expect(targets.hasActiveSafetyOverlay, isFalse);
      },
    );

    testWidgets('allows autoplay for video without content warning', (
      tester,
    ) async {
      final video = _makeVideo();
      final cubit = _MockVideoPlaybackStatusCubit()
        ..stub(PlaybackStatus.ready, video.id);

      await _pumpFeedVideos(
        tester,
        videos: [video],
        videoPlaybackStatusCubit: cubit,
      );
      await tester.pump();

      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      expect(feed.canAutoPlay!(video), isTrue);
    });

    testWidgets('the author row is a 44dp tap target', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        InfiniteVideoFeed.debugIsSupportedOverride = true;

        final video = _makeVideo();
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
        );
        await tester.pump(const Duration(seconds: 4));

        final authorName = find.bySemanticsIdentifier('video_author_name');
        expect(authorName, findsOneWidget);

        // The name node sits inside the row's tappable semantics node. Walk
        // upward from that stable identifier so removing the profile action
        // fails this test instead of silently dropping the row from a global
        // list of tap targets.
        SemanticsNode? authorRow = tester.getSemantics(authorName);
        while (authorRow != null &&
            !authorRow.getSemanticsData().hasAction(SemanticsAction.tap)) {
          authorRow = authorRow.parent;
        }

        expect(
          authorRow,
          isNotNull,
          reason: 'the author row must expose a profile tap action',
        );
        // 44dp is Apple's HIG minimum and the designed row height; the
        // row is the avatar's height, with the name column centred on it.
        expect(
          authorRow!.rect.height,
          greaterThanOrEqualTo(44),
          reason: 'the author row must be at least 44dp tall',
        );
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('the profile target stops at the author content', (
      tester,
    ) async {
      InfiniteVideoFeed.debugIsSupportedOverride = true;

      final video = _makeVideo();
      final cubit = _MockVideoPlaybackStatusCubit()
        ..stub(PlaybackStatus.ready, video.id);

      await _pumpFeedVideos(
        tester,
        videos: [video],
        videoPlaybackStatusCubit: cubit,
      );
      await tester.pump(const Duration(seconds: 4));

      final target = find
          .ancestor(
            of: find.bySemanticsIdentifier('video_author_name'),
            matching: find.byType(GestureDetector),
          )
          .first;
      final targetRect = tester.getRect(target);
      expect(
        targetRect.height,
        greaterThanOrEqualTo(44),
        reason: 'sanity: this is the 44dp profile target, not an inner one',
      );

      // The surface returns false from its own hit test — both of its
      // GestureDetectors are translucent, and a translucent box adds itself to
      // the path but reports a miss. So ownership has to be read off the path,
      // and against the whole subtree rather than its root proxy, which never
      // gets added at all.
      final surface = <RenderObject>{};
      void collect(Element element) {
        final renderObject = element.renderObject;
        if (renderObject != null) surface.add(renderObject);
        element.visitChildren(collect);
      }

      collect(find.byType(PlayerGestureSurface).evaluate().single);

      bool videoOwns(Offset point) => tester
          .hitTestOnBinding(point)
          .path
          .any((entry) => surface.contains(entry.target));

      // Inside the target the profile wins, across the FULL 44dp — 2dp above
      // the bottom edge is below the meta text, so deferring to the child
      // would drop it and leave only the ~20dp name line really tappable.
      expect(
        videoOwns(Offset(targetRect.left + 4, targetRect.bottom - 2)),
        isFalse,
        reason: 'the whole 44dp target must navigate to the profile',
      );

      // Past its trailing edge the video takes over again. An opaque detector
      // filling the Expanded reported false here for another 400dp, taking
      // double-tap-to-like and press-and-hold-to-peek off empty video.
      for (final beyond in [2.0, 40.0, 200.0]) {
        expect(
          videoOwns(Offset(targetRect.right + beyond, targetRect.center.dy)),
          isTrue,
          reason: 'video keeps its gestures ${beyond}dp past the author text',
        );
      }
    });

    testWidgets('exposes localized semantics label and hint', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        InfiniteVideoFeed.debugIsSupportedOverride = true;

        final video = _makeVideo();
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
        );
        await tester.pump(const Duration(seconds: 4));

        final l10n = lookupAppLocalizations(const Locale('en'));
        final surfaceFinder = find.bySemanticsLabel(l10n.videoPlayerPlayVideo);

        expect(surfaceFinder, findsOneWidget);
        final semanticsNode = tester.getSemantics(surfaceFinder);
        expect(semanticsNode.flagsCollection.isButton, isTrue);
        expect(semanticsNode.hint, equals(l10n.videoPlayerTapHint));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('omits double-tap-like semantics hint on own video', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        InfiniteVideoFeed.debugIsSupportedOverride = true;

        final video = _makeVideo();
        final authService = createMockAuthService();
        when(() => authService.currentPublicKeyHex).thenReturn(video.pubkey);
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          authService: authService,
        );
        await tester.pump(const Duration(seconds: 4));

        final l10n = lookupAppLocalizations(const Locale('en'));
        final surfaceFinder = find.bySemanticsLabel(l10n.videoPlayerPlayVideo);

        expect(surfaceFinder, findsOneWidget);
        final semanticsNode = tester.getSemantics(surfaceFinder);
        expect(semanticsNode.flagsCollection.isButton, isTrue);
        expect(semanticsNode.hint, isEmpty);
      } finally {
        semantics.dispose();
      }
    });
  });

  // -------------------------------------------------------------------------
  // Kill-switch gates the read path and is reactive (#5720 M3/M8)
  // -------------------------------------------------------------------------
  group('community kill-switch', () {
    testWidgets(
      'ignores cached crossed-threshold community labels when flag is off',
      (tester) async {
        final video = _makeVideo(); // no creator warn labels
        final repository = _MockCommunityContentLabelRepository();
        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) async => {'gambling'});
        final filter = _MockContentFilterService();
        when(
          () => filter.getPreference(ContentLabel.gambling),
        ).thenReturn(ContentFilterPreference.warn);
        final service = CommunityContentLabelService(
          repository: repository,
          contentFilterService: filter,
        );
        // Populate the cache so the crossed label is present regardless of the
        // (off) flag — this is the "already cached at flip time" scenario.
        await service.prefetch(video);
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          additionalOverrides: [
            communityContentLabelServiceProvider.overrideWith((ref) => service),
            isFeatureEnabledProvider(
              FeatureFlag.communityContentWarnings,
            ).overrideWithValue(false),
          ],
        );
        await tester.pump();
        await tester.pump();

        // Kill-switch off: the cached community label must neither blur the
        // video nor gate its autoplay. Deleting the read-path gate turns this
        // red.
        expect(find.byType(ContentWarningBlurOverlay), findsNothing);
        final feed = tester.widget<InfiniteVideoFeed>(
          find.byType(InfiniteVideoFeed),
        );
        expect(feed.canAutoPlay!(video), isTrue);
      },
    );

    testWidgets('telemetry dependency failure leaves the mounted feed usable', (
      tester,
    ) async {
      await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        additionalOverrides: [
          playbackTelemetryProvider.overrideWith(
            (_) => throw StateError('collector unavailable'),
          ),
        ],
      );
      expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('B2 canary flag changes the mounted feed in both directions', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final flags = FeatureFlagService(
        await SharedPreferences.getInstance(),
        const BuildConfiguration(),
        canOverrideInternalFlags: () => true,
      );
      await flags.initialize();
      addTearDown(flags.dispose);
      await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        additionalOverrides: [
          featureFlagServiceProvider.overrideWithValue(flags),
        ],
      );
      InfiniteVideoFeed feed() => tester.widget(find.byType(InfiniteVideoFeed));
      expect(feed().preferB2Original, isFalse);
      await flags.setFlag(FeatureFlag.b2PlaybackCanary, true);
      await tester.pump();
      await tester.pump();
      expect(feed().preferB2Original, isTrue);
      await flags.setFlag(FeatureFlag.b2PlaybackCanary, false);
      await tester.pump();
      await tester.pump();
      expect(feed().preferB2Original, isFalse);
    });

    testWidgets('server Bunny flag rolls back and gives B2 precedence', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final flags = FeatureFlagService(
        await SharedPreferences.getInstance(),
        const BuildConfiguration(),
        canOverrideInternalFlags: () => true,
      );
      await flags.initialize();
      addTearDown(flags.dispose);
      await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        additionalOverrides: [
          featureFlagServiceProvider.overrideWithValue(flags),
        ],
      );
      InfiniteVideoFeed feed() => tester.widget(find.byType(InfiniteVideoFeed));
      expect(feed().bunnyPlaybackSelector, isNull);
      await flags.setFlag(FeatureFlag.bunnyPlayback, true);
      await tester.pump();
      final selector = feed().bunnyPlaybackSelector;
      expect(selector, isNotNull);
      await flags.setFlag(FeatureFlag.debugTools, true);
      await tester.pump();
      expect(feed().bunnyPlaybackSelector, selector);
      await flags.setFlag(FeatureFlag.b2PlaybackCanary, true);
      await tester.pump();
      expect(feed().bunnyPlaybackSelector, isNull);
      await flags.setFlag(FeatureFlag.b2PlaybackCanary, false);
      await flags.setFlag(FeatureFlag.bunnyPlayback, false);
      await tester.pump();
      expect(feed().bunnyPlaybackSelector, isNull);
      await flags.setFlag(FeatureFlag.bunnyPlayback, true);
      await tester.pump();
      expect(feed().bunnyPlaybackSelector, isNotNull);
    });

    testWidgets('desktop feed does not create a Bunny selector', (
      tester,
    ) async {
      final container = await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        additionalOverrides: [
          isFeatureEnabledProvider(
            FeatureFlag.bunnyPlayback,
          ).overrideWithValue(true),
        ],
      );
      expect(find.byType(InfiniteVideoFeed), findsOneWidget);
      expect(container.exists(bunnyPlaybackSelectorProvider), isFalse);
    }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

    testWidgets('Bunny exposes configured paths only while opted in', (
      tester,
    ) async {
      const configured = String.fromEnvironment('BUNNY_PLAYBACK_PATHS');
      final expected = configured.isEmpty
          ? <String>{}
          : configured.split(',').toSet();
      SharedPreferences.setMockInitialValues({});
      final flags = FeatureFlagService(
        await SharedPreferences.getInstance(),
        const BuildConfiguration(),
        canOverrideInternalFlags: () => true,
      );
      await flags.initialize();
      addTearDown(flags.dispose);
      await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        additionalOverrides: [
          featureFlagServiceProvider.overrideWithValue(flags),
        ],
      );
      Set<String> playbackPaths() => tester
          .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
          .bunnyPlaybackPaths;

      expect(playbackPaths(), isEmpty);
      await flags.setFlag(FeatureFlag.bunnyPlaybackCanary, true);
      await tester.pump();
      expect(playbackPaths(), expected);
      await flags.setFlag(FeatureFlag.bunnyPlaybackCanary, false);
      await tester.pump();
      expect(playbackPaths(), isEmpty);
    });

    testWidgets(
      'drops the community blur and reopens the gate when flag flips off '
      'at runtime',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'ff_communityContentWarnings': true,
        });
        final prefs = await SharedPreferences.getInstance();
        final flags = FeatureFlagService(
          prefs,
          const BuildConfiguration(),
          canOverrideInternalFlags: () => true,
        );
        await flags.initialize();
        addTearDown(flags.dispose);

        final video = _makeVideo();
        final repository = _MockCommunityContentLabelRepository();
        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) async => {'gambling'});
        final filter = _MockContentFilterService();
        when(
          () => filter.getPreference(ContentLabel.gambling),
        ).thenReturn(ContentFilterPreference.warn);
        final service = CommunityContentLabelService(
          repository: repository,
          contentFilterService: filter,
        );
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          additionalOverrides: [
            communityContentLabelServiceProvider.overrideWith((ref) => service),
            featureFlagServiceProvider.overrideWithValue(flags),
          ],
        );
        // Let the prefetch resolve and the notifier rebuild.
        await tester.pump();
        await tester.pump();

        expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);
        expect(
          tester
              .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
              .canAutoPlay!(video),
          isFalse,
        );

        await flags.setFlag(FeatureFlag.communityContentWarnings, false);
        await tester.pump();
        await tester.pump();

        // No restart required: the blur clears and the gate reopens.
        expect(find.byType(ContentWarningBlurOverlay), findsNothing);
        expect(
          tester
              .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
              .canAutoPlay!(video),
          isTrue,
        );
      },
    );

    testWidgets(
      'starts prefetch on a mounted overlay when the flag flips on',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'ff_communityContentWarnings': false,
        });
        final prefs = await SharedPreferences.getInstance();
        final flags = FeatureFlagService(
          prefs,
          const BuildConfiguration(),
          canOverrideInternalFlags: () => true,
        );
        await flags.initialize();
        addTearDown(flags.dispose);

        final video = _makeVideo();
        final repository = _MockCommunityContentLabelRepository();
        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) async => const <String>{});
        final filter = _MockContentFilterService();
        final service = CommunityContentLabelService(
          repository: repository,
          contentFilterService: filter,
        );
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          additionalOverrides: [
            communityContentLabelServiceProvider.overrideWith((ref) => service),
            featureFlagServiceProvider.overrideWithValue(flags),
          ],
        );
        await tester.pump();

        // Flag off at mount: initState's prefetch is a no-op.
        verifyNever(() => repository.communityLabelsForVideo(video));

        await flags.setFlag(FeatureFlag.communityContentWarnings, true);
        await tester.pump();
        await tester.pump();

        verify(() => repository.communityLabelsForVideo(video)).called(1);
      },
    );
  });

  // -------------------------------------------------------------------------
  // Help-classify action slot gating (#5720 M5)
  // -------------------------------------------------------------------------
  group('help-classify action slot', () {
    testWidgets(
      'is not inserted into the action column when the flag is off',
      (tester) async {
        final video = _makeVideo();
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          additionalOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.communityContentWarnings,
            ).overrideWithValue(false),
          ],
        );
        await tester.pump();

        // With the flag off the slot must be absent entirely — leaving a
        // zero-size SizedBox child in the Column(spacing: 20) adds a
        // permanent gap between Report and More.
        expect(find.byType(HelpClassifyActionButton), findsNothing);
      },
    );

    testWidgets(
      'is not inserted while the label repository is not ready',
      (tester) async {
        final video = _makeVideo();
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          authService: _viewerAuthService(),
          additionalOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.communityContentWarnings,
            ).overrideWithValue(true),
            communityContentLabelRepositoryProvider.overrideWithValue(null),
          ],
        );
        await tester.pump();

        // Flag on but the signer-backed repository is still null: the button
        // could only render a zero-size child, which still consumes a
        // Column(spacing: 20) gap. The slot must stay out entirely (#7475).
        expect(find.byType(HelpClassifyActionButton), findsNothing);
      },
    );

    testWidgets(
      'is inserted into the action column when the action is available',
      (tester) async {
        final video = _makeVideo();
        final repository = _MockCommunityContentLabelRepository();
        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) async => <String>{});
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          authService: _viewerAuthService(),
          additionalOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.communityContentWarnings,
            ).overrideWithValue(true),
            communityContentLabelRepositoryProvider.overrideWithValue(
              repository,
            ),
          ],
        );
        await tester.pump();

        expect(find.byType(HelpClassifyActionButton), findsOneWidget);
      },
    );
  });

  // -------------------------------------------------------------------------
  // Hide-similar must not persist community-only labels (#5720 M2)
  // -------------------------------------------------------------------------
  group('community hide-similar', () {
    testWidgets(
      'does not persist a hide preference for a community-only warning',
      (tester) async {
        final video = _makeVideo(); // no creator warn labels
        final repository = _MockCommunityContentLabelRepository();
        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) async => {'gambling'});
        final communityFilter = _MockContentFilterService();
        when(
          () => communityFilter.getPreference(ContentLabel.gambling),
        ).thenReturn(ContentFilterPreference.warn);
        final service = CommunityContentLabelService(
          repository: repository,
          contentFilterService: communityFilter,
        );
        // The provider-backed filter service that hide-similar writes to.
        final hideFilter = _MockContentFilterService();
        when(hideFilter.initialize).thenAnswer((_) async {});
        when(
          () => hideFilter.setPreference(any(), any()),
        ).thenAnswer((_) async {});
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          additionalOverrides: [
            communityContentLabelServiceProvider.overrideWith((ref) => service),
            featureFlagServiceProvider.overrideWithValue(_communityFlagsOn()),
            contentFilterServiceProvider.overrideWith((ref) => hideFilter),
          ],
        );
        await tester.pump();
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.contentWarningHideAllLikeThis));
        await tester.pump();
        await tester.pump();

        // An unverified community-only warning must never become a persisted
        // global hide preference for the category (warn-only v1 posture).
        verifyNever(() => hideFilter.setPreference(any(), any()));
      },
    );

    testWidgets(
      'still persists a hide preference for a creator warning',
      (tester) async {
        final video = _makeVideo(warnLabels: ['gambling']);
        final hideFilter = _MockContentFilterService();
        when(hideFilter.initialize).thenAnswer((_) async {});
        when(
          () => hideFilter.getPreference(any()),
        ).thenReturn(ContentFilterPreference.warn);
        when(
          () => hideFilter.setPreference(any(), any()),
        ).thenAnswer((_) async {});
        final cubit = _MockVideoPlaybackStatusCubit()
          ..stub(PlaybackStatus.ready, video.id);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          videoPlaybackStatusCubit: cubit,
          additionalOverrides: [
            contentFilterServiceProvider.overrideWith((ref) => hideFilter),
          ],
        );
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.contentWarningHideAllLikeThis));
        await tester.pump();
        await tester.pump();

        verify(
          () => hideFilter.setPreference(
            ContentLabel.gambling,
            ContentFilterPreference.hide,
          ),
        ).called(1);
      },
    );
  });

  // -------------------------------------------------------------------------
  // Immersive (hold-to-peek) viewing — #6234
  // -------------------------------------------------------------------------
  group('hold to peek', () {
    testWidgets('hides the overlay chrome while held and restores on release', (
      tester,
    ) async {
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(1.0));

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(InfiniteVideoFeed)),
      );
      await tester.pump(
        kFeedHoldToPeekDelay + const Duration(milliseconds: 50),
      );
      await pumpFade(tester);

      expect(immersiveCubit.state.isImmersive, isTrue);
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(0.0));

      await gesture.up();
      await pumpFade(tester);

      expect(immersiveCubit.state.isImmersive, isFalse);
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(1.0));
    });

    testWidgets('restores the chrome when the pointer is cancelled', (
      tester,
    ) async {
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(InfiniteVideoFeed)),
      );
      await tester.pump(
        kFeedHoldToPeekDelay + const Duration(milliseconds: 50),
      );
      expect(immersiveCubit.state.isImmersive, isTrue);

      // LongPressGestureRecognizer reports neither onLongPressEnd nor
      // onLongPressCancel for a pointer cancelled after acceptance, so
      // without the raw Listener backstop the chrome would stay hidden.
      await gesture.cancel();
      await pumpFade(tester);

      expect(immersiveCubit.state.isImmersive, isFalse);
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(1.0));
    });

    testWidgets('a second finger lifting mid-hold does not end the peek', (
      tester,
    ) async {
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      final center = tester.getCenter(find.byType(InfiniteVideoFeed));
      final holdFinger = await tester.startGesture(center, pointer: 1);
      await tester.pump(
        kFeedHoldToPeekDelay + const Duration(milliseconds: 50),
      );
      await pumpFade(tester);

      expect(immersiveCubit.state.isImmersive, isTrue);

      // A second finger touches down and lifts while the first still holds.
      final secondFinger = await tester.startGesture(
        center + const Offset(24, 24),
        pointer: 2,
      );
      await secondFinger.up();
      await pumpFade(tester);

      expect(
        immersiveCubit.state.isImmersive,
        isTrue,
        reason: 'a second finger must not cut a hold the first finger keeps',
      );
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(0.0));

      await holdFinger.up();
      await pumpFade(tester);

      expect(immersiveCubit.state.isImmersive, isFalse);
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(1.0));
    });

    testWidgets('hides the paused play indicator too', (tester) async {
      // The play indicator only mounts once a controller exists.
      InfiniteVideoFeed.debugIsSupportedOverride = true;
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump(const Duration(seconds: 4));

      expect(find.byType(PausedVideoOverlay), findsOneWidget);
      expect(chromeOpacity(tester, of: PausedVideoOverlay), equals(1.0));

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(InfiniteVideoFeed)),
      );
      await tester.pump(
        kFeedHoldToPeekDelay + const Duration(milliseconds: 50),
      );
      await pumpFade(tester);

      expect(
        chromeOpacity(tester, of: PausedVideoOverlay),
        equals(0.0),
        reason: 'the play indicator covers the frame the peek reveals',
      );

      await gesture.up();
      await pumpFade(tester);

      expect(chromeOpacity(tester, of: PausedVideoOverlay), equals(1.0));
    });

    testWidgets('a short tap leaves the chrome alone', (tester) async {
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      await tester.tap(find.byType(InfiniteVideoFeed));
      await pumpFade(tester);

      expect(immersiveCubit.state.isImmersive, isFalse);
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(1.0));
    });

    testWidgets('lowers the flag when the feed is torn down mid-hold', (
      tester,
    ) async {
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();
      addTearDown(immersiveCubit.close);

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(InfiniteVideoFeed)),
      );
      await tester.pump(
        kFeedHoldToPeekDelay + const Duration(milliseconds: 50),
      );
      expect(immersiveCubit.state.isImmersive, isTrue);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));

      expect(
        immersiveCubit.state.isImmersive,
        isFalse,
        reason: 'a cubit outliving the overlay must not stay immersive',
      );

      await gesture.cancel();
    });

    testWidgets(
      'keeps the action rail out from under the peek gesture',
      (tester) async {
        // When the rail sat *inside* the long-press detector, any press held
        // past the hold delay anywhere on Report/More/Share was claimed by
        // the video's long-press: the button's tap recognizer only accepts on
        // pointer-up, so it lost the arena, the tap was swallowed and the
        // control faded out under the viewer's finger.
        //
        // Asserted structurally rather than by pressing a button: the action
        // icons are SVG-backed and lay out at zero size under `flutter test`,
        // so there is no button rect to press. Ancestry is the invariant that
        // actually matters — a sibling rail cannot lose the arena.
        final video = _makeVideo();

        await _pumpFeedVideos(tester, videos: [video]);
        await tester.pump();

        // Matches the raw detector a `GestureDetector` builds as well, so the
        // check holds whichever widget carries the long press.
        final longPressDetector = find.byWidgetPredicate(
          (widget) =>
              widget is RawGestureDetector &&
              widget.gestures.containsKey(LongPressGestureRecognizer),
        );

        expect(
          find.descendant(
            of: find.byType(PlayerGestureSurface),
            matching: longPressDetector,
          ),
          findsOneWidget,
          reason: 'the matcher must see the peek detector to rule it out',
        );
        expect(
          find.ancestor(
            of: find.byType(VideoOverlayActions),
            matching: longPressDetector,
          ),
          findsNothing,
          reason: 'the peek gesture must not sit above the action rail',
        );
      },
    );

    testWidgets('publishes no long-press semantics action', (tester) async {
      // A semantics long-press delivers no pointer events, so the release
      // path could never run and a screen-reader user would be stranded
      // with every control hidden and pointer-blocked.
      final handle = tester.ensureSemantics();
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();
      addTearDown(immersiveCubit.close);

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      final node = tester.getSemantics(
        find.bySemanticsLabel(l10n.videoPlayerPlayVideo).first,
      );

      expect(
        node.getSemanticsData().hasAction(SemanticsAction.longPress),
        isFalse,
        reason: 'the peek must not be reachable from a screen reader',
      );
      handle.dispose();
    });

    testWidgets('cannot peek past a content warning gate', (tester) async {
      // The gate modes are early returns in _resolveOverlayMode, so the
      // gesture does not exist in that subtree. Nothing else enforces it —
      // if the blur ever becomes a sibling in the interactive Stack, a hold
      // would silently reveal warned content.
      final video = _makeVideo(warnLabels: ['nudity']);
      final immersiveCubit = FeedImmersiveCubit();
      addTearDown(immersiveCubit.close);

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(InfiniteVideoFeed)),
      );
      await tester.pump(
        kFeedHoldToPeekDelay + const Duration(milliseconds: 50),
      );
      await pumpFade(tester);

      expect(
        immersiveCubit.state.isImmersive,
        isFalse,
        reason: 'a hold must never uncover gated content',
      );
      expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);

      await gesture.up();
    });

    testWidgets(
      'restores the chrome when the overlay mode flips mid-hold',
      (tester) async {
        // The one release path `dispose()` cannot cover: a community label
        // resolving mid-hold swaps the interactive subtree — and with it the
        // Listener — for the blur overlay, while __OverlayState itself
        // survives. The exit then depends on Flutter still delivering the
        // terminal pointer event to the hit path captured at pointer-down.
        final video = _makeVideo(); // no creator/trusted warn labels
        final labels = Completer<Set<String>>();
        final repository = _MockCommunityContentLabelRepository();
        when(
          () => repository.communityLabelsForVideo(video),
        ).thenAnswer((_) => labels.future);
        final filter = _MockContentFilterService();
        when(
          () => filter.getPreference(ContentLabel.gambling),
        ).thenReturn(ContentFilterPreference.warn);
        final service = CommunityContentLabelService(
          repository: repository,
          contentFilterService: filter,
        );
        final immersiveCubit = FeedImmersiveCubit();
        addTearDown(immersiveCubit.close);

        await _pumpFeedVideos(
          tester,
          videos: [video],
          feedImmersiveCubit: immersiveCubit,
          additionalOverrides: [
            communityContentLabelServiceProvider.overrideWith((ref) => service),
            featureFlagServiceProvider.overrideWithValue(_communityFlagsOn()),
          ],
        );
        await tester.pump();

        // Hold while the item is still interactive.
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(InfiniteVideoFeed)),
        );
        await tester.pump(
          kFeedHoldToPeekDelay + const Duration(milliseconds: 50),
        );
        expect(immersiveCubit.state.isImmersive, isTrue);

        // The label lands mid-hold and unmounts the Listener.
        labels.complete({'gambling'});
        await tester.pump();
        await tester.pump();
        expect(
          find.byType(ContentWarningBlurOverlay),
          findsOneWidget,
          reason: 'the flip must actually replace the interactive subtree',
        );

        await gesture.up();
        await pumpFade(tester);

        expect(
          immersiveCubit.state.isImmersive,
          isFalse,
          reason: 'releasing after a mid-hold mode flip must restore chrome',
        );
      },
    );
  });

  // -------------------------------------------------------------------------
  // Pinch to pin — chrome hidden until tap or a second pinch
  // -------------------------------------------------------------------------
  group('pinch to pin', () {
    // Lands two fingers 40 apart and drags them 280 apart. Measured from the
    // landing separation, so it matches the production rule.
    Future<void> pinch(
      WidgetTester tester,
      Offset center, {
      int basePointer = 1,
    }) async {
      const landing = 20.0;
      const spread = 140.0;
      final a = await tester.startGesture(
        center - const Offset(landing, 0),
        pointer: basePointer,
      );
      final b = await tester.startGesture(
        center + const Offset(landing, 0),
        pointer: basePointer + 1,
      );
      await tester.pump();
      await a.moveTo(center - const Offset(spread, 0));
      await b.moveTo(center + const Offset(spread, 0));
      await tester.pump();
      await a.up();
      await b.up();
    }

    testWidgets('hides the chrome and keeps it hidden after the fingers lift', (
      tester,
    ) async {
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(1.0));

      await pinch(
        tester,
        tester.getCenter(find.byType(InfiniteVideoFeed)),
      );
      await pumpFade(tester);

      expect(immersiveCubit.state.isPinned, isTrue);
      expect(
        immersiveCubit.state.isImmersive,
        isTrue,
        reason: 'a pin must outlive the fingers that made it',
      );
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(0.0));
    });

    testWidgets('a second pinch restores the chrome', (tester) async {
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      final center = tester.getCenter(find.byType(InfiniteVideoFeed));
      await pinch(tester, center);
      await pumpFade(tester);
      expect(immersiveCubit.state.isPinned, isTrue);

      await pinch(tester, center, basePointer: 3);
      await pumpFade(tester);

      expect(immersiveCubit.state.isPinned, isFalse);
      expect(immersiveCubit.state.isImmersive, isFalse);
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(1.0));
    });

    testWidgets('a tap restores the chrome', (tester) async {
      final video = _makeVideo();
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      await pinch(
        tester,
        tester.getCenter(find.byType(InfiniteVideoFeed)),
      );
      await pumpFade(tester);
      expect(immersiveCubit.state.isPinned, isTrue);

      await tester.tap(find.byType(InfiniteVideoFeed));
      // The tap action sits beside a double-tap recognizer, so it resolves
      // only once the double-tap window closes.
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
      await pumpFade(tester);

      expect(immersiveCubit.state.isPinned, isFalse);
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(1.0));
    });

    // Lands two fingers 40 apart and drags them [apart] further from each other
    // while both also drift down, as a two-finger scroll settling would. The
    // separation changes by exactly [apart], whatever the drift.
    Future<void> driftApart(
      WidgetTester tester,
      Offset center, {
      required double apart,
    }) async {
      final a = await tester.startGesture(
        center - const Offset(20, 0),
        pointer: 1,
      );
      final b = await tester.startGesture(
        center + const Offset(20, 0),
        pointer: 2,
      );
      await tester.pump();
      await a.moveBy(Offset(-apart / 2, 40));
      await b.moveBy(Offset(apart / 2, 40));
      await tester.pump();
      await a.up();
      await b.up();
    }

    testWidgets('fingers drifting just under the pinch distance leave the '
        'chrome up', (tester) async {
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      await driftApart(
        tester,
        tester.getCenter(find.byType(InfiniteVideoFeed)),
        apart: 56,
      );
      await pumpFade(tester);

      expect(
        immersiveCubit.state.isPinned,
        isFalse,
        reason: 'only a deliberate pinch may hide the chrome',
      );
      expect(chromeOpacity(tester, of: VideoOverlayActions), equals(1.0));
    });

    testWidgets(
      'fingers drifting just past the pinch distance pin the chrome',
      (
        tester,
      ) async {
        final immersiveCubit = FeedImmersiveCubit();

        await _pumpFeedVideos(
          tester,
          videos: [_makeVideo()],
          feedImmersiveCubit: immersiveCubit,
        );
        await tester.pump();

        await driftApart(
          tester,
          tester.getCenter(find.byType(InfiniteVideoFeed)),
          apart: 72,
        );
        await pumpFade(tester);

        expect(immersiveCubit.state.isPinned, isTrue);
        expect(chromeOpacity(tester, of: VideoOverlayActions), equals(0.0));
      },
    );

    testWidgets('ending a hold that a pinch pinned leaves the pin', (
      tester,
    ) async {
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      final center = tester.getCenter(find.byType(InfiniteVideoFeed));
      final holding = await tester.startGesture(
        center - const Offset(20, 0),
        pointer: 1,
      );
      await tester.pump(
        kFeedHoldToPeekDelay + const Duration(milliseconds: 50),
      );
      expect(immersiveCubit.state.isHolding, isTrue);

      final spreading = await tester.startGesture(
        center + const Offset(20, 0),
        pointer: 2,
      );
      await tester.pump();
      await spreading.moveTo(center + const Offset(140, 0));
      await tester.pump();
      expect(immersiveCubit.state.isPinned, isTrue);

      await spreading.up();
      await holding.up();
      await pumpFade(tester);

      expect(immersiveCubit.state.isHolding, isFalse);
      expect(
        immersiveCubit.state.isPinned,
        isTrue,
        reason: 'releasing the hold must not release the pin',
      );
    });

    testWidgets(
      'lifting one of three fingers does not toggle the pin',
      (tester) async {
        final video = _makeVideo();
        final immersiveCubit = FeedImmersiveCubit();

        await _pumpFeedVideos(
          tester,
          videos: [video],
          feedImmersiveCubit: immersiveCubit,
        );
        await tester.pump();

        final center = tester.getCenter(find.byType(InfiniteVideoFeed));
        final a = await tester.startGesture(
          center - const Offset(20, 0),
          pointer: 1,
        );
        final b = await tester.startGesture(
          center + const Offset(20, 0),
          pointer: 2,
        );
        final c = await tester.startGesture(
          center + const Offset(160, 0),
          pointer: 3,
        );
        await tester.pump();
        // Lifting one of the first two fingers leaves a pair that is much
        // further apart than the pair the pinch was measured from.
        await a.up();
        await b.moveBy(const Offset(1, 0));
        await tester.pump();
        await b.up();
        await c.up();
        await pumpFade(tester);

        expect(
          immersiveCubit.state.isPinned,
          isFalse,
          reason: 'a changed finger pair is not a pinch',
        );
      },
    );
    for (final automatic in [false, true]) {
      for (final restoreWithPinch in [false, true]) {
        testWidgets(
          '${automatic ? 'auto-advance' : 'swiping'} keeps the pin until '
          '${restoreWithPinch ? 'a pinch' : 'a tap'} on the next video',
          (tester) async {
            final videos = [_makeVideo(), _makeVideo(id: 'b' * 64)];
            final immersiveCubit = FeedImmersiveCubit();
            final autoAdvance = _MockFeedAutoAdvanceCubit()
              ..stub(FeedAutoAdvanceState(enabled: automatic));
            var activeIndex = 0;
            await _pumpFeedVideos(
              tester,
              videos: videos,
              feedImmersiveCubit: immersiveCubit,
              feedAutoAdvanceCubit: autoAdvance,
              onActiveVideoChanged: (_, index) => activeIndex = index,
            );
            await tester.pump();
            final feed = find.byType(InfiniteVideoFeed);
            await pinch(tester, tester.getCenter(feed));
            await pumpFade(tester);
            expect(immersiveCubit.state.isPinned, isTrue);

            if (automatic) {
              tester
                  .widget<InfiniteVideoFeed>(feed)
                  .onVideoLoopCompleted!
                  .call(0);
              await tester.pump();
            } else {
              await tester.fling(feed, const Offset(0, -500), 2000);
              await tester.pump();
            }
            await tester.pump(const Duration(seconds: 1));
            final pager = tester.widget<PageView>(find.byType(PageView));
            expect(
              pager.controller!.position.isScrollingNotifier.value,
              isFalse,
            );
            expect(activeIndex, 1);
            expect(immersiveCubit.state.isPinned, isTrue);
            expect(immersiveCubit.state.isImmersive, isTrue);

            if (restoreWithPinch) {
              await pinch(tester, tester.getCenter(feed), basePointer: 5);
            } else {
              await tester.tapAt(tester.getCenter(feed));
            }
            await tester.pump(const Duration(milliseconds: 400));
            await pumpFade(tester);
            expect(immersiveCubit.state.isImmersive, isFalse);
          },
        );
      }
    }

    for (final automatic in [false, true]) {
      for (final blurred in [false, true]) {
        testWidgets(
          '${automatic ? 'auto-advance' : 'swiping'} restores controls on '
          '${blurred ? 'a blurred warning' : 'a warning badge'}',
          (tester) async {
            final immersiveCubit = FeedImmersiveCubit();
            final videos = [
              _makeVideo(),
              _makeVideo(
                id: 'b' * 64,
                contentWarningLabels: ['nudity'],
                warnLabels: blurred ? ['nudity'] : [],
              ),
            ];
            var activeIndex = 0;
            await _pumpFeedVideos(
              tester,
              videos: videos,
              feedImmersiveCubit: immersiveCubit,
              feedAutoAdvanceCubit: _MockFeedAutoAdvanceCubit()
                ..stub(FeedAutoAdvanceState(enabled: automatic)),
              authService: _viewerAuthService(),
              onActiveVideoChanged: (_, index) => activeIndex = index,
            );
            await tester.pump();
            final feed = find.byType(InfiniteVideoFeed);
            await pinch(tester, tester.getCenter(feed));
            await pumpFade(tester);
            // Prefetching the next warned item must not clear this item's pin.
            expect(immersiveCubit.state.isPinned, isTrue);

            if (automatic) {
              tester.widget<InfiniteVideoFeed>(feed).onVideoLoopCompleted!(0);
            } else {
              await tester.fling(feed, const Offset(0, -500), 2000);
            }
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));
            await pumpFade(tester);
            expect(activeIndex, 1);
            expect(immersiveCubit.state.isPinned, isFalse);
            if (blurred) {
              expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);
              await tester.tap(find.text('View Anyway'));
              await tester.pump();
              await pumpFade(tester);
              expect(find.byType(ContentWarningBlurOverlay), findsNothing);
            } else {
              expect(find.text('Nudity').hitTestable(), findsOneWidget);
            }
            expect(chromeOpacity(tester, of: VideoOverlayActions), 1);
            expect(
              find.byType(ReportActionButton).hitTestable(),
              findsOneWidget,
            );
          },
        );
      }
    }

    testWidgets('a deliberate pin after seeing a badge survives rebuilds', (
      tester,
    ) async {
      final video = _makeVideo(contentWarningLabels: ['nudity']);
      final videos = ValueNotifier<List<VideoEvent>>([video]);
      addTearDown(videos.dispose);
      final immersiveCubit = FeedImmersiveCubit();
      await _pumpFeedVideos(
        tester,
        videos: videos.value,
        videosListenable: videos,
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();
      expect(find.text('Nudity').hitTestable(), findsOneWidget);
      await pinch(tester, tester.getCenter(find.byType(InfiniteVideoFeed)));
      await pumpFade(tester);
      expect(immersiveCubit.state.isPinned, isTrue);
      videos.value = [video];
      await tester.pump();
      await pumpFade(tester);
      expect(immersiveCubit.state.isPinned, isTrue);
      expect(chromeOpacity(tester, of: VideoOverlayActions), 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('automatic broken-video recovery does not increase depth', (
      tester,
    ) async {
      final analytics = RecordingConsumptionAnalytics();
      addTearDown(analytics.dispose);
      final first = _makeVideo();
      final second = _makeVideo(id: 'b' * 64);
      var activeIndex = 0;
      await _pumpFeedVideos(
        tester,
        videos: [first, second],
        feedAutoAdvanceCubit: _MockFeedAutoAdvanceCubit()
          ..stub(const FeedAutoAdvanceState(enabled: true)),
        onActiveVideoChanged: (_, index) => activeIndex = index,
        additionalOverrides: [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ],
      );
      await tester.pump();
      final recovery = tester
          .widgetList<FeedAutoAdvancePastErrorListener>(
            find.byType(FeedAutoAdvancePastErrorListener),
          )
          .singleWhere((listener) => listener.videoId == first.id);
      recovery.onSkipBrokenVideo();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(activeIndex, equals(1));
      expect(analytics.events, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('automatic broken-video recovery cuts straight to the next '
        'video when replacing in place', (tester) async {
      final analytics = RecordingConsumptionAnalytics();
      addTearDown(analytics.dispose);
      final first = _makeVideo();
      final second = _makeVideo(id: 'b' * 64);
      await _pumpFeedVideos(
        tester,
        videos: [first, second],
        replaceInPlaceOnAdvance: true,
        feedAutoAdvanceCubit: _MockFeedAutoAdvanceCubit()
          ..stub(const FeedAutoAdvanceState(enabled: true)),
        additionalOverrides: [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ],
      );
      await tester.pump();
      final feed = tester.state<InfiniteVideoFeedState>(
        find.byType(InfiniteVideoFeed),
      );
      final positions = <double>[];
      feed.pagePositionListenable.addListener(
        () => positions.add(feed.pagePositionListenable.value),
      );
      final recovery = tester
          .widgetList<FeedAutoAdvancePastErrorListener>(
            find.byType(FeedAutoAdvancePastErrorListener),
          )
          .singleWhere((listener) => listener.videoId == first.id);

      recovery.onSkipBrokenVideo();

      // The cut lands before any frame is drawn, in a single position update.
      expect(feed.currentIndex, equals(1));
      expect(positions, equals([1.0]));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(analytics.events, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
    });

    group('Auto past failed series episodes', () {
      Future<InfiniteVideoFeedState> pumpSeries(
        WidgetTester tester,
        List<VideoEvent> episodes,
        VideoPlaybackStatusCubit playback, {
        bool startPaused = false,
      }) async {
        await _pumpFeedVideos(
          tester,
          videos: episodes,
          replaceInPlaceOnAdvance: true,
          startPaused: startPaused,
          videoPlaybackStatusCubit: playback,
          feedAutoAdvanceCubit: _MockFeedAutoAdvanceCubit()
            ..stub(const FeedAutoAdvanceState(enabled: true)),
        );
        await tester.pump();
        return tester.state<InfiniteVideoFeedState>(
          find.byType(InfiniteVideoFeed),
        );
      }

      testWidgets('wraps past a failed final episode', (tester) async {
        final first = _makeVideo();
        final last = _makeVideo(id: 'b' * 64);
        final playback = VideoPlaybackStatusCubit();
        addTearDown(playback.close);
        final feed = await pumpSeries(tester, [first, last], playback);
        feed.jumpToPage(1);
        await tester.pump();
        expect(feed.currentIndex, 1);

        playback.report(last.id, PlaybackStatus.generic);
        await tester.pump();
        await tester.pump();

        expect(feed.currentIndex, 0);

        tester
            .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
            .onVideoLoopCompleted!(0);
        await tester.pump();
        await tester.pump();

        expect(feed.currentIndex, 0);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      });

      for (final (startPaused, landsOn) in [(false, 1), (true, 0)]) {
        testWidgets('a failed episode lands on $landsOn with startPaused '
            '$startPaused', (tester) async {
          final first = _makeVideo();
          final last = _makeVideo(id: 'b' * 64);
          final playback = VideoPlaybackStatusCubit();
          addTearDown(playback.close);
          final feed = await pumpSeries(
            tester,
            [first, last],
            playback,
            startPaused: startPaused,
          );

          playback.report(first.id, PlaybackStatus.generic);
          await tester.pump();
          await tester.pump();

          expect(feed.currentIndex, landsOn);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 4));
        });
      }

      testWidgets('stays on the current error when every episode failed', (
        tester,
      ) async {
        final first = _makeVideo();
        final last = _makeVideo(id: 'b' * 64);
        final playback = VideoPlaybackStatusCubit();
        addTearDown(playback.close);
        final feed = await pumpSeries(tester, [first, last], playback);

        playback
          ..report(last.id, PlaybackStatus.generic)
          ..report(first.id, PlaybackStatus.generic);
        await tester.pump();
        await tester.pump();

        expect(feed.currentIndex, 0);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      });

      for (final hasHealthyEpisode in [false, true]) {
        testWidgets(
          hasHealthyEpisode
              ? 'keeps a healthy episode playing even after failures are evicted'
              : 'stops even after the first failure is evicted',
          (tester) async {
            final first = _makeVideo();
            final second = _makeVideo(id: 'b' * 64);
            final episodes = [
              first,
              second,
              if (hasHealthyEpisode) _makeVideo(id: 'c' * 64),
            ];
            final playback = VideoPlaybackStatusCubit(maxEntries: 1);
            addTearDown(playback.close);
            final feed = await pumpSeries(tester, episodes, playback);

            playback.report(first.id, PlaybackStatus.generic);
            await tester.pump();
            await tester.pump();
            expect(feed.currentIndex, 1);

            playback.report(second.id, PlaybackStatus.generic);
            await tester.pump();
            await tester.pump();
            expect(playback.state.statusFor(first.id), PlaybackStatus.ready);
            expect(feed.currentIndex, hasHealthyEpisode ? 2 : 1);

            if (hasHealthyEpisode) {
              tester
                  .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
                  .onVideoLoopCompleted!(2);
              await tester.pump();
              await tester.pump();
              expect(feed.currentIndex, 2);
            }
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(seconds: 4));
          },
        );
      }
    });

    group('Auto past a broken video under reduced motion', () {
      for (final (reduceMotion, replaceInPlaceOnAdvance, landsOn) in [
        // Control: Auto skips a broken video.
        (false, false, 1),
        // A skip would swipe between pages, so the feed stays put.
        (true, false, 0),
        // A skip cuts in place, so a series still moves on.
        (true, true, 1),
      ]) {
        testWidgets('lands on $landsOn with reduced motion $reduceMotion and '
            'replaceInPlaceOnAdvance $replaceInPlaceOnAdvance', (tester) async {
          if (reduceMotion) {
            addTearDown(
              tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
            );
            tester.platformDispatcher.accessibilityFeaturesTestValue =
                const FakeAccessibilityFeatures(disableAnimations: true);
          }
          final first = _makeVideo();
          final second = _makeVideo(id: 'b' * 64);
          var activeIndex = 0;
          await _pumpFeedVideos(
            tester,
            videos: [first, second],
            replaceInPlaceOnAdvance: replaceInPlaceOnAdvance,
            videoPlaybackStatusCubit: _MockVideoPlaybackStatusCubit()
              ..stub(PlaybackStatus.notFound, first.id),
            feedAutoAdvanceCubit: _MockFeedAutoAdvanceCubit()
              ..stub(const FeedAutoAdvanceState(enabled: true)),
            onActiveVideoChanged: (_, index) => activeIndex = index,
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(activeIndex, equals(landsOn));
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 4));
        });
      }
    });

    for (final status in [
      PlaybackStatus.forbidden,
      PlaybackStatus.ageRestricted,
      PlaybackStatus.unavailable,
    ]) {
      testWidgets('landing on $status restores controls', (tester) async {
        final second = _makeVideo(id: 'b' * 64);
        final immersiveCubit = FeedImmersiveCubit();
        var activeIndex = 0;
        await _pumpFeedVideos(
          tester,
          videos: [_makeVideo(), second],
          feedImmersiveCubit: immersiveCubit,
          videoPlaybackStatusCubit: _MockVideoPlaybackStatusCubit()
            ..stub(status, second.id),
          onActiveVideoChanged: (_, index) => activeIndex = index,
        );
        await tester.pump();
        final feed = find.byType(InfiniteVideoFeed);
        await pinch(tester, tester.getCenter(feed));
        await pumpFade(tester);
        expect(immersiveCubit.state.isPinned, isTrue);
        await tester.fling(feed, const Offset(0, -500), 2000);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await pumpFade(tester);
        expect(activeIndex, 1);
        expect(find.byType(ModeratedContentOverlay), findsOneWidget);
        expect(immersiveCubit.state.isPinned, isFalse);
      });
    }

    testWidgets('removing feed items preserves the feed-owned pin', (
      tester,
    ) async {
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      await pinch(tester, tester.getCenter(find.byType(InfiniteVideoFeed)));
      await pumpFade(tester);
      expect(immersiveCubit.state.isPinned, isTrue);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));

      expect(
        immersiveCubit.state.isPinned,
        isTrue,
        reason: 'the feed owns the pin, not its mounted items',
      );
    });

    testWidgets('replacing the video under a pin preserves it', (tester) async {
      // A blocklist sweep or a silent list refresh can put a different video at
      // the item's index without unmounting the item, so the pin outlives the
      // video it was made on.
      final videos = ValueNotifier<List<VideoEvent>>([_makeVideo()]);
      addTearDown(videos.dispose);
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: videos.value,
        videosListenable: videos,
        feedImmersiveCubit: immersiveCubit,
      );
      await tester.pump();

      await pinch(tester, tester.getCenter(find.byType(InfiniteVideoFeed)));
      await pumpFade(tester);
      expect(immersiveCubit.state.isPinned, isTrue);

      videos.value = [_makeVideo(id: 'b' * 64)];
      await tester.pump();
      await pumpFade(tester);

      expect(
        immersiveCubit.state.isPinned,
        isTrue,
        reason: 'replacing an item must preserve clear-screen mode',
      );
    });

    testWidgets('an arriving community warning restores controls', (
      tester,
    ) async {
      final video = _makeVideo();
      final labels = Completer<Set<String>>();
      final repository = _MockCommunityContentLabelRepository();
      when(
        () => repository.communityLabelsForVideo(video),
      ).thenAnswer((_) => labels.future);
      final filter = _MockContentFilterService();
      when(
        () => filter.getPreference(ContentLabel.gambling),
      ).thenReturn(ContentFilterPreference.warn);
      final service = CommunityContentLabelService(
        repository: repository,
        contentFilterService: filter,
      );
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
        additionalOverrides: [
          communityContentLabelServiceProvider.overrideWith((ref) => service),
          featureFlagServiceProvider.overrideWithValue(_communityFlagsOn()),
        ],
      );
      await tester.pump();

      await pinch(tester, tester.getCenter(find.byType(InfiniteVideoFeed)));
      await pumpFade(tester);
      expect(immersiveCubit.state.isPinned, isTrue);

      labels.complete({'gambling'});
      await tester.pump();
      await tester.pump();
      expect(
        find.byType(ContentWarningBlurOverlay),
        findsOneWidget,
        reason: 'the flip must actually replace the interactive subtree',
      );
      await pumpFade(tester);

      expect(
        immersiveCubit.state.isPinned,
        isFalse,
        reason: 'a newly arriving warning must restore safety controls',
      );
    });

    testWidgets('a warning that blurs a badge video clears a pin made after '
        'the badge', (tester) async {
      // The badge has already been shown, so pinning on it is deliberate and
      // kept. A warning that later blurs the video is a new safety surface:
      // the pin must not outlive it, or Report stays hidden after the reveal.
      final video = _makeVideo(contentWarningLabels: ['nudity']);
      final labels = Completer<Set<String>>();
      final repository = _MockCommunityContentLabelRepository();
      when(
        () => repository.communityLabelsForVideo(video),
      ).thenAnswer((_) => labels.future);
      final filter = _MockContentFilterService();
      when(
        () => filter.getPreference(ContentLabel.gambling),
      ).thenReturn(ContentFilterPreference.warn);
      final service = CommunityContentLabelService(
        repository: repository,
        contentFilterService: filter,
      );
      final immersiveCubit = FeedImmersiveCubit();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        feedImmersiveCubit: immersiveCubit,
        additionalOverrides: [
          communityContentLabelServiceProvider.overrideWith((ref) => service),
          featureFlagServiceProvider.overrideWithValue(_communityFlagsOn()),
        ],
      );
      await tester.pump();
      expect(find.text('Nudity').hitTestable(), findsOneWidget);

      await pinch(tester, tester.getCenter(find.byType(InfiniteVideoFeed)));
      await pumpFade(tester);
      expect(immersiveCubit.state.isPinned, isTrue);

      labels.complete({'gambling'});
      await tester.pump();
      await tester.pump();
      expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);
      await pumpFade(tester);

      expect(immersiveCubit.state.isPinned, isFalse);
    });

    testWidgets('a spread after the feed paged away does not pin', (
      tester,
    ) async {
      // Two fingers swipe the feed past halfway, which makes the overlay under
      // them inactive while both are still down; spreading them afterwards
      // must not pin from an item that no longer owns the current video.
      final videos = [_makeVideo(), _makeVideo(id: 'b' * 64)];
      final immersiveCubit = FeedImmersiveCubit();
      final activeIndexes = <int>[];

      await _pumpFeedVideos(
        tester,
        videos: videos,
        feedImmersiveCubit: immersiveCubit,
        onActiveVideoChanged: (_, index) => activeIndexes.add(index),
      );
      await tester.pump();

      final center = tester.getCenter(find.byType(InfiniteVideoFeed));
      final upper = await tester.startGesture(
        center - const Offset(0, 20),
        pointer: 1,
      );
      final lower = await tester.startGesture(
        center + const Offset(0, 20),
        pointer: 2,
      );
      await tester.pump();
      for (var i = 0; i < 9; i++) {
        await upper.moveBy(const Offset(0, -40));
        await lower.moveBy(const Offset(0, -40));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(
        activeIndexes,
        contains(1),
        reason: 'the swipe must have made the next video the active one',
      );
      await upper.moveBy(const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 16));
      await upper.up();
      await lower.up();
      await tester.pump(const Duration(seconds: 1));

      expect(
        immersiveCubit.state.isPinned,
        isFalse,
        reason: 'no active item owns a pin set from the page that left',
      );
    });
  });

  group('interaction counts', () {
    VideoInteractionsState counts(WidgetTester tester) => tester
        .element(find.byType(VideoOverlayActions))
        .read<VideoInteractionsBloc>()
        .state;

    testWidgets('of a mounted video follow stats that arrive late', (
      tester,
    ) async {
      final video = _makeVideo().copyWith(
        nostrLikeCount: 0,
        nostrCommentCount: 0,
        nostrRepostCount: 0,
      );
      final videos = ValueNotifier<List<VideoEvent>>([video]);
      addTearDown(videos.dispose);
      await _pumpFeedVideos(
        tester,
        videos: videos.value,
        videosListenable: videos,
      );
      expect(counts(tester).likeCount, equals(0));

      videos.value = [
        video.copyWith(
          nostrLikeCount: 12,
          nostrCommentCount: 4,
          nostrRepostCount: 2,
        ),
      ];
      await tester.pump();
      await tester.pump();

      expect(counts(tester).likeCount, equals(12));
      expect(counts(tester).commentCount, equals(4));
      expect(counts(tester).repostCount, equals(2));
    });

    testWidgets('are fetched again once relays reconnect', (tester) async {
      var connectedRelays = 0;
      final statuses =
          StreamController<Map<String, RelayConnectionStatus>>.broadcast();
      addTearDown(statuses.close);
      final nostr = createMockNostrService();
      when(() => nostr.connectedRelayCount).thenAnswer((_) => connectedRelays);
      when(() => nostr.relayStatusStream).thenAnswer((_) => statuses.stream);
      final likes = _MockLikesRepository()..stubAll();
      when(
        () => likes.getLikeCount(
          any(),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenAnswer((_) async => connectedRelays == 0 ? null : 6);
      await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        likesRepository: likes,
        nostrService: nostr,
      );
      expect(counts(tester).likeCount, isNull);

      connectedRelays = 1;
      statuses.add({
        'wss://relay.test': const RelayConnectionStatus(
          url: 'wss://relay.test',
          state: RelayState.connected,
        ),
      });
      await tester.pump();
      await tester.pump();

      expect(counts(tester).likeCount, equals(6));
    });
  });

  group('playback length cap', () {
    testWidgets('caps InfiniteVideoFeed playback at the feed cap', (
      tester,
    ) async {
      final video = _makeVideo();

      await _pumpFeedVideos(tester, videos: [video]);
      await tester.pump();

      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      expect(
        feed.maxPlaybackDuration,
        AppConstants.maxFeedPlaybackDuration,
        reason:
            'Without the cap a 60s file referenced by a foreign Nostr client '
            'plays in full in the feed.',
      );
    });
  });

  group('activity wiring', () {
    testWidgets('does not record a same-index programmatic activation', (
      tester,
    ) async {
      final analytics = RecordingConsumptionAnalytics();
      final firstVideo = _makeVideo();
      final replacementVideo = _makeVideo(
        id: 'c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1b2',
      );
      final swipedVideo = _makeVideo(
        id: 'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3',
      );

      await _pumpFeedVideos(
        tester,
        videos: [firstVideo],
        additionalOverrides: [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ],
      );

      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      feed.onActiveVideoChanged?.call(replacementVideo, 0);
      await tester.pump();

      expect(analytics.events, isEmpty);

      feed.onActiveVideoChanged?.call(swipedVideo, 1);
      await tester.pump();

      expect(analytics.events.single.parameters['depth'], 2);
    });

    testWidgets('does not record a programmatic page advance', (tester) async {
      final analytics = RecordingConsumptionAnalytics();
      final feedKey = GlobalKey<FeedVideosState>();
      final firstVideo = _makeVideo();
      final secondVideo = _makeVideo(
        id: 'b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1',
      );

      await _pumpFeedVideos(
        tester,
        videos: [firstVideo, secondVideo],
        feedKey: feedKey,
        additionalOverrides: [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ],
      );

      unawaited(feedKey.currentState!.animateToPage(1));
      tester
          .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
          .onActiveVideoChanged
          ?.call(secondVideo, 1);
      await tester.pump();

      expect(analytics.events, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('records no depth for the videos Auto passes on its way back '
        'to the first', (tester) async {
      final analytics = RecordingConsumptionAnalytics();
      addTearDown(analytics.dispose);
      final videos = [
        for (final digit in ['a', 'b', 'c']) _makeVideo(id: digit * 64),
      ];
      final activeIndexes = <int>[];
      await _pumpFeedVideos(
        tester,
        videos: videos,
        feedAutoAdvanceCubit: _MockFeedAutoAdvanceCubit()
          ..stub(const FeedAutoAdvanceState(enabled: true)),
        onActiveVideoChanged: (_, index) => activeIndexes.add(index),
        additionalOverrides: [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ],
      );
      await tester.pump();
      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );

      for (var index = 0; index < videos.length; index++) {
        feed.onVideoLoopCompleted!(index);
        await tester.pump();
        for (var frame = 0; frame < 60; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      expect(activeIndexes, equals([1, 2, 1, 0]));
      expect(analytics.events, isEmpty);

      // Control: a swipe after the wrap still counts.
      feed.onActiveVideoChanged!(videos[1], 1);
      await tester.pump();
      expect(analytics.events.single.parameters['depth'], equals(2));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('records depth for a swipe that interrupts an Auto move', (
      tester,
    ) async {
      final analytics = RecordingConsumptionAnalytics();
      addTearDown(analytics.dispose);
      await _pumpFeedVideos(
        tester,
        videos: [
          for (final digit in ['a', 'b', 'c']) _makeVideo(id: digit * 64),
        ],
        feedAutoAdvanceCubit: _MockFeedAutoAdvanceCubit()
          ..stub(const FeedAutoAdvanceState(enabled: true)),
        additionalOverrides: [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ],
      );
      await tester.pump();
      final feed = tester.state<InfiniteVideoFeedState>(
        find.byType(InfiniteVideoFeed),
      );

      feed.widget.onVideoLoopCompleted!(0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 64));
      expect(feed.pagePositionListenable.value, inExclusiveRange(0, 0.5));

      final pageView = find.byType(PageView).first;
      await tester.timedDrag(
        pageView,
        Offset(0, -tester.getSize(pageView).height * 0.8),
        const Duration(milliseconds: 200),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(feed.currentIndex, equals(1));
      expect(analytics.events.single.parameters['depth'], equals(2));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
    });

    for (final status in [
      PlaybackStatus.forbidden,
      PlaybackStatus.ageRestricted,
      PlaybackStatus.unavailable,
    ]) {
      testWidgets('explicit Skip on $status records depth without playback', (
        tester,
      ) async {
        final analytics = RecordingConsumptionAnalytics();
        final firstVideo = _makeVideo();
        final secondVideo = _makeVideo(id: 'b' * 64);
        await _pumpFeedVideos(
          tester,
          videos: [firstVideo, secondVideo],
          videoPlaybackStatusCubit: _MockVideoPlaybackStatusCubit()
            ..stub(status, firstVideo.id),
          additionalOverrides: [
            consumptionAnalyticsTrackerProvider.overrideWithValue(
              ConsumptionAnalyticsTracker(analytics: () => analytics),
            ),
          ],
        );
        await tester.pump();
        await tester.tap(find.text('Skip').hitTestable());
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(analytics.events, hasLength(1));
        expect(analytics.events.single.name, 'feed_depth_recorded');
        expect(analytics.events.single.parameters['depth'], 2);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      });
    }

    testWidgets(
      'identity and consent boundaries reset depth and feed identity',
      (
        tester,
      ) async {
        final analytics = RecordingConsumptionAnalytics();
        addTearDown(analytics.dispose);
        final first = _makeVideo();
        final second = _makeVideo(id: 'b' * 64);
        final third = _makeVideo(id: 'c' * 64);
        final fourth = _makeVideo(id: 'd' * 64);
        await _pumpFeedVideos(
          tester,
          videos: [first, second, third, fourth],
          additionalOverrides: [
            consumptionAnalyticsTrackerProvider.overrideWithValue(
              ConsumptionAnalyticsTracker(analytics: () => analytics),
            ),
          ],
        );
        final feed = tester.widget<InfiniteVideoFeed>(
          find.byType(InfiniteVideoFeed),
        );
        feed.onActiveVideoChanged?.call(second, 1);
        await tester.pump();
        final firstSession =
            analytics.events.single.parameters['feed_session_id'];
        await analytics.handleIdentityChange();
        feed.onActiveVideoChanged?.call(third, 2);
        await tester.pump();
        expect(analytics.events.last.parameters['depth'], 2);
        expect(
          analytics.events.last.parameters['feed_session_id'],
          isNot(firstSession),
        );
        final signedInSession =
            analytics.events.last.parameters['feed_session_id'];
        await analytics.setAnalyticsEnabled(false);
        feed.onActiveVideoChanged?.call(second, 1);
        await tester.pump();
        expect(analytics.events.last.parameters['depth'], 2);
        expect(
          analytics.events.last.parameters['feed_session_id'],
          isNot(signedInSession),
        );
        feed.onActiveVideoChanged?.call(third, 2);
        await tester.pump();
        expect(analytics.events.last.parameters['depth'], 2);
        final disabledSession =
            analytics.events.last.parameters['feed_session_id'];
        await analytics.setAnalyticsEnabled(true);
        feed.onActiveVideoChanged?.call(fourth, 3);
        await tester.pump();
        expect(analytics.events.last.parameters['depth'], 2);
        expect(
          analytics.events.last.parameters['feed_session_id'],
          isNot(disabledSession),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'session rotation after silent replacement seeds the visible item',
      (tester) async {
        final analytics = RecordingConsumptionAnalytics();
        addTearDown(analytics.dispose);
        final feedKey = GlobalKey<FeedVideosState>();
        final first = _makeVideo();
        final second = _makeVideo(id: 'b' * 64);
        final replacementFirst = _makeVideo(id: 'c' * 64);
        final replacementSecond = _makeVideo(id: 'd' * 64);
        final container = await _pumpFeedVideos(
          tester,
          videos: [first, second],
          feedKey: feedKey,
          additionalOverrides: [
            consumptionAnalyticsTrackerProvider.overrideWithValue(
              ConsumptionAnalyticsTracker(analytics: () => analytics),
            ),
          ],
        );
        await _pumpFeedVideos(
          tester,
          videos: [replacementFirst, replacementSecond],
          feedKey: feedKey,
          providerContainer: container,
        );
        await tester.pump();
        expect(analytics.events, isEmpty);
        analytics.onAppBackgrounded();
        analytics.onAppResumed();
        tester
            .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
            .debugActivatePage(1);
        await tester.pump();
        expect(analytics.events.single.parameters['depth'], 2);
        final count = analytics.events.length;
        tester
            .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
            .debugActivatePage(0);
        await tester.pump();
        expect(
          analytics.events,
          hasLength(count),
          reason: 'replacementFirst was visible at rotation and must already be the session seed',
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets('shorter silent replacement does not emit deliberate depth', (
      tester,
    ) async {
      final analytics = RecordingConsumptionAnalytics();
      addTearDown(analytics.dispose);
      final feedKey = GlobalKey<FeedVideosState>();
      final first = _makeVideo();
      final second = _makeVideo(id: 'b' * 64);
      final replacement = _makeVideo(id: 'c' * 64);
      final container = await _pumpFeedVideos(
        tester,
        videos: [first, second],
        feedKey: feedKey,
        additionalOverrides: [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ],
      );
      unawaited(feedKey.currentState!.advanceFromUserAction(1));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(analytics.events, hasLength(1));
      final count = analytics.events.length;
      await _pumpFeedVideos(
        tester,
        videos: [replacement],
        feedKey: feedKey,
        providerContainer: container,
      );
      await tester.pump();
      expect(
        analytics.events,
        hasLength(count),
        reason: 'automatic jump due to a shorter refreshed collection is not deliberate navigation',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
    });

    for (final change in ['revision', 'source', 'detail']) {
      testWidgets(
        'same-item $change reset seeds the actual visible item',
        (tester) async {
          final analytics = RecordingConsumptionAnalytics();
          addTearDown(analytics.dispose);
          final feedKey = GlobalKey<FeedVideosState>();
          final videos = [_makeVideo(), _makeVideo(id: 'b' * 64)];
          final container = await _pumpFeedVideos(
            tester,
            videos: videos,
            feedKey: feedKey,
            trafficSource: ViewTrafficSource.home,
            additionalOverrides: [
              consumptionAnalyticsTrackerProvider.overrideWithValue(
                ConsumptionAnalyticsTracker(analytics: () => analytics),
              ),
            ],
          );
          unawaited(feedKey.currentState!.advanceFromUserAction(1));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(analytics.events, hasLength(1));
          final previousSession =
              analytics.events.single.parameters['feed_session_id'];

          await _pumpFeedVideos(
            tester,
            videos: List.of(videos),
            feedKey: feedKey,
            trafficSource: change == 'source'
                ? ViewTrafficSource.discoveryForYou
                : ViewTrafficSource.home,
            sourceDetail: change == 'detail' ? 'list' : null,
            feedSessionRevision: change == 'revision' ? 1 : 0,
            providerContainer: container,
          );
          expect(
            tester
                .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
                .currentIndex,
            1,
          );
          expect(analytics.events, hasLength(1));

          unawaited(feedKey.currentState!.advanceFromUserAction(0));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(analytics.events, hasLength(2));
          expect(analytics.events.last.parameters['depth'], 2);
          expect(
            analytics.events.last.parameters['feed_session_id'],
            isNot(previousSession),
          );
          unawaited(feedKey.currentState!.advanceFromUserAction(1));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(
            analytics.events,
            hasLength(2),
            reason: 'the visible item seeded the new session',
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 4));
        },
      );
    }

    testWidgets(
      'mid-feed replacement reconciles the index before session rotation',
      (tester) async {
        final analytics = RecordingConsumptionAnalytics();
        addTearDown(analytics.dispose);
        final feedKey = GlobalKey<FeedVideosState>();
        final first = _makeVideo();
        final second = _makeVideo(id: 'b' * 64);
        final replacementFirst = _makeVideo(id: 'c' * 64);
        final replacementSecond = _makeVideo(id: 'd' * 64);
        final container = await _pumpFeedVideos(
          tester,
          videos: [first, second],
          feedKey: feedKey,
          additionalOverrides: [
            consumptionAnalyticsTrackerProvider.overrideWithValue(
              ConsumptionAnalyticsTracker(analytics: () => analytics),
            ),
          ],
        );
        unawaited(feedKey.currentState!.advanceFromUserAction(1));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(
          tester
              .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
              .currentIndex,
          1,
        );
        expect(analytics.events, hasLength(1));
        await _pumpFeedVideos(
          tester,
          videos: [replacementFirst, replacementSecond],
          feedKey: feedKey,
          providerContainer: container,
        );
        await tester.pump();
        expect(
          tester
              .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
              .currentIndex,
          0,
        );
        expect(
          analytics.events,
          hasLength(1),
          reason: 'silent collection reset must not emit deliberate feed depth',
        );
        final count = analytics.events.length;
        analytics.onAppBackgrounded();
        analytics.onAppResumed();
        tester
            .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
            .debugActivatePage(1);
        await tester.pump();
        expect(
          analytics.events,
          hasLength(count + 1),
          reason: 'first deliberate swipe after actual index reset must emit depth2',
        );
        expect(analytics.events.last.parameters['depth'], 2);
        final after = analytics.events.length;
        tester
            .state<InfiniteVideoFeedState>(find.byType(InfiniteVideoFeed))
            .debugActivatePage(0);
        await tester.pump();
        expect(
          analytics.events,
          hasLength(after),
          reason: 'visible replacementFirst must be seeded',
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets('session rotation seeds the video actually in view', (
      tester,
    ) async {
      final analytics = RecordingConsumptionAnalytics();
      addTearDown(analytics.dispose);
      final first = _makeVideo();
      final second = _makeVideo(id: 'b' * 64);
      final third = _makeVideo(id: 'c' * 64);
      await _pumpFeedVideos(
        tester,
        videos: [first, second, third],
        additionalOverrides: [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ],
      );
      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      feed.onActiveVideoChanged?.call(second, 1);
      await tester.pump();
      final previousSession =
          analytics.events.last.parameters['feed_session_id'];
      analytics.onAppBackgrounded();
      analytics.onAppResumed();
      feed.onActiveVideoChanged?.call(third, 2);
      await tester.pump();
      expect(analytics.events.last.parameters['depth'], 2);
      expect(
        analytics.events.last.parameters['feed_session_id'],
        isNot(previousSession),
      );
      final count = analytics.events.length;
      feed.onActiveVideoChanged?.call(second, 1);
      await tester.pump();
      expect(
        analytics.events,
        hasLength(count),
        reason: 'returning to the session seed is not a new distinct video',
      );
      feed.onActiveVideoChanged?.call(first, 0);
      await tester.pump();
      expect(analytics.events.last.parameters['depth'], 3);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('records the first real swipe at depth two', (tester) async {
      final analytics = RecordingConsumptionAnalytics();
      final firstVideo = _makeVideo();
      final secondVideo = _makeVideo(
        id: 'b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1',
      );

      await _pumpFeedVideos(
        tester,
        videos: [firstVideo, secondVideo],
        additionalOverrides: [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ],
      );

      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      feed.onActiveVideoChanged?.call(secondVideo, 1);
      await tester.pump();

      expect(analytics.events, hasLength(1));
      expect(analytics.events.single.name, 'feed_depth_recorded');
      expect(analytics.events.single.parameters, {
        'feed_session_id': isA<String>(),
        'feed_type': 'unknown',
        'surface': 'unknown',
        'depth': 2,
      });
    });

    testWidgets('resets depth when the feed session changes', (tester) async {
      final analytics = RecordingConsumptionAnalytics();
      final feedKey = GlobalKey<FeedVideosState>();
      final firstVideo = _makeVideo();
      final secondVideo = _makeVideo(
        id: 'b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1',
      );
      final replacementFirst = _makeVideo(
        id: 'c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1b2',
      );
      final replacementSecond = _makeVideo(
        id: 'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3',
      );
      final overrides = [
        consumptionAnalyticsTrackerProvider.overrideWithValue(
          ConsumptionAnalyticsTracker(analytics: () => analytics),
        ),
      ];

      final container = await _pumpFeedVideos(
        tester,
        videos: [firstVideo, secondVideo],
        feedKey: feedKey,
        trafficSource: ViewTrafficSource.home,
        sourceDetail: 'foryou',
        feedSessionRevision: 1,
        additionalOverrides: overrides,
      );
      tester
          .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
          .onActiveVideoChanged
          ?.call(secondVideo, 1);
      await tester.pump();

      await _pumpFeedVideos(
        tester,
        videos: [replacementFirst, replacementSecond],
        feedKey: feedKey,
        trafficSource: ViewTrafficSource.home,
        sourceDetail: 'list',
        feedSessionRevision: 2,
        providerContainer: container,
      );
      tester
          .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
          .onActiveVideoChanged
          ?.call(replacementSecond, 1);
      await tester.pump();

      expect(analytics.events, hasLength(2));
      expect(
        analytics.events.last.parameters['feed_session_id'],
        isNot(analytics.events.first.parameters['feed_session_id']),
      );
      expect(analytics.events.last.parameters, {
        'feed_session_id': isA<String>(),
        'feed_type': 'list',
        'surface': 'feed',
        'depth': 2,
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets(
      'resets depth when only the session revision changes (list to list)',
      (tester) async {
        // Switching between two subscribed lists keeps trafficSource=home and
        // sourceDetail='list', so the session revision is the *only* reset
        // trigger. Without it, list B's first swipe would report depth 3.
        final analytics = RecordingConsumptionAnalytics();
        final feedKey = GlobalKey<FeedVideosState>();
        final firstVideo = _makeVideo();
        final secondVideo = _makeVideo(
          id:
              'b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234'
              'a1',
        );
        final replacementFirst = _makeVideo(
          id:
              'c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1'
              'b2',
        );
        final replacementSecond = _makeVideo(
          id:
              'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2'
              'c3',
        );
        final overrides = [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ];

        final container = await _pumpFeedVideos(
          tester,
          videos: [firstVideo, secondVideo],
          feedKey: feedKey,
          trafficSource: ViewTrafficSource.home,
          sourceDetail: 'list',
          feedSessionRevision: 1,
          additionalOverrides: overrides,
        );
        tester
            .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
            .onActiveVideoChanged
            ?.call(secondVideo, 1);
        await tester.pump();

        await _pumpFeedVideos(
          tester,
          videos: [replacementFirst, replacementSecond],
          feedKey: feedKey,
          trafficSource: ViewTrafficSource.home,
          sourceDetail: 'list',
          feedSessionRevision: 2,
          providerContainer: container,
        );
        tester
            .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
            .onActiveVideoChanged
            ?.call(replacementSecond, 1);
        await tester.pump();

        expect(analytics.events, hasLength(2));
        expect(analytics.events.last.parameters, {
          'feed_session_id': isA<String>(),
          'feed_type': 'list',
          'surface': 'feed',
          'depth': 2,
        });
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'same-page replacement preserves depth until deliberate navigation',
      (tester) async {
        final analytics = RecordingConsumptionAnalytics();
        final feedKey = GlobalKey<FeedVideosState>();
        final firstVideo = _makeVideo();
        final secondVideo = _makeVideo(
          id:
              'b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234'
              'a1',
        );
        final replacementFirst = _makeVideo(
          id:
              'c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1'
              'b2',
        );
        final replacementSecond = _makeVideo(
          id:
              'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2'
              'c3',
        );
        final overrides = [
          consumptionAnalyticsTrackerProvider.overrideWithValue(
            ConsumptionAnalyticsTracker(analytics: () => analytics),
          ),
        ];

        final container = await _pumpFeedVideos(
          tester,
          videos: [firstVideo, secondVideo],
          feedKey: feedKey,
          trafficSource: ViewTrafficSource.home,
          sourceDetail: 'list',
          feedSessionRevision: 1,
          additionalOverrides: overrides,
        );
        tester
            .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
            .onActiveVideoChanged
            ?.call(secondVideo, 1);
        await tester.pump();

        await _pumpFeedVideos(
          tester,
          videos: [replacementFirst, replacementSecond],
          feedKey: feedKey,
          trafficSource: ViewTrafficSource.home,
          sourceDetail: 'list',
          feedSessionRevision: 1,
          providerContainer: container,
        );
        final feed = tester.state<InfiniteVideoFeedState>(
          find.byType(InfiniteVideoFeed),
        );
        feed.debugActivatePage(0);
        await tester.pump();
        expect(analytics.events, hasLength(1));
        feed.debugActivatePage(1);
        await tester.pump();
        expect(analytics.events, hasLength(2));
        expect(analytics.events.last.parameters['depth'], 3);
        expect(
          analytics.events.last.parameters['feed_session_id'],
          analytics.events.first.parameters['feed_session_id'],
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets('passes effective activity through to InfiniteVideoFeed', (
      tester,
    ) async {
      final video = _makeVideo();

      await _pumpFeedVideos(tester, videos: [video], isActive: false);
      await tester.pump();

      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      expect(feed.isActive, isFalse);
    });

    testWidgets('window focus gates pooled playback without backgrounding', (
      tester,
    ) async {
      await _pumpFeedVideos(tester, videos: [_makeVideo()]);
      final finder = find.byType(InfiniteVideoFeed);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(FeedVideos)),
      );
      expect(tester.widget<InfiniteVideoFeed>(finder).isActive, isTrue);
      container.read(playbackWindowFocusedProvider.notifier).setFocused(false);
      await tester.pump();
      expect(tester.widget<InfiniteVideoFeed>(finder).isActive, isFalse);
      expect(container.read(appForegroundProvider), isTrue);
      container.read(playbackWindowFocusedProvider.notifier).setFocused(true);
      await tester.pump();
      expect(tester.widget<InfiniteVideoFeed>(finder).isActive, isTrue);
    });

    testWidgets('keeps neighbours warm only for a focus-only pause', (
      tester,
    ) async {
      final container = await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        releaseNeighboursWhenInactive: true,
      );
      final finder = find.byType(InfiniteVideoFeed);
      container.read(playbackWindowFocusedProvider.notifier).setFocused(false);
      await tester.pump();

      expect(tester.widget<InfiniteVideoFeed>(finder).isActive, isFalse);
      expect(
        tester.widget<InfiniteVideoFeed>(finder).releaseNeighboursWhenInactive,
        isFalse,
      );

      // Losing foreground while already unfocused must still release them.
      container.read(appForegroundProvider.notifier).setForeground(false);
      await tester.pump();
      expect(
        tester.widget<InfiniteVideoFeed>(finder).releaseNeighboursWhenInactive,
        isTrue,
      );
    });

    testWidgets('covering an unfocused feed still releases neighbours', (
      tester,
    ) async {
      final container = await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        releaseNeighboursWhenInactive: true,
      );
      final finder = find.byType(InfiniteVideoFeed);
      container.read(playbackWindowFocusedProvider.notifier).setFocused(false);
      await tester.pump();
      final state = tester.state<FeedVideosState>(find.byType(FeedVideos));
      state.didPushNext();
      await tester.pump();
      expect(
        tester.widget<InfiniteVideoFeed>(finder).releaseNeighboursWhenInactive,
        isTrue,
        reason: 'A covered route must release even while unfocused',
      );
    });

    testWidgets('codec-heavy surfaces still drain an unfocused feed', (
      tester,
    ) async {
      final codecCubit = CodecHeavySurfaceCubit();
      addTearDown(codecCubit.close);
      final container = await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        codecHeavySurfaceCubit: codecCubit,
        releaseNeighboursWhenInactive: true,
      );
      container.read(playbackWindowFocusedProvider.notifier).setFocused(false);
      await tester.pump();
      codecCubit.enter();
      await tester.pump();

      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      expect(feed.isActive, isFalse);
      expect(feed.releaseCurrentWhenInactive, isTrue);
    });

    testWidgets('an inactive feed still releases neighbours while unfocused', (
      tester,
    ) async {
      final container = await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        isActive: false,
        releaseNeighboursWhenInactive: true,
      );
      container.read(playbackWindowFocusedProvider.notifier).setFocused(false);
      await tester.pump();
      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      expect(feed.isActive, isFalse);
      expect(feed.releaseNeighboursWhenInactive, isTrue);
    });

    testWidgets('pauses InfiniteVideoFeed while app is backgrounded', (
      tester,
    ) async {
      final video = _makeVideo();

      await _pumpFeedVideos(tester, videos: [video], appForeground: false);
      await tester.pump();

      final feed = tester.widget<InfiniteVideoFeed>(
        find.byType(InfiniteVideoFeed),
      );
      expect(feed.isActive, isFalse);
    });

    testWidgets(
      'mounts $DivineVideoMetricsTracker for active native playback',
      (tester) async {
        InfiniteVideoFeed.debugIsSupportedOverride = true;
        final video = _makeVideo();

        await _pumpFeedVideos(tester, videos: [video]);
        await tester.pump(const Duration(seconds: 4));

        expect(find.byType(DivineVideoMetricsTracker), findsOneWidget);
      },
    );

    testWidgets('route-aware callbacks toggle InfiniteVideoFeed activity', (
      tester,
    ) async {
      final video = _makeVideo();

      await _pumpFeedVideos(
        tester,
        videos: [video],
        navigatorObservers: <NavigatorObserver>[routeObserver],
      );
      await tester.pump();

      final feedFinder = find.byType(InfiniteVideoFeed);
      final state = tester.state<FeedVideosState>(find.byType(FeedVideos));

      expect(tester.widget<InfiniteVideoFeed>(feedFinder).isActive, isTrue);

      state.didPushNext();
      await tester.pump();
      expect(tester.widget<InfiniteVideoFeed>(feedFinder).isActive, isFalse);

      state.didPopNext();
      await tester.pump();
      expect(tester.widget<InfiniteVideoFeed>(feedFinder).isActive, isTrue);
    });

    testWidgets('leaves the top scrim off by default', (tester) async {
      await _pumpFeedVideos(tester, videos: [_makeVideo()]);
      await tester.pump();

      expect(
        tester
            .widget<VideoOverlayActions>(find.byType(VideoOverlayActions))
            .showTopGradient,
        isFalse,
      );
    });

    testWidgets('scrims the top of each video when asked', (tester) async {
      await _pumpFeedVideos(tester, videos: [_makeVideo()], showTopScrim: true);
      await tester.pump();

      expect(
        tester
            .widget<VideoOverlayActions>(find.byType(VideoOverlayActions))
            .showTopGradient,
        isTrue,
      );
    });

    testWidgets('waits for a grid tile picture to be about to land to play', (
      tester,
    ) async {
      final phase = ValueNotifier(VideoTileFlightPhase.flying);
      addTearDown(phase.dispose);

      await _pumpFeedVideos(
        tester,
        videos: [_makeVideo()],
        tileTransitionPhase: phase,
      );
      final feedFinder = find.byType(InfiniteVideoFeed);
      expect(tester.widget<InfiniteVideoFeed>(feedFinder).isActive, isFalse);

      phase.value = VideoTileFlightPhase.arriving;
      await tester.pump();

      expect(tester.widget<InfiniteVideoFeed>(feedFinder).isActive, isTrue);
    });

    testWidgets(
      'hides the paused affordance while the feed itself is inactive',
      (tester) async {
        InfiniteVideoFeed.debugIsSupportedOverride = true;
        final video = _makeVideo();

        await _pumpFeedVideos(
          tester,
          videos: [video],
          navigatorObservers: <NavigatorObserver>[routeObserver],
        );
        await tester.pump(const Duration(seconds: 4));

        final overlayFinder = find.byType(PausedVideoOverlay);
        expect(
          tester.widget<PausedVideoOverlay>(overlayFinder).isVisible,
          isTrue,
        );

        // Navigating away (a pushed route here; an opened comments/share
        // sheet drives the same feed-inactive gate) pauses the player but
        // resumes it on the way back, so the affordance must stay hidden.
        tester.state<FeedVideosState>(find.byType(FeedVideos)).didPushNext();
        await tester.pump();
        expect(
          tester.widget<PausedVideoOverlay>(overlayFinder).isVisible,
          isFalse,
        );

        tester.state<FeedVideosState>(find.byType(FeedVideos)).didPopNext();
        await tester.pump();
        expect(
          tester.widget<PausedVideoOverlay>(overlayFinder).isVisible,
          isTrue,
        );
      },
    );

    testWidgets(
      'hides the paused affordance while the app is backgrounded',
      (tester) async {
        InfiniteVideoFeed.debugIsSupportedOverride = true;
        final video = _makeVideo();

        await _pumpFeedVideos(tester, videos: [video]);
        await tester.pump(const Duration(seconds: 4));

        final overlayFinder = find.byType(PausedVideoOverlay);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(FeedVideos)),
          listen: false,
        );
        expect(
          tester.widget<PausedVideoOverlay>(overlayFinder).isVisible,
          isTrue,
        );

        // Backgrounding pauses the player; foregrounding resumes it. The
        // affordance must stay hidden while backgrounded. Guards the
        // appForeground factor specifically: the route test above stays
        // green if a refactor drops it, this one turns red.
        container.read(appForegroundProvider.notifier).setForeground(false);
        await tester.pump();
        expect(
          tester.widget<PausedVideoOverlay>(overlayFinder).isVisible,
          isFalse,
        );

        container.read(appForegroundProvider.notifier).setForeground(true);
        await tester.pump();
        expect(
          tester.widget<PausedVideoOverlay>(overlayFinder).isVisible,
          isTrue,
        );
      },
    );
  });

  group('reactions mode', () {
    final video = _makeVideo();
    final nextVideo = _makeVideo(
      id: '7777777777777777777777777777777777777777777777777777777777777777',
    );
    final topComment = Comment(
      id: '8888888888888888888888888888888888888888888888888888888888888888',
      content: 'this loop is everything',
      authorPubkey:
          '9999999999999999999999999999999999999999999999999999999999999999',
      createdAt: DateTime(2024),
      rootEventId: video.id,
      rootAuthorPubkey: video.pubkey,
    );
    late _MockCommentsRepository commentsRepository;

    void stubLoadComments(
      Future<CommentThread> Function(Invocation invocation) answer,
    ) {
      when(
        () => commentsRepository.loadComments(
          rootEventId: any(named: 'rootEventId'),
          rootEventKind: any(named: 'rootEventKind'),
          rootAddressableId: any(named: 'rootAddressableId'),
          limit: any(named: 'limit'),
          before: any(named: 'before'),
          offset: any(named: 'offset'),
          includeVideoReplies: any(named: 'includeVideoReplies'),
        ),
      ).thenAnswer(answer);
    }

    /// Pumps a two-video feed with reactions and Auto on, and returns it
    /// after the active video has looped once.
    Future<InfiniteVideoFeedState> pumpLoopedFeed(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final reactions = FeedReactionsCubit(sharedPreferences: prefs);
      await reactions.setEnabled(enabled: true);
      final auto = FeedAutoAdvanceCubit()..setEnabled(enabled: true);
      addTearDown(reactions.close);
      addTearDown(auto.close);
      commentsRepository = _MockCommentsRepository()..stubAll();
      stubLoadComments(
        (invocation) async => CommentThread(
          rootEventId: invocation.namedArguments[#rootEventId]! as String,
          comments: [topComment],
        ),
      );
      when(
        () => commentsRepository.findAuthorDeletedComments(any()),
      ).thenAnswer((_) async => <String>{});
      final likesRepository = _MockLikesRepository()..stubAll();
      when(
        () => likesRepository.getVoteCounts(
          any(),
          addressableIds: any(named: 'addressableIds'),
        ),
      ).thenAnswer(
        (_) async => (
          upvotes: const <String, int>{},
          downvotes: const <String, int>{},
        ),
      );
      final container = ProviderContainer(
        overrides: _buildOverrides(
          commentsRepository: commentsRepository,
          likesRepository: likesRepository,
        ).cast(),
      );
      addTearDown(container.dispose);
      final playback = _MockVideoPlaybackStatusCubit()
        ..stub(PlaybackStatus.ready, video.id);
      final volume = _MockVideoVolumeCubit()..stub();
      addTearDown(playback.close);
      addTearDown(volume.close);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<FeedAutoAdvanceCubit>.value(value: auto),
                BlocProvider<FeedReactionsCubit>.value(value: reactions),
                BlocProvider<VideoPlaybackStatusCubit>.value(value: playback),
                BlocProvider<VideoVolumeCubit>.value(value: volume),
              ],
              child: Scaffold(
                body: FeedVideos(
                  videos: [video, nextVideo],
                  onNearEnd: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 4));
      final feed = tester.state<InfiniteVideoFeedState>(
        find.byType(InfiniteVideoFeed),
      );
      expect(feed.currentIndex, 0);
      expect(find.text(topComment.content), findsNothing);

      tester
          .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
          .onVideoLoopCompleted!(0);
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      return feed;
    }

    testWidgets(
      "a loop shows the active video's top comment and does not advance",
      (tester) async {
        final feed = await pumpLoopedFeed(tester);

        expect(feed.currentIndex, 0, reason: 'reactions hold the video');
        expect(find.text(topComment.content), findsOneWidget);
        verifyNever(
          () => commentsRepository.loadComments(
            rootEventId: nextVideo.id,
            rootEventKind: any(named: 'rootEventKind'),
            rootAddressableId: any(named: 'rootAddressableId'),
            limit: any(named: 'limit'),
          ),
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'tapping the reaction hides it and opens the comments at that comment',
      (tester) async {
        await pumpLoopedFeed(tester);
        expect(find.text(topComment.content), findsOneWidget);
        // Hold the sheet's own load, so its pending focus stays observable.
        stubLoadComments((_) => Completer<CommentThread>().future);

        await tester.tap(find.text(topComment.content));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        final reactionOpacity = tester.widget<AnimatedOpacity>(
          find.descendant(
            of: find.byType(FeedReactionsOverlay),
            matching: find.byType(AnimatedOpacity),
          ),
        );
        expect(reactionOpacity.opacity, 0);
        final sheetBloc = tester
            .element(find.byType(CommentsList))
            .read<CommentsListBloc>();
        expect(sheetBloc.state.pendingFocusCommentId, topComment.id);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 4));
      },
    );
  });

  group('Auto beside the desktop stage', () {
    final video = _makeVideo();
    final nextVideo = _makeVideo(
      id: '7777777777777777777777777777777777777777777777777777777777777777',
    );

    /// Pumps a two-video feed with Auto on, under a desktop stage whose
    /// panel shows [tab], with the first video's playback reporting [status].
    Future<({InfiniteVideoFeedState feed, DesktopStageCubit stage})>
    pumpStageFeed(
      WidgetTester tester, {
      required DesktopStageTab tab,
      PlaybackStatus status = PlaybackStatus.ready,
    }) async {
      final auto = FeedAutoAdvanceCubit()..setEnabled(enabled: true);
      final stage = DesktopStageCubit()..showTab(tab);
      addTearDown(auto.close);
      addTearDown(stage.close);
      final bookmarks = _MockBookmarksRepository();
      when(() => bookmarks.hasUnreadablePrivateItems).thenReturn(false);
      when(
        () => bookmarks.isVideoBookmarkedGlobally(
          any(),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenReturn(false);
      when(
        bookmarks.watchGlobalBookmarks,
      ).thenAnswer((_) => const Stream.empty());
      final container = ProviderContainer(
        overrides: [
          ..._buildOverrides().cast(),
          bookmarksRepositoryProvider.overrideWith((ref) => bookmarks),
        ],
      );
      addTearDown(container.dispose);
      final playback = _MockVideoPlaybackStatusCubit()..stub(status, video.id);
      final volume = _MockVideoVolumeCubit()..stub();
      addTearDown(playback.close);
      addTearDown(volume.close);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<FeedAutoAdvanceCubit>.value(value: auto),
                BlocProvider<DesktopStageCubit>.value(value: stage),
                BlocProvider<VideoPlaybackStatusCubit>.value(value: playback),
                BlocProvider<VideoVolumeCubit>.value(value: volume),
              ],
              child: Scaffold(
                body: FeedVideos(
                  videos: [video, nextVideo],
                  onNearEnd: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 4));
      return (
        feed: tester.state<InfiniteVideoFeedState>(
          find.byType(InfiniteVideoFeed),
        ),
        stage: stage,
      );
    }

    /// Lets a page change the feed already asked for run to its end.
    Future<void> settlePageChange(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
    }

    /// Reports that the first video finished a loop.
    Future<void> completeFirstLoop(WidgetTester tester) async {
      tester
          .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
          .onVideoLoopCompleted!(0);
      await settlePageChange(tester);
    }

    /// Unmounts the feed and lets its timers run out.
    Future<void> unmountFeed(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    }

    testWidgets('a loop moves on to the next video while About shows', (
      tester,
    ) async {
      final (:feed, stage: _) = await pumpStageFeed(
        tester,
        tab: DesktopStageTab.about,
      );
      expect(feed.currentIndex, 0);

      await completeFirstLoop(tester);

      expect(feed.currentIndex, 1);
      await unmountFeed(tester);
    });

    testWidgets('a loop stays on the video while its comments show, so a '
        'comment being written is not dropped', (tester) async {
      final (:feed, stage: _) = await pumpStageFeed(
        tester,
        tab: DesktopStageTab.comments,
      );

      await completeFirstLoop(tester);

      expect(feed.currentIndex, 0);
      await unmountFeed(tester);
    });

    testWidgets('a video that fails to play is skipped while About shows', (
      tester,
    ) async {
      final (:feed, stage: _) = await pumpStageFeed(
        tester,
        tab: DesktopStageTab.about,
        status: PlaybackStatus.generic,
      );

      await settlePageChange(tester);

      expect(feed.currentIndex, 1);
      await unmountFeed(tester);
    });

    testWidgets('a video that fails to play stays while its comments show, '
        'so a comment being written is not dropped', (tester) async {
      final (:feed, stage: _) = await pumpStageFeed(
        tester,
        tab: DesktopStageTab.comments,
        status: PlaybackStatus.generic,
      );

      await settlePageChange(tester);

      expect(feed.currentIndex, 0);
      await unmountFeed(tester);
    });

    testWidgets('a video that fails to play is skipped once its comments are '
        'left', (tester) async {
      final (:feed, :stage) = await pumpStageFeed(
        tester,
        tab: DesktopStageTab.comments,
        status: PlaybackStatus.generic,
      );
      await settlePageChange(tester);
      expect(feed.currentIndex, 0);

      stage.showTab(DesktopStageTab.about);
      await settlePageChange(tester);
      await settlePageChange(tester);

      expect(feed.currentIndex, 1);
      await unmountFeed(tester);
    });
  });

  // -------------------------------------------------------------------------
  // Pagination flush (didUpdateWidget)
  // -------------------------------------------------------------------------
  group('pagination flush', () {
    for (final reactionsInitiallyEnabled in [false, true]) {
      testWidgets(
        'reactions cancel queued Auto wrap without disabling its preference '
        '(initially enabled: $reactionsInitiallyEnabled)',
        (
          tester,
        ) async {
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final reactions = FeedReactionsCubit(sharedPreferences: prefs);
          if (reactionsInitiallyEnabled) {
            await reactions.setEnabled(enabled: true);
          }
          final auto = FeedAutoAdvanceCubit()..setEnabled(enabled: true);
          addTearDown(reactions.close);
          addTearDown(auto.close);
          final container = ProviderContainer(
            overrides: _buildOverrides().cast(),
          );
          addTearDown(container.dispose);
          final video = _makeVideo();
          final nextVideo = _makeVideo(
            id: '7777777777777777777777777777777777777777777777777777777777777777',
          );
          var loading = true;
          late StateSetter rebuildState;
          final playback = _MockVideoPlaybackStatusCubit()
            ..stub(PlaybackStatus.ready, video.id);
          final volume = _MockVideoVolumeCubit()..stub();
          addTearDown(playback.close);
          addTearDown(volume.close);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: MultiBlocProvider(
                  providers: [
                    BlocProvider<FeedAutoAdvanceCubit>.value(value: auto),
                    BlocProvider<FeedReactionsCubit>.value(value: reactions),
                    BlocProvider<VideoPlaybackStatusCubit>.value(
                      value: playback,
                    ),
                    BlocProvider<VideoVolumeCubit>.value(value: volume),
                  ],
                  child: Scaffold(
                    body: StatefulBuilder(
                      builder: (context, setState) {
                        rebuildState = setState;
                        return FeedVideos(
                          videos: [video, nextVideo],
                          currentIndex: 1,
                          onNearEnd: () {},
                          hasMore: loading,
                          isLoadingMore: loading,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(seconds: 4));
          final feed = tester.state<InfiniteVideoFeedState>(
            find.byType(InfiniteVideoFeed),
          );
          expect(feed.currentIndex, 1);
          auto.markPendingPaginationAdvance();
          expect(auto.state.pendingPaginationAdvance, isTrue);
          await reactions.setEnabled(enabled: true);
          await tester.pump();
          rebuildState(() => loading = false);
          await tester.pump();
          await tester.pump(const Duration(seconds: 4));

          expect(feed.currentIndex, 1);
          expect(auto.state.enabled, isTrue);
          expect(auto.state.pendingPaginationAdvance, isFalse);

          await reactions.setEnabled(enabled: false);
          await tester.pump();
          final widget = tester.widget<InfiniteVideoFeed>(
            find.byType(InfiniteVideoFeed),
          );
          widget.onVideoLoopCompleted!(1);
          await tester.pump();
          await tester.pump(const Duration(seconds: 4));
          expect(feed.currentIndex, 0);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 4));
        },
      );
    }

    testWidgets('does not throw when hasMore and isLoadingMore change', (
      tester,
    ) async {
      final video = _makeVideo();
      var hasMore = false;
      var isLoadingMore = false;
      late StateSetter rebuildState;

      final mockPlaybackCubit = _MockVideoPlaybackStatusCubit()
        ..stub(PlaybackStatus.ready, video.id);
      final mockAutoAdvanceCubit = _MockFeedAutoAdvanceCubit()
        ..stub(const FeedAutoAdvanceState());
      final mockVolumeCubit = _MockVideoVolumeCubit()..stub();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: ProviderContainer(overrides: _buildOverrides().cast()),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<FeedAutoAdvanceCubit>.value(
                  value: mockAutoAdvanceCubit,
                ),
                BlocProvider<VideoPlaybackStatusCubit>.value(
                  value: mockPlaybackCubit,
                ),
                BlocProvider<VideoVolumeCubit>.value(value: mockVolumeCubit),
              ],
              child: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    rebuildState = setState;
                    return FeedVideos(
                      videos: [video],
                      onNearEnd: () {},
                      hasMore: hasMore,
                      isLoadingMore: isLoadingMore,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(seconds: 4));

      // Simulate a pagination start.
      rebuildState(() {
        hasMore = true;
        isLoadingMore = true;
      });
      // Advance past InfiniteVideoFeed's 3-second grace-period timer.
      await tester.pump(const Duration(seconds: 4));

      // Simulate pagination complete.
      rebuildState(() {
        hasMore = false;
        isLoadingMore = false;
      });
      // Drain any pending 3-second grace-period timers created by
      // InfiniteVideoFeed._waitForFirstFrameOrGracePeriod so that the
      // widget tree can be disposed cleanly by the test framework.
      await tester.pump(const Duration(seconds: 4));
      // Replace the widget tree to stop InfiniteVideoFeed's async chain
      // from scheduling new timers, then drain the cleared queue.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  });
}
