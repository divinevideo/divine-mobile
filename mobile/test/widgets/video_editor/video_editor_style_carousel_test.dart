// ABOUTME: Tests for VideoEditorStyleCarousel: when it says a style is picked
// ABOUTME: and when it rests, what it announces, and holding it still.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/video_editor_style_carousel.dart';

void main() {
  group(VideoEditorStyleCarousel, () {
    const styles = ['one', 'two', 'three'];
    late List<String> picks;
    late int settled;

    setUp(() {
      picks = [];
      settled = 0;
    });

    /// Shows the carousel, which [isHeld] keeps from moving.
    Future<void> pump(WidgetTester tester, {bool isHeld = false}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) =>
                    VideoEditorStyleCarousel<String>(
                      styles: styles,
                      picked: picks.lastOrNull ?? styles.first,
                      onPicked: isHeld
                          ? null
                          : (style) => setState(() => picks.add(style)),
                      onSettled: () => settled++,
                      semanticLabel: 'Style',
                      nameOf: (style) => style.toUpperCase(),
                      descriptionOf: (style) => 'about $style',
                      styleBuilder: (context, style, {required isPicked}) =>
                          Text('$style picture'),
                    ),
              ),
            ),
          ),
        );

    testWidgets('picks a style on the way and rests on it once', (
      tester,
    ) async {
      await pump(tester);

      final swipe = await tester.startGesture(
        tester.getCenter(find.byType(PageView)),
      );
      await swipe.moveBy(const Offset(-30, 0));
      await swipe.moveBy(const Offset(-200, 0));
      await tester.pump();
      expect(picks, ['two']);
      expect(settled, 0);

      await swipe.up();
      await tester.pumpAndSettle();
      expect(picks, ['two']);
      expect(settled, 1);
    });

    testWidgets('rests again after a swipe there and back', (tester) async {
      await pump(tester);

      final swipe = await tester.startGesture(
        tester.getCenter(find.byType(PageView)),
      );
      await swipe.moveBy(const Offset(-30, 0));
      await swipe.moveBy(const Offset(-200, 0));
      await swipe.moveBy(const Offset(200, 0));
      await swipe.up();
      await tester.pumpAndSettle();

      expect(picks, ['two', 'one']);
      expect(settled, 1);
    });

    testWidgets('does not say it rests after a swipe that picks nothing', (
      tester,
    ) async {
      await pump(tester);

      await tester.drag(find.byType(PageView), const Offset(-60, 0));
      await tester.pumpAndSettle();

      expect(picks, isEmpty);
      expect(settled, 0);
    });

    testWidgets('rests on a neighbour that is tapped', (tester) async {
      await pump(tester);

      await tester.tap(find.text('two picture'));
      await tester.pumpAndSettle();

      expect(picks, ['two']);
      expect(settled, 1);
      expect(find.text('TWO'), findsOneWidget);
      expect(find.text('about two'), findsOneWidget);
    });

    testWidgets('is one adjustable value to a screen reader', (tester) async {
      await pump(tester);
      final node = find.bySemanticsLabel('Style');

      expect(
        tester.getSemantics(node),
        isSemantics(
          value: 'ONE',
          hint: 'about one',
          increasedValue: 'TWO',
          decreasedValue: 'THREE',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );

      tester.semantics.performAction(
        find.semantics.byLabel('Style'),
        SemanticsAction.decrease,
      );
      await tester.pumpAndSettle();
      expect(picks, ['three']);
    });

    testWidgets('stands still while it is held', (tester) async {
      await pump(tester, isHeld: true);

      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('two picture'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('ONE'), findsOneWidget);
      expect(settled, 0);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Style')),
        isSemantics(hasIncreaseAction: false, hasDecreaseAction: false),
      );
    });

    testWidgets('goes back to the picked style when held on the way', (
      tester,
    ) async {
      await pump(tester);
      final swipe = await tester.startGesture(
        tester.getCenter(find.byType(PageView)),
      );
      await swipe.moveBy(const Offset(-30, 0));
      await swipe.moveBy(const Offset(-80, 0));
      await tester.pump();
      final moved = tester.getCenter(find.text('one picture')).dx;

      await pump(tester, isHeld: true);
      await swipe.up();
      await tester.pumpAndSettle();

      final rested = tester.getCenter(find.text('one picture')).dx;
      expect(rested, greaterThan(moved));
      expect(rested, moreOrLessEquals(400, epsilon: 1));
    });
  });
}
