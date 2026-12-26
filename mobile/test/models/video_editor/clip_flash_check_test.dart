import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';

void main() {
  group(ClipFlashCheck, () {
    group('flashes', () {
      test('is true when a threshold was exceeded', () {
        expect(const ClipFlashCheck(kind: FlashKind.red).flashes, isTrue);
      });

      test('is false for a video within the limits', () {
        expect(const ClipFlashCheck().flashes, isFalse);
      });
    });

    group('isCurrent', () {
      test('is true for the version this app runs', () {
        expect(const ClipFlashCheck().isCurrent, isTrue);
      });

      test('is false for a check by an older version', () {
        const old = ClipFlashCheck(version: ClipFlashCheck.currentVersion - 1);

        expect(old.isCurrent, isFalse);
      });
    });

    group('fromJson', () {
      test('reads back what toJson wrote', () {
        const flagged = ClipFlashCheck(kind: FlashKind.general);
        const clean = ClipFlashCheck();
        const passedOver = ClipFlashCheck(passedOver: true);

        expect(ClipFlashCheck.fromJson(flagged.toJson()), flagged);
        expect(ClipFlashCheck.fromJson(clean.toJson()), clean);
        expect(ClipFlashCheck.fromJson(passedOver.toJson()), passedOver);
      });

      test('keeps the version the check was made with', () {
        final read = ClipFlashCheck.fromJson({'version': 0, 'kind': 'red'});

        expect(read, const ClipFlashCheck(kind: FlashKind.red, version: 0));
      });

      test('returns null for anything else, so the render is measured '
          'again', () {
        expect(ClipFlashCheck.fromJson(null), isNull);
        expect(ClipFlashCheck.fromJson('general'), isNull);
        expect(ClipFlashCheck.fromJson({'kind': 'general'}), isNull);
        expect(
          ClipFlashCheck.fromJson({'version': 1, 'kind': 'strobe'}),
          isNull,
        );
      });
    });

    group('toJson', () {
      test('leaves out the kind of a video within the limits', () {
        expect(const ClipFlashCheck().toJson(), {
          'version': ClipFlashCheck.currentVersion,
        });
      });
    });
  });
}
