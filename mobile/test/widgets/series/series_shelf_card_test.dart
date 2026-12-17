// ABOUTME: Tests for SeriesShelfCard: the title, the detail line, the episode
// ABOUTME: count badge, the progress bar and what a screen reader announces.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/series/series_shelf_card.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

import '../../helpers/test_pubkeys.dart';

final _firstEpisode = VideoEvent(
  id: 'episode-1-event',
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1778000000,
  content: '',
  timestamp: DateTime.utc(2026, 11, 26),
  videoUrl: 'https://example.com/episode-1.mp4',
  blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
);

void main() {
  group(SeriesShelfCard, () {
    Widget buildSubject({
      double? progress,
      VoidCallback? onTap,
      String? imageUrl,
      VideoEvent? firstEpisode,
      bool withholdCover = false,
    }) => MaterialApp(
      theme: VineTheme.theme,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: SeriesShelfCard.shelfWidth,
            child: SeriesShelfCard(
              title: 'Meet the neighbors',
              meta: 'Up to Ep 4 of 12',
              episodeCountLabel: '12',
              progress: progress,
              onTap: onTap,
              imageUrl: imageUrl,
              firstEpisode: firstEpisode,
              withholdCover: withholdCover,
            ),
          ),
        ),
      ),
    );

    Finder progressFill() => find.byWidgetPredicate(
      (widget) => widget is FractionallySizedBox && widget.heightFactor == 1,
    );

    group('renders', () {
      testWidgets('the title, the detail line and the episode count', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        expect(find.text('Meet the neighbors'), findsOneWidget);
        expect(find.text('Up to Ep 4 of 12'), findsOneWidget);
        expect(find.text('12'), findsOneWidget);
      });

      testWidgets('a progress bar filled to how far the viewer got', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(progress: 1 / 3));

        expect(
          tester.widget<FractionallySizedBox>(progressFill()).widthFactor,
          equals(1 / 3),
        );
      });

      testWidgets('no progress bar before the viewer watched any', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        expect(progressFill(), findsNothing);
      });

      testWidgets("the series' own image as its cover", (tester) async {
        await tester.pumpWidget(
          buildSubject(
            imageUrl: 'https://example.com/cover.jpg',
            firstEpisode: _firstEpisode,
          ),
        );

        expect(
          tester.widget<VineCachedImage>(find.byType(VineCachedImage)).imageUrl,
          equals('https://example.com/cover.jpg'),
        );
      });

      testWidgets('decodes its cover at the size it is drawn', (tester) async {
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          buildSubject(imageUrl: 'https://example.com/cover.jpg'),
        );

        expect(
          tester
              .widget<VineCachedImage>(find.byType(VineCachedImage))
              .memCacheWidth,
          equals((SeriesShelfCard.shelfWidth * 3).ceil()),
        );
      });

      testWidgets('its first episode as the cover of a series without one', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(firstEpisode: _firstEpisode));

        expect(
          tester
              .widget<VideoThumbnailWidget>(find.byType(VideoThumbnailWidget))
              .video,
          same(_firstEpisode),
        );
      });

      testWidgets('withholds fallback art when the first episode is warned', (
        tester,
      ) async {
        final warnedEpisode = _firstEpisode.copyWith(
          warnLabels: const ['nudity'],
        );
        await tester.pumpWidget(buildSubject(firstEpisode: warnedEpisode));

        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets('withholds fallback art when withholdCover is '
          'set', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            firstEpisode: _firstEpisode,
            withholdCover: true,
          ),
        );

        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets("withholds the series' own image when the first episode "
          'is warned', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            imageUrl: 'https://example.com/cover.jpg',
            firstEpisode: _firstEpisode.copyWith(warnLabels: const ['nudity']),
          ),
        );

        expect(find.byType(VineCachedImage), findsNothing);
        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets("withholds the series' own image when withholdCover is "
          'set', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            imageUrl: 'https://example.com/cover.jpg',
            firstEpisode: _firstEpisode,
            withholdCover: true,
          ),
        );

        expect(find.byType(VineCachedImage), findsNothing);
        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets('a plain placeholder before the episodes are read', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        expect(find.byType(VideoThumbnailWidget), findsNothing);
        expect(find.byType(VineCachedImage), findsNothing);
      });

      testWidgets('the cover in the portrait shape of the design', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        final cover = tester.getSize(find.byType(AspectRatio));
        expect(cover.width, equals(SeriesShelfCard.shelfWidth));
        expect(cover.height, closeTo(168, 0.01));
      });
    });

    group('interactions', () {
      testWidgets('calls onTap when tapped', (tester) async {
        var taps = 0;
        await tester.pumpWidget(buildSubject(onTap: () => taps++));

        await tester.tap(find.byType(SeriesShelfCard));

        expect(taps, equals(1));
      });

      testWidgets('calls onTap when focused and activated with keyboard', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(buildSubject(onTap: () => taps++));

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();

        expect(taps, equals(1));
      });
    });

    group('semantics', () {
      testWidgets('announces the title and detail line as a button', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildSubject(onTap: () {}));

        expect(
          tester.getSemantics(find.byType(SeriesShelfCard)),
          matchesSemantics(
            label: 'Meet the neighbors, Up to Ep 4 of 12',
            isButton: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });
    });
  });
}
