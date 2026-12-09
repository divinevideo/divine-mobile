import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(CameraManualFocus, () {
    group('fromMap', () {
      test('reads the position', () {
        const focus = CameraManualFocus(position: 0.25);

        expect(CameraManualFocus.fromMap(focus.toMap()), focus);
      });

      test('leaves a missing position to autofocus', () {
        expect(
          CameraManualFocus.fromMap(const {}),
          const CameraManualFocus(),
        );
      });
    });

    group('toString', () {
      test('names the position', () {
        expect(
          const CameraManualFocus(position: 1).toString(),
          contains('position: 1'),
        );
      });
    });
  });
}
