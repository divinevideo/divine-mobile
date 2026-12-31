// ABOUTME: Widget tests for VideoFeedPage overlay-to-playback integration
// ABOUTME: Verifies that overlay visibility and tab switches pause/resume the
// ABOUTME: native video feed

import 'dart:async';
import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:feed_tuning_repository/feed_tuning_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart' show CountResult;
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/features/consumption_analytics/consumption_analytics_tracker.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/find_people_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/og_viner_cache_provider.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/providers/route_feed_providers.dart';
import 'package:openvine/providers/shell_obscured_provider.dart';
import 'package:openvine/providers/startup_performance_provider.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/screens/comments/comments_panel_scope.dart';
import 'package:openvine/screens/explore/explore_screen.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/screens/feed/home_feed_retap_cubit.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/feed/video_feed_page/feed_empty_widget.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/services/og_viner_cache_service.dart';
import 'package:openvine/services/startup_performance_service.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/feed_tuning/feed_tuning_swipe_overlay.dart';
import 'package:openvine/widgets/video_feed_item/feed_settings_menu_motion.dart';
import 'package:openvine/widgets/video_feed_item/feed_videos.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/recording_consumption_analytics.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../test_data/video_test_data.dart';

class _MockBackgroundPublishBloc
    extends MockBloc<BackgroundPublishEvent, BackgroundPublishState>
    implements BackgroundPublishBloc {}

class _MockGoRouter extends Mock implements GoRouter {}

class _MockStartup extends Mock implements StartupPerformanceService {}

class _MockVideoFeedBloc extends MockBloc<VideoFeedEvent, VideoFeedBlocState>
    implements VideoFeedBloc {}

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

const _testPeopleOwnerA =
    '79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798';
const _testPeopleOwnerB =
    'c6047f9441ed7d6d3045406e95c07cd85c778e4b8cef3ca7abac09b95c709ee5';
const _testPeopleCreator =
    'f9308a019258c31049344f85f89d5229b531c845836f99b08601f113bce036f9';

List<Object?> _captureAnnouncements(WidgetTester tester) {
  final announced = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
    SystemChannels.accessibility,
    (message) async {
      if (message is Map && message['type'] == 'announce') {
        announced.add((message['data'] as Map?)?['message']);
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
  return announced;
}

void _failEveryAnnouncement(WidgetTester tester) {
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
    SystemChannels.accessibility,
    (message) async => throw PlatformException(code: 'announce-failed'),
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        ),
  );
}

VideoFeedSource _sourceFor(VideoFeedSourceType type) => switch (type) {
  VideoFeedSourceType.forYou => const VideoFeedSource.forYou(),
  VideoFeedSourceType.following => const VideoFeedSource.following(),
  VideoFeedSourceType.subscribedList => const VideoFeedSource.subscribedList(
    listId: 'list-id',
    listName: 'Curated List',
  ),
  VideoFeedSourceType.subscribedHashtag =>
    const VideoFeedSource.subscribedHashtag(
      hashtag: 'lnic',
      displayTag: 'LNIC',
    ),
  VideoFeedSourceType.peopleList => const VideoFeedSource.peopleList(
    listId: 'people-list-id',
    listName: 'People List',
    listOwnerPubkey:
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
  ),
  VideoFeedSourceType.newVideos => const VideoFeedSource.newVideos(),
  VideoFeedSourceType.classic => const VideoFeedSource.classic(),
};

Widget _buildEmptyFeedSubject(
  VideoFeedBlocState state, {
  GoRouter? router,
  VideoFeedBloc? bloc,
  bool findPeopleEnabled = false,
  VoidCallback? onRetry,
}) {
  final empty = Scaffold(
    body: FeedEmptyWidget(state: state, onRetry: onRetry),
  );
  final child = bloc == null
      ? empty
      : BlocProvider<VideoFeedBloc>.value(value: bloc, child: empty);

  return ProviderScope(
    overrides: [
      isFeatureEnabledProvider(FeatureFlag.findPeople)
          .overrideWithValue(findPeopleEnabled),
    ],
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: router == null
          ? child
          : InheritedGoRouter(goRouter: router, child: child),
    ),
  );
}

void main() {
  late _MockVideoFeedBloc videoFeedBloc;
  late _MockVideoVolumeCubit videoVolumeCubit;

  setUpAll(() {
    // This test suite validates native-feed behavior; pin the runtime branch
    // so host platform support changes do not flip widget paths.
    InfiniteVideoFeed.debugIsSupportedOverride = true;
  });

  setUp(() {
    videoFeedBloc = _MockVideoFeedBloc();
    videoVolumeCubit = _MockVideoVolumeCubit();
    when(() => videoVolumeCubit.state).thenReturn(const VideoVolumeState());
    whenListen(videoVolumeCubit, const Stream<VideoVolumeState>.empty());
  });

  tearDownAll(() {
    InfiniteVideoFeed.debugIsSupportedOverride = null;
  });

  group(FeedEmptyWidget, () {
    testWidgets('a filtered page explains the cause and opens its control', (
      tester,
    ) async {
      var retries = 0;
      final returned = Completer<void>();
      final router = _MockGoRouter();
      when(() => router.push<void>(any(), extra: any(named: 'extra')))
          .thenAnswer((_) => returned.future);
      const state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        hiddenReasons: {FeedHiddenReason.camera},
      );
      await tester.pumpWidget(
        _buildEmptyFeedSubject(state, router: router, onRetry: () => retries++),
      );
      expect(
        find.textContaining('only showing camera-verified'),
        findsOneWidget,
      );
      expect(find.textContaining('feed is empty'), findsNothing);
      await tester.tap(find.text('Review settings'));
      await tester.pump();
      expect(retries, 0);
      returned.complete();
      await tester.pumpAndSettle();
      expect(retries, 1);
      verify(
        () => router.push<void>(
          SettingsSearchItem.safetySettingsShowVerifiedOnly.location,
        ),
      ).called(1);
    });

    testWidgets('shows multiple known causes and no settings for lost media', (
      tester,
    ) async {
      const state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        mode: FeedMode.following,
        hiddenReasons: {
          FeedHiddenReason.hosting,
          FeedHiddenReason.blocked,
          FeedHiddenReason.shape,
        },
      );
      await tester.pumpWidget(_buildEmptyFeedSubject(state));
      expect(find.textContaining('hosted by Divine'), findsOneWidget);
      expect(find.textContaining('Blocks or mutes'), findsOneWidget);
      expect(find.textContaining('square videos'), findsOneWidget);
      await tester.pumpWidget(
        _buildEmptyFeedSubject(
          state.copyWith(hiddenReasons: {FeedHiddenReason.unavailable}),
        ),
      );
      expect(find.textContaining('Try another feed'), findsOneWidget);
      expect(find.text('Review settings'), findsNothing);
    });

    testWidgets('Find people CTA is gated and opens the permanent page', (
      tester,
    ) async {
      final router = _MockGoRouter();
      when(() => router.push<void>(any(), extra: any(named: 'extra')))
          .thenAnswer((_) async {});
      const state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        mode: FeedMode.following,
        error: VideoFeedError.noFollowedUsers,
      );
      await tester.pumpWidget(_buildEmptyFeedSubject(state, router: router));
      expect(find.text('Find people'), findsNothing);
      await tester.pumpWidget(
        _buildEmptyFeedSubject(state, router: router, findPeopleEnabled: true),
      );
      await tester.tap(find.text('Find people'));
      await tester.pump();
      verify(() => router.push<void>('/find-people')).called(1);
    });

    testWidgets('uses no-follow guidance for an empty For You feed', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildEmptyFeedSubject(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            error: VideoFeedError.noFollowedUsers,
          ),
        ),
      );

      expect(
        find.text(
          'No followed users.\nFollow someone to see their videos here.',
        ),
        findsOneWidget,
      );
      expect(find.text('Explore Videos'), findsOneWidget);
      expect(find.textContaining('forYou'), findsNothing);
      expect(find.textContaining('ForYou'), findsNothing);
    });

    testWidgets(
      'says the viewer follows no one for an empty Following no-follow feed',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          _buildEmptyFeedSubject(
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              mode: FeedMode.following,
              error: VideoFeedError.noFollowedUsers,
            ),
          ),
        );

        expect(find.text(l10n.feedNoFollowedUsers), findsOneWidget);
        expect(find.text(l10n.feedFollowingNothingNew), findsNothing);
        expect(find.text('Explore Videos'), findsOneWidget);
      },
    );

    testWidgets('uses For You copy instead of the raw enum name', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildEmptyFeedSubject(
          const VideoFeedBlocState(status: VideoFeedStatus.success),
        ),
      );

      expect(
        find.text(
          'Your For You feed is empty.\n'
          'Explore videos and follow creators to shape it.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('forYou'), findsNothing);
      expect(find.textContaining('ForYou'), findsNothing);
    });

    testWidgets('uses localized Classics copy for an empty Classics feed', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        _buildEmptyFeedSubject(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            mode: FeedMode.classic,
          ),
        ),
      );

      expect(find.text(l10n.feedClassicEmpty), findsOneWidget);
      // Guards against the switch falling through to a neighbouring mode.
      expect(find.text(l10n.feedLatestEmpty), findsNothing);
      expect(find.text(l10n.feedForYouEmpty), findsNothing);
    });

    testWidgets(
      'says the viewer has seen everything and offers to show it again',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          _buildEmptyFeedSubject(
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              mode: FeedMode.following,
              seenVideosHidden: true,
            ),
            bloc: videoFeedBloc,
          ),
        );

        expect(find.text(l10n.feedFollowingAllSeen), findsOneWidget);
        expect(find.text(l10n.feedFollowingNothingNew), findsNothing);
        expect(find.text(l10n.feedExploreVideos), findsOneWidget);

        await tester.tap(find.text(l10n.feedFollowingShowSeen));

        verify(
          () => videoFeedBloc.add(const VideoFeedSeenVideosRequested()),
        ).called(1);
      },
    );

    testWidgets('keeps its buttons as narrow as the message in a wide window', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildEmptyFeedSubject(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            mode: FeedMode.following,
            seenVideosHidden: true,
          ),
          bloc: videoFeedBloc,
        ),
      );

      final widths = tester
          .widgetList<DivineButton>(find.byType(DivineButton))
          .map((button) => tester.getSize(find.byWidget(button)).width);
      expect(widths, hasLength(2));
      expect(widths, everyElement(320));
    });

    testWidgets(
      'says nothing new for an empty Following feed that left nothing out',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final router = _MockGoRouter();
        when(() => router.go(any())).thenReturn(null);

        await tester.pumpWidget(
          _buildEmptyFeedSubject(
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              mode: FeedMode.following,
            ),
            router: router,
          ),
        );

        expect(find.text(l10n.feedFollowingNothingNew), findsOneWidget);
        expect(find.text('Explore Videos'), findsOneWidget);
        expect(find.byType(DivineButton), findsOneWidget);
        expect(find.textContaining('following feed'), findsNothing);

        await tester.tap(find.text('Explore Videos'));

        verify(() => router.go(ExploreScreen.pathForTab('popular'))).called(1);
      },
    );

    testWidgets(
      "says a followed people list's members have posted nothing, rather "
      'than blaming who the viewer follows',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(
          _buildEmptyFeedSubject(
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: VideoFeedSource.peopleList(
                listId: 'crew',
                listName: 'Crew',
                listOwnerPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
              ),
            ),
          ),
        );

        expect(find.text(l10n.peopleListsNoVideosSubtitle), findsOneWidget);
        expect(find.text(l10n.feedFollowingNothingNew), findsNothing);
        expect(find.text(l10n.feedExploreVideos), findsOneWidget);
      },
    );

    testWidgets('uses the design-system arrow on the Following empty CTA', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildEmptyFeedSubject(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            mode: FeedMode.following,
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(DivineButton),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.arrowRight,
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group(VideoFeedView, () {
    if (socialPreview) {
      testWidgets(
        'Following retains the previous cutoff across a cached return and refresh',
        (tester) async {
          final seconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final key = FollowingVisits.key(_testPeopleOwnerA);
          SharedPreferences.setMockInitialValues({key: seconds - 300});
          final prefs = await SharedPreferences.getInstance();
          final controller = StreamController<VideoFeedBlocState>.broadcast();
          addTearDown(controller.close);
          final cached = VideoFeedBlocState(
            status: VideoFeedStatus.success,
            mode: FeedMode.following,
            videos: [
              createTestVideoEvent(
                id: 'a' * 64,
                videoUrl: 'https://media.divine.video/${'a' * 64}.mp4',
                pubkey: _testPeopleCreator,
                createdAt: seconds - 600,
              ),
            ],
          );
          whenListen(videoFeedBloc, controller.stream, initialState: cached);
          when(() => videoFeedBloc.isClosed).thenReturn(false);
          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                startupPerformanceServiceProvider.overrideWithValue(
                  _MockStartup(),
                ),
              ],
              mockSharedPreferences: prefs,
              nostrSession: const NostrSessionReadiness.identityKnown(
                pubkey: _testPeopleOwnerA,
              ),
              mockAuthService: createMockAuthService(
                currentPublicKeyHex: _testPeopleOwnerA,
              ),
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                  BlocProvider<VideoPlaybackStatusCubit>(
                    create: (_) => VideoPlaybackStatusCubit(),
                  ),
                  BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
                ],
                child: const Scaffold(body: VideoFeedView()),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          final strings = lookupAppLocalizations(const Locale('en'));
          final clock = find.bySemanticsLabel(strings.feedFollowingCatchUp);
          expect(clock, findsOneWidget);
          expect(prefs.getInt(key), greaterThanOrEqualTo(seconds));
          controller.add(cached.copyWith(status: VideoFeedStatus.loading));
          await tester.pump();
          await tester.pump();
          expect(clock, findsNothing);
          controller.add(
            cached.copyWith(
              videos: [
                createTestVideoEvent(
                  id: 'b' * 64,
                  videoUrl: 'https://media.divine.video/${'b' * 64}.mp4',
                  pubkey: _testPeopleCreator,
                  createdAt: seconds - 100,
                ),
                ...cached.videos,
              ],
            ),
          );
          await tester.pump();
          await tester.pump();
          await tester.tap(clock);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(
            find.text(strings.feedFollowingCatchUpVideo('1')),
            findsOneWidget,
          );
          expect(
            find.text(strings.feedFollowingCatchUpVideo('2')),
            findsNothing,
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(Duration.zero);
        },
      );
    }
    group('desktop draft across a narrow window', () {
      const draft = 'half a thought';
      Finder comments() =>
          find.bySemanticsIdentifier('desktop_stage_tab_comments');

      Future<StreamController<VideoFeedBlocState>> pumpFeed(
        WidgetTester tester, {
        Size size = const Size(1440, 900),
        bool auto = false,
      }) async {
        final states = StreamController<VideoFeedBlocState>.broadcast();
        addTearDown(states.close);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        InfiniteVideoFeed.debugIsSupportedOverride = false;
        addTearDown(() => InfiniteVideoFeed.debugIsSupportedOverride = true);
        final publish = _MockBackgroundPublishBloc();
        whenListen(
          publish,
          const Stream<BackgroundPublishState>.empty(),
          initialState: const BackgroundPublishState(),
        );
        registerFallbackValue(Duration.zero);
        final nostr = createMockNostrService();
        when(
          () =>
              nostr.queryEventsDetailed(any(), timeout: any(named: 'timeout')),
        ).thenAnswer(
          (_) async =>
              (events: const <Never>[], noRelays: false, timedOut: false),
        );
        when(() => nostr.unsubscribe(any())).thenAnswer((_) async {});
        when(
          () => nostr.subscribe(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
          ),
        ).thenAnswer((_) => const Stream<Never>.empty());
        when(() => nostr.countEvents(any())).thenAnswer(
          (_) async => const CountResult(count: 0, isComplete: true),
        );
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
          ),
        );
        when(nostr.resolvePublicKey).thenAnswer((_) async => _testPeopleOwnerA);
        whenListen(
          videoFeedBloc,
          states.stream,
          initialState: VideoFeedBlocState(
            status: VideoFeedStatus.success,
            videos: [
              createTestVideoEvent(id: 'a' * 64, pubkey: _testPeopleCreator),
              if (auto)
                createTestVideoEvent(id: 'b' * 64, pubkey: _testPeopleCreator),
            ],
          ),
        );
        await tester.pumpWidget(
          testMaterialApp(
            mockNostrService: nostr,
            nostrSession: const NostrSessionReadiness.identityKnown(
              pubkey: _testPeopleOwnerA,
            ),
            mockAuthService: createMockAuthService(
              currentPublicKeyHex: _testPeopleOwnerA,
            ),
            additionalOverrides: [
              isFeatureEnabledProvider(FeatureFlag.desktopLayout)
                  .overrideWithValue(true),
            ],
            home: MultiBlocProvider(
              providers: [
                BlocProvider<BackgroundPublishBloc>.value(value: publish),
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: Builder(
                builder: (context) => DesktopLayoutScope(
                  isActive: desktopLayoutFits(MediaQuery.sizeOf(context)),
                  child: const AdaptiveLayoutScope(
                    child: Scaffold(body: VideoFeedView()),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        if (auto) {
          tester
              .element(find.byType(FeedVideos))
              .read<FeedAutoAdvanceCubit>()
              .setEnabled(enabled: true);
          await tester.pump();
        }
        return states;
      }

      Future<StreamController<VideoFeedBlocState>> typeAndNarrow(
        WidgetTester tester, {
        bool auto = false,
      }) async {
        final states = await pumpFeed(tester, auto: auto);
        await tester.tap(comments());
        await tester.pump();
        await tester.pump();
        await tester.enterText(find.byType(EditableText), draft);
        await tester.pump();
        expect(find.text(draft), findsOneWidget);
        tester.view.physicalSize = const Size(1099, 900);
        await tester.pump();
        await tester.pump();
        expect(comments(), findsNothing);
        expect(find.text(draft), findsNothing);
        expect(
          tester
              .widget<EditableText>(
                find.byType(EditableText, skipOffstage: false),
              )
              .focusNode
              .hasFocus,
          isFalse,
        );
        if (auto) {
          final cubit = tester
              .element(find.byType(FeedVideos))
              .read<FeedAutoAdvanceCubit>();
          expect(cubit.state.isEffectivelyActive, isTrue);
        }
        return states;
      }

      Future<void> widenAndCheck(
        WidgetTester tester, {
        required bool hasDraft,
      }) async {
        tester.view.physicalSize = const Size(1100, 900);
        await tester.pump();
        await tester.pump();
        await tester.tap(comments());
        await tester.pump();
        await tester.pump();
        expect(find.byType(EditableText), findsOneWidget);
        expect(find.text(draft), hasDraft ? findsOneWidget : findsNothing);

        // Drift closes cancelled query streams on zero-duration timers.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      }

      final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

      testWidgets('keeps the draft on the same video', (tester) async {
        await typeAndNarrow(tester);
        await widenAndCheck(tester, hasDraft: true);
      }, variant: desktop);

      Future<void> settlePageChange(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      final windows = TargetPlatformVariant.only(TargetPlatform.windows);

      testWidgets('keeps compact edits when widening until dismissal', (
        tester,
      ) async {
        await pumpFeed(tester, size: const Size(1099, 700));
        final panel = CommentsPanelScope.maybeOf(
          tester.element(find.byType(FeedVideos)),
        )!;
        unawaited(
          panel.open(
            CommentsPanelRequest(
              video: videoFeedBloc.state.videos.first,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.enterText(find.byType(EditableText), draft);
        await tester.pump();

        Future<void> resize(double width, String text) async {
          tester.view.physicalSize = Size(width, 700);
          await tester.pump();
          await tester.pump();
          expect(find.text(text), findsOneWidget);
          expect(comments(), findsNothing);
        }

        await resize(1100, draft);
        await resize(1099, draft);
        const edited = 'the rest of the thought';
        await tester.enterText(find.byType(EditableText), edited);
        await resize(1100, edited);
        panel.dismiss();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(comments(), findsOneWidget);
        expect(find.text(edited, skipOffstage: false), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
      }, variant: windows);

      testWidgets('Auto holds the hidden draft when the video loops', (
        tester,
      ) async {
        await typeAndNarrow(tester, auto: true);
        final feed = find.byType(InfiniteVideoFeed);
        tester.widget<InfiniteVideoFeed>(feed).onVideoLoopCompleted!(0);
        await settlePageChange(tester);
        expect(tester.state<InfiniteVideoFeedState>(feed).currentIndex, 0);
        await widenAndCheck(tester, hasDraft: true);
      }, variant: windows);

      testWidgets('Auto holds the hidden draft on a transient error', (
        tester,
      ) async {
        await typeAndNarrow(tester, auto: true);
        final feed = find.byType(InfiniteVideoFeed);
        tester
            .element(feed)
            .read<VideoPlaybackStatusCubit>()
            .report('a' * 64, PlaybackStatus.generic);
        await settlePageChange(tester);
        expect(tester.state<InfiniteVideoFeedState>(feed).currentIndex, 0);
        await widenAndCheck(tester, hasDraft: true);
      }, variant: windows);

      testWidgets('moving on manually releases Auto even after coming back', (
        tester,
      ) async {
        await typeAndNarrow(tester, auto: true);
        final feed = find.byType(InfiniteVideoFeed);
        final state = tester.state<InfiniteVideoFeedState>(feed);
        unawaited(state.nextPage());
        await settlePageChange(tester);
        expect(state.currentIndex, 1);
        unawaited(state.previousPage());
        await settlePageChange(tester);
        expect(state.currentIndex, 0);
        tester.widget<InfiniteVideoFeed>(feed).onVideoLoopCompleted!(0);
        await settlePageChange(tester);
        expect(state.currentIndex, 1);
        await widenAndCheck(tester, hasDraft: false);
      }, variant: windows);

      testWidgets('clears the draft on account change', (tester) async {
        await typeAndNarrow(tester);
        ProviderScope.containerOf(
              tester.element(find.byType(VideoFeedView)),
              listen: false,
            )
            .read(nostrSessionProvider.notifier)
            .update(
              const NostrSessionReadiness.identityKnown(
                pubkey: _testPeopleOwnerB,
              ),
            );
        await tester.pump();
        await tester.pump();
        await widenAndCheck(tester, hasDraft: false);
      }, variant: desktop);

      testWidgets('clears the draft on video change', (tester) async {
        final states = await typeAndNarrow(tester);
        states.add(
          videoFeedBloc.state.copyWith(
            videos: [
              createTestVideoEvent(id: 'b' * 64, pubkey: _testPeopleCreator),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
        await widenAndCheck(tester, hasDraft: false);
      }, variant: desktop);
    });

    testWidgets(
      'teaches OgVinerCacheService from verified archive videos on load and '
      'subsequent updates',
      (tester) async {
        final cache = OgVinerCacheService();
        final controller = StreamController<VideoFeedBlocState>.broadcast();
        addTearDown(controller.close);

        final initialClassic = createTestVideoEvent(
          id: '1111111111111111111111111111111111111111111111111111111111111111',
          pubkey: _testPeopleOwnerA,
        ).copyWith(isVerifiedArchive: true);
        final unverifiedTagOnly = createTestVideoEvent(
          id: '2222222222222222222222222222222222222222222222222222222222222222',
          pubkey: _testPeopleOwnerB,
          rawTags: const {'platform': 'vine'},
        );
        final nextClassic = createTestVideoEvent(
          id: '3333333333333333333333333333333333333333333333333333333333333333',
          pubkey: _testPeopleCreator,
        ).copyWith(isVerifiedArchive: true);

        final initialState = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.classic(),
          videos: [initialClassic, unverifiedTagOnly],
        );
        whenListen(
          videoFeedBloc,
          controller.stream,
          initialState: initialState,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              ogVinerCacheServiceProvider.overrideWith((ref) => cache),
            ],
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: const VideoFeedView(),
            ),
          ),
        );
        await tester.pump();

        expect(cache.isOgViner(_testPeopleOwnerA), isTrue);
        expect(cache.isOgViner(_testPeopleOwnerB), isFalse);
        expect(cache.isOgViner(_testPeopleCreator), isFalse);

        controller.add(
          initialState.copyWith(
            videos: [initialClassic, unverifiedTagOnly, nextClassic],
          ),
        );
        await tester.pump();

        expect(cache.isOgViner(_testPeopleCreator), isTrue);
      },
    );

    testWidgets('can retry an empty For You page with a continuation', (
      tester,
    ) async {
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: const VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: VideoFeedSource.forYou(),
          paginationCursor: 'continuation',
        ),
      );

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(),
          ),
        ),
      );
      await tester.tap(find.widgetWithText(DivineButton, 'Retry'));

      verify(
        () => videoFeedBloc.add(const VideoFeedLoadMoreRequested()),
      ).called(1);
    });

    testWidgets(
      'filtered For You page with continuation loads more on Retry and '
      'refreshes after returning from settings',
      (tester) async {
        final returned = Completer<void>();
        final router = _MockGoRouter();
        when(
          () => router.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) => returned.future);
        whenListen(
          videoFeedBloc,
          const Stream<VideoFeedBlocState>.empty(),
          initialState: const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
            paginationCursor: 'continuation',
            hiddenReasons: {FeedHiddenReason.camera},
          ),
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: InheritedGoRouter(
              goRouter: router,
              child: MultiBlocProvider(
                providers: [
                  BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                  BlocProvider<VideoPlaybackStatusCubit>(
                    create: (_) => VideoPlaybackStatusCubit(),
                  ),
                  BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
                ],
                child: const VideoFeedView(),
              ),
            ),
          ),
        );

        await tester.tap(find.widgetWithText(DivineButton, 'Retry'));
        verify(
          () => videoFeedBloc.add(const VideoFeedLoadMoreRequested()),
        ).called(1);
        verifyNever(() => videoFeedBloc.add(const VideoFeedRefreshRequested()));

        await tester.tap(find.widgetWithText(DivineButton, 'Review settings'));
        await tester.pump();
        returned.complete();
        await tester.pumpAndSettle();

        verify(
          () => videoFeedBloc.add(const VideoFeedRefreshRequested()),
        ).called(1);
      },
    );

    testWidgets(
      'can retry an empty Latest page with a saved pagination cursor',
      (tester) async {
        whenListen(
          videoFeedBloc,
          const Stream<VideoFeedBlocState>.empty(),
          initialState: const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.newVideos(),
            paginationCursor: 'relay:r1w1:1700000000',
          ),
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: const VideoFeedView(),
            ),
          ),
        );
        await tester.tap(find.widgetWithText(DivineButton, 'Retry'));

        verify(
          () => videoFeedBloc.add(const VideoFeedLoadMoreRequested()),
        ).called(1);
      },
    );

    testWidgets('shows loading indicator while retrying an empty Latest page', (
      tester,
    ) async {
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: const VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: VideoFeedSource.newVideos(),
          paginationCursor: 'relay:r1w1:1700000000',
          isLoadingMore: true,
        ),
      );

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(),
          ),
        ),
      );

      expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      expect(find.widgetWithText(DivineButton, 'Retry'), findsNothing);
    });

    testWidgets(
      'prefetches and retries at the end of a one-video For You feed',
      (
        tester,
      ) async {
        final state = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.forYou(),
          videos: [createTestVideoEvent()],
          paginationCursor: 'continuation',
        );
        whenListen(
          videoFeedBloc,
          const Stream<VideoFeedBlocState>.empty(),
          initialState: state,
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: const VideoFeedView(),
            ),
          ),
        );

        verify(
          () => videoFeedBloc.add(const VideoFeedLoadMoreRequested()),
        ).called(1);

        await tester.drag(
          find.byType(InfiniteVideoFeed),
          const Offset(0, -160),
        );
        await tester.pump();
        verify(
          () => videoFeedBloc.add(const VideoFeedLoadMoreRequested()),
        ).called(1);

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    // Every home feed mode renders through this one page and reports
    // `source=home`, so the source detail is the only thing distinguishing
    // them in view_traffic_sources. Parameterised over the enum so a new feed
    // mode is covered the moment it is added.
    for (final sourceType in VideoFeedSourceType.values) {
      testWidgets(
        'passes home traffic attribution and the ${sourceType.name} source '
        'detail to FeedVideos',
        (tester) async {
          final video = createTestVideoEvent();
          final state = VideoFeedBlocState(
            status: VideoFeedStatus.success,
            videos: [video],
            source: _sourceFor(sourceType),
          );
          when(() => videoFeedBloc.state).thenReturn(state);
          whenListen(
            videoFeedBloc,
            const Stream<VideoFeedBlocState>.empty(),
            initialState: state,
          );

          await tester.pumpWidget(
            testMaterialApp(
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                  BlocProvider<VideoPlaybackStatusCubit>(
                    create: (_) => VideoPlaybackStatusCubit(),
                  ),
                  BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
                ],
                child: const VideoFeedView(),
              ),
            ),
          );
          await tester.pump();

          final feedVideos = tester.widget<FeedVideos>(find.byType(FeedVideos));
          expect(feedVideos.trafficSource, ViewTrafficSource.home);
          expect(feedVideos.sourceDetail, sourceType.analyticsTag);

          await tester.pump(const Duration(seconds: 3));
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        },
      );
    }

    testWidgets(
      'builds without a $HomeFeedRetapCubit ancestor (direct construction)',
      (tester) async {
        final video = createTestVideoEvent();
        final state = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [video],
        );
        when(() => videoFeedBloc.state).thenReturn(state);
        whenListen(
          videoFeedBloc,
          const Stream<VideoFeedBlocState>.empty(),
          initialState: state,
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: const VideoFeedView(),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(VideoFeedView), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    Future<void> pumpRetapFeed(
      WidgetTester tester,
      HomeFeedRetapCubit retapCubit,
    ) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<HomeFeedRetapCubit>.value(value: retapCubit),
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('home retap refreshes the feed and settles the retap cubit', (
      tester,
    ) async {
      final video = createTestVideoEvent();
      final state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        videos: [video],
      );
      when(() => videoFeedBloc.state).thenReturn(state);
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: state,
      );
      final retapCubit = HomeFeedRetapCubit();
      addTearDown(retapCubit.close);

      await pumpRetapFeed(tester, retapCubit);

      retapCubit.request();
      expect(retapCubit.state.isRefreshing, isTrue);
      // Bounded pumps instead of pumpAndSettle: the native feed keeps a
      // continuous animation alive, so pumpAndSettle would never settle.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      verify(
        () => videoFeedBloc.add(const VideoFeedRefreshRequested()),
      ).called(1);
      expect(retapCubit.state.isRefreshing, isFalse);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'announces the feed refresh only after a successful retap refresh',
      (tester) async {
        final announced = _captureAnnouncements(tester);
        final video = createTestVideoEvent();
        final initialState = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [video],
        );
        final feedStates = StreamController<VideoFeedBlocState>();
        addTearDown(feedStates.close);
        when(() => videoFeedBloc.state).thenReturn(initialState);
        whenListen(
          videoFeedBloc,
          feedStates.stream,
          initialState: initialState,
        );
        final retapCubit = HomeFeedRetapCubit();
        addTearDown(retapCubit.close);

        await pumpRetapFeed(tester, retapCubit);

        retapCubit.request();
        await tester.pump();
        feedStates.add(initialState);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(announced, contains('Feed refreshed'));

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets(
      'logs a rejected feed refresh announcement instead of leaking it',
      (tester) async {
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
        _failEveryAnnouncement(tester);
        final video = createTestVideoEvent();
        final initialState = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [video],
        );
        final feedStates = StreamController<VideoFeedBlocState>();
        addTearDown(feedStates.close);
        when(() => videoFeedBloc.state).thenReturn(initialState);
        whenListen(
          videoFeedBloc,
          feedStates.stream,
          initialState: initialState,
        );
        final retapCubit = HomeFeedRetapCubit();
        addTearDown(retapCubit.close);

        await pumpRetapFeed(tester, retapCubit);

        retapCubit.request();
        expect(retapCubit.state.isRefreshing, isTrue);
        await tester.pump();
        feedStates.add(initialState);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(tester.takeException(), isNull);
        expect(retapCubit.state.isRefreshing, isFalse);
        final logs = LogCaptureService()
            .getRecentLogs()
            .where((entry) => entry.name == 'VideoFeedPage')
            .toList();
        expect(logs, hasLength(1));
        final log = logs.single;
        expect(log.level, LogLevel.error);
        expect(
          log.message,
          contains('Failed to announce feed refresh complete'),
        );
        expect(log.message, contains('announce-failed'));

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets(
      'does not announce the feed refresh after a failed retap refresh',
      (tester) async {
        final announced = _captureAnnouncements(tester);
        final video = createTestVideoEvent();
        final initialState = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [video],
        );
        final failureState = VideoFeedBlocState(
          status: VideoFeedStatus.failure,
          videos: [video],
        );
        final feedStates = StreamController<VideoFeedBlocState>();
        addTearDown(feedStates.close);
        when(() => videoFeedBloc.state).thenReturn(initialState);
        whenListen(
          videoFeedBloc,
          feedStates.stream,
          initialState: initialState,
        );
        final retapCubit = HomeFeedRetapCubit();
        addTearDown(retapCubit.close);

        await pumpRetapFeed(tester, retapCubit);

        retapCubit.request();
        await tester.pump();
        feedStates.add(failureState);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(announced, isNot(contains('Feed refreshed')));

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('settles the retap cubit when the view unmounts mid-refresh', (
      tester,
    ) async {
      final video = createTestVideoEvent();
      final state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        videos: [video],
      );
      // Drive the bloc stream by hand so the refresh can be held in flight:
      // the view's _refreshFeed awaits this stream settling, so while it
      // emits nothing the retap cubit stays in the refreshing state.
      final feedStates = StreamController<VideoFeedBlocState>();
      addTearDown(feedStates.close);
      when(() => videoFeedBloc.state).thenReturn(state);
      whenListen(videoFeedBloc, feedStates.stream, initialState: state);
      // The cubit is owned by the test so it outlives the view — the whole
      // point of settling via the captured cubit rather than through
      // BuildContext.
      final retapCubit = HomeFeedRetapCubit();
      addTearDown(retapCubit.close);

      await pumpRetapFeed(tester, retapCubit);

      // Start the refresh; it cannot settle while the stream emits nothing.
      retapCubit.request();
      await tester.pump();
      expect(retapCubit.state.isRefreshing, isTrue);
      verify(
        () => videoFeedBloc.add(const VideoFeedRefreshRequested()),
      ).called(1);

      // Drain the native feed's preload grace timer while the view is still
      // mounted (as the sibling tests do), so no timer is left pending once
      // the tree is disposed. The refresh is unaffected: the stream has not
      // settled, so the retap cubit stays refreshing.
      await tester.pump(const Duration(seconds: 3));
      expect(retapCubit.state.isRefreshing, isTrue);

      // Unmount the feed while the refresh is still in flight.
      await tester.pumpWidget(const SizedBox());
      // Still refreshing: the finally block has not run because the refresh
      // has not settled yet.
      expect(retapCubit.state.isRefreshing, isTrue);

      // The refresh settles after the view is gone: _refreshFeed's firstWhere
      // matches this terminal state, _onHomeRetap hits
      // `if (!context.mounted) return`, and the finally block on the captured
      // cubit must still fire even though the view is disposed.
      feedStates.add(state);
      await tester.pump();

      expect(retapCubit.state.isRefreshing, isFalse);
    });

    testWidgets(
      'holds the overlay bottom inset steady while a modal keyboard is open '
      '(no slide on keyboard close, #5758 follow-up)',
      (tester) async {
        // Model the shell Scaffold: its bottomNavigationBar strips the body's
        // bottom padding, so `removeBottom: true` recomputes the feed subtree's
        // viewPadding.bottom as max(0, safeArea - padding.bottom). At rest
        // padding.bottom == safeArea, collapsing the inset to 0; while the
        // keyboard is up the window inset zeroes padding.bottom, so the strip
        // springs the inset back to the full safe area. The latch must hold it.
        tester.view.devicePixelRatio = 1;
        tester.view.viewPadding = const FakeViewPadding(bottom: 34);
        tester.view.padding = const FakeViewPadding(bottom: 34);
        addTearDown(tester.view.reset);

        final video = createTestVideoEvent();
        final state = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [video],
        );
        when(() => videoFeedBloc.state).thenReturn(state);
        whenListen(
          videoFeedBloc,
          const Stream<VideoFeedBlocState>.empty(),
          initialState: state,
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: Builder(
                builder: (context) => MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: const VideoFeedView(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        double feedBottomInset() => MediaQuery.viewPaddingOf(
          tester.element(find.byType(FeedVideos)),
        ).bottom;

        // At rest the padding strip collapses the inset to 0.
        expect(feedBottomInset(), 0);

        // Keyboard opens: without the latch the strip would spring the inset
        // back to 34 (the overlay slides up); the latch holds it at 0.
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        tester.view.padding = FakeViewPadding.zero;
        await tester.pump();
        expect(feedBottomInset(), 0);

        // Keyboard closes: the inset returns to rest, still 0 — no downward
        // slide of the overlay.
        tester.view.viewInsets = FakeViewPadding.zero;
        tester.view.padding = const FakeViewPadding(bottom: 34);
        await tester.pump();
        expect(feedBottomInset(), 0);

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('wraps the home feed with tuning swipes when enabled', (
      tester,
    ) async {
      final video = createTestVideoEvent();
      final state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        videos: [video],
      );
      when(() => videoFeedBloc.state).thenReturn(state);
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: state,
      );

      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.feedTuning,
            ).overrideWith((_) => true),
          ],
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(FeedTuningSwipeOverlay), findsOneWidget);

      await tester.drag(
        find.byType(FeedTuningSwipeOverlay),
        const Offset(200, 0),
      );
      await tester.pump();

      verify(
        () => videoFeedBloc.add(
          VideoFeedTuningSwipeCommitted(
            videoId: video.id,
            direction: FeedTuningDirection.more,
          ),
        ),
      ).called(1);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('dismisses the tuning receipt when the feed page changes', (
      tester,
    ) async {
      final videos = [
        createTestVideoEvent(id: 'video-0'),
        createTestVideoEvent(id: 'video-1'),
      ];
      final initialState = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        videos: videos,
      );
      final tunedState = initialState.copyWith(
        lastTuningAction: VideoFeedTuningAction(
          videoId: videos.first.id,
          direction: FeedTuningDirection.less,
          sequence: 1,
          publishedEventId: 'published-tuning-event-id',
        ),
      );
      final controller = StreamController<VideoFeedBlocState>();
      addTearDown(controller.close);
      when(() => videoFeedBloc.state).thenReturn(initialState);
      whenListen(videoFeedBloc, controller.stream, initialState: initialState);

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const Scaffold(body: VideoFeedView()),
          ),
        ),
      );
      await tester.pump();

      when(() => videoFeedBloc.state).thenReturn(tunedState);
      controller.add(tunedState);
      await tester.pump();

      expect(find.text('Less like this'), findsOneWidget);

      final feedVideos = tester.widget<FeedVideos>(find.byType(FeedVideos));
      feedVideos.onActiveVideoChanged!(videos[1], 1);
      await tester.pump();

      expect(find.text('Less like this'), findsNothing);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'keeps the tuning receipt after the tuning-driven auto-advance',
      (tester) async {
        final analytics = RecordingConsumptionAnalytics();
        addTearDown(analytics.dispose);
        final videos = [
          createTestVideoEvent(id: 'video-0'),
          createTestVideoEvent(id: 'video-1'),
        ];
        final initialState = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: videos,
        );
        final tunedState = initialState.copyWith(
          tuningActionSequence: 1,
          lastTuningAction: VideoFeedTuningAction(
            videoId: videos.first.id,
            direction: FeedTuningDirection.more,
            sequence: 1,
            publishedEventId: 'published-tuning-event-id',
          ),
        );
        final controller = StreamController<VideoFeedBlocState>();
        addTearDown(controller.close);
        when(() => videoFeedBloc.state).thenReturn(initialState);
        whenListen(
          videoFeedBloc,
          controller.stream,
          initialState: initialState,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              consumptionAnalyticsTrackerProvider.overrideWithValue(
                ConsumptionAnalyticsTracker(analytics: () => analytics),
              ),
              isFeatureEnabledProvider(
                FeatureFlag.feedTuning,
              ).overrideWith((_) => true),
            ],
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: const Scaffold(body: VideoFeedView()),
            ),
          ),
        );
        await tester.pump();

        await tester.drag(
          find.byType(FeedTuningSwipeOverlay),
          const Offset(200, 0),
        );
        await tester.pump();

        verify(
          () => videoFeedBloc.add(
            VideoFeedTuningSwipeCommitted(
              videoId: videos.first.id,
              direction: FeedTuningDirection.more,
            ),
          ),
        ).called(1);

        await tester.pump(const Duration(seconds: 1));
        expect(analytics.events.single.name, 'feed_depth_recorded');
        expect(analytics.events.single.parameters['depth'], 2);

        final feedVideos = tester.widget<FeedVideos>(find.byType(FeedVideos));
        feedVideos.onActiveVideoChanged!(videos[1], 1);
        await tester.pump();

        when(() => videoFeedBloc.state).thenReturn(tunedState);
        controller.add(tunedState);
        await tester.pump();

        expect(find.text('More like this'), findsOneWidget);

        feedVideos.onActiveVideoChanged!(videos[1], 1);
        await tester.pump();

        expect(find.text('More like this'), findsNothing);

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets(
      'does not crash when Undo is tapped after the feed unmounts',
      (tester) async {
        // Regression for a FATAL Crashlytics crash: the tuning receipt lives
        // in the app-level ScaffoldMessenger and outlives this screen. Popping
        // the feed while the receipt is visible, then tapping Undo, called
        // `context.read` on the unmounted State — a null-check on the dead
        // element.
        final videos = [
          createTestVideoEvent(id: 'video-0'),
          createTestVideoEvent(id: 'video-1'),
        ];
        final initialState = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: videos,
        );
        final tunedState = initialState.copyWith(
          lastTuningAction: VideoFeedTuningAction(
            videoId: videos.first.id,
            direction: FeedTuningDirection.less,
            sequence: 1,
            publishedEventId: 'published-tuning-event-id',
          ),
        );
        final controller = StreamController<VideoFeedBlocState>();
        addTearDown(controller.close);
        when(() => videoFeedBloc.state).thenReturn(initialState);
        whenListen(
          videoFeedBloc,
          controller.stream,
          initialState: initialState,
        );

        final showFeed = ValueNotifier<bool>(true);
        addTearDown(showFeed.dispose);

        await tester.pumpWidget(
          testMaterialApp(
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: Scaffold(
                body: ValueListenableBuilder<bool>(
                  valueListenable: showFeed,
                  builder: (context, show, _) =>
                      show ? const VideoFeedView() : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        when(() => videoFeedBloc.state).thenReturn(tunedState);
        controller.add(tunedState);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1)); // reveal animation

        final undoLabel = lookupAppLocalizations(
          const Locale('en'),
        ).feedTuningUndo;
        expect(find.text(undoLabel), findsOneWidget);

        // Pop the feed: unmount VideoFeedView while the messenger-owned
        // receipt stays on screen.
        showFeed.value = false;
        await tester.pump();
        expect(find.text(undoLabel), findsOneWidget);

        await tester.tap(find.text(undoLabel));
        await tester.pump();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('requests auto-refresh when app returns from background', (
      tester,
    ) async {
      final video = createTestVideoEvent();
      final state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        videos: [video],
      );
      when(() => videoFeedBloc.state).thenReturn(state);
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: state,
      );

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(),
          ),
        ),
      );
      await tester.pump();

      // A genuine background → foreground transition: background first, then
      // resume. Only then should an auto-refresh be requested.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      verify(
        () => videoFeedBloc.add(const VideoFeedAutoRefreshRequested()),
      ).called(1);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets(
      'does not auto-refresh on cold-start resume (no prior background)',
      (tester) async {
        final video = createTestVideoEvent();
        final state = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [video],
        );
        when(() => videoFeedBloc.state).thenReturn(state);
        whenListen(
          videoFeedBloc,
          const Stream<VideoFeedBlocState>.empty(),
          initialState: state,
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: const VideoFeedView(),
            ),
          ),
        );
        await tester.pump();

        // The launch `resumed` event with no preceding background must not
        // trigger an auto-refresh — it would wipe the just-served cached feed.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        verifyNever(
          () => videoFeedBloc.add(const VideoFeedAutoRefreshRequested()),
        );

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    testWidgets('passes restored home index to FeedVideos', (tester) async {
      final videos = [
        createTestVideoEvent(id: 'video-0'),
        createTestVideoEvent(id: 'video-1'),
        createTestVideoEvent(id: 'video-2'),
      ];
      final state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        videos: videos,
      );
      when(() => videoFeedBloc.state).thenReturn(state);
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: state,
      );

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(initialIndex: 2),
          ),
        ),
      );
      await tester.pump();

      final feedVideos = tester.widget<FeedVideos>(find.byType(FeedVideos));
      expect(feedVideos.currentIndex, 2);

      // Drain the player-window preload grace timer before the tree is
      // disposed so no timer is pending at test teardown.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('clamps restored home index to loaded videos', (tester) async {
      final videos = [
        createTestVideoEvent(id: 'video-0'),
        createTestVideoEvent(id: 'video-1'),
        createTestVideoEvent(id: 'video-2'),
      ];
      final state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        videos: videos,
      );
      when(() => videoFeedBloc.state).thenReturn(state);
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: state,
      );

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(initialIndex: 99),
          ),
        ),
      );
      await tester.pump();

      final feedVideos = tester.widget<FeedVideos>(find.byType(FeedVideos));
      expect(feedVideos.currentIndex, 2);

      // Drain the player-window preload grace timer before the tree is
      // disposed so no timer is pending at test teardown.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('records active video index for home tab restoration', (
      tester,
    ) async {
      final videos = [
        createTestVideoEvent(id: 'video-0'),
        createTestVideoEvent(id: 'video-1'),
      ];
      final state = VideoFeedBlocState(
        status: VideoFeedStatus.success,
        videos: videos,
      );
      when(() => videoFeedBloc.state).thenReturn(state);
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: state,
      );

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(),
          ),
        ),
      );
      await tester.pump();

      final feedVideos = tester.widget<FeedVideos>(find.byType(FeedVideos));
      feedVideos.onActiveVideoChanged!(videos[1], 1);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(VideoFeedView)),
      );
      expect(
        container.read(lastTabPositionProvider)[RouteType.home],
        equals(1),
      );

      // Drain the player-window preload grace timer before the tree is
      // disposed so no timer is pending at test teardown.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('home route emissions do not clobber recorded home index', (
      tester,
    ) async {
      const bodyKey = Key('home-position-provider-body');
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            routerLocationStreamProvider.overrideWith(
              (_) => Stream.value('/home/0'),
            ),
          ],
          home: const SizedBox.shrink(key: bodyKey),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byKey(bodyKey)),
      );
      final positions = container.read(lastTabPositionProvider.notifier);
      positions.recordPosition(RouteType.home, 12);

      await tester.pump();

      expect(
        container.read(lastTabPositionProvider)[RouteType.home],
        equals(12),
      );
    });

    testWidgets('a failed restored people feed still allows choosing For You', (
      tester,
    ) async {
      const state = VideoFeedBlocState(
        status: VideoFeedStatus.failure,
        error: VideoFeedError.loadFailed,
        source: VideoFeedSource.peopleList(
          listId: 'crew',
          listName: 'Unavailable Crew',
          listOwnerPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
      );
      when(() => videoFeedBloc.state).thenReturn(state);
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: state,
      );
      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(),
          ),
        ),
      );
      expect(find.text('Retry'), findsOneWidget);
      await tester.tap(find.text('Unavailable Crew'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('For You'));
      await tester.pumpAndSettle();
      verify(
        () => videoFeedBloc.add(
          const VideoFeedSourceChanged(VideoFeedSource.forYou()),
        ),
      ).called(1);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('retry resets home index before refreshing failed feed', (
      tester,
    ) async {
      const state = VideoFeedBlocState(
        status: VideoFeedStatus.failure,
        error: VideoFeedError.loadFailed,
      );
      when(() => videoFeedBloc.state).thenReturn(state);
      whenListen(
        videoFeedBloc,
        const Stream<VideoFeedBlocState>.empty(),
        initialState: state,
      );

      await tester.pumpWidget(
        testMaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
              BlocProvider<VideoPlaybackStatusCubit>(
                create: (_) => VideoPlaybackStatusCubit(),
              ),
              BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
            ],
            child: const VideoFeedView(initialIndex: 4),
          ),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(VideoFeedView)),
      );
      container
          .read(lastTabPositionProvider.notifier)
          .recordPosition(RouteType.home, 4);

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(
        container.read(lastTabPositionProvider)[RouteType.home],
        equals(0),
      );
      verify(
        () => videoFeedBloc.add(const VideoFeedRefreshRequested()),
      ).called(1);
    });

    group('home feed playback follows the visible route', () {
      FeedVideos feedVideos(WidgetTester tester) => tester.widget<FeedVideos>(
        find.byType(FeedVideos, skipOffstage: false),
      );

      bool isSurfaceVisible(WidgetTester tester) => tester
          .widget<InfiniteVideoFeed>(
            find.byType(InfiniteVideoFeed, skipOffstage: false),
          )
          .isSurfaceVisible;

      Future<StreamController<String>> pumpFeed(WidgetTester tester) async {
        final controller = StreamController<String>.broadcast();
        addTearDown(controller.close);

        final video = createTestVideoEvent();
        final state = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [video],
        );
        when(() => videoFeedBloc.state).thenReturn(state);
        whenListen(
          videoFeedBloc,
          const Stream<VideoFeedBlocState>.empty(),
          initialState: state,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              routerLocationStreamProvider.overrideWith(
                (_) => controller.stream,
              ),
            ],
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: const VideoFeedView(),
            ),
          ),
        );
        await tester.pump();
        return controller;
      }

      Future<void> drainAndDispose(WidgetTester tester) async {
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      }

      ProviderContainer containerOf(WidgetTester tester) =>
          ProviderScope.containerOf(
            tester.element(find.byType(VideoFeedView, skipOffstage: false)),
          );

      void setObscured(WidgetTester tester, {required bool obscured}) {
        containerOf(
          tester,
        ).read(shellObscuredProvider.notifier).setObscured(obscured: obscured);
      }

      // Drives the authoritative active tab (0 = Home) the home feed pauses on.
      void setBranchIndex(WidgetTester tester, int index) {
        containerOf(tester).read(activeBranchIndexProvider.notifier).state =
            index;
      }

      void setBottomSheetOpen(
        WidgetTester tester, {
        required Object owner,
        required bool open,
      }) {
        containerOf(tester)
            .read(overlayVisibilityProvider.notifier)
            .setBottomSheetOpenForOwner(owner, isOpen: open);
      }

      final pageOpenOwner = Object();
      void setPageOpen(WidgetTester tester, {required bool open}) {
        containerOf(tester)
            .read(overlayVisibilityProvider.notifier)
            .setPageOpenForOwner(pageOpenOwner, isOpen: open);
      }

      testWidgets(
        'stays paused while a route covers the shell, even on the home tab',
        (tester) async {
          await pumpFeed(tester);

          // Feed starts active on the home tab.
          await tester.pump();
          expect(feedVideos(tester).isActive, isTrue);

          // A full-screen route covers the shell: feed pauses.
          setObscured(tester, obscured: true);
          await tester.pump();
          expect(feedVideos(tester).isActive, isFalse);

          // Home is still the active branch (e.g. a fullscreen video opened
          // from the profile is popped back to the still-covering profile), but
          // the shell stays covered, so the feed must NOT resume.
          setBranchIndex(tester, 0);
          await tester.pump();
          expect(feedVideos(tester).isActive, isFalse);

          await drainAndDispose(tester);
        },
      );

      testWidgets('resumes only once the shell is no longer covered', (
        tester,
      ) async {
        await pumpFeed(tester);
        await tester.pump();
        expect(feedVideos(tester).isActive, isTrue);
        expect(isSurfaceVisible(tester), isTrue);

        // Profile pushed over the shell pauses the feed.
        setObscured(tester, obscured: true);
        await tester.pump();
        expect(feedVideos(tester).isActive, isFalse);
        expect(isSurfaceVisible(tester), isFalse);

        // Profile closed (shell revealed) while home is still the active
        // branch: the feed resumes.
        setObscured(tester, obscured: false);
        await tester.pump();
        expect(feedVideos(tester).isActive, isTrue);
        expect(isSurfaceVisible(tester), isTrue);

        await drainAndDispose(tester);
      });

      testWidgets('pauses on a non-home tab and resumes back on home', (
        tester,
      ) async {
        await pumpFeed(tester);
        await tester.pump();
        expect(feedVideos(tester).isActive, isTrue);

        setBranchIndex(tester, 1); // Explore
        await tester.pump();
        expect(feedVideos(tester).isActive, isFalse);
        expect(isSurfaceVisible(tester), isFalse);
        verifyNever(
          () => videoFeedBloc.add(
            const VideoFeedAutoRefreshRequested.homeTabReturn(),
          ),
        );

        setBranchIndex(tester, 0); // back to Home
        await tester.pump();
        expect(feedVideos(tester).isActive, isTrue);
        expect(isSurfaceVisible(tester), isTrue);
        verify(
          () => videoFeedBloc.add(
            const VideoFeedAutoRefreshRequested.homeTabReturn(),
          ),
        ).called(1);

        await drainAndDispose(tester);
      });

      testWidgets(
        'a comments/share bottom sheet pauses but keeps neighbours warm',
        (tester) async {
          await pumpFeed(tester);
          await tester.pump();
          final bottomSheetOwner = Object();

          // Active home feed releases neighbours when it backgrounds.
          expect(feedVideos(tester).isActive, isTrue);
          expect(feedVideos(tester).releaseNeighboursWhenInactive, isTrue);

          // A bottom sheet (comments/share) pauses the current player but must
          // NOT tear down the off-screen neighbours or prefetch.
          setBottomSheetOpen(tester, owner: bottomSheetOwner, open: true);
          setObscured(tester, obscured: true);
          await tester.pump();
          expect(feedVideos(tester).isActive, isFalse);
          expect(isSurfaceVisible(tester), isTrue);
          expect(feedVideos(tester).releaseNeighboursWhenInactive, isFalse);

          // Closing the sheet restores the release-on-background behaviour.
          setBottomSheetOpen(tester, owner: bottomSheetOwner, open: false);
          setObscured(tester, obscured: false);
          await tester.pump();
          expect(feedVideos(tester).isActive, isTrue);
          expect(feedVideos(tester).releaseNeighboursWhenInactive, isTrue);

          await drainAndDispose(tester);
        },
      );

      testWidgets('a full-screen page overlay still releases neighbours', (
        tester,
      ) async {
        await pumpFeed(tester);
        await tester.pump();

        // A full-screen page (settings, recorder, dialog) is the heavy case:
        // pause AND release, unlike a lightweight bottom sheet.
        setPageOpen(tester, open: true);
        await tester.pump();
        expect(feedVideos(tester).isActive, isFalse);
        expect(isSurfaceVisible(tester), isFalse);
        expect(feedVideos(tester).releaseNeighboursWhenInactive, isTrue);

        await drainAndDispose(tester);
      });

      testWidgets(
        'a full-screen page overlay releases after a bottom sheet paused home',
        (tester) async {
          await pumpFeed(tester);
          await tester.pump();
          final bottomSheetOwner = Object();

          setBottomSheetOpen(tester, owner: bottomSheetOwner, open: true);
          await tester.pump();
          expect(feedVideos(tester).isActive, isFalse);
          expect(feedVideos(tester).releaseNeighboursWhenInactive, isFalse);

          setPageOpen(tester, open: true);
          await tester.pump();
          expect(feedVideos(tester).isActive, isFalse);
          expect(isSurfaceVisible(tester), isFalse);
          expect(feedVideos(tester).releaseNeighboursWhenInactive, isTrue);

          await drainAndDispose(tester);
        },
      );
    });

    group('Home feed people card', () {
      FindPeopleRepository makePeopleRepo({
        required String owner,
        bool empty = false,
      }) => FindPeopleRepository(
        apiClient: FunnelcakeApiClient(
          baseUrl: 'https://example.test',
          retryBaseDelay: Duration.zero,
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'policy_version': 2,
                'suggestions': empty
                    ? <Object>[]
                    : [
                        {
                          'pubkey': _testPeopleCreator,
                          'profile': {'display_name': 'Suggested Creator'},
                          'reason': 'popular',
                          'is_classic': false,
                        },
                      ],
              }),
              200,
            ),
          ),
        ),
        accountPubkey: owner,
        currentPubkey: () => owner,
        isExcluded: (_) => false,
        readDismissed: () => [],
        writeDismissed: (_) async {},
      );

      Future<void> pumpHomeWithPeopleCard(
        WidgetTester tester, {
        required StateProvider<FindPeopleRepository> repoProvider,
        required RecordingConsumptionAnalytics analytics,
        int initialIndex = 9,
      }) async {
        VisibilityDetectorController.instance.updateInterval = Duration.zero;
        addTearDown(() {
          VisibilityDetectorController.instance.updateInterval = const Duration(
            milliseconds: 500,
          );
        });
        final videos = List.generate(
          12,
          (i) => createTestVideoEvent(id: 'home-video-$i'),
        );
        final state = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: videos,
        );
        when(() => videoFeedBloc.state).thenReturn(state);
        whenListen(
          videoFeedBloc,
          const Stream<VideoFeedBlocState>.empty(),
          initialState: state,
        );
        final cache = createMockMediaCacheManager();
        when(
          () => cache.cacheFileCancellable(
            any(),
            key: any(named: 'key'),
            authHeaders: any(named: 'authHeaders'),
          ),
        ).thenAnswer(
          (_) => CancellableCacheOperation.fromStream(const Stream.empty()),
        );
        await tester.pumpWidget(
          testMaterialApp(
            mockMediaCacheManager: cache,
            additionalOverrides: [
              consumptionAnalyticsTrackerProvider.overrideWithValue(
                ConsumptionAnalyticsTracker(analytics: () => analytics),
              ),
              isFeatureEnabledProvider(FeatureFlag.findPeople)
                  .overrideWithValue(true),
              isFeatureEnabledProvider(FeatureFlag.feedPeopleSuggestions)
                  .overrideWithValue(true),
              findPeopleActionRecorderProvider.overrideWithValue(
                (_) => (_, _, _) {},
              ),
              findPeopleRepositoryProvider.overrideWith(
                (ref) => ref.watch(repoProvider),
              ),
            ],
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                BlocProvider<VideoPlaybackStatusCubit>(
                  create: (_) => VideoPlaybackStatusCubit(),
                ),
                BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
              ],
              child: VideoFeedView(initialIndex: initialIndex),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      }

      Future<void> settleFrames(WidgetTester tester) async {
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> disposeFeed(WidgetTester tester) async {
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      }

      testWidgets(
        'Keep watching advances to video 10 and records feed depth',
        (tester) async {
          final analytics = RecordingConsumptionAnalytics();
          final repo = makePeopleRepo(owner: _testPeopleOwnerA);
          final repoProvider = StateProvider<FindPeopleRepository>((_) => repo);

          try {
            await pumpHomeWithPeopleCard(
              tester,
              repoProvider: repoProvider,
              analytics: analytics,
            );
            await settleFrames(tester);

            final feedState = tester.state<InfiniteVideoFeedState>(
              find.byType(InfiniteVideoFeed),
            );
            await tester.drag(find.byType(PageView), const Offset(0, -600));
            await settleFrames(tester);
            expect(feedState.isShowingInterstitial, isTrue);

            final l10n = lookupAppLocalizations(const Locale('en'));
            await tester.tap(find.text(l10n.findPeopleContinueWatching));
            await settleFrames(tester);

            expect(feedState.isShowingInterstitial, isFalse);
            expect(feedState.currentIndex, equals(10));
            expect(
              analytics.events.where((e) => e.name == 'feed_depth_recorded'),
              hasLength(1),
            );
            expect(
              analytics.events.single.parameters['depth'],
              equals(2),
            );
          } finally {
            await disposeFeed(tester);
            await repo.dispose();
            analytics.dispose();
          }
        },
      );

      testWidgets(
        'swiping back from the card returns to video 9 without duplicating activation',
        (tester) async {
          final analytics = RecordingConsumptionAnalytics();
          final repo = makePeopleRepo(owner: _testPeopleOwnerA);
          final repoProvider = StateProvider<FindPeopleRepository>((_) => repo);

          try {
            await pumpHomeWithPeopleCard(
              tester,
              repoProvider: repoProvider,
              analytics: analytics,
            );
            await settleFrames(tester);

            final feedState = tester.state<InfiniteVideoFeedState>(
              find.byType(InfiniteVideoFeed),
            );
            await tester.drag(find.byType(PageView), const Offset(0, -600));
            await settleFrames(tester);
            expect(feedState.isShowingInterstitial, isTrue);

            // Drag downward on the card itself to verify no nested vertical
            // scroll view traps the return swipe.
            await tester.drag(
              find.text('Suggested Creator'),
              const Offset(0, 600),
            );
            await settleFrames(tester);

            expect(feedState.isShowingInterstitial, isFalse);
            expect(feedState.currentIndex, equals(9));
            verifyNever(
              () => videoFeedBloc.add(const VideoFeedActiveIndexChanged(9)),
            );
            expect(analytics.events, isEmpty);
          } finally {
            await disposeFeed(tester);
            await repo.dispose();
            analytics.dispose();
          }
        },
      );

      testWidgets(
        'Auto stops on the people card instead of flying across it',
        (tester) async {
          final analytics = RecordingConsumptionAnalytics();
          final repo = makePeopleRepo(owner: _testPeopleOwnerA);
          final repoProvider = StateProvider<FindPeopleRepository>((_) => repo);

          try {
            await pumpHomeWithPeopleCard(
              tester,
              repoProvider: repoProvider,
              analytics: analytics,
            );
            await settleFrames(tester);

            final feedWidget = tester.widget<InfiniteVideoFeed>(
              find.byType(InfiniteVideoFeed),
            );
            final feedState = tester.state<InfiniteVideoFeedState>(
              find.byType(InfiniteVideoFeed),
            );
            final autoCubit = tester
                .element(find.byType(FeedVideos))
                .read<FeedAutoAdvanceCubit>();
            autoCubit.toggle();
            expect(autoCubit.state.isEffectivelyActive, isTrue);

            feedWidget.onVideoLoopCompleted?.call(9);
            await settleFrames(tester);

            expect(feedState.isShowingInterstitial, isTrue);
            expect(feedState.currentIndex, equals(9));
            expect(autoCubit.state.isEffectivelyActive, isFalse);
          } finally {
            await disposeFeed(tester);
            await repo.dispose();
            analytics.dispose();
          }
        },
      );

      testWidgets(
        'Auto resumes when the people card goes away without viewer input',
        (tester) async {
          final analytics = RecordingConsumptionAnalytics();
          final repo = makePeopleRepo(owner: _testPeopleOwnerA);
          final emptyRepo = makePeopleRepo(
            owner: _testPeopleOwnerA,
            empty: true,
          );
          final repoProvider = StateProvider<FindPeopleRepository>((_) => repo);

          try {
            await pumpHomeWithPeopleCard(
              tester,
              repoProvider: repoProvider,
              analytics: analytics,
            );
            await settleFrames(tester);

            final feedState = tester.state<InfiniteVideoFeedState>(
              find.byType(InfiniteVideoFeed),
            );
            final autoCubit = tester
                .element(find.byType(FeedVideos))
                .read<FeedAutoAdvanceCubit>();
            autoCubit.toggle();
            tester
                .widget<InfiniteVideoFeed>(find.byType(InfiniteVideoFeed))
                .onVideoLoopCompleted
                ?.call(9);
            await settleFrames(tester);
            expect(feedState.isShowingInterstitial, isTrue);
            expect(autoCubit.state.isEffectivelyActive, isFalse);

            ProviderScope.containerOf(
              tester.element(find.byType(VideoFeedView)),
            ).read(repoProvider.notifier).state = emptyRepo;
            await settleFrames(tester);

            expect(feedState.isShowingInterstitial, isFalse);
            expect(feedState.currentIndex, equals(9));
            expect(autoCubit.state.isEffectivelyActive, isTrue);
          } finally {
            await disposeFeed(tester);
            await repo.dispose();
            await emptyRepo.dispose();
            analytics.dispose();
          }
        },
      );

      testWidgets(
        'account switch while the card is showing clears it cleanly',
        (tester) async {
          final analytics = RecordingConsumptionAnalytics();
          final repoA = makePeopleRepo(owner: _testPeopleOwnerA);
          final repoB = makePeopleRepo(owner: _testPeopleOwnerB, empty: true);
          final repoProvider = StateProvider<FindPeopleRepository>(
            (_) => repoA,
          );

          try {
            await pumpHomeWithPeopleCard(
              tester,
              repoProvider: repoProvider,
              analytics: analytics,
            );
            await settleFrames(tester);

            final feedState = tester.state<InfiniteVideoFeedState>(
              find.byType(InfiniteVideoFeed),
            );
            await tester.drag(find.byType(PageView), const Offset(0, -600));
            await settleFrames(tester);
            expect(feedState.isShowingInterstitial, isTrue);

            // Swap to a new account's repository while the card is showing.
            final container = ProviderScope.containerOf(
              tester.element(find.byType(VideoFeedView)),
            );
            container.read(repoProvider.notifier).state = repoB;
            await settleFrames(tester);

            expect(feedState.isShowingInterstitial, isFalse);
            expect(feedState.currentIndex, equals(9));
          } finally {
            await disposeFeed(tester);
            await repoA.dispose();
            await repoB.dispose();
            analytics.dispose();
          }
        },
      );
    });

    testWidgets(
      'turning reactions on from an empty feed turns Auto off for the next one',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        SharedPreferences.setMockInitialValues({});
        final reactions = FeedReactionsCubit(
          sharedPreferences: await SharedPreferences.getInstance(),
        );
        addTearDown(reactions.close);
        final feedStates = StreamController<VideoFeedBlocState>();
        addTearDown(feedStates.close);
        final forYou = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [createTestVideoEvent()],
        );
        whenListen(videoFeedBloc, feedStates.stream, initialState: forYou);

        await tester.pumpWidget(
          testMaterialApp(
            home: Scaffold(
              body: MultiBlocProvider(
                providers: [
                  BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                  BlocProvider<VideoPlaybackStatusCubit>(
                    create: (_) => VideoPlaybackStatusCubit(),
                  ),
                  BlocProvider<VideoVolumeCubit>.value(value: videoVolumeCubit),
                  BlocProvider<FeedReactionsCubit>.value(value: reactions),
                ],
                child: const VideoFeedView(),
              ),
            ),
          ),
        );
        await tester.pump();
        final auto = tester
            .element(find.byType(FeedVideos))
            .read<FeedAutoAdvanceCubit>();
        auto.toggle();
        expect(auto.state.enabled, isTrue);

        feedStates.add(
          VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: _sourceFor(VideoFeedSourceType.following),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.byType(FeedVideos), findsNothing);
        await tester.tap(find.byType(FeedSettingsMenu));
        await tester.pump();
        await tester.pump(FeedSettingsMenuMotion.openDuration);
        await tester.tap(
          find.bySemanticsLabel(l10n.videoSettingsReactionsEnable),
        );
        await tester.pump();
        expect(reactions.state, isTrue);

        feedStates.add(forYou);
        await tester.pump();
        await tester.pump();
        expect(find.byType(FeedVideos), findsOneWidget);
        expect(auto.state.enabled, isFalse);

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );

    group('subscribed hashtag failure snackbar', () {
      Future<void> pumpHashtagFeed(
        WidgetTester tester, {
        required ValueNotifier<bool> showFeed,
        required StreamController<VideoFeedBlocState> feedStates,
      }) async {
        final initialState = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: _sourceFor(VideoFeedSourceType.subscribedHashtag),
          videos: [createTestVideoEvent()],
        );
        when(() => videoFeedBloc.state).thenReturn(initialState);
        whenListen(
          videoFeedBloc,
          feedStates.stream,
          initialState: initialState,
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: ValueListenableBuilder<bool>(
              valueListenable: showFeed,
              builder: (context, visible, _) {
                if (!visible) {
                  return const Scaffold(body: SizedBox.shrink());
                }
                return Scaffold(
                  body: MultiBlocProvider(
                    providers: [
                      BlocProvider<VideoFeedBloc>.value(value: videoFeedBloc),
                      BlocProvider<VideoPlaybackStatusCubit>(
                        create: (_) => VideoPlaybackStatusCubit(),
                      ),
                      BlocProvider<VideoVolumeCubit>.value(
                        value: videoVolumeCubit,
                      ),
                    ],
                    child: const VideoFeedView(),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        feedStates.add(initialState.copyWith(status: VideoFeedStatus.failure));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      testWidgets(
        'tapping Retry while mounted refreshes the feed',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final showFeed = ValueNotifier<bool>(true);
          addTearDown(showFeed.dispose);
          final feedStates = StreamController<VideoFeedBlocState>();
          addTearDown(feedStates.close);

          await pumpHashtagFeed(
            tester,
            showFeed: showFeed,
            feedStates: feedStates,
          );

          expect(find.text(l10n.feedFailedToLoadVideos), findsOneWidget);
          expect(find.text(l10n.commonRetry), findsOneWidget);

          await tester.tap(find.text(l10n.commonRetry));
          await tester.pump();

          expect(tester.takeException(), isNull);
          verify(
            () => videoFeedBloc.add(const VideoFeedRefreshRequested()),
          ).called(1);

          await tester.pump(const Duration(seconds: 3));
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        },
      );

      testWidgets(
        'tapping Retry after VideoFeedView unmounts does not throw or refresh',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final showFeed = ValueNotifier<bool>(true);
          addTearDown(showFeed.dispose);
          final feedStates = StreamController<VideoFeedBlocState>();
          addTearDown(feedStates.close);

          await pumpHashtagFeed(
            tester,
            showFeed: showFeed,
            feedStates: feedStates,
          );

          expect(find.text(l10n.commonRetry), findsOneWidget);

          // Unmount VideoFeedView while the app-level ScaffoldMessenger keeps
          // the snackbar visible.
          showFeed.value = false;
          await tester.pump();
          expect(find.byType(VideoFeedView), findsNothing);
          expect(find.text(l10n.commonRetry), findsOneWidget);

          await tester.tap(find.text(l10n.commonRetry));
          await tester.pump();

          expect(tester.takeException(), isNull);
          // The action hides the snackbar only after onPressed returns, so
          // its absence proves the tap reached Retry.
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.text(l10n.commonRetry), findsNothing);
          verifyNever(
            () => videoFeedBloc.add(const VideoFeedRefreshRequested()),
          );

          await tester.pump(const Duration(seconds: 3));
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        },
      );
    });
  });
}
