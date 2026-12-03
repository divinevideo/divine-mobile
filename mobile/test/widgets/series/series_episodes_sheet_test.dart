// ABOUTME: Widget tests for SeriesEpisodesSheet: its summary, one row per
// ABOUTME: episode with its state, and playing an episode or the series page.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/series/series_episodes_sheet.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

final String _author = testPubkeyFromSeed(1);

VideoEvent _episode(int number, {int? loops}) => VideoEvent(
  id: 'ep-$number-event',
  pubkey: _author,
  createdAt: DateTime.utc(2026, 11, number).millisecondsSinceEpoch ~/ 1000,
  content: '',
  title: 'Episode title $number',
  timestamp: DateTime.utc(2026, 11, 26),
  videoUrl: 'https://example.com/ep-$number.mp4',
  rawTags: {'d': 'ep-$number'},
  originalLoops: loops,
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
    /// and the one at [currentIndex] plays.
    Future<void> openSheet(
      WidgetTester tester, {
      int episodes = 3,
      int currentIndex = 1,
      List<VideoEvent>? videos,
    }) async {
      final series = _series(episodes);
      final cubit = SeriesEpisodeStripCubit(
        lastSeenAt: (videoId) =>
            videoId == 'ep-1-event' ? DateTime.utc(2026, 12) : null,
      );
      addTearDown(cubit.close);
      cubit.playerChanged(
        series: series,
        videos: videos ?? [for (var n = 1; n <= episodes; n++) _episode(n)],
        currentIndex: currentIndex,
      );
      await tester.pumpWidget(
        testMaterialApp(
          theme: VineTheme.theme,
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

      testWidgets('an episode that did not load, without a way to play it', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await openSheet(tester, videos: [_episode(1), _episode(2)]);

        expect(
          find.text(l10n.videoSeriesEpisodeBadgeSemanticLabel('3')),
          findsOneWidget,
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
