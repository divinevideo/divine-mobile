// ABOUTME: Tests for the watermark layer: where it starts on the canvas, and
// ABOUTME: that a reopened draft shows the same watermark.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/watermark_constants.dart';
import 'package:openvine/models/video_editor/watermark_layer.dart';
import 'package:openvine/widgets/video_editor/video_editor_widget_layer_loader.dart';
import 'package:openvine/widgets/video_editor/watermark/watermark_layer_view.dart';

import '../../../helpers/test_provider_overrides.dart';

void main() {
  const data = WatermarkLayerData(text: 'creator.divine.video');

  group('watermarkWidgetLayer', () {
    testWidgets('sits in the bottom right corner with the margin of a saved '
        "video's watermark", (tester) async {
      const frame = Size(540, 960);
      final layer = watermarkWidgetLayer(data, frameSize: frame);

      // The layer is as wide as `width` and as high as its content makes it.
      await tester.pumpWidget(
        testMaterialApp(
          home: Center(
            child: SizedBox(
              width: layer.width,
              child: FittedBox(child: layer.widget),
            ),
          ),
        ),
      );
      final size = tester.getSize(find.byType(FittedBox));

      final corner =
          frame.center(Offset.zero) +
          layer.offset +
          Offset(size.width / 2, size.height / 2);
      // A frame half as wide as the 1080 the watermark is laid out for.
      const margin = WatermarkConstants.margin / 2;
      expect(corner.dx, moreOrLessEquals(frame.width - margin, epsilon: 0.5));
      expect(corner.dy, moreOrLessEquals(frame.height - margin, epsilon: 0.5));
    });

    test('is found again by its layer', () {
      final layer = watermarkWidgetLayer(data, frameSize: const Size(540, 960));

      expect(WatermarkLayerData.of(layer), data);
    });
  });

  group('videoEditorWidgetLayerLoader', () {
    testWidgets('shows the watermark of a reopened draft', (tester) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: Center(
            child: Builder(
              builder: (_) =>
                  videoEditorWidgetLayerLoader('1', meta: data.toMeta()),
            ),
          ),
        ),
      );

      expect(find.byType(WatermarkLayerView), findsOneWidget);
      expect(find.text('creator.divine.video'), findsOneWidget);
    });
  });
}
