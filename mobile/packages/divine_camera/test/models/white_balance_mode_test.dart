import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(DivineWhiteBalanceMode, () {
    group('fromNativeString', () {
      test('round-trips every mode', () {
        for (final mode in DivineWhiteBalanceMode.values) {
          expect(
            DivineWhiteBalanceMode.fromNativeString(mode.toNativeString()),
            mode,
          );
        }
      });

      test('falls back to auto for an unknown string', () {
        expect(
          DivineWhiteBalanceMode.fromNativeString('shade'),
          DivineWhiteBalanceMode.auto,
        );
      });
    });

    group('fromNativeStringList', () {
      test('starts with auto and drops duplicates', () {
        expect(
          DivineWhiteBalanceMode.fromNativeStringList(const [
            'daylight',
            'auto',
            'daylight',
            'cloudy',
          ]),
          const [
            DivineWhiteBalanceMode.auto,
            DivineWhiteBalanceMode.daylight,
            DivineWhiteBalanceMode.cloudy,
          ],
        );
      });
    });
  });
}
