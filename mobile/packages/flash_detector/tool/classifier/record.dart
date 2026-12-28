// Records the seconds FlashDetector asks its classifier about, as the app
// decodes a video, so the classifier trains on exactly the frames it judges.
//
// Usage, from the package folder:
//
//   dart run tool/classifier/record.dart --out DIR [--jobs N] VIDEO...
//
// For each video, named by the first 12 characters of its file name, it
// writes:
//
// - `ID.npy`: every second the detector would ask a classifier about, as
//   uint8 of shape (asks, 31, 32, 32, 3), in the order it asks.
// - `ID.json`: for each ask its time in microseconds and the score it needs
//   (`FlashDetector.minFlashScore` or `minRejudgeScore`), the time a flicker
//   too fast for the classifier flags the video, and what the shipped
//   classifier decides.
//
// The detector's asks follow from the frames alone, except that a confirmed
// ask ends the check: with any classifier the app asks the first of these
// seconds in order, up to `maxClassifications`, until one scores above what
// it needs. So these files replay the app for any network.
//
// Videos are decoded with ffmpeg into the box the app's FlashCheckService
// decodes into, every frame at its presentation time. Videos already
// recorded in DIR are skipped.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flash_detector/flash_detector.dart';

/// How many asks are recorded at most per video: more than the app's
/// `FlashDetector.maxClassifications`, for more training seconds.
const _maxAsks = 40;

/// The scores the app's detector needs, for a first ask and for one again.
final double _firstScore = FlashDetector().minFlashScore;
final double _rejudgeScore = FlashDetector().minRejudgeScore;

/// FlashCheckService.analysisSize: 128 pixels across for a video up to twice
/// as tall as wide.
const _boxWidth = 128;
const _boxHeight = 256;

Future<void> main(List<String> arguments) async {
  String? out;
  var jobs = Platform.numberOfProcessors;
  final videos = <String>[];
  for (var i = 0; i < arguments.length; i++) {
    switch (arguments[i]) {
      case '--out':
        out = arguments[++i];
      case '--jobs':
        jobs = int.parse(arguments[++i]);
      default:
        videos.add(arguments[i]);
    }
  }
  if (out == null || videos.isEmpty) {
    stderr.writeln('Usage: record.dart --out DIR [--jobs N] VIDEO...');
    exitCode = 64;
    return;
  }
  Directory(out).createSync(recursive: true);
  final queue = videos.toList();
  var done = 0;
  Future<void> worker() async {
    while (queue.isNotEmpty) {
      final video = queue.removeLast();
      final outDir = out!;
      final line = await Isolate.run(() => _recordSafely(video, outDir));
      done++;
      stdout.writeln('[$done/${videos.length}] $line');
    }
  }

  await Future.wait([for (var i = 0; i < jobs; i++) worker()]);
}

Future<String> _recordSafely(String video, String out) async {
  try {
    return await _record(video, out);
  } on Object catch (error) {
    return '${_idOf(video)} failed: $error';
  }
}

String _idOf(String video) =>
    video.split(Platform.pathSeparator).last.substring(0, 12);

Future<String> _record(String video, String out) async {
  final id = _idOf(video);
  final jsonFile = File('$out/$id.json');
  if (jsonFile.existsSync()) return '$id cached';
  final frames = await _decode(video);
  if (frames.length < 2) return '$id skipped: ${frames.length} frames';

  // Every second the app could ask about: each is dismissed.
  final base = _Recorder((_) => 0);
  final baseResult = _detect(frames, base, maxClassifications: _maxAsks);
  final asks = <Map<String, Object>>[];
  for (var i = 0; i < base.windows.length; i++) {
    // Confirming ask i ends the check at its frame.
    final at = _detect(
      frames,
      _Recorder((ask) => ask == i ? 1 : 0),
      maxClassifications: _maxAsks,
    ).flaggedAt;
    // A score between the two limits ends it only if the ask needs the
    // lower one.
    final between = _detect(
      frames,
      _Recorder(
        (ask) => ask == i ? (_firstScore + _rejudgeScore) / 2 : 0,
      ),
      maxClassifications: _maxAsks,
    ).flaggedAt;
    if (at == null) throw StateError('Ask $i of $id did not end the check');
    asks.add({
      'at_us': at.inMicroseconds,
      'needs': between == at ? _firstScore : _rejudgeScore,
    });
  }
  final app = _detect(frames, TrainedFlashClassifier());

  if (base.windows.isNotEmpty) {
    File('$out/$id.npy').writeAsBytesSync(_npy(base.windows));
  }
  jsonFile.writeAsStringSync(
    jsonEncode({
      'frames': frames.length,
      'width': frames.first.width,
      'height': frames.first.height,
      'duration_us': frames.last.micros - frames.first.micros,
      'asks': asks,
      // With every ask dismissed, only a flicker too fast for the
      // classifier flags the video.
      'too_fast_at_us': baseResult.flaggedAt?.inMicroseconds,
      'app_flagged_at_us': app.flaggedAt?.inMicroseconds,
      'app_dismissed': app.dismissedCount,
    }),
  );
  return '$id ${frames.length} frames, ${asks.length} asks, '
      'app ${app.exceedsThreshold ? 'flags' : 'passes'}';
}

FlashDetectionResult _detect(
  List<_Frame> frames,
  FlashClassifier classifier, {
  int maxClassifications = 12,
}) {
  final detector = FlashDetector(
    classifier: classifier,
    maxClassifications: maxClassifications,
  );
  for (final frame in frames) {
    detector.addFrame(
      rgb: frame.rgb,
      width: frame.width,
      height: frame.height,
      time: Duration(microseconds: frame.micros),
    );
    if (detector.result.exceedsThreshold) break;
  }
  detector.closeLoop();
  return detector.result;
}

/// Records the seconds it is asked about and answers [scoreOf] the ask's
/// index.
class _Recorder implements FlashClassifier {
  _Recorder(this.scoreOf);

  final double Function(int ask) scoreOf;
  final windows = <List<Uint8List>>[];

  @override
  double score(List<Uint8List> frames, {double above = 0}) {
    windows.add(List.of(frames));
    return scoreOf(windows.length - 1);
  }
}

class _Frame {
  _Frame(this.rgb, this.width, this.height, this.micros);

  final Uint8List rgb;
  final int width;
  final int height;
  final int micros;
}

final _showinfo = RegExp(r'pts_time:\s*(-?[\d.e+-]+).*?\bs:(\d+)x(\d+)');

/// Every frame of [video] scaled into the app's box, with its presentation
/// time; a frame that does not come after the previous one is left out.
Future<List<_Frame>> _decode(String video) async {
  const filter =
      'scale=w=$_boxWidth:h=$_boxHeight:'
      'force_original_aspect_ratio=decrease:flags=area,showinfo';
  final result = await Process.run(
    'ffmpeg',
    [
      '-v', 'info', '-nostats', '-i', video, //
      '-vf', filter, '-fps_mode', 'passthrough', '-an', //
      '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-',
    ],
    stdoutEncoding: null,
  );
  if (result.exitCode != 0) {
    throw StateError('ffmpeg failed: ${result.stderr}');
  }
  final bytes = result.stdout as List<int>;
  final infos = [
    for (final line in LineSplitter.split(result.stderr as String))
      if (line.contains('Parsed_showinfo') && _showinfo.hasMatch(line))
        _showinfo.firstMatch(line)!,
  ];
  final frames = <_Frame>[];
  var offset = 0;
  for (final info in infos) {
    final width = int.parse(info.group(2)!);
    final height = int.parse(info.group(3)!);
    final size = width * height * 3;
    if (offset + size > bytes.length) break;
    final micros = (double.parse(info.group(1)!) * 1e6).round();
    final rgb = Uint8List.fromList(bytes.sublist(offset, offset + size));
    offset += size;
    if (frames.isNotEmpty && micros <= frames.last.micros) continue;
    frames.add(_Frame(rgb, width, height, micros));
  }
  return frames;
}

/// [windows] as a NumPy array of uint8 with shape (windows, frames, size,
/// size, 3).
Uint8List _npy(List<List<Uint8List>> windows) {
  const size = FlashClassifier.frameSize;
  final shape =
      '(${windows.length}, ${FlashClassifier.frameCount}, $size, $size, 3)';
  var header = "{'descr': '|u1', 'fortran_order': False, 'shape': $shape, }";
  // Magic, version and length take 10 bytes; the header ends in a newline
  // and pads the data to 64 bytes.
  header = header.padRight(((10 + header.length + 1 + 63) ~/ 64) * 64 - 11);
  header += '\n';
  final out = BytesBuilder(copy: false)
    ..add([0x93, ...'NUMPY'.codeUnits, 1, 0])
    ..add([header.length & 0xff, header.length >> 8])
    ..add(header.codeUnits);
  for (final window in windows) {
    window.forEach(out.add);
  }
  return out.toBytes();
}
