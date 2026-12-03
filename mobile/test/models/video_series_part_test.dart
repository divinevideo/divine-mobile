import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_series_part.dart';

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

void main() {
  group('videoSeriesPartWindows', () {
    test('cuts a minute into 6.3 s parts and a shorter last part', () {
      final windows = videoSeriesPartWindows(const Duration(seconds: 60));

      expect(windows, hasLength(10));
      expect(
        windows.first,
        equals(VideoSeriesPartWindow(start: Duration.zero, end: _ms(6300))),
      );
      expect(
        windows[1],
        equals(VideoSeriesPartWindow(start: _ms(6300), end: _ms(12600))),
      );
      expect(
        windows.last,
        equals(
          VideoSeriesPartWindow(
            start: _ms(56700),
            end: const Duration(seconds: 60),
          ),
        ),
      );
    });

    test('ends exactly on the last part when the length is a multiple', () {
      final windows = videoSeriesPartWindows(_ms(12600));

      expect(windows.map((w) => w.duration), equals([_ms(6300), _ms(6300)]));
    });

    test('joins a last sliver to the part before it', () {
      // 33 ms past two parts, as a render that runs a frame long produces.
      final windows = videoSeriesPartWindows(_ms(12633));

      expect(windows, hasLength(2));
      expect(windows.last.end, equals(_ms(12633)));
      expect(windows.last.duration, equals(_ms(6333)));
    });

    test('keeps a last part longer than the sliver limit on its own', () {
      final total =
          _ms(12600) + VideoEditorConstants.seriesMinPartDuration + _ms(1);

      final windows = videoSeriesPartWindows(total);

      expect(windows, hasLength(3));
      expect(
        windows.last.duration,
        equals(VideoEditorConstants.seriesMinPartDuration + _ms(1)),
      );
    });

    test('returns one part for a video that fits in one post', () {
      expect(
        videoSeriesPartWindows(_ms(5000)),
        equals([VideoSeriesPartWindow(start: Duration.zero, end: _ms(5000))]),
      );
    });

    test('returns no part for an empty video', () {
      expect(videoSeriesPartWindows(Duration.zero), isEmpty);
    });
  });

  group(VideoSeriesPartWindow, () {
    final window = VideoSeriesPartWindow(start: _ms(6300), end: _ms(12600));

    test('defaults its cover to the first frames of the part', () {
      expect(
        window.defaultCoverTimestamp,
        equals(_ms(6300) + VideoEditorConstants.defaultThumbnailExtractTime),
      );
    });

    test('defaults the cover of a very short part to its start', () {
      final short = VideoSeriesPartWindow(start: _ms(6300), end: _ms(6400));

      expect(short.defaultCoverTimestamp, equals(_ms(6300)));
    });

    test('moves a position outside the part inside it', () {
      expect(window.clamp(_ms(1000)), equals(_ms(6300)));
      expect(window.clamp(_ms(9000)), equals(_ms(9000)));
      expect(window.clamp(_ms(20000)), equals(_ms(12599)));
    });
  });

  group(VideoSeriesPartDetails, () {
    test('round-trips through a draft', () {
      final parts = {
        1: VideoSeriesPartDetails(
          title: 'The climb',
          description: 'Almost there',
          coverTimestamp: _ms(8000),
        ),
        2: const VideoSeriesPartDetails(title: 'The view'),
      };

      expect(
        videoSeriesPartsFromJson(videoSeriesPartsToJson(parts)),
        equals(parts),
      );
    });

    test('leaves parts without details out of a draft', () {
      expect(
        videoSeriesPartsToJson({1: const VideoSeriesPartDetails()}),
        isEmpty,
      );
    });

    test('drops entries for the first part or without an index', () {
      final parts = videoSeriesPartsFromJson([
        {'index': 0, 'title': 'The post itself'},
        {'title': 'No index'},
        {'index': 3, 'title': 'Kept'},
        'not a part',
      ]);

      expect(parts.keys, equals([3]));
    });

    test('reads nothing from a draft without parts', () {
      expect(videoSeriesPartsFromJson(null), isEmpty);
    });
  });
}
