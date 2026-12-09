import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';

void main() {
  group(StopMotionClipFrame, () {
    const frame = StopMotionClipFrame(
      path: '/frames/f0.jpg',
      duration: Duration(milliseconds: 83),
    );

    test('holdOverridden defaults to false', () {
      expect(frame.holdOverridden, isFalse);
    });

    test('copyWith updates holdOverridden', () {
      final overridden = frame.copyWith(holdOverridden: true);
      expect(overridden.holdOverridden, isTrue);
      expect(overridden.path, frame.path);
      expect(overridden.duration, frame.duration);
    });

    test('equality and hashCode include holdOverridden', () {
      final overridden = frame.copyWith(holdOverridden: true);
      expect(frame == overridden, isFalse);
      expect(frame.hashCode == overridden.hashCode, isFalse);
      expect(overridden, equals(frame.copyWith(holdOverridden: true)));
    });

    test('JSON round-trips holdOverridden', () {
      final overridden = frame.copyWith(holdOverridden: true);
      final restored = StopMotionClipFrame.fromJson(
        overridden.toJson(),
        '/docs',
        useOriginalPath: true,
      );
      expect(restored.holdOverridden, isTrue);
      expect(restored.duration, overridden.duration);
    });

    test(
      'holdOverridden defaults to false for legacy JSON without the key',
      () {
        final restored = StopMotionClipFrame.fromJson(
          const {'path': 'f0.jpg', 'durationMs': 83},
          '/docs',
          useOriginalPath: true,
        );
        expect(restored.holdOverridden, isFalse);
      },
    );

    group('derivedFrom', () {
      const footage = [C2paEditSource(path: '/docs/take.mp4')];

      test('a photo the camera took is its own source, as a picture', () {
        expect(frame.signingSources, [
          const C2paEditSource(
            path: '/frames/f0.jpg',
            kind: C2paSourceKind.image,
          ),
        ]);
      });

      test('a still taken out of footage names that footage', () {
        expect(frame.copyWith(derivedFrom: footage).signingSources, footage);
      });

      test('equality includes it', () {
        expect(frame == frame.copyWith(derivedFrom: footage), isFalse);
      });

      test('JSON round-trips it', () {
        final restored = StopMotionClipFrame.fromJson(
          frame.copyWith(derivedFrom: footage).toJson(),
          '/docs',
        );

        expect(restored.derivedFrom, footage);
      });
    });

    test('throws a FormatException (not a TypeError) for a missing path', () {
      expect(
        () => StopMotionClipFrame.fromJson(
          const {'durationUs': 83000},
          '/docs',
          useOriginalPath: true,
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws a FormatException when both duration keys are absent', () {
      expect(
        () => StopMotionClipFrame.fromJson(
          const {'path': 'f0.jpg'},
          '/docs',
          useOriginalPath: true,
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
