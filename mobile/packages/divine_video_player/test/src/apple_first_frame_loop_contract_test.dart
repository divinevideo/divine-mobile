import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every Divine derivative opens its video track with a 21–23 ms empty edit,
/// and some open the audio track with one of a few milliseconds.
/// `AVPlayerLooper` does not join an item that starts with either to the next
/// gaplessly: each lap started ~200 ms late on an iPad Air (M4) and
/// ~330–400 ms late on macOS and the simulator, with the last frame held all
/// that time, and a composition cut from zero held it ~55 ms. Started past
/// both, every lap joined on time — the start Android uses for the picture.
///
/// None of this has a Dart runtime surface and the package's Swift harness
/// cannot run an `AVPlayer`, so the invariants are pinned as a source
/// contract, as the other Apple guards are.
void main() {
  group('Apple first-frame loop contract', () {
    test('only a short empty edit is skipped', () {
      final source = _instanceSource();

      expect(
        source,
        contains('private static let maxLeadingEmptyEditSeconds = 0.1'),
        reason: 'The bound Android applies; a longer lead is content.',
      );
      expect(source, contains('guard let segments = try? await track.load('));
      expect(source, contains('let first = segments.first, first.isEmpty'));
    });

    test('an empty edit on either track moves the lap start', () {
      final source = _instanceSource();
      expect(
        source,
        contains('async let videoStart = leadingEmptyEditEnd(of: video)'),
      );
      expect(
        source,
        contains('async let audioStart = leadingEmptyEditEnd(of: audio)'),
      );
      expect(
        source,
        contains('return await CMTimeMaximum(videoStart, audioStart)'),
        reason:
            'A 7 ms empty edit opening only the audio track held the picture '
            '~330 ms at every restart, like the video track’s 23 ms one.',
      );
    });

    test('a composition is cut from the first frame', () {
      final source = _instanceSource();

      expect(
        source,
        contains('if trimToCommonTrackEnd, startMs == 0 {'),
        reason:
            'Only a clip starting at zero, as on Android: an explicit start is '
            "the caller's own cut.",
      );
      expect(
        source,
        contains(
          'Self.lapStartPastEmptyEdits('
          'video: sourceVideoTrack, audio: sourceAudioTrack)',
        ),
      );
      expect(source, contains('startTime = await lapStartLoad'));
    });

    test('the sound loop starts where the picture does', () {
      final source = _instanceSource();

      expect(
        'fileStart: build.firstClipFileStart,'.allMatches(source),
        hasLength(2),
        reason:
            'A local clip decoded from its file and a streamed one decoded '
            'from its download both start where the composition is cut.',
      );
      expect(
        _loopSource(),
        contains('(decoded.firstTime.seconds - source.fileStart.seconds)'),
        reason:
            'The decode is placed against the lap start, so the audio under '
            'the empty edit is dropped as the picture skips it.',
      );
    });

    test('a looping feed clip loads without a preroll', () {
      expect(
        _instanceSource(),
        matches(
          RegExp(
            r'if !self\.isLooping \|\| self\.bufferProfile != \.feed \{\s+'
            r'self\.safePreroll\(at: startTime\)\s+\}',
          ),
        ),
        reason:
            'Played right after its preroll, a one-second clip held its last '
            'picture up to 81 ms too long at the first loop.',
      );
    });
  });
}

String _instanceSource() =>
    _sourceFile('DivineVideoPlayerInstance.swift').readAsStringSync();

String _loopSource() => _sourceFile('ClipAudioLoop.swift').readAsStringSync();

File _sourceFile(String name) {
  const sources = 'darwin/divine_video_player/Sources/divine_video_player/';
  final packageRelative = File('$sources$name');
  if (packageRelative.existsSync()) {
    return packageRelative;
  }
  return File('packages/divine_video_player/$sources$name');
}
