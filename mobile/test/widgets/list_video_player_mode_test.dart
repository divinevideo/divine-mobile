import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/fullscreen_feed/fullscreen_feed_bloc.dart';
import 'package:openvine/blocs/series_continuous_playback/series_continuous_playback_cubit.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/feed_unavailability_gate.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/widgets/list_video_player_mode.dart';
import 'package:openvine/widgets/series/series_continuous_player.dart';
import 'package:openvine/widgets/series/series_episode_strip.dart';
import 'package:openvine/widgets/video_feed_item/feed_videos.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/divine_video_player_channel.dart';
import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';
import '../test_data/video_test_data.dart';

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

class _MockBrokenVideoTracker extends Mock implements BrokenVideoTracker {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _RemovingVideoEventService extends MockVideoEventService {
  _RemovingVideoEventService(this.removedVideoIds);

  @override
  final Stream<String> removedVideoIds;
}

/// Answers the native player's channels; with [failCreate] no player can be
/// created.
void _answerNativePlayers(
  WidgetTester tester, {
  bool failCreate = false,
  MockStreamHandler? streamHandler,
}) {
  final messenger = tester.binding.defaultBinaryMessenger;
  const global = MethodChannel('divine_video_player');
  messenger.setMockMethodCallHandler(global, (call) async {
    if (call.method != 'create') return null;
    if (failCreate) throw PlatformException(code: 'UNAVAILABLE');
    final id = (call.arguments as Map<Object?, Object?>)['id']! as int;
    installMockDivineVideoPlayer(playerId: id, streamHandler: streamHandler);
    return {'textureId': 7};
  });
  addTearDown(() => messenger.setMockMethodCallHandler(global, null));
}

void main() {
  group(ListVideoPlayerMode, () {
    group('renders', () {
      testWidgets('the unavailable message for an empty list', (tester) async {
        await tester.pumpWidget(
          testMaterialApp(
            home: ListVideoPlayerMode(
              videos: const [],
              activeIndex: 0,
              listName: 'Crew',
              onExit: () {},
              unavailableMessage: 'Nothing to play',
            ),
          ),
        );

        expect(find.text('Nothing to play'), findsOneWidget);
        expect(find.byType(PopScope), findsNothing);
      });

      testWidgets('the unavailable message when the index is past the end', (
        tester,
      ) async {
        // The list shrank under the index the grid handed over.
        await tester.pumpWidget(
          testMaterialApp(
            home: ListVideoPlayerMode(
              videos: [createTestVideoEvent()],
              activeIndex: 1,
              listName: 'Crew',
              onExit: () {},
              unavailableMessage: 'Nothing to play',
            ),
          ),
        );

        expect(find.text('Nothing to play'), findsOneWidget);
        expect(find.byType(PopScope), findsNothing);
      });

      group('the episode strip', () {
        final author = testPubkeyFromSeed(4);
        final episode = createTestVideoEvent(
          id: 'part-1-event',
          pubkey: author,
          rawTags: const {'d': 'part-1'},
          dimensions: '720x1280',
        );
        final series = CuratedList(
          id: 'road-trip',
          name: 'Road trip',
          pubkey: author,
          videoEventIds: ['34236:$author:part-1'],
          createdAt: DateTime.utc(2026, 11, 30),
          updatedAt: DateTime.utc(2026, 11, 30),
          preservedTags: const [
            ['series', 'true'],
          ],
        );

        late _MockVideosRepository videosRepository;

        setUp(() {
          videosRepository = _MockVideosRepository();
          stubVideoVisibility(videosRepository);
        });

        Widget buildSubject({
          CuratedList? series,
          List<VideoEvent>? videos,
          bool Function(VideoEvent video)? isThumbnailWarned,
          bool followListUpdates = false,
          bool continuousPlaybackEnabled = true,
          Duration? Function(VideoEvent)? communityWarningValidity,
          FeedUnavailabilityGate? unavailabilityGate,
          VideoEventService? videoEventService,
          ValueChanged<VideoEvent>? onVideoShown,
        }) {
          final volume = _MockVideoVolumeCubit();
          when(() => volume.state).thenReturn(const VideoVolumeState());
          return BlocProvider<VideoVolumeCubit>.value(
            value: volume,
            child: testMaterialApp(
              mockVideoEventService: videoEventService,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(videosRepository),
                if (unavailabilityGate != null)
                  feedUnavailabilityGateProvider.overrideWithValue(
                    unavailabilityGate,
                  ),
              ],
              home: ListVideoPlayerMode(
                videos: videos ?? [episode],
                activeIndex: 0,
                listName: 'Road trip',
                onExit: () {},
                unavailableMessage: 'Nothing to play',
                series: series,
                lastSeenAt: (_) => null,
                isThumbnailWarned: isThumbnailWarned,
                followListUpdates: followListUpdates,
                continuousPlaybackEnabled: continuousPlaybackEnabled,
                communityWarningValidity: communityWarningValidity,
                onVideoShown: onVideoShown,
              ),
            ),
          );
        }

        Future<void> unmount(WidgetTester tester) async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }

        group('onVideoShown', () {
          final nextEpisode = createTestVideoEvent(
            id: 'part-2-event',
            pubkey: author,
            rawTags: const {'d': 'part-2'},
            dimensions: '720x1280',
          );

          testWidgets('reports each video swiped to, not the one opened', (
            tester,
          ) async {
            _answerNativePlayers(tester);
            final shown = <VideoEvent>[];
            await tester.pumpWidget(
              buildSubject(
                videos: [episode, nextEpisode],
                onVideoShown: shown.add,
              ),
            );
            await tester.pump();
            await tester.pump();
            expect(shown, isEmpty);

            await tester.fling(
              find.byType(InfiniteVideoFeed),
              const Offset(0, -400),
              2000,
            );
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));

            expect(shown, [nextEpisode]);

            // Back to the video opened: it is the last one watched now.
            await tester.fling(
              find.byType(InfiniteVideoFeed),
              const Offset(0, 400),
              2000,
            );
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));

            expect(shown, [nextEpisode, episode]);
            await unmount(tester);
          });

          testWidgets('reports the episode a series moves on to', (
            tester,
          ) async {
            _answerNativePlayers(tester);
            final shown = <VideoEvent>[];
            await tester.pumpWidget(
              buildSubject(
                series: series,
                videos: [episode, nextEpisode],
                onVideoShown: shown.add,
              ),
            );
            await tester.pump();
            await tester.pump();
            final onEpisodeShown = tester
                .widget<SeriesContinuousPlayer>(
                  find.byType(SeriesContinuousPlayer),
                )
                .onEpisodeShown!;

            onEpisodeShown(episode);
            expect(shown, isEmpty);
            onEpisodeShown(nextEpisode);
            expect(shown, [nextEpisode]);
            await unmount(tester);
          });
        });

        group('of a series', () {
          FeedUnavailabilityGate gateWithMarks(Stream<String> marks) {
            final tracker = _MockBrokenVideoTracker();
            when(() => tracker.markedVideoIds).thenAnswer((_) => marks);
            when(() => tracker.brokenVideoIds).thenReturn([]);
            when(() => tracker.isVideoBroken(any())).thenReturn(false);
            final gate = FeedUnavailabilityGate()..attachTracker(tracker);
            addTearDown(gate.dispose);
            return gate;
          }

          testWidgets('plays the episodes in one player above its strip', (
            tester,
          ) async {
            _answerNativePlayers(tester);

            await tester.pumpWidget(buildSubject(series: series));
            await tester.pump();
            await tester.pump();

            expect(find.byType(SeriesContinuousPlayer), findsOneWidget);
            expect(find.byType(PooledFullscreenVideoFeedScreen), findsNothing);
            expect(find.byType(SeriesEpisodeStrip), findsOneWidget);
            await unmount(tester);
          });

          testWidgets('plays one episode at a time while one-video playback '
              'is off', (tester) async {
            _answerNativePlayers(tester);

            await tester.pumpWidget(
              buildSubject(series: series, continuousPlaybackEnabled: false),
            );
            await tester.pump();

            expect(find.byType(SeriesContinuousPlayer), findsNothing);
            expect(
              tester
                  .widget<PooledFullscreenVideoFeedScreen>(
                    find.byType(PooledFullscreenVideoFeedScreen),
                  )
                  .autoAdvance,
              isTrue,
            );
            await unmount(tester);
          });

          testWidgets(
            'finishing warning checks keeps the episode and Auto choice',
            (tester) async {
              _answerNativePlayers(tester);
              final episodes = [
                episode,
                createTestVideoEvent(
                  id: 'part-2-event',
                  pubkey: author,
                  rawTags: const {'d': 'part-2'},
                  dimensions: '720x1280',
                ),
              ];
              final checked = ValueNotifier(false);
              addTearDown(checked.dispose);
              // A bell update rebuilds just the list body. Keep the session
              // providers and the viewer's identity mounted throughout.
              final volume = _MockVideoVolumeCubit();
              when(() => volume.state).thenReturn(const VideoVolumeState());
              await tester.pumpWidget(
                BlocProvider<VideoVolumeCubit>.value(
                  value: volume,
                  child: testMaterialApp(
                    additionalOverrides: [
                      videosRepositoryProvider.overrideWithValue(
                        videosRepository,
                      ),
                    ],
                    home: ValueListenableBuilder<bool>(
                      valueListenable: checked,
                      builder: (_, ready, _) => ListVideoPlayerMode(
                        videos: episodes,
                        activeIndex: 0,
                        listName: 'Road trip',
                        onExit: () {},
                        unavailableMessage: 'Nothing to play',
                        series: series,
                        lastSeenAt: (_) => null,
                        followListUpdates: true,
                        continuousPlaybackEnabled: ready,
                      ),
                    ),
                  ),
                ),
              );
              await tester.pump();
              await tester.pump();
              SeriesEpisodeStrip strip() => tester.widget<SeriesEpisodeStrip>(
                find.byType(SeriesEpisodeStrip),
              );
              strip().player.jumpTo(1);
              await tester.pump();
              await tester.pump(const Duration(seconds: 1));
              await tester.pump();
              expect(strip().player.currentIndex, 1);
              final feed = find.byType(FeedVideos);
              final auto = tester.element(feed).read<FeedAutoAdvanceCubit>();
              expect(auto.state.enabled, isTrue);
              auto.toggle();

              checked.value = true;
              await tester.pump();
              await tester.pump();
              expect(find.byType(SeriesContinuousPlayer), findsNothing);
              expect(strip().player.currentIndex, 1);
              expect(
                tester.element(feed).read<FeedAutoAdvanceCubit>(),
                same(auto),
              );
              expect(auto.state.enabled, isFalse);
              await unmount(tester);
            },
          );

          testWidgets('drops removed and newly unavailable episodes even '
              'when the list source stays the same', (tester) async {
            _answerNativePlayers(tester);
            final removed = StreamController<String>.broadcast();
            addTearDown(removed.close);
            final marked = StreamController<String>.broadcast();
            addTearDown(marked.close);
            final nextEpisode = createTestVideoEvent(
              id: 'part-2-event',
              pubkey: author,
              rawTags: {'d': 'part-2'},
              dimensions: '720x1280',
            );
            await tester.pumpWidget(
              buildSubject(
                series: series,
                videos: [episode, nextEpisode],
                followListUpdates: true,
                unavailabilityGate: gateWithMarks(marked.stream),
                videoEventService: _RemovingVideoEventService(removed.stream),
              ),
            );
            await tester.pump();
            await tester.pump();

            removed.add(episode.id);
            await tester.pump();
            await tester.pump();
            final remaining = tester.widget<SeriesContinuousPlayer>(
              find.byType(SeriesContinuousPlayer),
            );
            expect(remaining.episodes, [nextEpisode]);

            marked.add(nextEpisode.id);
            await tester.pump();
            await tester.pump();
            expect(find.byType(SeriesContinuousPlayer), findsNothing);
            expect(find.text('Nothing to play'), findsOneWidget);
            await unmount(tester);
          });

          testWidgets('drops a newly unavailable episode from a series '
              'that opened in the feed', (tester) async {
            _answerNativePlayers(tester);
            final marked = StreamController<String>.broadcast();
            addTearDown(marked.close);
            final episodes = [
              episode,
              for (var part = 2; part <= 3; part++)
                createTestVideoEvent(
                  id: 'part-$part-event',
                  pubkey: author,
                  rawTags: {'d': 'part-$part'},
                  dimensions: '720x1280',
                ),
            ];

            await tester.pumpWidget(
              buildSubject(
                series: series,
                videos: episodes,
                followListUpdates: true,
                continuousPlaybackEnabled: false,
                unavailabilityGate: gateWithMarks(marked.stream),
              ),
            );
            await tester.pump();
            await tester.pump();
            final feed = tester
                .element(find.byType(FullscreenFeedContent))
                .read<FullscreenFeedBloc>();
            expect(feed.state.videos, episodes);

            marked.add(episodes[1].id);
            await tester.pump();
            await tester.pump();
            expect(feed.state.videos, [episodes[0], episodes[2]]);
            expect(feed.state.currentVideo, episodes[0]);
            await unmount(tester);
          });

          testWidgets('hands off the current episode when its community '
              'warning check expires without a source update', (tester) async {
            _answerNativePlayers(tester);
            final clock = tester.binding.clock;
            final expires = clock.now().add(const Duration(seconds: 5));
            final nextEpisode = createTestVideoEvent(
              id: 'part-2-event',
              pubkey: author,
              rawTags: {'d': 'part-2'},
              dimensions: '720x1280',
            );
            await tester.pumpWidget(
              buildSubject(
                series: series,
                videos: [episode, nextEpisode],
                followListUpdates: true,
                communityWarningValidity: (video) {
                  if (video == episode) return const Duration(minutes: 1);
                  final remaining = expires.difference(clock.now());
                  return remaining > Duration.zero ? remaining : null;
                },
              ),
            );
            await tester.pump();
            await tester.pump();
            final continuous = tester.widget<SeriesContinuousPlayer>(
              find.byType(SeriesContinuousPlayer),
            );
            continuous.onEpisodeShown!(nextEpisode);

            await tester.pump(const Duration(seconds: 4));
            expect(find.byType(SeriesContinuousPlayer), findsOneWidget);
            await tester.pump(const Duration(seconds: 1));
            expect(find.byType(SeriesContinuousPlayer), findsNothing);
            final fallback = tester.widget<PooledFullscreenVideoFeedScreen>(
              find.byType(PooledFullscreenVideoFeedScreen),
            );
            expect(fallback.initialVideoId, nextEpisode.id);
            expect(fallback.autoAdvance, isTrue);
            await unmount(tester);
          });

          testWidgets('keeps a manual pause and Auto when handing off to '
              'the feed', (tester) async {
            late MockStreamHandlerEventSink continuousEvents;
            _answerNativePlayers(
              tester,
              streamHandler: MockStreamHandler.inline(
                onListen: (_, events) {
                  continuousEvents = events;
                },
              ),
            );
            final episodes = [
              episode,
              createTestVideoEvent(
                id: 'part-2-event',
                pubkey: author,
                rawTags: {'d': 'part-2'},
                dimensions: '720x1280',
              ),
            ];
            await tester.pumpWidget(
              buildSubject(
                series: series,
                videos: episodes,
                followListUpdates: true,
              ),
            );
            await tester.pump();
            await tester.pump();

            continuousEvents.success({
              'status': 'playing',
              'currentClipIndex': 0,
              'clipCount': 2,
              'positionMs': 1000,
              'durationMs': 12000,
              'clipPositionMs': 1000,
              'clipDurationMs': 6000,
            });
            await tester.pump();
            final playback = tester
                .element(find.byType(SeriesEpisodeStrip))
                .read<SeriesContinuousPlaybackCubit>();
            playback.togglePlayback();
            expect(playback.state.pausedByViewer, isTrue);
            await tester.pump();

            await tester.pumpWidget(
              buildSubject(
                series: series,
                videos: episodes,
                followListUpdates: true,
                continuousPlaybackEnabled: false,
              ),
            );
            await tester.pump();
            await tester.pump();

            final playingFeed = tester.widget<InfiniteVideoFeed>(
              find.byType(InfiniteVideoFeed),
            );
            expect(playingFeed.canAutoPlay!(episode), isFalse);
            final cubit = tester
                .element(find.byType(InfiniteVideoFeed))
                .read<FeedAutoAdvanceCubit>();
            expect(cubit.state.enabled, isTrue);
            await unmount(tester);
          });

          testWidgets('plays one episode at a time when one is warned', (
            tester,
          ) async {
            _answerNativePlayers(tester);

            await tester.pumpWidget(
              buildSubject(series: series, isThumbnailWarned: (_) => true),
            );
            await tester.pump();

            expect(find.byType(SeriesContinuousPlayer), findsNothing);
            expect(
              tester
                  .widget<PooledFullscreenVideoFeedScreen>(
                    find.byType(PooledFullscreenVideoFeedScreen),
                  )
                  .autoAdvance,
              isTrue,
            );
            await unmount(tester);
          });

          testWidgets('plays one episode at a time when one video cannot', (
            tester,
          ) async {
            _answerNativePlayers(tester, failCreate: true);

            await tester.pumpWidget(buildSubject(series: series));
            await tester.pump();
            await tester.pump();
            await tester.pump();

            expect(find.byType(SeriesContinuousPlayer), findsNothing);
            expect(
              tester
                  .widget<PooledFullscreenVideoFeedScreen>(
                    find.byType(PooledFullscreenVideoFeedScreen),
                  )
                  .autoAdvance,
              isTrue,
            );
            expect(find.byType(SeriesEpisodeStrip), findsOneWidget);
            await unmount(tester);
          });

          testWidgets('plays one episode at a time from the one playing when '
              'it stops working', (tester) async {
            _answerNativePlayers(tester);
            final episodes = [
              episode,
              for (var part = 2; part <= 3; part++)
                createTestVideoEvent(
                  id: 'part-$part-event',
                  pubkey: author,
                  rawTags: {'d': 'part-$part'},
                  dimensions: '720x1280',
                ),
            ];

            // Lists follow their updates in the app.
            await tester.pumpWidget(
              buildSubject(
                series: series,
                videos: episodes,
                followListUpdates: true,
              ),
            );
            await tester.pump();
            await tester.pump();
            tester
                .widget<SeriesContinuousPlayer>(
                  find.byType(SeriesContinuousPlayer),
                )
                .onUnavailable(2);
            await tester.pump();

            expect(find.byType(SeriesContinuousPlayer), findsNothing);
            final pageByPage = tester.widget<PooledFullscreenVideoFeedScreen>(
              find.byType(PooledFullscreenVideoFeedScreen),
            );
            expect(pageByPage.initialIndex, 2);
            expect(pageByPage.initialVideoId, 'part-3-event');
            await unmount(tester);
          });

          testWidgets('plays one episode at a time from the one playing when '
              'an episode comes to need a warning', (tester) async {
            _answerNativePlayers(tester);
            final episodes = [
              episode,
              for (var part = 2; part <= 3; part++)
                createTestVideoEvent(
                  id: 'part-$part-event',
                  pubkey: author,
                  rawTags: {'d': 'part-$part'},
                  dimensions: '720x1280',
                ),
            ];

            // Lists follow their updates in the app.
            await tester.pumpWidget(
              buildSubject(
                series: series,
                videos: episodes,
                followListUpdates: true,
              ),
            );
            await tester.pump();
            await tester.pump();
            tester
                .widget<SeriesContinuousPlayer>(
                  find.byType(SeriesContinuousPlayer),
                )
                .onEpisodeShown!(episodes[2]);
            // A community label lands on the first episode while the third
            // plays.
            await tester.pumpWidget(
              buildSubject(
                series: series,
                videos: episodes,
                isThumbnailWarned: (video) => video.id == episode.id,
                followListUpdates: true,
              ),
            );
            await tester.pump();

            expect(find.byType(SeriesContinuousPlayer), findsNothing);
            final pageByPage = tester.widget<PooledFullscreenVideoFeedScreen>(
              find.byType(PooledFullscreenVideoFeedScreen),
            );
            expect(pageByPage.initialIndex, 2);
            expect(pageByPage.initialVideoId, 'part-3-event');
            await unmount(tester);
          });
        });

        testWidgets(
          'plays a series one episode at a time, replacing in place on '
          'advance, when continuous playback is off',
          (tester) async {
            await tester.pumpWidget(
              buildSubject(series: series, continuousPlaybackEnabled: false),
            );
            await tester.pump();

            expect(find.byType(SeriesContinuousPlayer), findsNothing);
            final feed = tester.widget<PooledFullscreenVideoFeedScreen>(
              find.byType(PooledFullscreenVideoFeedScreen),
            );
            expect(feed.replaceInPlaceOnAdvance, isTrue);
            expect(feed.autoAdvance, isTrue);
            await unmount(tester);
          },
        );
        setUpAll(() => registerFallbackValue(episode));

        testWidgets('under the player of a series', (tester) async {
          await tester.pumpWidget(buildSubject(series: series));
          await tester.pump();

          expect(find.byType(SeriesEpisodeStrip), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });

        testWidgets('not under the player of another list', (tester) async {
          await tester.pumpWidget(buildSubject());
          await tester.pump();

          final feed = tester.widget<PooledFullscreenVideoFeedScreen>(
            find.byType(PooledFullscreenVideoFeedScreen),
          );
          expect(feed.replaceInPlaceOnAdvance, isFalse);
          expect(feed.autoAdvance, isFalse);
          expect(find.byType(SeriesEpisodeStrip), findsNothing);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });
      });
    });
  });
}
