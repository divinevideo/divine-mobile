// ABOUTME: Tests for the crop-frame stretch shared by the recorder's and the
// ABOUTME: editor's aspect ratio buttons.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/aspect_ratio_icon_stretch.dart';

void main() {
  group('aspectRatioIconStretch', () {
    const icon = SizedBox.square(dimension: 24);

    double scaleYOf(Widget built) =>
        ((built as Opacity).child! as Transform).transform.storage[5];

    test("starts the incoming square at the portrait frame's height", () {
      final stretch = aspectRatioIconStretch(toSquare: true);

      expect(
        scaleYOf(stretch(icon, 0, incoming: true)),
        closeTo(28 / 19, 1e-9),
      );
    });

    test("shrinks the outgoing portrait to the square frame's height", () {
      final stretch = aspectRatioIconStretch(toSquare: true);

      expect(
        scaleYOf(stretch(icon, 0.999, incoming: false)),
        closeTo(19 / 28, 1e-3),
      );
    });

    test("starts the incoming portrait at the square frame's height", () {
      final stretch = aspectRatioIconStretch(toSquare: false);

      expect(
        scaleYOf(stretch(icon, 0, incoming: true)),
        closeTo(19 / 28, 1e-9),
      );
    });

    test('hides the outgoing frame at the end of the swap', () {
      final stretch = aspectRatioIconStretch(toSquare: true);

      expect((stretch(icon, 1, incoming: false) as Opacity).opacity, 0);
    });
  });
}
