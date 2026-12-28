// ABOUTME: Tests the player for a series that plays as one video: which series
// ABOUTME: can, and how it hands its episodes to one native player.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:likes_repository/likes_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/series_continuous_playback/series_continuous_playback_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/utils/continuous_series_playback.dart';
import 'package:openvine/widgets/series/series_continuous_player.dart';
import 'package:openvine/widgets/video_feed_item/playback_progress.dart';
import 'package:openvine/widgets/video_feed_item/player_gesture_surface.dart';
import 'package:openvine/widgets/video_feed_item/subtitle_overlay.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:reposts_repository/reposts_repository.dart';

import '../../helpers/divine_video_player_channel.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../test_data/video_test_data.dart';

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

class _MockLikesRepository extends Mock implements LikesRepository {}

class _MockCommentsRepository extends Mock implements CommentsRepository {}

class _MockRepostsRepository extends Mock implements RepostsRepository {}

/// Answers the native player's channels and records what the app asks of
/// them, in order. With [failCreate] the player cannot be created; [answer]
/// answers the player's own calls.
List<MethodCall> installSeriesPlayerChannels(
  WidgetTester tester, {
  bool failCreate = false,
  bool requiresExplicitPlayback = false,
  MockStreamHandler? events,
  Future<Object?> Function(MethodCall call)? answer,
}) {
  final calls = <MethodCall>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  const global = MethodChannel('divine_video_player');
  messenger.setMockMethodCallHandler(global, (call) async {
    calls.add(call);
    if (call.method != 'create') return null;
    if (failCreate) {
      throw PlatformException(code: 'UNAVAILABLE');
    }
    final id = (call.arguments as Map<Object?, Object?>)['id']! as int;
    installMockDivineVideoPlayer(
      playerId: id,
      onMethodCall: (call) async {
        calls.add(call);
        return answer?.call(call);
      },
      streamHandler: events,
    );
    return {
      'textureId': 7,
      'requiresExplicitPlayback': requiresExplicitPlayback,
    };
  });
  addTearDown(() => messenger.setMockMethodCallHandler(global, null));
  return calls;
}

/// Lets a test send the app what the native player reports.
class _PlayerEvents extends MockStreamHandler {
  MockStreamHandlerEventSink? _sink;

  @override
  void onListen(Object? arguments, MockStreamHandlerEventSink events) {
    _sink = events;
  }

  @override
  void onCancel(Object? arguments) {
    _sink = null;
  }

  /// Reports episode [index] playing, [clipPositionMs] into it.
  void playing(int index, {int clipPositionMs = 0}) => _sink!.success({
    'status': 'playing',
    'currentClipIndex': index,
    'clipCount': 3,
    'positionMs': index * 6000 + clipPositionMs,
    'durationMs': 18000,
    'clipPositionMs': clipPositionMs,
    'clipDurationMs': 6000,
  });

  /// Reports that the player failed while episode [index] played.
  void failed(int index) => _sink!.success({
    'status': 'error',
    'currentClipIndex': index,
    'clipCount': 3,
    'errorMessage': 'decoder failed',
  });
}

/// Records the views the player reports, by episode.
class _RecordingAnalyticsService extends TestAnalyticsService {
  final viewStarts = <String>[];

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
  }) async {
    if (eventType == 'view_start') viewStarts.add(video.id);
  }
}

VideoEvent _episode(int part, {String? sha256}) => createTestVideoEvent(
  id: 'part-$part',
  videoUrl: 'https://media.example.test/part-$part.mp4',
  sha256: sha256,
);

final List<VideoEvent> _episodes = [
  for (var part = 1; part <= 3; part++) _episode(part),
];

/// The episode the overlay names.
String? _overlayEpisode(WidgetTester tester) => tester
    .widget<VideoOverlayActions>(find.byType(VideoOverlayActions))
    .video
    ?.id;

/// The clip counts the player was loaded with, in order.
List<int> _loadedClipCounts(List<MethodCall> calls) => [
  for (final call in calls.where((call) => call.method == 'setClips'))
    ((call.arguments as Map<Object?, Object?>)['clips']! as List<Object?>)
        .length,
];

/// The clips the player jumped to, in order.
List<Object?> _jumps(List<MethodCall> calls) => [
  for (final call in calls.where((call) => call.method == 'jumpToClip'))
    call.arguments,
];

void main() {
  group(SeriesContinuousPlayer, () {
    // Other player suites share the registry in the optimized test isolate.
    setUp(DivineVideoPlayerController.resetIdCounterForTesting);
    // Looking up a poster in the real cache can leave a 10s timer pending.
    setUp(() => debugImageCacheOverride = createMockMediaCacheManager());
    tearDown(() => debugImageCacheOverride = null);

    LikesRepository stubLikes(int? Function() likeCount) {
      final likes = _MockLikesRepository();
      when(
        likes.watchLikedEventIds,
      ).thenAnswer((_) => const Stream<List<String>>.empty());
      when(
        likes.watchLikedAddressableIds,
      ).thenAnswer((_) => const Stream<Set<String>>.empty());
      when(
        () => likes.isLikedResolvingCoordinate(
          eventId: any(named: 'eventId'),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenAnswer((_) async => false);
      when(
        () => likes.getLikeCount(
          any(),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenAnswer((_) async => likeCount());
      return likes;
    }

    List<Override> interactionOverrides(LikesRepository likes) {
      final comments = _MockCommentsRepository();
      when(
        () => comments.getCommentsCount(
          any(),
          rootAddressableId: any(named: 'rootAddressableId'),
        ),
      ).thenAnswer((_) async => 0);
      final reposts = _MockRepostsRepository();
      when(
        reposts.watchRepostedAddressableIds,
      ).thenAnswer((_) => const Stream<Set<String>>.empty());
      when(() => reposts.isReposted(any())).thenAnswer((_) async => false);
      when(() => reposts.getRepostCount(any())).thenAnswer((_) async => 0);
      when(
        () => reposts.getRepostCountByEventId(any()),
      ).thenAnswer((_) async => 0);
      return [
        likesRepositoryProvider.overrideWithValue(likes),
        commentsRepositoryProvider.overrideWithValue(comments),
        repostsRepositoryProvider.overrideWithValue(reposts),
      ];
    }

    Widget buildSubject({
      required ValueChanged<int> onUnavailable,
      int startIndex = 0,
      List<VideoEvent>? episodes,
      VideoVolumeState volumeState = const VideoVolumeState(),
      AnalyticsService? analyticsService,
      FullscreenFeedBottomBarBuilder? bottomBarBuilder,
      Stream<VideoVolumeState>? volumeChanges,
      ValueChanged<VideoEvent>? onEpisodeShown,
      ValueNotifier<PlaybackProgress?>? progress,
      ValueListenable<List<VideoEvent>>? episodesListenable,
      LikesRepository? likesRepository,
      NostrClient? nostrService,
    }) {
      final volume = _MockVideoVolumeCubit();
      if (volumeChanges != null) {
        whenListen(volume, volumeChanges, initialState: volumeState);
      } else {
        when(() => volume.state).thenReturn(volumeState);
      }
      SeriesContinuousPlayer buildPlayer(
        List<VideoEvent> episodes,
      ) => SeriesContinuousPlayer(
        episodes: episodes,
        startIndex: startIndex,
        listName: 'Song',
        onExit: () {},
        onUnavailable: onUnavailable,
        onEpisodeShown: onEpisodeShown,
        bottomBarBuilder: bottomBarBuilder,
      );
      final player = episodesListenable == null
          ? buildPlayer(episodes ?? _episodes)
          : ValueListenableBuilder<List<VideoEvent>>(
              valueListenable: episodesListenable,
              builder: (context, episodes, _) => buildPlayer(episodes),
            );
      return BlocProvider<VideoVolumeCubit>.value(
        value: volume,
        child: testMaterialApp(
          analyticsService: analyticsService,
          mockNostrService: nostrService,
          additionalOverrides: likesRepository == null
              ? null
              : interactionOverrides(likesRepository),
          home: progress == null
              ? player
              : PlaybackProgressScope(progress: progress, child: player),
        ),
      );
    }

    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      // The cubit cancels its subscriptions before disposing the player.
      // Cancellation crosses the real event loop, which pump alone misses.
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      expect(DivineVideoPlayerController.liveControllerCount, 0);
    }

    testWidgets(
      'autoplays foregrounded on Mac, pauses on interruption, and ignores '
      'a delayed tap across it',
      (tester) async {
        final calls = installSeriesPlayerChannels(
          tester,
          requiresExplicitPlayback: true,
        );
        await tester.pumpWidget(buildSubject(onUnavailable: (_) {}));
        await tester.pump();
        await tester.pump();
        expect(calls.where((c) => c.method == 'play'), hasLength(1));

        // Pause via interruption; refocusing must not auto-resume.
        await interruptHostPlayback(tester);
        await tester.pump();
        calls.clear();

        final surface = find.byType(PlayerGestureSurface);
        final touch = await tester.startGesture(tester.getCenter(surface));
        await interruptHostPlayback(tester);
        await touch.up();
        await tester.pump(kDoubleTapTimeout);
        await tester.pump();
        expect(calls.where((c) => c.method == 'play'), isEmpty);

        await tester.tap(surface);
        await tester.pump(kDoubleTapTimeout);
        await tester.pump();
        expect(calls.where((c) => c.method == 'play'), hasLength(1));
        await unmount(tester);
      },
    );

    testWidgets('loads every episode into one looping player, from the '
        'episode tapped', (tester) async {
      final calls = installSeriesPlayerChannels(tester);
      var unavailable = false;

      await tester.pumpWidget(
        buildSubject(startIndex: 1, onUnavailable: (_) => unavailable = true),
      );
      await tester.pump();
      await tester.pump();

      final methods = calls.map((call) => call.method).toList();
      expect(
        methods,
        containsAllInOrder(['create', 'setLooping', 'setClips', 'jumpToClip']),
      );
      final setClips = calls.singleWhere((call) => call.method == 'setClips');
      final clips =
          (setClips.arguments as Map<Object?, Object?>)['clips']!
              as List<Object?>;
      expect(clips, hasLength(3));
      for (final (index, clip) in clips.indexed) {
        final map = clip! as Map<Object?, Object?>;
        expect(map['uri'], continuousEpisodeUrl(_episodes[index]));
        // Each episode ends where both its picture and sound do, so the
        // next one starts with no gap in the sound.
        expect(map['trimToCommonTrackEnd'], isTrue);
      }
      expect(
        calls.singleWhere((call) => call.method == 'jumpToClip').arguments,
        {'index': 1},
      );
      expect(
        calls.singleWhere((call) => call.method == 'setLooping').arguments,
        {'looping': true},
      );
      expect(unavailable, isFalse);

      await unmount(tester);
    });

    group('interaction counts', () {
      VideoInteractionsState counts(WidgetTester tester) => tester
          .element(find.byType(VideoOverlayActions))
          .read<VideoInteractionsBloc>()
          .state;

      testWidgets('of the shown episode follow stats that arrive late', (
        tester,
      ) async {
        installSeriesPlayerChannels(tester);
        final stale = [
          for (final episode in _episodes)
            episode.copyWith(
              nostrLikeCount: 0,
              nostrCommentCount: 0,
              nostrRepostCount: 0,
            ),
        ];
        final episodes = ValueNotifier<List<VideoEvent>>(stale);
        addTearDown(episodes.dispose);
        await tester.pumpWidget(
          buildSubject(
            onUnavailable: (_) {},
            episodesListenable: episodes,
            likesRepository: stubLikes(() => 0),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(counts(tester).likeCount, equals(0));

        episodes.value = [
          stale.first.copyWith(
            nostrLikeCount: 12,
            nostrCommentCount: 4,
            nostrRepostCount: 2,
          ),
          ...stale.skip(1),
        ];
        await tester.pump();
        await tester.pump();

        expect(counts(tester).likeCount, equals(12));
        expect(counts(tester).commentCount, equals(4));
        expect(counts(tester).repostCount, equals(2));
        await unmount(tester);
      });

      testWidgets('are fetched again once relays reconnect', (tester) async {
        installSeriesPlayerChannels(tester);
        var connectedRelays = 0;
        final statuses =
            StreamController<Map<String, RelayConnectionStatus>>.broadcast();
        addTearDown(statuses.close);
        final nostr = createMockNostrService();
        when(
          () => nostr.connectedRelayCount,
        ).thenAnswer((_) => connectedRelays);
        when(() => nostr.relayStatusStream).thenAnswer((_) => statuses.stream);
        await tester.pumpWidget(
          buildSubject(
            onUnavailable: (_) {},
            likesRepository: stubLikes(
              () => connectedRelays == 0 ? null : 6,
            ),
            nostrService: nostr,
          ),
        );
        await tester.pump();
        await tester.pump();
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
        await unmount(tester);
      });
    });

    testWidgets('shows the episode playing, never the one it jumped from', (
      tester,
    ) async {
      final events = _PlayerEvents();
      installSeriesPlayerChannels(tester, events: events);

      await tester.pumpWidget(
        buildSubject(startIndex: 1, onUnavailable: (_) {}),
      );
      await tester.pump();
      await tester.pump();
      expect(_overlayEpisode(tester), 'part-2');

      // Right after the jump the player can still report the end of the
      // episode before.
      events.playing(0, clipPositionMs: 6000);
      await tester.pump();
      await tester.pump();
      expect(_overlayEpisode(tester), 'part-2');

      events
        ..playing(1)
        ..playing(2);
      await tester.pump();
      await tester.pump();
      expect(_overlayEpisode(tester), 'part-3');

      await unmount(tester);
    });

    testWidgets('jumps to the episode picked under the player, past what it '
        'still reports of the one it left', (tester) async {
      final events = _PlayerEvents();
      final calls = installSeriesPlayerChannels(tester, events: events);
      late FullscreenFeedBottomBarState bar;

      await tester.pumpWidget(
        buildSubject(
          onUnavailable: (_) {},
          bottomBarBuilder: (context, player) {
            bar = player;
            return const SizedBox(height: 40);
          },
        ),
      );
      await tester.pump();
      await tester.pump();
      events.playing(0);
      await tester.pump();
      expect(_overlayEpisode(tester), 'part-1');

      bar.jumpTo(2);
      await tester.pump();
      expect(_jumps(calls), [
        {'index': 2},
      ]);
      expect(_overlayEpisode(tester), 'part-3');

      events.playing(0, clipPositionMs: 5900);
      await tester.pump();
      expect(_overlayEpisode(tester), 'part-3');

      events.playing(2);
      await tester.pump();
      events.playing(1);
      await tester.pump();
      expect(_overlayEpisode(tester), 'part-2');

      await unmount(tester);
    });

    group('moves between episodes', () {
      Future<List<MethodCall>> openAt(
        WidgetTester tester,
        int index, {
        List<VideoEvent>? episodes,
      }) async {
        final events = _PlayerEvents();
        final calls = installSeriesPlayerChannels(tester, events: events);
        await tester.pumpWidget(
          buildSubject(
            startIndex: index,
            episodes: episodes,
            onUnavailable: (_) {},
          ),
        );
        await tester.pump();
        await tester.pump();
        events.playing(index);
        await tester.pump();
        calls.clear();
        return calls;
      }

      Future<void> swipe(WidgetTester tester, double dy) async {
        await tester.fling(
          find.byType(PlayerGestureSurface),
          Offset(0, dy),
          1000,
        );
        await tester.pump();
      }

      testWidgets('to the next one on a swipe up', (tester) async {
        final calls = await openAt(tester, 0);
        await swipe(tester, -200);
        expect(_jumps(calls), [
          {'index': 1},
        ]);
        expect(_overlayEpisode(tester), 'part-2');
        await unmount(tester);
      });

      testWidgets('from the last one to the first on a swipe up', (
        tester,
      ) async {
        final calls = await openAt(tester, 2);
        await swipe(tester, -200);
        expect(_jumps(calls), [
          {'index': 0},
        ]);
        await unmount(tester);
      });

      testWidgets('to the one before on a swipe down, but not before the '
          'first', (tester) async {
        final calls = await openAt(tester, 1);
        await swipe(tester, 200);
        expect(_jumps(calls), [
          {'index': 0},
        ]);
        await swipe(tester, 200);
        expect(_jumps(calls), hasLength(1));
        await unmount(tester);
      });

      testWidgets('on a slow drag only once it covers enough of the player', (
        tester,
      ) async {
        final calls = await openAt(tester, 0);
        final surface = find.byType(PlayerGestureSurface);
        final height = tester.getSize(surface).height;
        await tester.timedDrag(
          surface,
          Offset(0, -height * 0.1),
          const Duration(seconds: 2),
        );
        await tester.pump();
        expect(_jumps(calls), isEmpty);

        await tester.timedDrag(
          surface,
          Offset(0, -height * 0.4),
          const Duration(seconds: 2),
        );
        await tester.pump();
        expect(_jumps(calls), [
          {'index': 1},
        ]);
        await unmount(tester);
      });

      testWidgets('with the arrow keys', (tester) async {
        final calls = await openAt(tester, 1);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pump();
        expect(_jumps(calls), [
          {'index': 2},
          {'index': 1},
        ]);
        await unmount(tester);
      });

      testWidgets('not at all with a single episode', (tester) async {
        final calls = await openAt(tester, 0, episodes: [_episodes.first]);
        await swipe(tester, -200);
        expect(_jumps(calls), isEmpty);
        await unmount(tester);
      });
    });

    testWidgets('starts at the first episode without jumping', (tester) async {
      final calls = installSeriesPlayerChannels(tester);

      await tester.pumpWidget(buildSubject(onUnavailable: (_) {}));
      await tester.pump();
      await tester.pump();

      expect(calls.map((call) => call.method), contains('setClips'));
      expect(calls.map((call) => call.method), isNot(contains('jumpToClip')));

      await unmount(tester);
    });

    testWidgets('follows the viewer muting while it plays', (tester) async {
      final calls = installSeriesPlayerChannels(tester);
      final volumeChanges = StreamController<VideoVolumeState>();
      addTearDown(volumeChanges.close);

      await tester.pumpWidget(
        buildSubject(
          onUnavailable: (_) {},
          volumeChanges: volumeChanges.stream,
        ),
      );
      await tester.pump();
      await tester.pump();
      volumeChanges.add(const VideoVolumeState(volume: 0));
      await tester.pump();

      expect(
        calls
            .where((call) => call.method == 'setVolume')
            .map((c) => c.arguments),
        [
          {'volume': 1.0},
          {'volume': 0.0},
        ],
      );

      await unmount(tester);
    });

    testWidgets('tells the host each episode it shows', (tester) async {
      final events = _PlayerEvents();
      installSeriesPlayerChannels(tester, events: events);
      final shown = <String>[];

      await tester.pumpWidget(
        buildSubject(
          onUnavailable: (_) {},
          onEpisodeShown: (episode) => shown.add(episode.id),
        ),
      );
      await tester.pump();
      await tester.pump();
      events.playing(2);
      await tester.pump();

      expect(shown, ['part-1', 'part-3']);

      await unmount(tester);
    });

    testWidgets('tells the episode strip how far into the episode it is', (
      tester,
    ) async {
      final events = _PlayerEvents();
      installSeriesPlayerChannels(tester, events: events);
      final progress = ValueNotifier<PlaybackProgress?>(null);
      addTearDown(progress.dispose);

      await tester.pumpWidget(
        buildSubject(onUnavailable: (_) {}, progress: progress),
      );
      await tester.pump();
      await tester.pump();
      events.playing(1, clipPositionMs: 3000);
      await tester.pump();

      expect(progress.value, (videoId: 'part-2', fraction: 0.5));

      await unmount(tester);
    });

    testWidgets('plays muted when the viewer muted videos', (tester) async {
      final calls = installSeriesPlayerChannels(tester);

      await tester.pumpWidget(
        buildSubject(
          onUnavailable: (_) {},
          volumeState: const VideoVolumeState(volume: 0),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(
        calls
            .where((call) => call.method == 'setVolume')
            .map((c) => c.arguments),
        [
          {'volume': 0.0},
        ],
      );

      await unmount(tester);
    });

    testWidgets('says so when the player cannot start', (tester) async {
      installSeriesPlayerChannels(tester, failCreate: true);
      final unavailable = <int>[];

      await tester.pumpWidget(
        buildSubject(startIndex: 2, onUnavailable: unavailable.add),
      );
      await tester.pump();
      await tester.pump();

      expect(unavailable, [2]);

      await unmount(tester);
    });

    testWidgets('times the subtitles of the episode playing by where it is in '
        'that episode', (tester) async {
      final events = _PlayerEvents();
      installSeriesPlayerChannels(tester, events: events);
      final subtitled = [
        for (var part = 1; part <= 3; part++) _episode(part, sha256: 'a' * 64),
      ];

      await tester.pumpWidget(
        buildSubject(episodes: subtitled, onUnavailable: (_) {}),
      );
      await tester.pump();
      await tester.pump();

      final pill = tester.widget<SubtitleCueStreamPill>(
        find.byType(SubtitleCueStreamPill),
      );
      expect(pill.video.id, 'part-1');
      final positions = <Duration>[];
      final subscription = pill.positionStream.listen(positions.add);
      addTearDown(subscription.cancel);

      events
        ..playing(0, clipPositionMs: 1500)
        ..playing(1, clipPositionMs: 200);
      await tester.pump();
      await tester.pump();

      expect(positions, [const Duration(milliseconds: 1500)]);
      expect(
        tester
            .widget<SubtitleCueStreamPill>(find.byType(SubtitleCueStreamPill))
            .video
            .id,
        'part-2',
      );

      await unmount(tester);
    });

    testWidgets('counts one view of each episode however often the series '
        'starts over', (tester) async {
      final events = _PlayerEvents();
      installSeriesPlayerChannels(tester, events: events);
      final analytics = _RecordingAnalyticsService();

      await tester.pumpWidget(
        buildSubject(onUnavailable: (_) {}, analyticsService: analytics),
      );
      await tester.pump();
      await tester.pump();

      for (var pass = 0; pass < 3; pass++) {
        for (var index = 0; index < _episodes.length; index++) {
          events
            ..playing(index)
            ..playing(index, clipPositionMs: 5500);
          await tester.pump();
          await tester.pump();
        }
      }

      expect(analytics.viewStarts, ['part-1', 'part-2', 'part-3']);
      await unmount(tester);
    });

    testWidgets('offers the playback and owner menu of any other video', (
      tester,
    ) async {
      final events = _PlayerEvents();
      installSeriesPlayerChannels(tester, events: events);

      await tester.pumpWidget(buildSubject(onUnavailable: (_) {}));
      await tester.pump();
      await tester.pump();
      events.playing(1, clipPositionMs: 200);
      await tester.pump();
      await tester.pump();

      expect(
        tester
            .widget<FeedSettingsMenu>(find.byType(FeedSettingsMenu))
            .video
            ?.id,
        'part-2',
      );
      await unmount(tester);
    });

    testWidgets('waits on the episode playing while its menu is open', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final events = _PlayerEvents();
      installSeriesPlayerChannels(tester, events: events);
      bool? playing() => tester
          .element(find.byType(FeedSettingsMenu))
          .read<SeriesContinuousPlaybackCubit>()
          .state
          .playing;

      await tester.pumpWidget(buildSubject(onUnavailable: (_) {}));
      await tester.pump();
      await tester.pump();
      events.playing(0, clipPositionMs: 200);
      await tester.pump();
      await tester.pump();
      expect(playing(), isTrue);

      // Edit and delete act on the episode the menu shows, so the next one
      // must not start under it.
      await tester.tap(find.bySemanticsLabel(l10n.videoSettingsMenuOpen));
      await tester.pump();
      await tester.pump();
      expect(playing(), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(_overlayEpisode(tester), 'part-1');

      // The popover's backdrop covers the button that opened it.
      await tester.tapAt(const Offset(10, 300));
      await tester.pump();
      await tester.pump();
      expect(playing(), isTrue);
      await unmount(tester);
    });

    testWidgets('leaves the home indicator to the bar under the player', (
      tester,
    ) async {
      installSeriesPlayerChannels(tester);
      tester.view.padding = const FakeViewPadding(bottom: 102);
      addTearDown(tester.view.resetPadding);

      await tester.pumpWidget(
        buildSubject(
          onUnavailable: (_) {},
          bottomBarBuilder: (context, player) => const SizedBox(height: 40),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(
        MediaQuery.paddingOf(
          tester.element(find.byType(VideoOverlayActions)),
        ).bottom,
        0,
      );
      await unmount(tester);
    });

    group('when the episodes change', () {
      testWidgets('keeps showing the episode playing when earlier ones '
          'arrive', (tester) async {
        final calls = installSeriesPlayerChannels(tester);

        await tester.pumpWidget(
          buildSubject(
            episodes: _episodes.sublist(1),
            startIndex: 1,
            onUnavailable: (_) {},
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(_overlayEpisode(tester), 'part-3');

        await tester.pumpWidget(
          buildSubject(startIndex: 1, onUnavailable: (_) {}),
        );
        expect(_overlayEpisode(tester), 'part-3');
        await tester.pump();
        await tester.pump();

        expect(_overlayEpisode(tester), 'part-3');
        expect(_loadedClipCounts(calls), [2, 3]);
        expect(_jumps(calls), [
          {'index': 1},
          {'index': 2},
        ]);

        await unmount(tester);
      });

      testWidgets('replaces the poster when its episode leaves before the '
          'first frame', (tester) async {
        installSeriesPlayerChannels(tester);
        final first = _episodes.first.copyWith(
          thumbnailUrl: 'https://example.com/first-poster.jpg',
        );
        final next = _episodes[1].copyWith(
          thumbnailUrl: 'https://example.com/next-poster.jpg',
        );

        Finder posterFor(VideoEvent video) => find.byWidgetPredicate(
          (widget) =>
              widget is VineCachedImage &&
              widget.imageUrl == video.thumbnailUrl,
        );
        await tester.pumpWidget(
          buildSubject(episodes: [first, next], onUnavailable: (_) {}),
        );
        await tester.pump();
        expect(posterFor(first), findsOneWidget);

        await tester.pumpWidget(
          buildSubject(episodes: [next], onUnavailable: (_) {}),
        );
        await tester.pump();
        expect(posterFor(first), findsNothing);
        expect(posterFor(next), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('moves to a neighbour when the episode playing leaves', (
        tester,
      ) async {
        final calls = installSeriesPlayerChannels(tester);

        await tester.pumpWidget(
          buildSubject(startIndex: 2, onUnavailable: (_) {}),
        );
        await tester.pump();
        await tester.pump();
        expect(_overlayEpisode(tester), 'part-3');

        await tester.pumpWidget(
          buildSubject(
            episodes: _episodes.sublist(0, 2),
            startIndex: 2,
            onUnavailable: (_) {},
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(_overlayEpisode(tester), 'part-2');
        expect(_loadedClipCounts(calls), [3, 2]);
        expect(_jumps(calls).last, {'index': 1});

        await unmount(tester);
      });

      testWidgets('loads again with episodes that arrive during the first '
          'load', (tester) async {
        final firstLoad = Completer<void>();
        var loads = 0;
        final calls = installSeriesPlayerChannels(
          tester,
          answer: (call) async {
            if (call.method == 'setClips' && loads++ == 0) {
              await firstLoad.future;
            }
            return null;
          },
        );

        await tester.pumpWidget(
          buildSubject(episodes: [_episodes[1]], onUnavailable: (_) {}),
        );
        await tester.pump();
        expect(_loadedClipCounts(calls), [1]);

        await tester.pumpWidget(buildSubject(onUnavailable: (_) {}));
        expect(_overlayEpisode(tester), 'part-2');

        firstLoad.complete();
        await tester.pump();
        await tester.pump();
        await tester.pump();

        expect(_loadedClipCounts(calls), [1, 3]);
        expect(_jumps(calls), [
          {'index': 1},
        ]);
        expect(_overlayEpisode(tester), 'part-2');

        await unmount(tester);
      });

      testWidgets('says so with the episode playing when loading them '
          'again fails', (tester) async {
        final events = _PlayerEvents();
        var loads = 0;
        installSeriesPlayerChannels(
          tester,
          events: events,
          answer: (call) async {
            if (call.method == 'setClips' && loads++ > 0) {
              throw PlatformException(code: 'LOAD_FAILED');
            }
            return null;
          },
        );
        final unavailable = <int>[];

        await tester.pumpWidget(buildSubject(onUnavailable: unavailable.add));
        await tester.pump();
        await tester.pump();
        events.playing(1);
        await tester.pump();
        await tester.pump();
        expect(_overlayEpisode(tester), 'part-2');

        await tester.pumpWidget(
          buildSubject(
            episodes: [..._episodes, _episode(4)],
            onUnavailable: unavailable.add,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(unavailable, [1]);

        await unmount(tester);
      });
    });

    group('when playing them as one video fails', () {
      testWidgets('plays them one at a time from the one playing when the '
          'player fails while it plays', (tester) async {
        final events = _PlayerEvents();
        installSeriesPlayerChannels(tester, events: events);
        final unavailable = <int>[];

        await tester.pumpWidget(buildSubject(onUnavailable: unavailable.add));
        await tester.pump();
        await tester.pump();
        events.playing(1);
        await tester.pump();
        expect(unavailable, isEmpty);

        events.failed(1);
        await tester.pump();
        await tester.pump();

        expect(unavailable, [1]);

        await unmount(tester);
      });

      testWidgets('plays them one at a time when they take too long to '
          'load', (tester) async {
        final stalled = Completer<Object?>();
        final calls = installSeriesPlayerChannels(
          tester,
          answer: (call) =>
              call.method == 'setClips' ? stalled.future : Future.value(),
        );
        final unavailable = <int>[];

        await tester.pumpWidget(
          buildSubject(startIndex: 1, onUnavailable: unavailable.add),
        );
        await tester.pump();
        expect(calls.map((call) => call.method), contains('setClips'));
        await tester.pump(
          SeriesContinuousPlaybackCubit.loadTimeout -
              const Duration(seconds: 1),
        );
        expect(unavailable, isEmpty);

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();

        expect(unavailable, [1]);

        await unmount(tester);
      });
    });
  });
}
