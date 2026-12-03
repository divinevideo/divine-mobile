import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';

void main() {
  group(CaptureLook, () {
    group('fromJson', () {
      test('restores the values toJson wrote', () {
        const look = CaptureLook(
          contrast: 0.1,
          saturation: -0.25,
          sharpness: 0.4,
        );

        expect(CaptureLook.fromJson(look.toJson()), look);
      });

      test('reads a look that changes nothing as none', () {
        expect(CaptureLook.fromJson(const CaptureLook().toJson()), isNull);
        expect(CaptureLook.fromJson('not-a-map'), isNull);
      });

      test('reads whole numbers and skips values of another type', () {
        expect(
          CaptureLook.fromJson(const {'contrast': 1, 'saturation': 'high'}),
          const CaptureLook(contrast: 1),
        );
      });
    });

    group('adjustValues', () {
      test('lists only the values that are set, as Adjust kinds', () {
        const look = CaptureLook(sharpness: 0.5, contrast: -0.1);

        expect(look.adjustValues, {
          CaptureLook.contrastKind: -0.1,
          CaptureLook.sharpnessKind: 0.5,
        });
      });

      test('names a kind the editor Adjust sliders know', () {
        for (final kind in [
          CaptureLook.contrastKind,
          CaptureLook.saturationKind,
          CaptureLook.sharpnessKind,
        ]) {
          expect(CaptureLook.adjustmentOf(kind).id, kind);
        }
      });
    });

    group('previewMatrix', () {
      test('is null while neither contrast nor saturation is set', () {
        expect(const CaptureLook().previewMatrix, isNull);
        expect(const CaptureLook(sharpness: 1).previewMatrix, isNull);
      });

      test('lowering saturation pulls a pure red towards grey', () {
        final matrix = const CaptureLook(saturation: -0.3).previewMatrix!;

        final (r, g, b) = _apply(matrix, (255, 0, 0));

        expect(r, lessThan(255));
        expect(g, greaterThan(0));
        expect(b, greaterThan(0));
      });

      test('raising contrast spreads light and dark greys apart', () {
        final matrix = const CaptureLook(contrast: 0.3).previewMatrix!;

        expect(_apply(matrix, (200, 200, 200)).$1, greaterThan(200));
        expect(_apply(matrix, (50, 50, 50)).$1, lessThan(50));
      });
    });

    group('withValue', () {
      test('sets the value of one Adjust kind', () {
        const look = CaptureLook(contrast: 0.1);

        final changed = look.withValue(CaptureLook.saturationKind, -0.2);

        expect(changed, const CaptureLook(contrast: 0.1, saturation: -0.2));
        expect(changed.valueOf(CaptureLook.saturationKind), -0.2);
      });

      test('leaves the look alone for a kind it cannot set', () {
        const look = CaptureLook(contrast: 0.1);

        expect(look.withValue('brightness', 0.3), look);
        expect(look.valueOf('brightness'), 0);
      });
    });
  });
}

/// [rgb] through a 4x5 colour [matrix] whose offsets are in 0-255, as
/// `ColorFilter.matrix` applies it.
(double, double, double) _apply(List<double> matrix, (int, int, int) rgb) {
  final (r, g, b) = rgb;
  double row(int i) =>
      matrix[i * 5] * r +
      matrix[i * 5 + 1] * g +
      matrix[i * 5 + 2] * b +
      matrix[i * 5 + 3] * 255 +
      matrix[i * 5 + 4];
  return (row(0), row(1), row(2));
}
