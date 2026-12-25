// ABOUTME: Widget tests for the shared SegmentedToggle.
// ABOUTME: Covers where the pill sits, taps, badges and semantics.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/segmented_toggle.dart';

void main() {
  group(SegmentedToggle, () {
    Widget buildSubject({
      int selected = 0,
      ValueChanged<int>? onChanged,
      int badgeCount = 0,
      bool disableAnimations = false,
      TextDirection textDirection = TextDirection.ltr,
    }) {
      return MaterialApp(
        theme: VineTheme.theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Directionality(
            textDirection: textDirection,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 370,
                child: SegmentedToggle<int>(
                  segments: [
                    const ToggleSegment(value: 0, label: 'First'),
                    ToggleSegment(
                      value: 1,
                      label: 'Second',
                      badgeCount: badgeCount,
                    ),
                  ],
                  selected: selected,
                  onChanged: onChanged ?? (_) {},
                ),
              ),
            ),
          ),
        ),
      );
    }

    final pill = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == VineTheme.primary,
    );

    group('renders', () {
      testWidgets('puts the pill 4px inside the chosen segment', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        expect(tester.getRect(pill), const Rect.fromLTWH(4, 4, 177, 40));
      });

      testWidgets('slides the pill to a newly chosen segment', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpWidget(buildSubject(selected: 1));
        await tester.pump(SegmentedToggle.transitionDuration ~/ 2);
        expect(tester.getRect(pill).left, inExclusiveRange(4, 189));

        await tester.pumpAndSettle();
        expect(tester.getRect(pill), const Rect.fromLTWH(189, 4, 177, 40));
      });

      testWidgets('stretches the pill on the way, led by its front edge', (
        tester,
      ) async {
        for (final (from, to) in [(0, 1), (1, 0)]) {
          await tester.pumpWidget(buildSubject(selected: from));
          await tester.pumpAndSettle();
          final resting = tester.getRect(pill);

          await tester.pumpWidget(buildSubject(selected: to));
          await tester.pump(SegmentedToggle.transitionDuration ~/ 3);

          final moving = tester.getRect(pill);
          final left = (moving.left - resting.left).abs();
          final right = (moving.right - resting.right).abs();
          expect(moving.width, greaterThan(resting.width));
          expect(
            to > from ? right : left,
            greaterThan(to > from ? left : right),
          );
        }
      });

      testWidgets('colors each label by whether the pill is under it', (
        tester,
      ) async {
        Color? colorOf(String label) =>
            tester.widget<Text>(find.text(label)).style?.color;
        await tester.pumpWidget(buildSubject());
        final unselected = colorOf('Second');
        expect(colorOf('First'), VineTheme.onPrimaryButton);
        expect(unselected, isNot(VineTheme.onPrimaryButton));

        // A third of the way the pill is stretched under both.
        await tester.pumpWidget(buildSubject(selected: 1));
        await tester.pump(SegmentedToggle.transitionDuration * 0.36);
        expect(colorOf('First'), VineTheme.onPrimaryButton);
        expect(colorOf('Second'), VineTheme.onPrimaryButton);

        await tester.pumpAndSettle();
        expect(colorOf('First'), unselected);
        expect(colorOf('Second'), VineTheme.onPrimaryButton);
      });

      testWidgets('turns the pill round from where it is', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpWidget(buildSubject(selected: 1));
        await tester.pump(SegmentedToggle.transitionDuration ~/ 2);
        final halfway = tester.getRect(pill);
        expect(halfway.left, greaterThan(4));

        await tester.pumpWidget(buildSubject());
        expect(tester.getRect(pill), rectMoreOrLessEquals(halfway));

        await tester.pumpAndSettle();
        expect(tester.getRect(pill), const Rect.fromLTWH(4, 4, 177, 40));
      });

      testWidgets('moves the pill at once under reduced motion', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(disableAnimations: true));
        await tester.pumpWidget(
          buildSubject(selected: 1, disableAnimations: true),
        );
        await tester.pump();

        expect(tester.getRect(pill).left, 189);
      });

      testWidgets('draws the outline around its 48px, not inside them', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(SegmentedToggle<int>),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final border = (box.decoration as BoxDecoration).border! as Border;
        expect(border.top.strokeAlign, BorderSide.strokeAlignOutside);
        expect(
          tester.getSize(find.byType(SegmentedToggle<int>)).height,
          SegmentedToggle.height,
        );
      });

      testWidgets(
        'centers the labels as Figma does, even when the same word was '
        'laid out elsewhere with a taller line',
        (tester) async {
          final elsewhere = TextPainter(
            text: TextSpan(text: 'First', style: VineTheme.titleMediumFont()),
            textDirection: TextDirection.ltr,
          )..layout();
          addTearDown(elsewhere.dispose);

          await tester.pumpWidget(buildSubject());

          final label = tester.renderObject<RenderParagraph>(
            find.text('First'),
          );
          final baseline =
              tester.getTopLeft(find.text('First')).dy +
              label.getDryBaseline(label.constraints, TextBaseline.alphabetic)!;
          // Figma: a 24px line at y 12, its baseline 17.28px down.
          expect(baseline, moreOrLessEquals(29.28, epsilon: 0.2));
        },
      );

      testWidgets('mirrors the segments and the pill in RTL', (tester) async {
        await tester.pumpWidget(buildSubject(textDirection: TextDirection.rtl));

        expect(tester.getRect(pill).left, 189);
        expect(tester.getCenter(find.text('First')).dx, greaterThan(185));
      });
    });

    group('interactions', () {
      testWidgets('reports the value of the tapped segment', (tester) async {
        int? received;
        await tester.pumpWidget(buildSubject(onChanged: (v) => received = v));

        await tester.tap(find.text('Second'));

        expect(received, 1);
      });

      testWidgets('reports the value of a keyboard-activated segment', (
        tester,
      ) async {
        int? received;
        await tester.pumpWidget(buildSubject(onChanged: (v) => received = v));

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);

        expect(received, 1);
      });

      testWidgets('paints nothing over the toggle while it is pressed', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        final atRest = await captureImage(
          tester.element(find.byType(SegmentedToggle<int>)),
        );
        addTearDown(atRest.dispose);

        final press = await tester.startGesture(
          tester.getCenter(find.text('Second')),
        );
        await tester.pump(kPressTimeout);
        await tester.pump(const Duration(milliseconds: 200));

        await expectLater(
          find.byType(SegmentedToggle<int>),
          matchesReferenceImage(atRest),
        );
        await press.cancel();
      });
    });

    group('accessibility', () {
      testWidgets('reads each label once, with its choice and badge', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildSubject(badgeCount: 5));

        expect(
          tester.getSemantics(find.text('First')),
          matchesSemantics(
            label: 'First',
            isButton: true,
            isFocusable: true,
            hasSelectedState: true,
            isSelected: true,
            hasFocusAction: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(find.text('Second')),
          matchesSemantics(
            label: 'Second\n5',
            isButton: true,
            isFocusable: true,
            hasSelectedState: true,
            hasFocusAction: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });
    });
  });
}
