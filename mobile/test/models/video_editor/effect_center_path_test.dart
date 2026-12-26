import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/effect_center_path.dart';

void main() {
  group(EffectCenterPath, () {
    final path = EffectCenterPath(const [
      (time: Duration(milliseconds: 400), center: Offset(0.8, 0.6)),
      (time: Duration.zero, center: Offset(0.2, 0.4)),
    ]);

    group('at', () {
      test('moves on a straight line between two places', () {
        final center = path.at(const Duration(milliseconds: 100));

        expect(center.dx, closeTo(0.35, 1e-9));
        expect(center.dy, closeTo(0.45, 1e-9));
      });

      test('keeps the first place before it and the last after it', () {
        final early = EffectCenterPath(const [
          (time: Duration(milliseconds: 200), center: Offset(0.3, 0.3)),
          (time: Duration(milliseconds: 600), center: Offset(0.7, 0.7)),
        ]);

        expect(early.at(Duration.zero), equals(const Offset(0.3, 0.3)));
        expect(
          early.at(const Duration(seconds: 5)),
          equals(const Offset(0.7, 0.7)),
        );
      });
    });

    group('shiftedBy', () {
      test('moves every place by the same time', () {
        final shifted = path.shiftedBy(const Duration(milliseconds: -100));

        expect(
          shifted.points.map((point) => point.time),
          equals([
            const Duration(milliseconds: -100),
            const Duration(milliseconds: 300),
          ]),
        );
        expect(
          shifted.at(const Duration(milliseconds: 300)),
          equals(const Offset(0.8, 0.6)),
        );
      });
    });

    group('toParam', () {
      test('round-trips through fromParam', () {
        final param = path.toParam();

        expect(param, equals([0, 0.2, 0.4, 400000, 0.8, 0.6]));
        expect(EffectCenterPath.fromParam(param), equals(path));
      });
    });

    group('fromParam', () {
      test('reads nothing from a value that holds no path', () {
        for (final value in <Object?>[
          null,
          'nope',
          <num>[],
          [0, 0.5],
          [0, 0.5, 'y'],
          [0, double.nan, 0.5],
        ]) {
          expect(EffectCenterPath.fromParam(value), isNull, reason: '$value');
        }
      });

      test('keeps a place outside the frame inside it', () {
        final read = EffectCenterPath.fromParam([0, -0.5, 1.5]);

        expect(read?.at(Duration.zero), equals(const Offset(0, 1)));
      });
    });
  });
}
