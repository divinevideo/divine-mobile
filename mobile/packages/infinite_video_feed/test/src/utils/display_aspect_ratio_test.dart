import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/src/utils/display_aspect_ratio.dart';
import 'package:models/models.dart';

VideoEvent _video({String? dimensions, bool isClassic = false}) => VideoEvent(
  id: 'id',
  pubkey: 'pk',
  createdAt: 0,
  content: '',
  timestamp: DateTime(2024),
  dimensions: dimensions,
  rawTags: isClassic ? const {'platform': 'vine'} : const {},
);

DivineVideoPlayerState _decoded(
  int width,
  int height, {
  double pixelWidthHeightRatio = 1,
}) => DivineVideoPlayerState(
  videoWidth: width,
  videoHeight: height,
  pixelWidthHeightRatio: pixelWidthHeightRatio,
);

void main() {
  group('mayHaveLegacyStretchedRendition', () {
    test('holds for a classic Vine with a square dim', () {
      expect(
        mayHaveLegacyStretchedRendition(
          _video(dimensions: '480x480', isClassic: true),
        ),
        isTrue,
      );
    });

    test('does not hold for a non-classic with a square dim', () {
      expect(
        mayHaveLegacyStretchedRendition(_video(dimensions: '480x480')),
        isFalse,
      );
    });

    test('does not hold for a classic with a non-square dim', () {
      expect(
        mayHaveLegacyStretchedRendition(
          _video(dimensions: '810x1440', isClassic: true),
        ),
        isFalse,
      );
    });

    test('does not hold for a classic without a usable dim', () {
      for (final dimensions in [null, '480', '0x0']) {
        expect(
          mayHaveLegacyStretchedRendition(
            _video(dimensions: dimensions, isClassic: true),
          ),
          isFalse,
          reason: 'dim: $dimensions',
        );
      }
    });
  });

  group('displayAspectRatio', () {
    test('lays a legacy 1280x720 rendition of a square classic out square', () {
      expect(
        displayAspectRatio(_decoded(1280, 720), mayHaveLegacyStretch: true),
        equals(1.0),
      );
    });

    test('lays a legacy 854x480 rendition of a square classic out square', () {
      expect(
        displayAspectRatio(_decoded(854, 480), mayHaveLegacyStretch: true),
        equals(1.0),
      );
    });

    test(
      'keeps 16:9 for a correctly encoded 1280x720 file with a stale '
      'portrait dim',
      () {
        final video = _video(dimensions: '1080x1920');

        expect(
          displayAspectRatio(
            _decoded(1280, 720),
            mayHaveLegacyStretch: mayHaveLegacyStretchedRendition(video),
          ),
          closeTo(16 / 9, 1e-9),
        );
      },
    );

    test('keeps 16:9 for a 1280x720 file whose dim agrees', () {
      final video = _video(dimensions: '1920x1080', isClassic: true);

      expect(
        displayAspectRatio(
          _decoded(1280, 720),
          mayHaveLegacyStretch: mayHaveLegacyStretchedRendition(video),
        ),
        closeTo(16 / 9, 1e-9),
      );
    });

    test(
      'keeps the decoded ratio for a size the old transcoder never wrote',
      () {
        expect(
          displayAspectRatio(_decoded(1920, 1080), mayHaveLegacyStretch: true),
          closeTo(16 / 9, 1e-9),
        );
      },
    );

    test(
      'keeps the decoded ratio of a 1280x720 file with non-square pixels',
      () {
        // A sample aspect ratio that restores the square source is already
        // shown correctly.
        expect(
          displayAspectRatio(
            _decoded(1280, 720, pixelWidthHeightRatio: 720 / 1280),
            mayHaveLegacyStretch: true,
          ),
          closeTo(1.0, 1e-9),
        );
        expect(
          isLegacyStretchedFrame(
            _decoded(1280, 720, pixelWidthHeightRatio: 720 / 1280),
            mayHaveLegacyStretch: true,
          ),
          isFalse,
        );
      },
    );

    test('passes unknown dimensions through unchanged', () {
      expect(
        displayAspectRatio(
          const DivineVideoPlayerState(),
          mayHaveLegacyStretch: true,
        ),
        equals(0),
      );
    });
  });
}
