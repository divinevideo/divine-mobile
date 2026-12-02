import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A single unchanged HLS clip is handed to `AVPlayerItem` directly instead of
/// being copied into an `AVMutableComposition`: an HLS `AVURLAsset` exposes no
/// tracks — `loadTracks(withMediaType:)` returns an empty array — so a
/// composition built from one always ends in
/// `CompositionError.noPlayableVideoTracks` and can never play.
///
/// Local files used to take that path too. On an iPhone 12 Pro a cached feed
/// clip played straight from its asset held its last frame a median 25 ms too
/// long and skipped the next lap's first frame at 53 of 58 seams; the same
/// files through the composition held 8 ms and skipped 2 of 38. So a local file
/// takes the composition, and its sound loop is decoded from the file there.
///
/// None of this has a Dart runtime surface, and the package's Swift harness
/// cannot run an `AVPlayer`, so the invariants are pinned as a source contract
/// the same way the composition guards are.
void main() {
  group('Apple native direct-item contract', () {
    test('only a single unchanged HLS clip skips the composition', () {
      final source = _appleSourceFile().readAsStringSync();
      final eligibility = _functionBody(
        source,
        'private static func soleDirectItemClip(',
      );

      expect(
        eligibility,
        contains('URL(string: uri)?.pathExtension.lowercased() == "m3u8"'),
        reason:
            'Every app-constructed HLS URL ends in .m3u8, so the path '
            'extension is the cheap deterministic signal that admits one - no '
            'extra load to discover the asset has no tracks.',
      );
      expect(
        eligibility,
        isNot(anyOf(contains('hasPrefix("http")'), contains('isFileURL'))),
        reason:
            'A local file must take the composition: played from its asset, '
            'each loop seam held the last frame and skipped the next lap’s '
            'first frame on an iPhone.',
      );
      expect(
        eligibility,
        contains('clipsRaw.count == 1'),
        reason:
            'Only a whole-timeline source may skip the composition — a '
            'multi-clip timeline still needs one to stitch.',
      );
      expect(
        eligibility,
        contains('(clip["startMs"] as? NSNumber)?.int64Value ?? 0 == 0'),
        reason:
            'An AVPlayerItem carries the whole asset from zero, so a non-zero '
            'startMs has no exact representation on this path and must not be '
            'diverted here — it would report a timeline that does not match '
            'what plays.',
      );
      expect(
        eligibility,
        contains(
          '(clip["playbackSpeed"] as? NSNumber)?.doubleValue ?? 1.0 == 1.0',
        ),
        reason:
            'Only the composition can rescale a clip, so an off-speed clip '
            'must keep taking that path.',
      );
      expect(
        eligibility,
        contains('(clip["volume"] as? NSNumber)?.doubleValue ?? 1.0 == 1.0'),
        reason:
            'Only the composition can apply per-clip volume with an audio mix, '
            'so a clip with custom volume must keep taking that path.',
      );

      final dispatch = source.indexOf('Self.soleDirectItemClip(in: clipsRaw)');
      final compositionCall = source.indexOf(
        'makeCompositionPlayerItem(from: clipsRaw)',
      );
      expect(dispatch, greaterThanOrEqualTo(0));
      expect(compositionCall, greaterThanOrEqualTo(0));
      expect(
        dispatch,
        lessThan(compositionCall),
        reason:
            'The eligibility check must gate the composition call, not follow '
            'it — otherwise the composition is built first and throws.',
      );
    });

    test('a single whole local clip loops its sound from its own file', () {
      final source = _appleSourceFile().readAsStringSync();
      final build = _functionBody(
        source,
        'private func buildComposition(',
      ).replaceAll(RegExp(r'\s+'), ' ');

      expect(
        build,
        contains(
          'if clipsRaw.count == 1, startMs == 0, clipVol == 1.0, '
          'clipSpeed == 1.0, url.isFileURL { loopFile = url }',
        ),
        reason:
            'Only a clip the loop can stand in for — whole, at full volume and '
            'normal speed — may have its sound replaced by the file decoded '
            'as is.',
      );
      expect(
        _functionBody(
          source,
          'private func makeCompositionPlayerItem(from build:',
        ).replaceAll(RegExp(r'\s+'), ' '),
        contains(
          'if let loopFile = build.loopFile { '
          'built.loopSource = ClipAudioLoop.Source( url: loopFile, '
          'fileStart: build.firstClipFileStart,',
        ),
        reason:
            'Without a loop source the composed local clip falls back to the '
            "player's own sound, whose seam only fades instead of crossing "
            'over.',
      );
    });

    test('the direct builder bounds an HLS asset without its tracks', () {
      final source = _appleSourceFile().readAsStringSync();
      final body = _functionBody(source, 'private func makeDirectPlayerItem(');

      expect(
        body,
        isNot(contains('loadTracks')),
        reason:
            'An HLS asset exposes no tracks, so nothing here may depend on '
            'reading them.',
      );
      expect(
        body,
        contains('AVPlayerItem(asset: asset)'),
        reason: 'The item must come straight from the AVURLAsset.',
      );
      expect(
        body.replaceAll(RegExp(r'\s+'), ' '),
        contains(
          'if CMTimeCompare(endTime, assetDuration) < 0 { '
          'playerItem.forwardPlaybackEndTime = endTime '
          'built.loopTimeRange = CMTimeRange(start: .zero, end: endTime) }',
        ),
        reason:
            'AVPlayerLooper honours only its own range when it wraps, and a '
            'player that is not looping has only forwardPlaybackEndTime, so a '
            'clip end shorter than the playlist needs both.',
      );
      expect(
        body,
        contains('avURLAssetHTTPHeaderFieldsKey'),
        reason:
            'Gated HLS playback authenticates with a viewer-auth header, which '
            'is lost if the asset is built without the header options.',
      );
      expect(
        body,
        isNot(contains('loopAudioMix =')),
        reason:
            'Publishing the shared mix inside the builder lets a newer load '
            'write it before that load installs. prewarm would then stamp the '
            'newer fades onto the item still looping.',
      );
      expect(
        body,
        isNot(contains('audioTapProcessor')),
        reason:
            'A processing tap on the looping items held playback ~360 ms at '
            'every start and ~420 ms at every join under AVPlayerLooper.',
      );
    });

    test('a superseded load installs nothing', () {
      final source = _appleSourceFile().readAsStringSync();
      expect(
        _functionBody(source, 'private func abandonsSetClips('),
        contains(
          'guard generation != setClipsGeneration else { return false }',
        ),
        reason:
            'The check a superseded call runs before it installs, before it '
            'reports ready, and before it reports a failure.',
      );
      final install = _functionBody(source, 'private func handleSetClips(');
      final stillCurrent = install.indexOf(
        'self.abandonsSetClips(callGeneration',
      );
      final publish = install.indexOf(
        'self.loopAudioMix = playerItem.audioMix',
      );
      expect(stillCurrent, greaterThanOrEqualTo(0));
      expect(
        publish,
        greaterThan(stillCurrent),
        reason:
            'The shared mix is what prewarm stamps onto every looping copy. '
            'It may be published only after this call is still the latest, '
            'and only from the item about to be installed.',
      );
      final catchAt = install.indexOf('} catch {');
      final errorStatus = install.indexOf('self.currentStatus = "error"');
      final catchGuard = install.indexOf(
        'self.abandonsSetClips(callGeneration',
        catchAt,
      );
      expect(catchAt, greaterThanOrEqualTo(0));
      expect(catchGuard, greaterThan(catchAt));
      expect(
        catchGuard,
        lessThan(errorStatus),
        reason:
            'A superseded load that throws must not mark the player errored. '
            'The newer call may already be playing, and this catch would '
            'clear its timeout and broadcast a failure for that video.',
      );
    });
  });
}

/// Source text of the function opening at [signature], up to the next
/// declaration at the same indentation.
String _functionBody(String source, String signature) {
  final start = source.indexOf(signature);
  expect(
    start,
    greaterThanOrEqualTo(0),
    reason: 'Expected to find `$signature` in the Apple player source.',
  );
  final next = source.indexOf('\n    private ', start + signature.length);
  return source.substring(start, next == -1 ? source.length : next);
}

/// The iOS and macOS players share a single Darwin source tree
/// (`darwin/divine_video_player/Sources/`), so the contract is asserted once.
File _appleSourceFile() {
  final packageRelative = File(
    'darwin/divine_video_player/Sources/divine_video_player/'
    'DivineVideoPlayerInstance.swift',
  );
  if (packageRelative.existsSync()) {
    return packageRelative;
  }

  return File(
    'packages/divine_video_player/'
    'darwin/divine_video_player/Sources/divine_video_player/'
    'DivineVideoPlayerInstance.swift',
  );
}
