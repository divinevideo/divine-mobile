// ABOUTME: Widget tests for DivineEpisodeFollowTile, the bell after a
// ABOUTME: series' last episode that follows the series.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group(DivineEpisodeFollowTile, () {
    Widget buildSubject({
      bool isFollowing = false,
      bool isBusy = false,
      ThemeData? theme,
      VoidCallback? onTap,
      String? semanticLabel,
      TextDirection textDirection = TextDirection.ltr,
    }) {
      return MaterialApp(
        theme: theme ?? VineTheme.theme,
        home: Scaffold(
          body: Center(
            child: Directionality(
              textDirection: textDirection,
              child: DivineEpisodeFollowTile(
                episodeLabel: '13',
                isFollowing: isFollowing,
                isBusy: isBusy,
                onTap: onTap,
                semanticLabel: semanticLabel,
              ),
            ),
          ),
        ),
      );
    }

    Finder outline() => find.descendant(
      of: find.byType(DivineEpisodeFollowTile),
      matching: find.byType(CustomPaint),
    );

    Color bellColor(WidgetTester tester) =>
        tester.widget<DivineIcon>(find.byType(DivineIcon)).color!;

    group('renders', () {
      testWidgets('the next episode number and a bell', (tester) async {
        await tester.pumpWidget(buildSubject());

        expect(find.text('13'), findsOneWidget);
        expect(
          tester.widget<DivineIcon>(find.byType(DivineIcon)).icon,
          DivineIconName.bellSimple,
        );
      });

      testWidgets('a dashed muted outline while not following', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        // A dash per stroke, not one closed outline.
        const muted = VineTheme.darkColors;
        expect(
          outline(),
          paints
            ..path(color: muted.outlineMuted)
            ..path(color: muted.outlineMuted)
            ..path(color: muted.outlineMuted),
        );
        expect(bellColor(tester), VineTheme.darkColors.onSurfaceVariant);
      });

      testWidgets('a solid green outline and bell while following', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(isFollowing: true));

        expect(outline(), paintsExactlyCountTimes(#drawPath, 1));
        expect(outline(), paints..path(color: VineTheme.vineGreen));
        expect(bellColor(tester), VineTheme.vineGreen);
      });

      testWidgets('a dark green accent in the light appearance', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(isFollowing: true, theme: VineTheme.lightTheme),
        );

        expect(bellColor(tester), VineTheme.primaryDarkGreen);
      });

      testWidgets('a progress indicator in place of the bell while busy', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(isBusy: true));

        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        expect(find.byType(DivineIcon), findsNothing);
        expect(find.text('13'), findsOneWidget);
      });

      testWidgets('repaints its outline when following changes', (
        tester,
      ) async {
        CustomPainter painter() =>
            tester.renderObject<RenderCustomPaint>(outline()).painter!;
        await tester.pumpWidget(buildSubject());
        final dashed = painter();
        await tester.pumpWidget(buildSubject());
        expect(painter().shouldRepaint(dashed), isFalse);

        await tester.pumpWidget(buildSubject(isFollowing: true));

        expect(painter().shouldRepaint(dashed), isTrue);
      });

      testWidgets('keeps the number at the start in a right-to-left layout', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(textDirection: TextDirection.rtl),
        );

        final tile = tester.getRect(find.byType(DivineEpisodeFollowTile));
        final number = tester.getRect(find.text('13'));
        expect(number.center.dx, greaterThan(tile.center.dx));
      });

      testWidgets('the same height as an episode thumb', (tester) async {
        await tester.pumpWidget(buildSubject());

        expect(
          tester.getSize(find.byType(DivineEpisodeFollowTile)).height,
          DivineEpisodeThumb.height,
        );
      });
    });

    group('interactions', () {
      testWidgets('calls onTap when tapped', (tester) async {
        var taps = 0;
        await tester.pumpWidget(buildSubject(onTap: () => taps++));

        await tester.tap(find.byType(DivineEpisodeFollowTile));

        expect(taps, 1);
      });
    });

    group('semantics', () {
      testWidgets('announces the given label as a toggle button', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildSubject(
            isFollowing: true,
            semanticLabel: 'Notify me',
            onTap: () {},
          ),
        );

        expect(
          tester.getSemantics(find.byType(DivineEpisodeFollowTile)),
          matchesSemantics(
            label: 'Notify me',
            isButton: true,
            hasToggledState: true,
            isToggled: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });

      testWidgets('falls back to the episode label', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildSubject());

        expect(
          tester.getSemantics(find.byType(DivineEpisodeFollowTile)).label,
          '13',
        );
        handle.dispose();
      });
    });
  });
}
