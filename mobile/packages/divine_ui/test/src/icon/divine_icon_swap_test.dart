import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(DivineIconSwap, () {
    const oldIcon = SizedBox.square(key: Key('old'), dimension: 24);
    const newIcon = SizedBox.square(key: Key('new'), dimension: 24);

    Widget buildSubject({
      required Object swapKey,
      required Widget child,
      bool reduceMotion = false,
      DivineIconSwapTransitionBuilder transitionBuilder =
          DivineIconSwap.popTransition,
    }) {
      return MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: DivineIconSwap(
              swapKey: swapKey,
              transitionBuilder: transitionBuilder,
              child: child,
            ),
          ),
        ),
      );
    }

    double opacityOf(WidgetTester tester, Key key) => tester
        .widget<Opacity>(
          find.ancestor(of: find.byKey(key), matching: find.byType(Opacity)),
        )
        .opacity;

    testWidgets('shows only the current icon at rest', (tester) async {
      await tester.pumpWidget(buildSubject(swapKey: 'a', child: oldIcon));

      expect(find.byKey(const Key('old')), findsOneWidget);
      expect(opacityOf(tester, const Key('old')), 1);
    });

    testWidgets('fades the old icon out while the new one comes in', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(swapKey: 'a', child: oldIcon));
      await tester.pumpWidget(buildSubject(swapKey: 'b', child: newIcon));
      await tester.pump(DivineIconSwap.duration * 0.25);

      expect(opacityOf(tester, const Key('old')), inExclusiveRange(0, 1));
      expect(opacityOf(tester, const Key('new')), inExclusiveRange(0, 1));

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('old')), findsNothing);
      expect(opacityOf(tester, const Key('new')), 1);
    });

    testWidgets('updates the icon in place under the same key', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(swapKey: 'a', child: oldIcon));
      await tester.pumpWidget(buildSubject(swapKey: 'a', child: newIcon));

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byKey(const Key('old')), findsNothing);
      expect(find.byKey(const Key('new')), findsOneWidget);
    });

    testWidgets('swaps at once under reduced motion', (tester) async {
      await tester.pumpWidget(
        buildSubject(swapKey: 'a', child: oldIcon, reduceMotion: true),
      );
      await tester.pumpWidget(
        buildSubject(swapKey: 'b', child: newIcon, reduceMotion: true),
      );

      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byKey(const Key('old')), findsNothing);
      expect(opacityOf(tester, const Key('new')), 1);
    });

    testWidgets('draws both sides through a custom transition', (
      tester,
    ) async {
      final calls = <(Key?, bool)>[];
      Widget record(Widget child, double progress, {required bool incoming}) {
        calls.add((child.key, incoming));
        return child;
      }

      await tester.pumpWidget(
        buildSubject(swapKey: 'a', child: oldIcon, transitionBuilder: record),
      );
      await tester.pumpWidget(
        buildSubject(swapKey: 'b', child: newIcon, transitionBuilder: record),
      );

      expect(calls, contains((const Key('old'), false)));
      expect(calls, contains((const Key('new'), true)));
    });
  });
}
