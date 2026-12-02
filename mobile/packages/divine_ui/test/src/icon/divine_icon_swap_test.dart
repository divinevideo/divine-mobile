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

    /// At rest the icon has neither, so it keeps no compositing layer.
    void expectDrawnAsIs(Key key) {
      expect(
        find.ancestor(of: find.byKey(key), matching: find.byType(Opacity)),
        findsNothing,
      );
      expect(
        find.ancestor(of: find.byKey(key), matching: find.byType(Transform)),
        findsNothing,
      );
    }

    testWidgets('shows only the current icon, as it is, at rest', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(swapKey: 'a', child: oldIcon));

      expect(find.byKey(const Key('old')), findsOneWidget);
      expectDrawnAsIs(const Key('old'));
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
      expect(find.byKey(const Key('new')), findsOneWidget);
      expectDrawnAsIs(const Key('new'));
    });

    testWidgets("keeps the current icon's state through a swap", (
      tester,
    ) async {
      var created = 0;
      await tester.pumpWidget(
        buildSubject(swapKey: 'a', child: _CountsStates(() => created++)),
      );
      await tester.pumpWidget(
        buildSubject(swapKey: 'b', child: _CountsStates(() => created++)),
      );
      await tester.pumpAndSettle();

      // One for the icon showing throughout, one for the copy fading out.
      expect(created, 2);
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
      expectDrawnAsIs(const Key('new'));
    });

    group('turnTransition', () {
      Finder rotationOf(Key key) =>
          find.ancestor(of: find.byKey(key), matching: find.byType(Transform));

      /// The sine of the angle the icon under [key] is turned by: negative
      /// while it turns clockwise into place, positive counter-clockwise.
      double sineOf(WidgetTester tester, Key key) =>
          tester.widget<Transform>(rotationOf(key)).transform.storage[1];

      testWidgets('turns the new icon into place and hides the old one', (
        tester,
      ) async {
        final transition = DivineIconSwap.turnTransition(turns: 0.5);
        await tester.pumpWidget(
          buildSubject(
            swapKey: 'a',
            child: oldIcon,
            transitionBuilder: transition,
          ),
        );
        await tester.pumpWidget(
          buildSubject(
            swapKey: 'b',
            child: newIcon,
            transitionBuilder: transition,
          ),
        );
        await tester.pump(DivineIconSwap.duration * 0.25);

        expect(find.byKey(const Key('old')), findsNothing);
        expect(sineOf(tester, const Key('new')), lessThan(0));

        await tester.pumpAndSettle();

        expect(rotationOf(const Key('new')), findsNothing);
      });

      testWidgets('turns counter-clockwise for negative turns', (
        tester,
      ) async {
        final transition = DivineIconSwap.turnTransition(turns: -0.5);
        await tester.pumpWidget(
          buildSubject(
            swapKey: 'a',
            child: oldIcon,
            transitionBuilder: transition,
          ),
        );
        await tester.pumpWidget(
          buildSubject(
            swapKey: 'b',
            child: newIcon,
            transitionBuilder: transition,
          ),
        );
        await tester.pump(DivineIconSwap.duration * 0.25);

        expect(sineOf(tester, const Key('new')), greaterThan(0));
      });
    });

    testWidgets('draws both sides through a custom transition', (
      tester,
    ) async {
      Widget tag(Widget child, double progress, {required bool incoming}) =>
          KeyedSubtree(key: ValueKey(incoming ? 'in' : 'out'), child: child);

      await tester.pumpWidget(
        buildSubject(swapKey: 'a', child: oldIcon, transitionBuilder: tag),
      );
      await tester.pumpWidget(
        buildSubject(swapKey: 'b', child: newIcon, transitionBuilder: tag),
      );

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('out')),
          matching: find.byKey(const Key('old')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('in')),
          matching: find.byKey(const Key('new')),
        ),
        findsOneWidget,
      );
    });
  });
}

class _CountsStates extends StatefulWidget {
  const _CountsStates(this.onCreate);

  final VoidCallback onCreate;

  @override
  State<_CountsStates> createState() => _CountsStatesState();
}

class _CountsStatesState extends State<_CountsStates> {
  @override
  void initState() {
    super.initState();
    widget.onCreate();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 24);
}
