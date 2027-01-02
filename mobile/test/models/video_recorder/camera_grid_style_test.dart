// ABOUTME: Tests reading the recorder's saved grid lines back.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_recorder/camera_grid_style.dart';

void main() {
  group(CameraGridStyle, () {
    group('fromName', () {
      for (final style in CameraGridStyle.values) {
        test('reads ${style.name} back', () {
          expect(CameraGridStyle.fromName(style.name), equals(style));
        });
      }

      test('falls back to thirds for none or an unknown name', () {
        expect(CameraGridStyle.fromName(null), equals(CameraGridStyle.thirds));
        expect(
          CameraGridStyle.fromName('golden'),
          equals(CameraGridStyle.thirds),
        );
      });
    });
  });
}
