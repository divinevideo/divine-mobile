import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(DivineIconWiggle, () {
    Widget buildSubject({
      required Object trigger,
      DivineIconWiggleStyle style = DivineIconWiggleStyle.rotate,
      bool enabled = true,
      bool reduceMotion = false,
    }) {
      return MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: DivineIconWiggle(
            trigger: trigger,
            style: style,
            enabled: enabled,
            child: const SizedBox.square(dimension: 24),
          ),
        ),
      );
    }

    double angle(WidgetTester tester) {
      final transform = tester
          .widget<Transform>(
            find.descendant(
              of: find.byType(DivineIconWiggle),
              matching: find.byType(Transform),
            ),
          )
          .transform;
      // The rotation's sine sits in the matrix's second row, first column.
      return transform.entry(1, 0);
    }

    double shift(WidgetTester tester) => tester
        .widget<FractionalTranslation>(find.byType(FractionalTranslation))
        .translation
        .dx;

    testWidgets('rocks the icon when the trigger changes and settles', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(trigger: 0));
      expect(angle(tester), 0);

      await tester.pumpWidget(buildSubject(trigger: 1));
      await tester.pump(DivineIconWiggle.duration * 0.1);
      expect(angle(tester), isNot(0));

      await tester.pumpAndSettle();
      expect(angle(tester), 0);
    });

    testWidgets('shakes the icon sideways and settles', (tester) async {
      await tester.pumpWidget(
        buildSubject(trigger: 0, style: DivineIconWiggleStyle.sideways),
      );
      await tester.pumpWidget(
        buildSubject(trigger: 1, style: DivineIconWiggleStyle.sideways),
      );
      await tester.pump(DivineIconWiggle.duration * 0.1);
      expect(shift(tester), isNot(0));

      await tester.pumpAndSettle();
      expect(shift(tester), 0);
    });

    testWidgets('stays still for a change while disabled', (tester) async {
      await tester.pumpWidget(buildSubject(trigger: 0));
      await tester.pumpWidget(buildSubject(trigger: 1, enabled: false));

      expect(tester.hasRunningAnimations, isFalse);
      expect(angle(tester), 0);
    });

    testWidgets('stays still under reduced motion', (tester) async {
      await tester.pumpWidget(buildSubject(trigger: 0, reduceMotion: true));
      await tester.pumpWidget(buildSubject(trigger: 1, reduceMotion: true));

      expect(tester.hasRunningAnimations, isFalse);
      expect(angle(tester), 0);
    });
  });
}
