import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(CameraAudioInput, () {
    group('fromMap', () {
      test('reads the id, name and kind', () {
        expect(
          CameraAudioInput.fromMap(const {
            'id': 'usb',
            'name': 'Wireless GO',
            'type': 'usb',
          }),
          const CameraAudioInput(
            id: 'usb',
            name: 'Wireless GO',
            type: DivineAudioInputType.usb,
          ),
        );
      });

      test('reads a missing name as empty', () {
        expect(
          CameraAudioInput.fromMap(const {'id': 'a', 'type': 'builtIn'})?.name,
          isEmpty,
        );
      });

      test('skips a kind of microphone it does not know', () {
        expect(
          CameraAudioInput.fromMap(const {'id': 'car', 'type': 'carAudio'}),
          isNull,
        );
      });
    });

    test('toString names every value', () {
      expect(
        const CameraAudioInput(
          id: 'bluetooth',
          name: 'Buds',
          type: DivineAudioInputType.bluetooth,
        ).toString(),
        'CameraAudioInput(id: bluetooth, name: Buds, '
        'type: DivineAudioInputType.bluetooth)',
      );
    });
  });
}
