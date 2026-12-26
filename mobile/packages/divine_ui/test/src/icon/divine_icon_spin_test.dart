import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(DivineIconSpin, () {
    Widget buildSubject({
      required bool spin,
      double turns = 0.5,
      bool reduceMotion = false,
    }) {
      return MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: DivineIconSpin(
            spin: spin,
            turns: turns,
            child: const SizedBox.square(dimension: 24),
          ),
        ),
      );
    }

    AnimatedRotation rotation(WidgetTester tester) =>
        tester.widget<AnimatedRotation>(find.byType(AnimatedRotation));

    testWidgets('does not spin on the first build', (tester) async {
      await tester.pumpWidget(buildSubject(spin: true));

      expect(rotation(tester).turns, 0);
    });

    testWidgets('turns by turns each time spin becomes true', (tester) async {
      await tester.pumpWidget(buildSubject(spin: false));
      await tester.pumpWidget(buildSubject(spin: true));

      expect(rotation(tester).turns, 0.5);
      expect(rotation(tester).duration, DivineIconSpin.duration);

      // Ending the action does not turn it back.
      await tester.pumpWidget(buildSubject(spin: false));
      expect(rotation(tester).turns, 0.5);

      await tester.pumpWidget(buildSubject(spin: true));
      expect(rotation(tester).turns, 1);
    });

    testWidgets('turns counter-clockwise for negative turns', (tester) async {
      await tester.pumpWidget(buildSubject(spin: false, turns: -0.5));
      await tester.pumpWidget(buildSubject(spin: true, turns: -0.5));

      expect(rotation(tester).turns, -0.5);
    });

    testWidgets('turns at once under reduced motion', (tester) async {
      await tester.pumpWidget(buildSubject(spin: false, reduceMotion: true));
      await tester.pumpWidget(buildSubject(spin: true, reduceMotion: true));

      expect(rotation(tester).turns, 0.5);
      expect(rotation(tester).duration, Duration.zero);
    });
  });
}
