import 'dart:async';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_series_parts/video_series_parts_cubit.dart';

void main() {
  group(VideoSeriesPartsCubit, () {
    final frame = Uint8List.fromList([1, 2, 3]);
    const videoPath = '/renders/minute.mp4';
    const timestamp = Duration(seconds: 7);

    group('selectPart', () {
      blocTest<VideoSeriesPartsCubit, VideoSeriesPartsState>(
        'opens the tapped part',
        build: () => VideoSeriesPartsCubit(readFrame: (_, _) async => frame),
        act: (cubit) => cubit.selectPart(3),
        expect: () => [const VideoSeriesPartsState(activeIndex: 3)],
      );

      blocTest<VideoSeriesPartsCubit, VideoSeriesPartsState>(
        'stays put when the open part is tapped again',
        build: () => VideoSeriesPartsCubit(readFrame: (_, _) async => frame),
        act: (cubit) => cubit.selectPart(0),
        expect: () => const <VideoSeriesPartsState>[],
      );
    });

    group('loadCover', () {
      blocTest<VideoSeriesPartsCubit, VideoSeriesPartsState>(
        'reads the frame of the part',
        build: () => VideoSeriesPartsCubit(readFrame: (_, _) async => frame),
        act: (cubit) => cubit.loadCover(
          index: 2,
          videoPath: videoPath,
          timestamp: timestamp,
        ),
        expect: () => [
          const VideoSeriesPartsState(
            covers: {
              2: VideoSeriesPartCover(
                videoPath: videoPath,
                timestamp: timestamp,
              ),
            },
          ),
          VideoSeriesPartsState(
            covers: {
              2: VideoSeriesPartCover(
                videoPath: videoPath,
                timestamp: timestamp,
                bytes: frame,
              ),
            },
          ),
        ],
      );

      test('does not read a frame it already shows', () async {
        var reads = 0;
        final cubit = VideoSeriesPartsCubit(
          readFrame: (_, _) async {
            reads++;
            return frame;
          },
        );
        addTearDown(cubit.close);

        await cubit.loadCover(
          index: 1,
          videoPath: videoPath,
          timestamp: timestamp,
        );
        await cubit.loadCover(
          index: 1,
          videoPath: videoPath,
          timestamp: timestamp,
        );

        expect(reads, equals(1));
      });

      test('keeps the newer frame when an older read finishes last', () async {
        final slowRead = Completer<Uint8List?>();
        final newer = Uint8List.fromList([9]);
        final cubit = VideoSeriesPartsCubit(
          readFrame: (_, position) =>
              position == timestamp ? slowRead.future : Future.value(newer),
        );
        addTearDown(cubit.close);

        final older = cubit.loadCover(
          index: 1,
          videoPath: videoPath,
          timestamp: timestamp,
        );
        await cubit.loadCover(
          index: 1,
          videoPath: videoPath,
          timestamp: const Duration(seconds: 9),
        );
        slowRead.complete(frame);
        await older;

        expect(cubit.state.covers[1]?.bytes, equals(newer));
      });
    });
  });
}
