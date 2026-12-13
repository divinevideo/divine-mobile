import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/accessibility_guidelines.dart';

void main() {
  group(DivineChoiceChip, () {
    Widget buildWidget({
      bool isSelected = false,
      VoidCallback? onSelected,
    }) {
      return MaterialApp(
        theme: VineTheme.theme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: Wrap(
                spacing: 8,
                children: [
                  DivineChoiceChip(
                    label: 'Daylight',
                    isSelected: isSelected,
                    onSelected: onSelected,
                  ),
                  DivineChoiceChip(
                    label: 'Cloudy',
                    isSelected: !isSelected,
                    onSelected: onSelected,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    group('renders', () {
      testWidgets('sits beside the next chip, sized to its label', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(onSelected: () {}));

        final daylight = tester.getRect(find.text('Daylight'));
        final cloudy = tester.getRect(find.text('Cloudy'));
        expect(cloudy.top, daylight.top);
        expect(cloudy.left, greaterThan(daylight.right));
      });

      testWidgets('dims while disabled', (tester) async {
        await tester.pumpWidget(buildWidget());

        final opacity = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.text('Daylight'),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(opacity.opacity, DivineChoiceChip.disabledOpacity);
      });
    });

    group('interactions', () {
      testWidgets('a tap reports the choice', (tester) async {
        var taps = 0;
        await tester.pumpWidget(buildWidget(onSelected: () => taps++));

        await tester.tap(find.text('Daylight'));

        expect(taps, 1);
      });

      testWidgets('a tap just above the pill still reports it', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(buildWidget(onSelected: () => taps++));
        final chip = tester.getRect(
          find.widgetWithText(DivineChoiceChip, 'Daylight'),
        );

        await tester.tapAt(Offset(chip.center.dx, chip.top + 2));

        expect(taps, 1);
      });
    });

    group('accessibility', () {
      testWidgets('announces the label and whether it is chosen', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildWidget(isSelected: true, onSelected: () {}),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Daylight')),
          matchesSemantics(
            label: 'Daylight',
            isButton: true,
            hasSelectedState: true,
            isSelected: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });

      testWidgets('keeps 48px tap targets', (tester) async {
        await tester.pumpWidget(buildWidget(onSelected: () {}));

        await expectMeetsAccessibilityGuidelines(tester);
      });
    });
  });
}
