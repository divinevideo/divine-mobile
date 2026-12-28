// ABOUTME: Widget tests for SeriesEpisodesSheet: its summary, one row per
// ABOUTME: episode with its state, and playing an episode or the series page.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/services/community_content_label_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/widgets/series/series_episodes_sheet.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

final String _author = testPubkeyFromSeed(1);

class _FakeCommunityContentLabelService extends CommunityContentLabelService {
  _FakeCommunityContentLabelService(ContentFilterService contentFilterService)
    : super(repository: null, contentFilterService: contentFilterService);

  final Map<String, Set<String>> _warned = {};

  void addWarning(String videoId, String label) {
    _warned.putIfAbsent(videoId, () => <String>{}).add(label);
    notifyListeners();
  }

  @override
  ({bool complete, String rawLabelsKey}) cacheStateFor(VideoEvent video) {
    final labels = _warned[video.id];
    final key = labels == null || labels.isEmpty
        ? ''
        : (labels.toList()..sort()).join('\x00');
    return (complete: hasCompleteResultFor(video), rawLabelsKey: key);
  }

  @override
  Set<String> warnLabelsFor(VideoEvent video) => _warned[video.id] ?? const {};
}

VideoEvent _episode(
  int number, {
  int? loops,
  String? title,
  String? thumbnailUrl,
  List<String> warnLabels = const [],
  List<String> contentWarningLabels = const [],
}) => VideoEvent(
  id: 'ep-$number-event',
  pubkey: _author,
  createdAt:
      DateTime(DateTime.now().year, 11, number, 12).millisecondsSinceEpoch ~/
      1000,
  content: '',
  title: title ?? 'Episode title $number',
  timestamp: DateTime.utc(2026, 11, 26),
  videoUrl: 'https://example.com/ep-$number.mp4',
  thumbnailUrl: thumbnailUrl,
  rawTags: {'d': 'ep-$number'},
  originalLoops: loops,
  warnLabels: warnLabels,
  contentWarningLabels: contentWarningLabels,
);

CuratedList _series(int episodes) => CuratedList(
  id: 'road-trip',
  name: 'Road trip',
  pubkey: _author,
  videoEventIds: [
    for (var number = 1; number <= episodes; number++)
      '34236:$_author:ep-$number',
  ],
  createdAt: DateTime.utc(2026, 11, 30),
  updatedAt: DateTime.utc(2026, 11, 30),
  preservedTags: const [
    ['series', 'true'],
  ],
);

void main() {
  group(SeriesEpisodesSheet, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late List<int> jumps;
    late int seriesOpenings;

    setUp(() {
      jumps = [];
      seriesOpenings = 0;
    });

    /// Opens the sheet for a series of [episodes] where the first is watched
    /// and the one at [currentIndex] plays. The first was watched at
    /// [lastWatched], which is after every episode came out when left out.
    Future<void> openSheet(
      WidgetTester tester, {
      int episodes = 3,
      int currentIndex = 1,
      List<VideoEvent>? videos,
      ThemeData? theme,
      DateTime? lastWatched,
    }) async {
      final series = _series(episodes);
      final cubit = SeriesEpisodeStripCubit(
        lastSeenAt: (videoId) => videoId == 'ep-1-event'
            // After the episodes, which come out in November of this year.
            ? lastWatched ?? DateTime(DateTime.now().year, 12)
            : null,
      );
      addTearDown(cubit.close);
      cubit.playerChanged(
        series: series,
        videos: videos ?? [for (var n = 1; n <= episodes; n++) _episode(n)],
        currentIndex: currentIndex,
      );
      await tester.pumpWidget(
        testMaterialApp(
          theme: theme ?? VineTheme.theme,
          home: BlocProvider.value(
            value: cubit,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => SeriesEpisodesSheet.show(
                      context,
                      series: series,
                      onJump: jumps.add,
                      onOpenSeries: () => seriesOpenings++,
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Finder row(String label) => find.bySemanticsLabel(label);

    group('renders', () {
      testWidgets('the series name and its episode count', (tester) async {
        await openSheet(tester);

        expect(find.text('Road trip'), findsOneWidget);
        expect(
          find.textContaining(l10n.seriesSheetEpisodeCount(3, '3')),
          findsOneWidget,
        );
      });

      testWidgets('each episode with its title, date and loops', (
        tester,
      ) async {
        await openSheet(
          tester,
          videos: [_episode(1), _episode(2, loops: 98400), _episode(3)],
        );

        expect(find.text('Episode title 2'), findsOneWidget);
        expect(
          find.text(
            l10n.seriesSheetEpisodeMeta(
              'Nov 2',
              l10n.listLoopsCount(98400, '98.4K'),
            ),
          ),
          findsOneWidget,
        );
        expect(find.text('Nov 3'), findsOneWidget);
      });

      testWidgets('live loops when they are ahead of the views', (
        tester,
      ) async {
        await openSheet(
          tester,
          videos: [
            _episode(1).copyWith(
              rawTags: const {'d': 'ep-1', 'views': '359'},
              liveLoops: 400,
            ),
            _episode(2),
          ],
        );

        expect(
          find.text(
            l10n.seriesSheetEpisodeMeta(
              'Nov 1',
              l10n.listLoopsCount(400, '400'),
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets(
        'wraps long episode titles to two lines and scales with large text',
        (tester) async {
          const longTitle =
              'A very long episode title that should wrap onto a second line '
              'before truncating with an ellipsis in the episodes sheet';
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: testMaterialApp(
                theme: VineTheme.theme,
                home: BlocProvider(
                  create: (_) =>
                      SeriesEpisodeStripCubit(lastSeenAt: (_) => null)
                        ..playerChanged(
                          series: _series(1),
                          videos: [_episode(1, title: longTitle)],
                          currentIndex: 0,
                        ),
                  child: Scaffold(
                    body: SeriesEpisodesSheet(
                      series: _series(1),
                      scrollController: ScrollController(),
                      onJump: jumps.add,
                      onOpenSeries: () => seriesOpenings++,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final titleText = tester.widget<Text>(find.text(longTitle));
          expect(titleText.maxLines, 2);
          expect(titleText.overflow, TextOverflow.ellipsis);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('withholds thumbnails for episodes with content warnings', (
        tester,
      ) async {
        await openSheet(
          tester,
          videos: [
            _episode(
              1,
              thumbnailUrl: 'https://example.com/safe.jpg',
            ),
            _episode(
              2,
              thumbnailUrl: 'https://example.com/warned.jpg',
              warnLabels: const ['nudity'],
            ),
            _episode(3),
          ],
        );

        expect(find.byType(VineCachedImage), findsOneWidget);
      });

      testWidgets(
        'withholds the thumbnail of an episode whose creator warning has a '
        'reason Divine has no label for',
        (tester) async {
          await openSheet(
            tester,
            videos: [
              _episode(1, thumbnailUrl: 'https://example.com/safe.jpg'),
              _episode(
                2,
                thumbnailUrl: 'https://example.com/warned.jpg',
                contentWarningLabels: const ['flashing images'],
              ),
            ],
          );

          expect(find.byType(VineCachedImage), findsOneWidget);
        },
      );

      testWidgets(
        'withholds thumbnails when a community warning arrives while open',
        (tester) async {
          late _FakeCommunityContentLabelService communityLabels;
          final series = _series(2);
          final cubit = SeriesEpisodeStripCubit(lastSeenAt: (_) => null)
            ..playerChanged(
              series: series,
              videos: [
                _episode(1, thumbnailUrl: 'https://example.com/ep1.jpg'),
                _episode(2, thumbnailUrl: 'https://example.com/ep2.jpg'),
              ],
              currentIndex: 0,
            );
          addTearDown(cubit.close);

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                isFeatureEnabledProvider(
                  FeatureFlag.communityContentWarnings,
                ).overrideWithValue(true),
                communityContentLabelServiceProvider.overrideWith((ref) {
                  return communityLabels = _FakeCommunityContentLabelService(
                    ref.read(contentFilterServiceProvider),
                  );
                }),
              ],
              theme: VineTheme.theme,
              home: BlocProvider.value(
                value: cubit,
                child: Scaffold(
                  body: SeriesEpisodesSheet(
                    series: series,
                    scrollController: ScrollController(),
                    onJump: jumps.add,
                    onOpenSeries: () => seriesOpenings++,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(VineCachedImage), findsNWidgets(2));

          communityLabels.addWarning('ep-2-event', 'nudity');
          await tester.pump();

          expect(find.byType(VineCachedImage), findsOneWidget);
        },
      );

      testWidgets(
        'scrolls the playing episode into view when wrapped titles grow rows',
        (tester) async {
          const longTitle =
              'A long episode title that wraps to two lines at large text '
              'scale so earlier rows are taller than the minimum row height';
          final series = _series(15);
          final videos = [
            for (var n = 1; n <= 15; n++) _episode(n, title: '$longTitle #$n'),
          ];
          final cubit = SeriesEpisodeStripCubit(lastSeenAt: (_) => null)
            ..playerChanged(series: series, videos: videos, currentIndex: 13);
          addTearDown(cubit.close);
          final controller = ScrollController();
          addTearDown(controller.dispose);
          // The app reads its size from the view, not from a MediaQuery
          // above it, so the view itself is made short.
          tester.view.physicalSize = const Size(390, 500);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: testMaterialApp(
                theme: VineTheme.theme,
                home: BlocProvider.value(
                  value: cubit,
                  child: Scaffold(
                    body: SeriesEpisodesSheet(
                      series: series,
                      scrollController: controller,
                      onJump: jumps.add,
                      onOpenSeries: () => seriesOpenings++,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(l10n.seriesSheetPlaying), findsOneWidget);
          final playingRect = tester.getRect(
            find.text(l10n.seriesSheetPlaying),
          );
          final sheetRect = tester.getRect(find.byType(SeriesEpisodesSheet));
          expect(playingRect.top, greaterThanOrEqualTo(sheetRect.top));
          expect(playingRect.bottom, lessThanOrEqualTo(sheetRect.bottom));
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('the playing episode in the accent of the light appearance', (
        tester,
      ) async {
        await openSheet(tester, theme: VineTheme.lightTheme);

        expect(
          tester.widget<Text>(find.text(l10n.seriesSheetPlaying)).style?.color,
          VineTheme.lightColors.accentPositive,
        );
      });

      testWidgets('which episode plays and which were watched', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await openSheet(tester);

        expect(find.text(l10n.seriesSheetPlaying), findsOneWidget);
        expect(row(l10n.seriesStripEpisodeWatched('1')), findsOneWidget);
        expect(row(l10n.seriesStripEpisodePlaying('2')), findsOneWidget);
        expect(row(l10n.seriesStripEpisodeNotWatched('3')), findsOneWidget);
        handle.dispose();
      });

      testWidgets(
        'the New badge only on an unwatched episode that came out since the '
        'viewer last watched',
        (tester) async {
          // Episode 2 came out before that, and 3 and 4 after it.
          await openSheet(
            tester,
            episodes: 4,
            currentIndex: 2,
            lastWatched: DateTime(DateTime.now().year, 11, 2, 18),
          );

          final badge = find.text(l10n.seriesSheetNew);
          expect(badge, findsOneWidget);
          final newRow = tester.getRect(
            find
                .ancestor(
                  of: find.text('Episode title 4'),
                  matching: find.byType(GestureDetector),
                )
                .first,
          );
          expect(newRow.contains(tester.getCenter(badge)), isTrue);
        },
      );

      testWidgets('an episode that did not load, without a way to play it', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await openSheet(tester, videos: [_episode(1), _episode(2)]);

        expect(
          find.text(l10n.videoSeriesEpisodeBadgeSemanticLabel('3')),
          findsOneWidget,
        );
        expect(
          tester.getSemantics(row(l10n.seriesStripEpisodeUnavailable('3'))),
          isSemantics(isButton: false, hasTapAction: false),
        );
        expect(
          tester.getSemantics(row(l10n.seriesStripEpisodePlaying('2'))),
          isSemantics(isButton: true, hasTapAction: true),
        );
        await tester.tap(row(l10n.seriesStripEpisodeUnavailable('3')));
        await tester.pumpAndSettle();

        expect(find.byType(SeriesEpisodesSheet), findsOneWidget);
        expect(jumps, isEmpty);
        handle.dispose();
      });
    });

    group('interactions', () {
      testWidgets('plays the episode tapped and closes', (tester) async {
        await openSheet(tester);

        await tester.tap(find.text('Episode title 3'));
        await tester.pumpAndSettle();

        expect(jumps, equals([2]));
        expect(find.byType(SeriesEpisodesSheet), findsNothing);
      });

      testWidgets('closes without restarting the episode playing', (
        tester,
      ) async {
        await openSheet(tester);

        await tester.tap(find.text('Episode title 2'));
        await tester.pumpAndSettle();

        expect(jumps, isEmpty);
        expect(find.byType(SeriesEpisodesSheet), findsNothing);
      });

      testWidgets('opens the series page and closes', (tester) async {
        await openSheet(tester);

        await tester.tap(find.text(l10n.seriesSheetSeriesPage));
        await tester.pumpAndSettle();

        expect(seriesOpenings, equals(1));
        expect(find.byType(SeriesEpisodesSheet), findsNothing);
      });

      testWidgets('scrolls the playing episode into view', (tester) async {
        await openSheet(tester, episodes: 20, currentIndex: 15);

        final sheet = tester.getRect(find.byType(SeriesEpisodesSheet));
        final playing = tester.getRect(find.text('Episode title 16'));
        expect(sheet.contains(playing.center), isTrue);
      });
    });
  });
}
