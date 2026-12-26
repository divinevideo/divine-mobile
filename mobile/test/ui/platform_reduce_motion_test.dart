import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/ui/platform_reduce_motion.dart';

void main() {
  group(PlatformReduceMotion, () {
    late List<bool> seen;

    setUp(() {
      seen = [];
    });

    Widget subject({bool disableAnimations = false}) => MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: PlatformReduceMotion(
        child: Builder(
          builder: (context) {
            seen.add(MediaQuery.disableAnimationsOf(context));
            return const SizedBox();
          },
        ),
      ),
    );

    void setReduceMotion(WidgetTester tester, {required bool value}) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(reduceMotion: value);
    }

    testWidgets("reports iOS's Reduce Motion as disableAnimations", (
      tester,
    ) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      setReduceMotion(tester, value: true);

      await tester.pumpWidget(subject());

      expect(seen.last, isTrue);
    });

    testWidgets("keeps Android's Remove animations", (tester) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      setReduceMotion(tester, value: false);

      await tester.pumpWidget(subject(disableAnimations: true));

      expect(seen.last, isTrue);
    });

    testWidgets('leaves animations on when neither setting is on', (
      tester,
    ) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      setReduceMotion(tester, value: false);

      await tester.pumpWidget(subject());

      expect(seen.last, isFalse);
    });

    testWidgets('follows Reduce Motion when it changes while the app runs', (
      tester,
    ) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      setReduceMotion(tester, value: false);
      await tester.pumpWidget(subject());
      expect(seen.last, isFalse);

      setReduceMotion(tester, value: true);
      await tester.pump();
      expect(seen.last, isTrue);

      setReduceMotion(tester, value: false);
      await tester.pump();
      expect(seen.last, isFalse);
    });
  });
}
