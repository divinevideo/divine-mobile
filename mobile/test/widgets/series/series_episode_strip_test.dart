// ABOUTME: Widget tests for SeriesEpisodeStrip: its episode thumbs, their
// ABOUTME: labels and progress, jumping, following the player and the start nudge.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/services/series_start_nudge_store.dart';
import 'package:openvine/widgets/series/series_episode_strip.dart';
import 'package:openvine/widgets/series/series_episodes_sheet.dart';
import 'package:openvine/widgets/series/series_start_nudge.dart';
import 'package:openvine/widgets/video_feed_item/playback_progress.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

final String _author = testPubkeyFromSeed(1);

/// The time the viewer last watched the series, in seconds.
const int _visit = 1778000000;

VideoEvent _episode(
  int number, {
  int createdAt = _visit - 1000,
  String? thumbnailUrl,
  List<String> warnLabels = const [],
}) => VideoEvent(
  id: 'ep-$number-event',
  pubkey: _author,
  createdAt: createdAt,
  content: '',
  timestamp: DateTime.utc(2026, 11, 26),
  videoUrl: 'https://example.com/ep-$number.mp4',
  thumbnailUrl: thumbnailUrl,
  rawTags: {'d': 'ep-$number'},
  warnLabels: warnLabels,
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

SeriesStartNudges nudgesOf(SeriesStartNudgeStore store) =>
    (wasShown: store.wasShown, markShown: store.markShown);

void main() {
  group(SeriesEpisodeStrip, () {
    late Map<String, DateTime> lastSeen;
    late ValueNotifier<PlaybackProgress?> progress;
    late List<int> jumps;
    late int seriesOpenings;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      lastSeen = {};
      progress = ValueNotifier(null);
      jumps = [];
      seriesOpenings = 0;
    });

    tearDown(() => progress.dispose());

    Widget buildSubject({
      required CuratedList series,
      required List<VideoEvent> videos,
      int currentIndex = 0,
      SeriesStartNudges? startNudges,
      SeriesFollowControl? follow,
      TextDirection textDirection = TextDirection.ltr,
    }) {
      return testMaterialApp(
        theme: VineTheme.theme,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: BlocProvider(
              create: (_) => SeriesEpisodeStripCubit(
                lastSeenAt: (videoId) => lastSeen[videoId],
                startNudges: startNudges,
              ),
              child: PlaybackProgressScope(
                progress: progress,
                child: Directionality(
                  textDirection: textDirection,
                  child: SeriesEpisodeStrip(
                    series: series,
                    onOpenSeries: () => seriesOpenings++,
                    follow: follow,
                    player: FullscreenFeedBottomBarState(
                      videos: videos,
                      currentIndex: currentIndex,
                      jumpTo: jumps.add,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    DivineEpisodeThumb thumb(WidgetTester tester, String label) =>
        tester.widget<DivineEpisodeThumb>(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineEpisodeThumb && widget.episodeLabel == label,
          ),
        );

    group('renders', () {
      testWidgets('a numbered thumb for every episode, loaded or not', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(series: _series(3), videos: [_episode(1), _episode(3)]),
        );

        expect(find.byType(DivineEpisodeThumb), findsNWidgets(3));
        expect(
          thumb(tester, '2').semanticLabel,
          equals(l10n.seriesStripEpisodeUnavailable('2')),
        );
      });

      testWidgets('labels each episode by where the viewer is with it', (
        tester,
      ) async {
        lastSeen = {
          'ep-1-event': DateTime.fromMillisecondsSinceEpoch(
            _visit * 1000,
            isUtc: true,
          ),
        };
        await tester.pumpWidget(
          buildSubject(
            series: _series(4),
            videos: [
              _episode(1),
              _episode(2),
              _episode(3, createdAt: _visit + 10),
              _episode(4),
            ],
            currentIndex: 1,
          ),
        );

        expect(
          [
            for (final label in ['1', '2', '3', '4'])
              thumb(tester, label).semanticLabel,
          ],
          equals([
            l10n.seriesStripEpisodeWatched('1'),
            l10n.seriesStripEpisodePlaying('2'),
            l10n.seriesStripEpisodeNew('3'),
            l10n.seriesStripEpisodeNotWatched('4'),
          ]),
        );
        expect(thumb(tester, '3').isNew, isTrue);
        expect(
          thumb(tester, '2').status,
          equals(DivineEpisodeThumbStatus.current),
        );
      });

      testWidgets('how far the playing episode has played', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(2),
            videos: [_episode(1), _episode(2)],
            currentIndex: 1,
          ),
        );

        progress.value = (videoId: 'ep-1-event', fraction: 0.9);
        await tester.pump();
        expect(thumb(tester, '2').progress, equals(0));

        progress.value = (videoId: 'ep-2-event', fraction: 0.4);
        await tester.pump();
        expect(thumb(tester, '2').progress, equals(0.4));
      });

      testWidgets('the playing episode in view', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(30),
            videos: [
              for (var number = 1; number <= 30; number++) _episode(number),
            ],
            currentIndex: 24,
          ),
        );
        await tester.pump();

        final strip = tester.getRect(find.byType(SeriesEpisodeStrip));
        final playing = tester.getRect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineEpisodeThumb && widget.episodeLabel == '25',
          ),
        );
        expect(strip.contains(playing.center), isTrue);
      });
    });

    group('following the player', () {
      final series = _series(30);
      final videos = [
        for (var number = 1; number <= 30; number++) _episode(number),
      ];

      /// Whether the thumb labeled [label] is built and centered inside the
      /// strip. The strip builds its episodes lazily, so one far off screen
      /// is not built at all.
      bool inView(WidgetTester tester, String label) {
        final thumb = find.byWidgetPredicate(
          (widget) =>
              widget is DivineEpisodeThumb && widget.episodeLabel == label,
        );
        if (thumb.evaluate().isEmpty) return false;
        final strip = tester.getRect(find.byType(SeriesEpisodeStrip));
        return strip.contains(tester.getRect(thumb).center);
      }

      testWidgets('scrolls the episode the player moves to into view', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(series: series, videos: videos));
        await tester.pump();
        expect(inView(tester, '25'), isFalse);

        await tester.pumpWidget(
          buildSubject(series: series, videos: videos, currentIndex: 24),
        );
        await tester.pumpAndSettle();

        expect(inView(tester, '25'), isTrue);
      });

      testWidgets('marks the previous episode watched as soon as the player '
          'moves to the next one', (tester) async {
        final stripSeries = _series(4);
        final stripVideos = [
          for (var number = 1; number <= 4; number++) _episode(number),
        ];
        await tester.pumpWidget(
          buildSubject(
            series: stripSeries,
            videos: stripVideos,
          ),
        );
        expect(
          thumb(tester, '1').status,
          equals(DivineEpisodeThumbStatus.current),
        );
        expect(
          thumb(tester, '2').status,
          equals(DivineEpisodeThumbStatus.unwatched),
        );

        // Move to episode 2 without updating lastSeen first, matching the
        // build order when the outgoing page has not flushed yet.
        await tester.pumpWidget(
          buildSubject(
            series: stripSeries,
            videos: stripVideos,
            currentIndex: 1,
          ),
        );
        expect(
          thumb(tester, '1').status,
          equals(DivineEpisodeThumbStatus.watched),
        );
        expect(
          thumb(tester, '2').status,
          equals(DivineEpisodeThumbStatus.current),
        );
        expect(
          thumb(tester, '3').status,
          equals(DivineEpisodeThumbStatus.unwatched),
        );

        await tester.pumpWidget(
          buildSubject(
            series: stripSeries,
            videos: stripVideos,
            currentIndex: 2,
          ),
        );
        expect(
          thumb(tester, '1').status,
          equals(DivineEpisodeThumbStatus.watched),
        );
        expect(
          thumb(tester, '2').status,
          equals(DivineEpisodeThumbStatus.watched),
        );
        expect(
          thumb(tester, '3').status,
          equals(DivineEpisodeThumbStatus.current),
        );
      });

      testWidgets('jumps there at once under reduced motion', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(buildSubject(series: series, videos: videos));
        await tester.pump();

        await tester.pumpWidget(
          buildSubject(series: series, videos: videos, currentIndex: 24),
        );
        // A frame for the move and one for the scroll it schedules; no time
        // passes, so an animated scroll would not have moved yet.
        await tester.pump();
        await tester.pump();

        expect(inView(tester, '25'), isTrue);
        expect(
          tester
              .widgetList<AnimatedOpacity>(
                find.descendant(
                  of: find.byType(SeriesEpisodeStrip),
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .map((fade) => fade.duration),
          everyElement(Duration.zero),
        );
      });
    });

    group('edge fades', () {
      /// The opacity of the fade on each edge, start first.
      List<double> fades(WidgetTester tester) => [
        for (final fade in tester.widgetList<AnimatedOpacity>(
          find.descendant(
            of: find.byType(SeriesEpisodeStrip),
            matching: find.byType(AnimatedOpacity),
          ),
        ))
          fade.opacity,
      ];

      testWidgets('show none when every episode fits', (tester) async {
        await tester.pumpWidget(
          buildSubject(series: _series(3), videos: [_episode(1)]),
        );
        await tester.pump();

        expect(fades(tester), equals([0, 0]));
      });

      testWidgets('show at the end only before scrolling', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(30),
            videos: [_episode(1)],
          ),
        );
        await tester.pump();

        expect(fades(tester), equals([0, 1]));
      });

      testWidgets('show at both edges once scrolled into the middle', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(30),
            videos: [
              for (var number = 1; number <= 30; number++) _episode(number),
            ],
            currentIndex: 14,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(fades(tester), equals([1, 1]));
      });

      testWidgets('fade the left edge in a right-to-left layout before '
          'scrolling', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(30),
            videos: [_episode(1)],
            textDirection: TextDirection.rtl,
          ),
        );
        await tester.pump();

        final strip = tester.getRect(find.byType(SeriesEpisodeStrip));
        final shown = tester
            .widgetList<AnimatedOpacity>(
              find.descendant(
                of: find.byType(SeriesEpisodeStrip),
                matching: find.byType(AnimatedOpacity),
              ),
            )
            .where((fade) => fade.opacity == 1)
            .single;
        expect(
          tester.getRect(find.byWidget(shown)).center.dx,
          lessThan(strip.center.dx),
        );
      });

      testWidgets('show at the start only at the end', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(30),
            videos: [
              for (var number = 1; number <= 30; number++) _episode(number),
            ],
            currentIndex: 29,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(fades(tester), equals([1, 0]));
      });
    });

    group('interactions', () {
      testWidgets('jumps to the episode tapped', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(3),
            videos: [_episode(1), _episode(3)],
          ),
        );

        await tester.tap(find.text('3'));
        await tester.tap(find.text('1'));
        await tester.tap(find.text('2'));

        expect(jumps, equals([1]));
      });

      testWidgets('opens every episode in a sheet when dragged up', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(series: _series(3), videos: [_episode(1)]),
        );

        await tester.drag(
          find.byType(SeriesEpisodeStrip),
          const Offset(0, -80),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SeriesEpisodesSheet), findsOneWidget);
        expect(find.text('Road trip'), findsOneWidget);
      });

      testWidgets('stays closed when dragged down', (tester) async {
        await tester.pumpWidget(
          buildSubject(series: _series(3), videos: [_episode(1)]),
        );

        await tester.drag(find.byType(SeriesEpisodeStrip), const Offset(0, 80));
        await tester.pumpAndSettle();

        expect(find.byType(SeriesEpisodeStrip), findsOneWidget);
        expect(find.byType(SeriesEpisodesSheet), findsNothing);
      });

      testWidgets('offers screen readers an action that opens the sheet', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(series: _series(3), videos: [_episode(1)]),
        );

        final actions = tester
            .widget<Semantics>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Semantics &&
                    widget.properties.customSemanticsActions != null,
              ),
            )
            .properties
            .customSemanticsActions!;
        expect(
          actions.keys.single.label,
          equals(l10n.seriesStripShowAllEpisodes),
        );
        actions.values.single();
        await tester.pumpAndSettle();

        expect(find.byType(SeriesEpisodesSheet), findsOneWidget);
      });

      testWidgets('moves the playing mark when the player moves on', (
        tester,
      ) async {
        final series = _series(2);
        final videos = [_episode(1), _episode(2)];
        await tester.pumpWidget(buildSubject(series: series, videos: videos));

        await tester.pumpWidget(
          buildSubject(series: series, videos: videos, currentIndex: 1),
        );
        await tester.pump();

        expect(
          thumb(tester, '1').status,
          isNot(DivineEpisodeThumbStatus.current),
        );
        expect(
          thumb(tester, '2').status,
          equals(DivineEpisodeThumbStatus.current),
        );
      });
    });

    group('start nudge', () {
      late SeriesStartNudgeStore store;
      final videos = [_episode(1), _episode(2), _episode(3)];
      final message = l10n.seriesStartNudgeMessage('3');
      final action = l10n.seriesStartNudgeAction('1');

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        store = SeriesStartNudgeStore(
          await SharedPreferences.getInstance(),
          owner: testPubkeyFromSeed(2),
        );
      });

      testWidgets('offers the first episode above the strip to a viewer '
          'landing on a later one', (tester) async {
        // The design's phone frame.
        tester.view
          ..physicalSize = const Size(402, 874)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          buildSubject(
            series: _series(3),
            videos: videos,
            currentIndex: 2,
            startNudges: nudgesOf(store),
          ),
        );
        await tester.pump();

        expect(find.text(message), findsOneWidget);
        expect(find.text(action), findsOneWidget);
        final banner = tester.getRect(
          find
              .descendant(
                of: find.byType(DivineSnackbarContainer),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final strip = tester.getRect(find.byType(SeriesEpisodeStrip));
        expect(banner.bottom, strip.top - SeriesStartNudge.gap);
        expect(banner.left, SeriesStartNudge.sideMargin);
        expect(banner.right, strip.right - SeriesStartNudge.sideMargin);

        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('starts from the first episode when its action is tapped', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(3),
            videos: videos,
            currentIndex: 2,
            startNudges: nudgesOf(store),
          ),
        );
        await tester.pump();

        await tester.tap(find.text(action));
        await tester.pumpAndSettle();

        expect(jumps, [0]);
        expect(find.text(message), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('goes away on its own after a while', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(3),
            videos: videos,
            currentIndex: 2,
            startNudges: nudgesOf(store),
          ),
        );
        await tester.pump();
        expect(find.text(message), findsOneWidget);

        await tester.pump(SeriesEpisodeStripCubit.defaultStartNudgeDuration);
        await tester.pumpAndSettle();

        expect(find.text(message), findsNothing);
      });

      testWidgets('goes away when the bell is tapped', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(3),
            videos: videos,
            currentIndex: 2,
            startNudges: nudgesOf(store),
            follow: (isFollowing: false, isChecking: false, onToggle: () {}),
          ),
        );
        await tester.pump();
        expect(find.text(message), findsOneWidget);

        await tester.tap(find.byType(DivineEpisodeFollowTile));
        await tester.pumpAndSettle();

        expect(find.text(message), findsNothing);
      });

      testWidgets('goes away when the episodes sheet opens', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(3),
            videos: videos,
            currentIndex: 2,
            startNudges: nudgesOf(store),
          ),
        );
        await tester.pump();
        expect(find.text(message), findsOneWidget);

        await tester.drag(
          find.byType(SeriesEpisodeStrip),
          const Offset(0, -80),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SeriesEpisodesSheet), findsOneWidget);
        expect(find.text(message), findsNothing);
      });

      testWidgets('is not offered on the first episode', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(3),
            videos: videos,
            startNudges: nudgesOf(store),
          ),
        );
        await tester.pump();

        expect(find.byType(DivineEpisodeThumb), findsNWidgets(3));
        expect(find.byType(DivineSnackbarContainer), findsNothing);
      });
    });

    group('follow tile', () {
      testWidgets('is left out when the series cannot be followed', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(series: _series(2), videos: [_episode(1), _episode(2)]),
        );

        expect(find.byType(DivineEpisodeThumb), findsNWidgets(2));
        expect(find.byType(DivineEpisodeFollowTile), findsNothing);
      });

      testWidgets('closes the row with the next episode number', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(2),
            videos: [_episode(1), _episode(2)],
            follow: (isFollowing: false, isChecking: false, onToggle: () {}),
          ),
        );

        final tile = tester.widget<DivineEpisodeFollowTile>(
          find.byType(DivineEpisodeFollowTile),
        );
        expect(tile.episodeLabel, '3');
        expect(tile.isFollowing, isFalse);
        expect(tile.semanticLabel, l10n.seriesStripNotifyNextEpisode('3'));
        expect(
          tester.getTopLeft(find.byType(DivineEpisodeFollowTile)).dx,
          greaterThan(
            tester.getTopRight(find.byType(DivineEpisodeThumb).last).dx,
          ),
        );
      });

      testWidgets('shows whether the viewer follows the series', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(2),
            videos: [_episode(1), _episode(2)],
            follow: (isFollowing: true, isChecking: false, onToggle: () {}),
          ),
        );

        expect(
          tester
              .widget<DivineEpisodeFollowTile>(
                find.byType(DivineEpisodeFollowTile),
              )
              .isFollowing,
          isTrue,
        );
      });

      testWidgets('shows that the bell is asking the relays again', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(2),
            videos: [_episode(1), _episode(2)],
            follow: (isFollowing: false, isChecking: true, onToggle: null),
          ),
        );

        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.commonLoading), findsOneWidget);
      });

      testWidgets('follows the series when tapped', (tester) async {
        var toggles = 0;
        await tester.pumpWidget(
          buildSubject(
            series: _series(2),
            videos: [_episode(1), _episode(2)],
            follow: (
              isFollowing: false,
              isChecking: false,
              onToggle: () => toggles++,
            ),
          ),
        );

        await tester.tap(find.byType(DivineEpisodeFollowTile));

        expect(toggles, 1);
      });
    });

    group('content warnings', () {
      testWidgets('withholds thumbnails for episodes with warn labels', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            series: _series(2),
            videos: [
              _episode(1, thumbnailUrl: 'https://example.com/safe.jpg'),
              _episode(
                2,
                thumbnailUrl: 'https://example.com/warned.jpg',
                warnLabels: const ['nudity'],
              ),
            ],
          ),
        );

        expect(find.byType(VineCachedImage), findsOneWidget);
      });
    });
  });
}
