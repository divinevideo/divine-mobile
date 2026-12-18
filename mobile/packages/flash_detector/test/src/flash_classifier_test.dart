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
        expect(classifier.score(_frames('strobe')), closeTo(0.998070, 1e-4));
      });

      test('judges a still picture not flashing', () {
        expect(classifier.score(_frames('still')), closeTo(0.003725, 1e-4));
      });

      test('judges a sliding picture not flashing', () {
        expect(classifier.score(_frames('moving')), closeTo(0.000867, 1e-4));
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
