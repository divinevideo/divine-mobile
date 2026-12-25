import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_editor/mask_editor/mask_points_canvas.dart';

void main() {
  group('hitMaskPoint', () {
    const square = [
      Offset(100, 100),
      Offset(200, 100),
      Offset(200, 200),
      Offset(100, 200),
    ];

    test('picks the closest point within reach', () {
      expect(hitMaskPoint(square, const Offset(190, 112)), (
        index: 1,
        isOnEdge: false,
      ));
      expect(
        hitMaskPoint(const [Offset.zero, Offset(20, 0)], const Offset(12, 0)),
        (index: 1, isOnEdge: false),
      );
    });

    test('picks the handle in the middle of an edge, the last one back to the '
        'first point included', () {
      expect(hitMaskPoint(square, const Offset(150, 95)), (
        index: 0,
        isOnEdge: true,
      ));
      expect(hitMaskPoint(square, const Offset(105, 150)), (
        index: 3,
        isOnEdge: true,
      ));
    });

    test('offers no handle on an edge too short for one', () {
      const small = [Offset(100, 100), Offset(150, 100), Offset(125, 150)];

      expect(maskEdgeHandles(small).map((handle) => handle.$1), isEmpty);
      expect(hitMaskPoint(small, const Offset(124, 100))?.isOnEdge, isFalse);
    });

    test('picks nothing on open canvas', () {
      expect(hitMaskPoint(square, const Offset(150, 150)), isNull);
      expect(hitMaskPoint(const [], const Offset(150, 150)), isNull);
    });
  });
}
