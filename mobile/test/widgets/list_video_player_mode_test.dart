import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/widgets/list_video_player_mode.dart';
import 'package:openvine/widgets/series/series_continuous_player.dart';
import 'package:openvine/widgets/series/series_episode_strip.dart';
import 'package:openvine/widgets/video_feed_item/feed_videos.dart';

import '../helpers/divine_video_player_channel.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';
import '../test_data/video_test_data.dart';

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

/// Answers the native player's channels; with [failCreate] no player can be
/// created.
void _answerNativePlayers(WidgetTester tester, {bool failCreate = false}) {
  final messenger = tester.binding.defaultBinaryMessenger;
  const global = MethodChannel('divine_video_player');
  messenger.setMockMethodCallHandler(global, (call) async {
    if (call.method != 'create') return null;
    if (failCreate) throw PlatformException(code: 'UNAVAILABLE');
    final id = (call.arguments as Map<Object?, Object?>)['id']! as int;
    installMockDivineVideoPlayer(playerId: id);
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

        late MockVideoEventService videoEventService;

        setUp(() {
          videoEventService = MockVideoEventService();
          when(() => videoEventService.shouldHideVideo(any()))
              .thenReturn(false);
        });

        Widget buildSubject({
          CuratedList? series,
          List<VideoEvent>? videos,
          bool Function(VideoEvent video)? isThumbnailWarned,
          bool followListUpdates = false,
          bool continuousPlaybackEnabled = true,
        }) {
          final volume = _MockVideoVolumeCubit();
          when(() => volume.state).thenReturn(const VideoVolumeState());
          return BlocProvider<VideoVolumeCubit>.value(
            value: volume,
            child: testMaterialApp(
              mockVideoEventService: videoEventService,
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
              ),
            ),
          );
        }

        Future<void> unmount(WidgetTester tester) async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }

        group('of a series', () {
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
                    mockVideoEventService: videoEventService,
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
