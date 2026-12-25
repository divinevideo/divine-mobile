// ABOUTME: Tests that a take's picture shows through the look it was recorded
// ABOUTME: with, and as it is without one.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/widgets/video_clip/capture_look_filtered.dart';

void main() {
  group(CaptureLookFiltered, () {
    const picture = SizedBox(width: 10, height: 10);

    testWidgets('shows the picture through the look', (tester) async {
      const look = CaptureLook(filter: 'Clarendon', contrast: 0.1);
      await tester.pumpWidget(
        const CaptureLookFiltered(look: look, child: picture),
      );

      final filtered = tester.widget<ColorFiltered>(find.byType(ColorFiltered));
      expect(filtered.colorFilter, ColorFilter.matrix(look.previewMatrix!));
      expect(
        find.descendant(
          of: find.byType(ColorFiltered),
          matching: find.byWidget(picture),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows the picture as it is without a look', (tester) async {
      await tester.pumpWidget(
        const CaptureLookFiltered(look: null, child: picture),
      );

      expect(find.byType(ColorFiltered), findsNothing);
      expect(find.byWidget(picture), findsOneWidget);
    });

    testWidgets('shows the picture as it is for a neutral look', (
      tester,
    ) async {
      await tester.pumpWidget(
        const CaptureLookFiltered(look: CaptureLook(), child: picture),
      );

      expect(find.byType(ColorFiltered), findsNothing);
    });
  });
}
