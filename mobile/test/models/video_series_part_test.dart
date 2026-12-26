import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_series_part.dart';

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

void main() {
  group('videoSeriesPartWindows', () {
    test('cuts a full minute into ten 6 s parts', () {
      final windows = videoSeriesPartWindows(const Duration(seconds: 60));

      expect(windows, hasLength(10));
      expect(
        windows.map((w) => w.duration),
        everyElement(VideoEditorConstants.seriesPartDuration),
      );
      expect(
        windows[1],
        equals(VideoSeriesPartWindow(start: _ms(6000), end: _ms(12000))),
      );
      expect(windows.last.end, equals(const Duration(seconds: 60)));
    });

    test('gives the last part the rest, up to one post', () {
      // A full take renders a little longer than the minute.
      final windows = videoSeriesPartWindows(_ms(60110));

      expect(windows, hasLength(10));
      expect(windows.first.duration, equals(_ms(6000)));
      expect(
        windows.last,
        equals(VideoSeriesPartWindow(start: _ms(54000), end: _ms(60110))),
      );
    });

    test('shares a last sliver with the part before it', () {
      // 6.433 s left after the first part: too long for one post, and a
      // 6 s cut would leave 433 ms.
      final windows = videoSeriesPartWindows(_ms(12433));

      expect(
        windows.map((w) => w.duration),
        equals([_ms(6000), _ms(3216), _ms(3217)]),
      );
      expect(windows.last.end, equals(_ms(12433)));
    });

    test('keeps a last part longer than the sliver limit on its own', () {
      final total =
          _ms(12000) + VideoEditorConstants.seriesMinPartDuration + _ms(1);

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

    test('cuts where the user cut', () {
      final windows = videoSeriesPartWindows(
        _ms(12000),
        cuts: [_ms(3000), _ms(8000)],
      );

      expect(
        windows,
        equals([
          VideoSeriesPartWindow(start: Duration.zero, end: _ms(3000)),
          VideoSeriesPartWindow(start: _ms(3000), end: _ms(8000)),
          VideoSeriesPartWindow(start: _ms(8000), end: _ms(12000)),
        ]),
      );
    });

    test('cuts a stretch longer than one post every 6 s', () {
      final windows = videoSeriesPartWindows(_ms(21000), cuts: [_ms(2000)]);

      expect(
        windows.map((w) => w.duration),
        equals([_ms(2000), _ms(6000), _ms(6000), _ms(6000), _ms(1000)]),
      );
    });

    test('drops a cut too close to another, to the start or the end', () {
      final windows = videoSeriesPartWindows(
        _ms(10000),
        cuts: [_ms(200), _ms(4000), _ms(4300), _ms(9800), _ms(12000)],
      );

      expect(
        windows.map((w) => w.start),
        equals([Duration.zero, _ms(4000)]),
      );
    });

    test('keeps every part within one post', () {
      for (final total in [6301, 12633, 13099, 25234, 60000]) {
        final windows = videoSeriesPartWindows(
          _ms(total),
          cuts: [_ms(1000), _ms(4500)],
        );

        expect(
          windows.map((w) => w.duration),
          everyElement(
            allOf(
              lessThanOrEqualTo(VideoEditorConstants.maxDuration),
              greaterThanOrEqualTo(VideoEditorConstants.seriesMinPartDuration),
            ),
          ),
          reason: '$total ms',
        );
        expect(windows.last.end, equals(_ms(total)));
      }
    });
  });

  group('videoSeriesCuts', () {
    test('lists the default cuts of a video', () {
      expect(
        videoSeriesCuts(_ms(15000)),
        equals([_ms(6000), _ms(12000)]),
      );
    });
  });

  group('videoSeriesCutsWithMoved', () {
    test('moves a cut', () {
      expect(
        videoSeriesCutsWithMoved(
          [_ms(3000), _ms(6300)],
          0,
          _ms(2000),
          _ms(10000),
        ),
        equals([_ms(2000), _ms(6300)]),
      );
    });

    test('keeps two episodes when the lower cut limit is fractional', () {
      const total = Duration(microseconds: 10000500);
      final cuts = videoSeriesCutsWithMoved([_ms(6300)], 0, _ms(1000), total);

      expect(cuts, [_ms(3701)]);
      expect(videoSeriesPartWindows(total, cuts: cuts), hasLength(2));
    });

    test('pushes the cuts after it along to keep each part in one post', () {
      expect(
        videoSeriesCutsWithMoved(
          [_ms(6300), _ms(12600)],
          0,
          _ms(5300),
          _ms(15000),
        ),
        equals([_ms(5300), _ms(11600)]),
      );
    });

    test('stops where the last part would run longer than one post', () {
      expect(
        videoSeriesCutsWithMoved(
          [_ms(6300), _ms(12600)],
          0,
          _ms(1000),
          _ms(15000),
        ),
        equals([_ms(2400), _ms(8700)]),
      );
    });

    test('pushes the cuts before it along, up to a full first part', () {
      expect(
        videoSeriesCutsWithMoved(
          [_ms(6000), _ms(9000)],
          1,
          _ms(13000),
          _ms(15000),
        ),
        equals([_ms(6300), _ms(12600)]),
      );
    });

    test('stops before the part it shortens gets too short', () {
      expect(
        videoSeriesCutsWithMoved(
          [_ms(3000), _ms(6300)],
          0,
          _ms(6200),
          _ms(10000),
        ),
        equals([_ms(5800), _ms(6300)]),
      );
    });
  });

  group('videoSeriesCutsWithAdded', () {
    test('adds a cut inside a part', () {
      expect(
        videoSeriesCutsWithAdded([_ms(6300)], _ms(3000), _ms(10000)),
        equals([_ms(3000), _ms(6300)]),
      );
    });

    test('refuses a cut that leaves a part too short', () {
      expect(
        videoSeriesCutsWithAdded([_ms(6300)], _ms(6500), _ms(10000)),
        isNull,
      );
    });
  });

  group('videoSeriesCutsWithRemoved', () {
    test('joins two parts that fit in one post', () {
      expect(
        videoSeriesCutsWithRemoved([_ms(3000), _ms(6300)], 0, _ms(10000)),
        equals([_ms(6300)]),
      );
    });

    test('refuses to join parts longer than one post', () {
      expect(
        videoSeriesCutsWithRemoved([_ms(6300)], 0, _ms(10000)),
        isNull,
      );
    });
  });

  group('videoSeriesCutIndexAt', () {
    test('finds the cut near a position', () {
      expect(
        videoSeriesCutIndexAt([_ms(3000), _ms(6300)], _ms(6250)),
        equals(1),
      );
      expect(videoSeriesCutIndexAt([_ms(3000)], _ms(4000)), isNull);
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

  group('VideoSeriesPartPlan.remaining', () {
    VideoSeriesPartPlan plan({
      required int timelineMs,
      required int renderMs,
      List<int> cutsMs = const [],
      int published = 0,
      int? publishedUntilMs,
    }) => VideoSeriesPartPlan.remaining(
      total: _ms(timelineMs),
      renderedDuration: _ms(renderMs),
      cuts: [for (final cut in cutsMs) _ms(cut)],
      published: published,
      publishedUntil: publishedUntilMs == null ? null : _ms(publishedUntilMs),
    );

    List<int> endsOf(VideoSeriesPartPlan plan) => [
      for (final window in plan.windows) window.end.inMilliseconds,
    ];

    test('keeps every part of the timeline when the render ends early', () {
      // On its own length the render would fit in two parts.
      expect(videoSeriesPartWindows(_ms(12300)), hasLength(2));

      expect(
        endsOf(plan(timelineMs: 12310, renderMs: 12300)),
        equals([6000, 9155, 12300]),
      );
    });

    test('adds no part when the render runs past the timeline', () {
      // On its own length the render would need three parts.
      expect(videoSeriesPartWindows(_ms(12333)), hasLength(3));

      expect(
        endsOf(plan(timelineMs: 12300, renderMs: 12333)),
        equals([6033, 12333]),
      );
    });

    test('keeps shortest parts that the render made a little shorter', () {
      // The render alone is too short for two parts of the minimum length.
      expect(
        endsOf(plan(timelineMs: 1000, renderMs: 990, cutsMs: [500])),
        equals([495, 990]),
      );
      expect(
        endsOf(
          plan(timelineMs: 1500, renderMs: 1470, cutsMs: [500, 1000]),
        ),
        equals([490, 980, 1470]),
      );
    });

    test('moves a cut ahead of a last part the render made too short', () {
      final parts = plan(
        timelineMs: 12000,
        renderMs: 11860,
        cutsMs: [6000, 11500],
      );

      expect(endsOf(parts), equals([6000, 11360, 11860]));
      expect(
        parts.windows.last.duration,
        equals(VideoEditorConstants.seriesMinPartDuration),
      );
    });

    test('covers a render too long for the parts of its timeline', () {
      final parts = plan(timelineMs: 12600, renderMs: 12640, cutsMs: [6300]);

      expect(parts.windows, hasLength(3));
      expect(
        parts.windows.map((window) => window.duration),
        everyElement(lessThanOrEqualTo(VideoEditorConstants.maxDuration)),
      );
      expect(endsOf(parts).last, equals(12640));
    });

    test('adds no part for a frame past parts as long as a post may be', () {
      expect(
        endsOf(plan(timelineMs: 12600, renderMs: 12633, cutsMs: [6300])),
        equals([6300, 12600]),
      );
    });

    test('has nothing left when only the frame past the last part is', () {
      final parts = plan(
        timelineMs: 12600,
        renderMs: 12633,
        cutsMs: [6300],
        published: 2,
        publishedUntilMs: 12600,
      );

      expect(parts.firstIndex, equals(2));
      expect(parts.windows, isEmpty);
    });

    test('keeps more than a frame past the parts already out', () {
      final parts = plan(
        timelineMs: 12600,
        renderMs: 12640,
        cutsMs: [6300],
        published: 2,
        publishedUntilMs: 12600,
      );

      expect(endsOf(parts), equals([12640]));
    });

    test('keeps the parts still to post after the first is out', () {
      final parts = plan(
        timelineMs: 12310,
        renderMs: 12300,
        published: 1,
        publishedUntilMs: 6000,
      );

      expect(parts.firstIndex, equals(1));
      expect(endsOf(parts), equals([9155, 12300]));
    });

    test('has nothing left once the whole render is out', () {
      final parts = plan(
        timelineMs: 12310,
        renderMs: 12300,
        published: 3,
        publishedUntilMs: 12300,
      );

      expect(parts.windows, isEmpty);
    });
  });
}
