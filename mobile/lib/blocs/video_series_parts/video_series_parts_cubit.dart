import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/video_thumbnail_service.dart';

part 'video_series_parts_state.dart';

/// Reads the frame at a position of a video file as encoded image bytes, or
/// returns null when it cannot.
typedef VideoFrameReader = Future<Uint8List?> Function(
  String videoPath,
  Duration timestamp,
);

/// Drives the episode strip on the metadata screen of a 60s recording.
///
/// The parts' text and cover positions belong to the draft and live in the
/// editor state. This only tracks which part is open and keeps each later
/// part's cover frame in memory, so opening another part shows it without
/// writing image files.
class VideoSeriesPartsCubit extends Cubit<VideoSeriesPartsState>
    with CloseGuardedEmit<VideoSeriesPartsState> {
  /// Creates the cubit; [readFrame] extracts cover frames, by default with
  /// [VideoThumbnailService].
  VideoSeriesPartsCubit({VideoFrameReader? readFrame})
    : _readFrame = readFrame ?? _readFrameWithThumbnailService,
      super(const VideoSeriesPartsState());

  static Future<Uint8List?> _readFrameWithThumbnailService(
    String videoPath,
    Duration timestamp,
  ) async => (await VideoThumbnailService.extractThumbnailBytes(
    videoPath: videoPath,
    timestamp: timestamp,
  ))?.bytes;

  final VideoFrameReader _readFrame;

  /// Opens part [index] in the form and cover preview.
  void selectPart(int index) {
    if (index < 0 || index == state.activeIndex) return;
    emit(state.copyWith(activeIndex: index));
  }

  /// Makes the cover preview of part [index] show the frame at [timestamp]
  /// of [videoPath], reading it unless that is the frame it already asked
  /// for, even if that read failed.
  Future<void> loadCover({
    required int index,
    required String videoPath,
    required Duration timestamp,
  }) async {
    if (state.covers[index]?.shows(videoPath, timestamp) ?? false) return;
    final pending = VideoSeriesPartCover(
      videoPath: videoPath,
      timestamp: timestamp,
    );
    emit(state.copyWith(covers: {...state.covers, index: pending}));
    final bytes = await _readFrame(videoPath, timestamp);
    // A newer request for this part replaced the one this read answers.
    if (state.covers[index] != pending) return;
    emitIfOpen(
      state.copyWith(
        covers: {
          ...state.covers,
          index: VideoSeriesPartCover(
            videoPath: videoPath,
            timestamp: timestamp,
            bytes: bytes,
          ),
        },
      ),
    );
  }
}
