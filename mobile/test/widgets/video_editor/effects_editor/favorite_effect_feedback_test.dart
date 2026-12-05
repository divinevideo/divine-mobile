import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/video_editor/effects_editor/favorite_effect_feedback.dart';

void main() {
  group(FavoritePop, () {
    const child = SizedBox.square(key: Key('star'), dimension: 16);

    Widget buildWidget({required bool isFavorite, bool reduceMotion = false}) {
      return MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Center(
          child: FavoritePop(isFavorite: isFavorite, child: child),
        ),
      );
    }

    /// How much the star is scaled now.
    double scaleOf(WidgetTester tester) => tester
        .widget<Transform>(
          find.ancestor(
            of: find.byKey(const Key('star')),
            matching: find.byType(Transform),
          ),
        )
        .transform
        .getMaxScaleOnAxis();

    /// The ring that spreads from the star while it pops.
    Finder ring() => find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );

    testWidgets('pops with a spreading ring when the effect is starred, and '
        'settles back', (tester) async {
      await tester.pumpWidget(buildWidget(isFavorite: false));

      await tester.pumpWidget(buildWidget(isFavorite: true));
      await tester.pump(const Duration(milliseconds: 150));

      expect(scaleOf(tester), greaterThan(1.2));
      expect(ring(), findsOneWidget);

      await tester.pumpAndSettle();
      expect(scaleOf(tester), 1);
      expect(ring(), findsNothing);
    });

    testWidgets('stays still when built a favourite already', (tester) async {
      await tester.pumpWidget(buildWidget(isFavorite: true));
      await tester.pump(const Duration(milliseconds: 150));

      expect(scaleOf(tester), 1);
      expect(ring(), findsNothing);
    });

    testWidgets('stays still when the system asks for reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildWidget(isFavorite: false, reduceMotion: true),
      );

      await tester.pumpWidget(
        buildWidget(isFavorite: true, reduceMotion: true),
      );
      await tester.pump(const Duration(milliseconds: 150));

      expect(scaleOf(tester), 1);
      expect(ring(), findsNothing);
    });
  });
}
