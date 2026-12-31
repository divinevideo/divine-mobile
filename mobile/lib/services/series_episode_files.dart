// ABOUTME: Gets the episodes of a series as files on disk, in their order,
// ABOUTME: and centers one in a frame of another shape without cropping it.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/services/video_file_fetcher.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

/// An episode's video could not be downloaded, so there is no complete series
/// to work with.
class SeriesEpisodeUnavailableException implements Exception {
  /// Creates a [SeriesEpisodeUnavailableException] for [videoId].
  const SeriesEpisodeUnavailableException(this.videoId);

  /// The event id of the episode.
  final String videoId;

  @override
  String toString() =>
      'SeriesEpisodeUnavailableException: could not download $videoId';
}

/// The work on a series' video was cancelled before it was finished.
class SeriesVideoCancelledException implements Exception {
  /// Creates a [SeriesVideoCancelledException].
  const SeriesVideoCancelledException();

  @override
  String toString() => 'SeriesVideoCancelledException';
}

/// How many episodes download at the same time.
const _parallelDownloads = 3;

/// The files of [episodes], in their order, read through [videoFiles].
///
/// [onDownloaded] reports how many of them are on disk. [throwIfCancelled]
/// runs before each download and stops the rest by throwing.
///
/// Throws a [SeriesEpisodeUnavailableException] when an episode cannot be
/// downloaded.
Future<List<File>> downloadSeriesEpisodes(
  List<VideoEvent> episodes, {
  required VideoFileFetcher videoFiles,
  required void Function(int count) onDownloaded,
  required void Function() throwIfCancelled,
}) async {
  final files = List<File?>.filled(episodes.length, null);
  var next = 0;
  var downloaded = 0;
  var failed = false;

  Future<void> downloadNext() async {
    while (!failed && next < episodes.length) {
      throwIfCancelled();
      final index = next++;
      final episode = episodes[index];
      final file = await videoFiles.fetch(episode);
      if (file == null) {
        failed = true;
        throw SeriesEpisodeUnavailableException(episode.id);
      }
      files[index] = file;
      onDownloaded(++downloaded);
    }
  }

  await Future.wait([
    for (var i = 0; i < math.min(_parallelDownloads, episodes.length); i++)
      downloadNext(),
  ]);
  return files.cast<File>();
}

/// Plays [segments] one after another, each whole in the middle of [frame].
VideoComposition centeredInFrame(List<VideoSegment> segments, Size frame) =>
    VideoComposition(
      canvasSize: frame,
      layers: [
        VideoLayer(
          clips: segments,
          transform: SegmentTransform(size: frame, fit: SegmentFit.contain),
        ),
      ],
    );
