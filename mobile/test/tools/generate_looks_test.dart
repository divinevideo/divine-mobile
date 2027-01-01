// ABOUTME: Checks which .cube files become a look's color table and that the
// ABOUTME: colors end up where the renderers read them.

import 'package:flutter_test/flutter_test.dart';

import '../../tools/generate_looks.dart';
import 'effect_catalog/effect_fixtures.dart';

void main() {
  group('readCube', () {
    test('puts every color where the renderers look it up', () {
      final pixels = readCube(cubeOf(swapped));

      expect(pixels, equals(tableOf(swapped)));
    });

    test('takes a table that spells out the colors 0 to 1', () {
      final cube = cubeOf(
        swapped,
        header:
            'LUT_3D_SIZE 33\r\nDOMAIN_MIN 0.0 0.0 0.0\r\n'
            'DOMAIN_MAX 1.0 1.0 1.0\r\nLUT_3D_INPUT_RANGE 0.0 1.0',
      );

      expect(readCube(cube), equals(tableOf(swapped)));
    });

    for (final (name, header) in [
      ('another size', 'LUT_3D_SIZE 65'),
      ('a brighter maximum', 'LUT_3D_SIZE 33\nDOMAIN_MAX 2 2 2'),
      ('a lower minimum', 'LUT_3D_SIZE 33\nDOMAIN_MIN -1 0 0'),
      ('a wider range', 'LUT_3D_SIZE 33\nLUT_3D_INPUT_RANGE 0 4'),
    ]) {
      test('refuses $name', () {
        expect(
          () => readCube(cubeOf(swapped, header: header)),
          throwsFormatException,
        );
      });
    }

    test('refuses a file that ends too early', () {
      final cube = cubeOf(swapped);

      expect(
        () => readCube(cube.substring(0, cube.length ~/ 2)),
        throwsFormatException,
      );
    });

    test('refuses a color that is not a number', () {
      final cube = cubeOf((c) => (r: c.r, g: double.nan, b: c.b));

      expect(() => readCube(cube), throwsFormatException);
    });
  });
}
