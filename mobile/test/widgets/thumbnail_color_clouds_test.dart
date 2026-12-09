import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/thumbnail_color_clouds.dart';

void main() {
  group(ThumbnailColorClouds, () {
    Future<List<Color>> cloudColors(WidgetTester tester, String seed) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ThumbnailColorClouds(key: ValueKey(seed), seed: seed),
        ),
      );
      final ground = tester.widget<DecoratedBox>(
        find.byType(DecoratedBox).first,
      );
      final gradient =
          (ground.decoration as BoxDecoration).gradient! as RadialGradient;
      return gradient.colors;
    }

    testWidgets('gives neighbouring ids their own palette', (tester) async {
      final first = await cloudColors(tester, 'clip-a');
      final second = await cloudColors(tester, 'clip-b');

      expect(
        VineTheme.darkThumbnailPlaceholderPalettes.map((p) => p.tint),
        containsAll([first.first, second.first]),
      );
      expect(first, isNot(equals(second)));
    });
  });
}
