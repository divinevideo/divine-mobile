import 'dart:typed_data';

import 'package:flash_detector/flash_detector.dart';
import 'package:test/test.dart';

/// A second of 32 × 32 frames of a diagonal color gradient: [kind] `still`
/// keeps it, `strobe` brightens it every other three frames and `moving`
/// slides it one pixel a frame. `tool/classifier/export.py` builds the same.
List<Uint8List> _frames(String kind) => [
  for (var t = 0; t < 31; t++)
    Uint8List.fromList([
      for (var y = 0; y < 32; y++)
        for (var x = 0; x < 32; x++)
          for (var c = 0; c < 3; c++)
            switch (kind) {
              'moving' => ((x + t) * 8 + y * 3 + c * 50) % 256,
              'strobe' when (t ~/ 3).isOdd =>
                ((x * 8 + y * 3 + c * 50) % 256 + 120).clamp(0, 255),
              _ => (x * 8 + y * 3 + c * 50) % 256,
            },
    ]),
];

void main() {
  group(TrainedFlashClassifier, () {
    late TrainedFlashClassifier classifier;

    setUp(() {
      classifier = TrainedFlashClassifier();
    });

    group('score', () {
      // The scores PyTorch gives the trained networks for the same frames,
      // printed by tool/classifier/export.py.
      test('judges a strobe flashing', () {
        expect(classifier.score(_frames('strobe')), closeTo(0.992990, 1e-4));
      });

      test('judges a still picture not flashing', () {
        expect(classifier.score(_frames('still')), closeTo(0.006167, 1e-4));
      });

      test('judges a sliding picture not flashing', () {
        expect(classifier.score(_frames('moving')), closeTo(0.002112, 1e-4));
      });

      test('gives the full score to a second that exceeds the limit', () {
        final strobe = _frames('strobe');

        expect(
          classifier.score(strobe, above: 0.9),
          equals(classifier.score(strobe)),
        );
      });

      test('stops early at a second that cannot exceed the limit', () {
        final still = _frames('still');

        // The first network alone rules it out, with the second one's score
        // taken as the highest it could be.
        expect(
          classifier.score(still, above: 0.7),
          allOf(greaterThan(0.5), lessThanOrEqualTo(0.7)),
        );
      });

      test('throws for a second of the wrong length', () {
        expect(
          () => classifier.score(_frames('still').sublist(1)),
          throwsArgumentError,
        );
      });

      test('throws for a frame of the wrong size', () {
        expect(
          () => classifier.score([
            ..._frames('still').sublist(1),
            Uint8List(16 * 16 * 3),
          ]),
          throwsArgumentError,
        );
      });
    });
  });
}
