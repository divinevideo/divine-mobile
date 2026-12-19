// ABOUTME: Widget tests for DivineEpisodeThumb, one episode in a series'
// ABOUTME: episode strip with its number and how much was watched.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group(DivineEpisodeThumb, () {
    // A run from mobile/ bundles the app's fonts, and one that finishes loading
    // as a test ends fails it. A run from the package has none to load.
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
      if (!assets.listAssets().any((asset) => asset.contains('Inter-'))) return;
      final _ = VineTheme.theme;
      VineTheme.labelSmallFont();
      await GoogleFonts.pendingFonts();
    });

    Widget buildSubject({
      DivineEpisodeThumbStatus status = DivineEpisodeThumbStatus.unwatched,
      double progress = 0,
      bool showsProgress = true,
      bool isNew = false,
      Widget? thumbnail,
      VoidCallback? onTap,
      String? semanticLabel,
      ThemeData? theme,
      TextDirection textDirection = TextDirection.ltr,
    }) {
      return MaterialApp(
        theme: theme ?? VineTheme.theme,
        home: Scaffold(
          body: Center(
            child: Directionality(
              textDirection: textDirection,
              child: DivineEpisodeThumb(
                episodeLabel: '4',
                status: status,
                progress: progress,
                showsProgress: showsProgress,
                isNew: isNew,
                thumbnail: thumbnail,
                onTap: onTap,
                semanticLabel: semanticLabel,
              ),
            ),
          ),
        ),
      );
    }

    double filledWidth(WidgetTester tester) {
      final fill = find.descendant(
        of: find.byType(FractionallySizedBox),
        matching: find.byType(ColoredBox),
      );
      return tester.getSize(fill).width;
    }

    group('renders', () {
      testWidgets('the episode label over the thumbnail', (tester) async {
        await tester.pumpWidget(
          buildSubject(thumbnail: const SizedBox(key: Key('picture'))),
        );

        expect(find.text('4'), findsOneWidget);
        expect(find.byKey(const Key('picture')), findsOneWidget);
      });

      testWidgets('a full bar for a watched episode', (tester) async {
        await tester.pumpWidget(
          buildSubject(status: DivineEpisodeThumbStatus.watched),
        );

        expect(filledWidth(tester), DivineEpisodeThumb.thumbnailWidth);
      });

      testWidgets('an empty bar for an unwatched episode', (tester) async {
        await tester.pumpWidget(buildSubject(progress: 0.7));

        expect(filledWidth(tester), 0);
      });

      testWidgets('the played part of the current episode', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            status: DivineEpisodeThumbStatus.current,
            progress: 0.5,
          ),
        );

        expect(filledWidth(tester), DivineEpisodeThumb.thumbnailWidth / 2);
      });

      testWidgets('the picture alone without showsProgress', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            status: DivineEpisodeThumbStatus.current,
            progress: 0.5,
            showsProgress: false,
          ),
        );

        expect(find.byType(FractionallySizedBox), findsNothing);
        expect(
          tester.getSize(find.byType(DivineEpisodeThumb)).height,
          DivineEpisodeThumb.thumbnailHeight,
        );
      });

      testWidgets('a full bar when progress runs past the end', (tester) async {
        await tester.pumpWidget(
          buildSubject(status: DivineEpisodeThumbStatus.current, progress: 3),
        );

        expect(filledWidth(tester), DivineEpisodeThumb.thumbnailWidth);
      });

      testWidgets('an outline only around the current episode', (
        tester,
      ) async {
        Finder outline() => find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).border != null &&
              (widget.decoration as BoxDecoration).shape == BoxShape.rectangle,
        );

        await tester.pumpWidget(buildSubject());
        expect(outline(), findsNothing);

        await tester.pumpWidget(
          buildSubject(status: DivineEpisodeThumbStatus.current),
        );
        expect(outline(), findsOneWidget);
      });

      testWidgets('a dot only on a new episode', (tester) async {
        Finder dot() => find.byWidgetPredicate(
          (widget) => switch (widget) {
            Container(decoration: BoxDecoration(shape: BoxShape.circle)) =>
              true,
            _ => false,
          },
        );

        await tester.pumpWidget(buildSubject());
        expect(dot(), findsNothing);

        await tester.pumpWidget(buildSubject(isNew: true));
        expect(dot(), findsOneWidget);
      });

      testWidgets('the number in the text color of the light surface while '
          'there is no picture', (tester) async {
        await tester.pumpWidget(buildSubject(theme: VineTheme.lightTheme));

        expect(
          tester.widget<Text>(find.text('4')).style?.color,
          VineTheme.lightColors.primaryText,
        );
      });

      testWidgets('a white number over a picture', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            theme: VineTheme.lightTheme,
            thumbnail: const SizedBox(key: Key('picture')),
          ),
        );

        expect(
          tester.widget<Text>(find.text('4')).style?.color,
          VineTheme.whiteText,
        );
      });

      testWidgets('the number at the start and the dot at the end in a '
          'right-to-left layout', (tester) async {
        await tester.pumpWidget(
          buildSubject(isNew: true, textDirection: TextDirection.rtl),
        );

        final thumb = tester.getRect(find.byType(DivineEpisodeThumb));
        final dot = find.byWidgetPredicate(
          (widget) => switch (widget) {
            Container(decoration: BoxDecoration(shape: BoxShape.circle)) =>
              true,
            _ => false,
          },
        );
        expect(
          tester.getRect(find.text('4')).center.dx,
          greaterThan(thumb.center.dx),
        );
        expect(tester.getRect(dot).center.dx, lessThan(thumb.center.dx));
      });

      testWidgets('a touch target at least 48 wide', (tester) async {
        await tester.pumpWidget(buildSubject());

        expect(
          tester.getSize(find.byType(DivineEpisodeThumb)).width,
          greaterThanOrEqualTo(DivineEpisodeThumb.minTouchWidth),
        );
      });
    });

    group('semantics', () {
      testWidgets('announces the label it is given', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildSubject(
            status: DivineEpisodeThumbStatus.current,
            semanticLabel: 'Episode 4, playing',
            onTap: () {},
          ),
        );

        expect(
          tester.getSemantics(find.byType(DivineEpisodeThumb)),
          isSemantics(
            label: 'Episode 4, playing',
            isButton: true,
            isSelected: true,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });

      testWidgets('falls back to the episode label', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildSubject(onTap: () {}));

        expect(
          tester.getSemantics(find.byType(DivineEpisodeThumb)),
          isSemantics(
            label: '4',
            isButton: true,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });

      testWidgets('announces a thumb that takes no tap as no button', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildSubject(status: DivineEpisodeThumbStatus.current),
        );

        expect(
          tester.getSemantics(find.byType(DivineEpisodeThumb)),
          isSemantics(
            label: '4',
            isSelected: true,
            hasSelectedState: true,
          ),
        );
        handle.dispose();
      });
    });

    group('interactions', () {
      testWidgets('calls onTap when tapped', (tester) async {
        var taps = 0;
        await tester.pumpWidget(buildSubject(onTap: () => taps++));

        await tester.tap(find.byType(DivineEpisodeThumb));

        expect(taps, 1);
      });
    });
  });
}
