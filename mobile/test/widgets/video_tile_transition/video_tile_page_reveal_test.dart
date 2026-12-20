import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_page_reveal_path.dart';

void main() {
  const size = Size(400, 800);
  final page = RRect.fromRectXY(const Rect.fromLTWH(0, 0, 400, 700), 24, 24);
  final flight = RRect.fromRectXY(const Rect.fromLTWH(20, 100, 120, 180), 8, 8);
  final bounds = RRect.fromRectXY(const Rect.fromLTWH(0, 0, 400, 600), 0, 0);

  group('videoTilePageRevealPath', () {
    Path reveal({
      RRect? pageOverride,
      RRect? flightOverride,
      RRect? boundsOverride,
    }) => videoTilePageRevealPath(
      size: size,
      page: pageOverride ?? page,
      flight: flightOverride ?? flight,
      bounds: boundsOverride ?? bounds,
      gateIsOpen: true,
    );

    test('retains the page bar while hiding video outside the flight', () {
      final clip = reveal();
      expect(clip.contains(const Offset(200, 750)), isTrue);
      expect(clip.contains(const Offset(80, 180)), isTrue);
      expect(clip.contains(const Offset(300, 500)), isFalse);
    });

    for (final value in [
      double.infinity,
      double.negativeInfinity,
      double.nan,
      1e40,
    ]) {
      for (final operand in ['page', 'flight', 'bounds']) {
        test('reveals the page for $operand with invalid edge $value', () {
          final invalid = RRect.fromLTRBXY(0, 0, value, 700, 0, 0);
          final clip = reveal(
            pageOverride: operand == 'page' ? invalid : null,
            flightOverride: operand == 'flight' ? invalid : null,
            boundsOverride: operand == 'bounds' ? invalid : null,
          );
          expect(clip.getBounds(), Offset.zero & size);
          expect(clip.contains(const Offset(300, 500)), isTrue);
        });
      }
    }

    test('reveals the page for nonfinite corner radii', () {
      // RRect.isFinite only checks edges, not the radii sent to the engine.
      final invalid = RRect.fromRectXY(page.outerRect, double.infinity, 24);
      expect(invalid.isFinite, isTrue);
      final clip = reveal(pageOverride: invalid);
      expect(clip.contains(const Offset(300, 500)), isTrue);
    });

    for (final invalidSize in [
      const Size(double.infinity, 800),
      const Size(400, double.nan),
      const Size(1e40, 800),
    ]) {
      test('returns an empty clip for invalid size $invalidSize', () {
        final clip = videoTilePageRevealPath(
          size: invalidSize,
          page: page,
          flight: flight,
          bounds: bounds,
          gateIsOpen: true,
        );
        expect(clip.getBounds(), Rect.zero);
      });
    }

    test(
      'reveals the page when native path operations reject finite geometry',
      () {
        const rejected = RRect.fromLTRBXY(
          0.00040119947790043123,
          1392933183312946000.0,
          -3.464637512416305e-41,
          9.224042502779274e-27,
          343848247735670850.0,
          378805265.39189607,
        );
        expect(rejected.isFinite, isTrue);
        for (final operand in ['page', 'flight', 'bounds']) {
          final clip = reveal(
            pageOverride: operand == 'page' ? rejected : null,
            flightOverride: operand == 'flight' ? rejected : null,
            boundsOverride: operand == 'bounds' ? rejected : null,
          );
          expect(clip.getBounds(), Offset.zero & size, reason: operand);
          expect(
            clip.contains(const Offset(300, 500)),
            isTrue,
            reason: operand,
          );
        }
      },
    );

    test('a snapshot reveals only the page surround without a flight', () {
      final clip = videoTilePageRevealPath(
        size: size,
        page: page,
        flight: null,
        bounds: bounds,
        gateIsOpen: true,
      );
      expect(clip.contains(const Offset(200, 750)), isTrue);
      expect(clip.contains(const Offset(80, 180)), isFalse);
    });

    test('a closed safety gate reveals the entire page', () {
      final clip = videoTilePageRevealPath(
        size: size,
        page: page,
        flight: flight,
        bounds: bounds,
        gateIsOpen: false,
      );
      expect(clip.getBounds(), Offset.zero & size);
      expect(clip.contains(const Offset(300, 500)), isTrue);
    });

    test('finite zero-area flight leaves only the page surround', () {
      final clip = reveal(flightOverride: RRect.zero);
      expect(clip.contains(const Offset(200, 750)), isTrue);
      expect(clip.contains(const Offset(80, 180)), isFalse);
    });
  });
}
