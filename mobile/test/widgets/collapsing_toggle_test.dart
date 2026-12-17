// ABOUTME: Widget tests for CollapsingToggle.
// ABOUTME: Covers its measurements, how it opens and closes, taps, semantics.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/collapsing_toggle.dart';

void main() {
  group(CollapsingToggle, () {
    Widget buildSubject({
      int selected = 0,
      ValueChanged<int>? onChanged,
      bool disableAnimations = false,
      TextDirection textDirection = TextDirection.ltr,
      TextScaler textScaler = TextScaler.noScaling,
      double maxWidth = 370,
      String firstLabel = 'First',
    }) {
      return MaterialApp(
        theme: VineTheme.theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            disableAnimations: disableAnimations,
            textScaler: textScaler,
          ),
          child: Directionality(
            textDirection: textDirection,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: maxWidth,
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: CollapsingToggle<int>(
                    segments: [
                      CollapsingSegment(
                        value: 0,
                        label: firstLabel,
                        icon: DivineIconName.users,
                      ),
                      const CollapsingSegment(
                        value: 1,
                        label: 'Second',
                        icon: DivineIconName.play,
                      ),
                    ],
                    selected: selected,
                    onChanged: onChanged ?? (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final toggle = find.byType(CollapsingToggle<int>);
    final pill = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == VineTheme.primary,
    );
    Finder icon(DivineIconName name) => find.byWidgetPredicate(
      (widget) => widget is DivineIcon && widget.icon == name,
    );
    final firstIcon = icon(DivineIconName.users);
    final secondIcon = icon(DivineIconName.play);

    group('renders', () {
      testWidgets('shows only the chosen label, and every icon', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        expect(find.text('First'), findsOneWidget);
        expect(find.text('Second'), findsNothing);
        expect(firstIcon, findsOneWidget);
        expect(secondIcon, findsOneWidget);
      });

      testWidgets('matches the measurements of the design', (tester) async {
        await tester.pumpWidget(buildSubject());

        final label = tester.getRect(find.text('First'));
        final pillRect = tester.getRect(pill);
        final toggleRect = tester.getRect(toggle);
        expect(pillRect.left, 4);
        expect(pillRect.top, 4);
        expect(pillRect.height, 40);
        expect(tester.getRect(firstIcon), const Rect.fromLTWH(20, 12, 24, 24));
        expect(label.left, 52);
        expect(pillRect.right, moreOrLessEquals(label.right + 20));
        expect(
          tester.getRect(secondIcon).left,
          moreOrLessEquals(pillRect.right + 4 + 12),
        );
        expect(
          toggleRect.right,
          moreOrLessEquals(tester.getRect(secondIcon).right + 12 + 8),
        );
        expect(toggleRect.height, CollapsingToggle.height);
      });

      testWidgets('keeps the space at the start when the last is chosen', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(selected: 1));

        expect(tester.getRect(firstIcon), const Rect.fromLTWH(20, 12, 24, 24));
        expect(tester.getRect(pill).left, 60);
        expect(
          tester.getRect(pill).right,
          moreOrLessEquals(tester.getRect(toggle).right - 4),
        );
        expect(tester.getRect(secondIcon).left, 76);
      });

      testWidgets('mirrors itself in RTL', (tester) async {
        await tester.pumpWidget(buildSubject(textDirection: TextDirection.rtl));

        expect(tester.getRect(toggle).right, 370);
        expect(tester.getRect(pill).right, moreOrLessEquals(366));
        expect(
          tester.getCenter(secondIcon).dx,
          lessThan(tester.getCenter(firstIcon).dx),
        );
      });

      testWidgets('cuts a label short rather than overflow', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            firstLabel: 'A label much longer than the room there is for it',
            maxWidth: 240,
            textScaler: const TextScaler.linear(3),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(tester.getSize(toggle).width, lessThanOrEqualTo(240));
        expect(tester.getSize(toggle).height, CollapsingToggle.height);
      });
    });

    group('changing the choice', () {
      testWidgets('stretches the pill on the way, with the edge in front '
          'ahead', (tester) async {
        await tester.pumpWidget(buildSubject());
        final before = tester.getRect(pill);
        await tester.pumpWidget(buildSubject(selected: 1));
        await tester.pump(CollapsingToggle.transitionDuration * 0.4);

        final partway = tester.getRect(pill);
        expect(partway.width, greaterThan(before.width));

        await tester.pumpAndSettle();
        expect(partway.width, greaterThan(tester.getRect(pill).width));
      });

      testWidgets('opens the new label while the old one closes', (
        tester,
      ) async {
        double openOf(String label) => tester
            .widget<Align>(
              find
                  .ancestor(of: find.text(label), matching: find.byType(Align))
                  .first,
            )
            .widthFactor!;
        await tester.pumpWidget(buildSubject());
        await tester.pumpWidget(buildSubject(selected: 1));
        await tester.pump(CollapsingToggle.transitionDuration * 0.25);
        final early = openOf('Second');
        expect(early, inExclusiveRange(0, 1));
        expect(openOf('First'), moreOrLessEquals(1 - early));

        await tester.pump(CollapsingToggle.transitionDuration * 0.25);
        expect(openOf('Second'), greaterThan(early));

        await tester.pumpAndSettle();
        expect(find.text('First'), findsNothing);
        expect(openOf('Second'), 1);
      });

      testWidgets('turns round from where it is', (tester) async {
        await tester.pumpWidget(buildSubject());
        final resting = tester.getRect(pill);
        await tester.pumpWidget(buildSubject(selected: 1));
        await tester.pump(CollapsingToggle.transitionDuration ~/ 2);
        final halfway = tester.getRect(pill);
        expect(halfway.left, greaterThan(resting.left));

        await tester.pumpWidget(buildSubject());
        expect(tester.getRect(pill), rectMoreOrLessEquals(halfway));

        await tester.pumpAndSettle();
        expect(tester.getRect(pill), resting);
      });

      testWidgets('happens at once under reduced motion', (tester) async {
        await tester.pumpWidget(buildSubject(disableAnimations: true));
        await tester.pumpWidget(
          buildSubject(selected: 1, disableAnimations: true),
        );
        await tester.pump();

        expect(tester.getRect(pill).left, 60);
        expect(find.text('First'), findsNothing);
        expect(find.text('Second'), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('reports the value of a tapped icon', (tester) async {
        int? received;
        await tester.pumpWidget(buildSubject(onChanged: (v) => received = v));

        await tester.tap(secondIcon);

        expect(received, 1);
      });

      testWidgets('paints nothing over the toggle while it is pressed', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        final atRest = await captureImage(
          tester.element(find.byType(CollapsingToggle<int>)),
        );
        addTearDown(atRest.dispose);

        final press = await tester.startGesture(
          tester.getCenter(secondIcon),
        );
        await tester.pump(kPressTimeout);
        await tester.pump(const Duration(milliseconds: 200));

        await expectLater(
          find.byType(CollapsingToggle<int>),
          matchesReferenceImage(atRest),
        );
        await press.cancel();
      });
    });

    group('accessibility', () {
      testWidgets('names every segment, label shown or not', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildSubject());

        expect(
          tester.getSemantics(find.bySemanticsLabel('First')),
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
          tester.getSemantics(find.bySemanticsLabel('Second')),
          matchesSemantics(
            label: 'Second',
            isButton: true,
            isFocusable: true,
            hasSelectedState: true,
            hasFocusAction: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });

      testWidgets('gives every segment a 48px target', (tester) async {
        await tester.pumpWidget(buildSubject());

        final target = tester.getSize(
          find.ancestor(of: secondIcon, matching: find.byType(InkWell)),
        );
        expect(target.width, greaterThanOrEqualTo(48));
        expect(target.height, greaterThanOrEqualTo(48));
      });
    });
  });
}
