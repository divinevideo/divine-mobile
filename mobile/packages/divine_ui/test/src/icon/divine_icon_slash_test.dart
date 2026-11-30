import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(DivineIconSlash, () {
    const color = Color(0xFFFFFFFF);

    // A 48 box is twice the 24-unit grid: the slash runs (6, 6) to (42, 42)
    // at a 4.5 stroke.
    const start = Offset(6, 6);
    const end = Offset(42, 42);

    Widget buildSubject({required bool slashed, bool reduceMotion = false}) {
      return MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: DivineIconSlash(
              slashed: slashed,
              color: color,
              child: const SizedBox.square(dimension: 48),
            ),
          ),
        ),
      );
    }

    final slashPaint = find.descendant(
      of: find.byType(DivineIconSlash),
      matching: find.byType(CustomPaint),
    );

    Clip gapClip(WidgetTester tester) => tester
        .widget<ClipPath>(
          find.descendant(
            of: find.byType(DivineIconSlash),
            matching: find.byType(ClipPath),
          ),
        )
        .clipBehavior;

    double scale(WidgetTester tester) => tester
        .widget<Transform>(
          find.descendant(
            of: find.byType(DivineIconSlash),
            matching: find.byType(Transform),
          ),
        )
        .transform
        .entry(0, 0);

    /// Matches a slash from [start] whose drawn end lies strictly between
    /// the two corners.
    PaintPattern partialSlash() => paints
      ..something((method, arguments) {
        if (method != #drawLine) return false;
        final from = arguments[0] as Offset;
        final to = arguments[1] as Offset;
        return from == start && to.dx > start.dx && to.dx < end.dx;
      });

    group('at rest', () {
      testWidgets('draws neither slash nor gap while unslashed', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(slashed: false));

        expect(tester.renderObject(slashPaint), paintsNothing);
        expect(gapClip(tester), Clip.none);
      });

      testWidgets('draws the slash corner to corner while slashed', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(slashed: true));

        expect(
          tester.renderObject(slashPaint),
          paints..line(p1: start, p2: end, color: color, strokeWidth: 4.5),
        );
        expect(gapClip(tester), Clip.antiAlias);
        expect(scale(tester), 1);
      });
    });

    group('when slashed changes', () {
      testWidgets('draws the slash in while the icon shrinks', (tester) async {
        await tester.pumpWidget(buildSubject(slashed: false));
        await tester.pumpWidget(buildSubject(slashed: true));
        await tester.pump(DivineIconSlash.duration * 0.3);

        expect(tester.renderObject(slashPaint), partialSlash());
        expect(gapClip(tester), Clip.antiAlias);
        expect(scale(tester), lessThan(1));

        await tester.pumpAndSettle();

        expect(
          tester.renderObject(slashPaint),
          paints..line(p1: start, p2: end),
        );
        expect(scale(tester), 1);
      });

      testWidgets('pulls the slash back while the icon grows', (tester) async {
        await tester.pumpWidget(buildSubject(slashed: true));
        await tester.pumpWidget(buildSubject(slashed: false));
        await tester.pump(DivineIconSlash.duration * 0.3);

        expect(tester.renderObject(slashPaint), partialSlash());
        expect(scale(tester), greaterThan(1));

        await tester.pumpAndSettle();

        expect(tester.renderObject(slashPaint), paintsNothing);
        expect(gapClip(tester), Clip.none);
        expect(scale(tester), 1);
      });

      testWidgets('turns around mid-way without jumping to an end', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(slashed: false));
        await tester.pumpWidget(buildSubject(slashed: true));
        await tester.pump(DivineIconSlash.duration * 0.3);

        // A second tap before the slash has landed.
        await tester.pumpWidget(buildSubject(slashed: false));
        await tester.pump();

        expect(tester.renderObject(slashPaint), partialSlash());
      });

      testWidgets('switches at once under reduced motion', (tester) async {
        await tester.pumpWidget(
          buildSubject(slashed: false, reduceMotion: true),
        );
        await tester.pumpWidget(
          buildSubject(slashed: true, reduceMotion: true),
        );

        expect(tester.hasRunningAnimations, isFalse);
        expect(
          tester.renderObject(slashPaint),
          paints..line(p1: start, p2: end),
        );
        expect(scale(tester), 1);
      });
    });
  });
}
