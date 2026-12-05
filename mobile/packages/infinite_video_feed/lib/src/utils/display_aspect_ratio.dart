// ABOUTME: Recognises the stretched 16:9 renditions the pre-fix transcoder
// ABOUTME: wrote for square classic Vines, and the ratio that undoes them.

import 'package:divine_video_player/divine_video_player.dart';
import 'package:models/models.dart';

/// Frame sizes the pre-fix transcoder forced every rendition into:
/// `720p.mp4` and the 720p HLS stream, `480p.mp4` and the 480p HLS stream.
const _legacyRenditionSizes = {(1280, 720), (854, 480)};

/// Tolerance for a float32 pixel ratio that Media3 widens to a double.
const _squarePixelTolerance = 1e-6;

/// Whether [video] is one the pre-fix transcoder may have stretched, judged
/// from the event alone.
///
/// Only a classic Vine (`platform=vine`) whose `dim` is square qualifies:
/// those are the videos whose `720p.mp4` / `480p.mp4` renditions were forced
/// to 16:9 (divinevideo/divine-blossom#161). Because it needs no decoder
/// output, the loading layer can use it before the first frame.
// TODO(any): Remove once divinevideo/divine-blossom#161 re-transcodes the
// legacy renditions.
bool mayHaveLegacyStretchedRendition(VideoEvent video) {
  final width = video.width;
  return video.isOriginalVine &&
      width != null &&
      width > 0 &&
      width == video.height;
}

/// Whether [decoded] is a legacy stretched rendition of a video for which
/// [mayHaveLegacyStretchedRendition] holds.
///
/// The pre-fix transcoder wrote exactly 1280x720 or 854x480 with square
/// pixels. A rendition that carries a sample aspect ratio restoring the
/// source shape is already shown correctly and does not match.
///
/// Nothing on the client tells a stretched rendition apart from a correctly
/// encoded 1280x720 or 854x480 classic whose `dim` is stale and square, so
/// that video matches too and is squeezed to square.
bool isLegacyStretchedFrame(
  DivineVideoPlayerState decoded, {
  required bool mayHaveLegacyStretch,
}) =>
    mayHaveLegacyStretch &&
    _legacyRenditionSizes.contains((decoded.videoWidth, decoded.videoHeight)) &&
    (decoded.pixelWidthHeightRatio - 1).abs() < _squarePixelTolerance;

/// Returns the aspect ratio the feed should lay [decoded] out at.
///
/// A legacy stretched rendition (see [isLegacyStretchedFrame]) is laid out
/// square, which scales the stretch baked into its pixels back to the
/// classic's original geometry. Every other video keeps its decoded ratio,
/// so a stale `dim` on a correctly encoded file changes nothing, except on
/// the classic that [isLegacyStretchedFrame] cannot tell apart from a
/// stretched rendition.
double displayAspectRatio(
  DivineVideoPlayerState decoded, {
  required bool mayHaveLegacyStretch,
}) =>
    isLegacyStretchedFrame(decoded, mayHaveLegacyStretch: mayHaveLegacyStretch)
    ? 1
    : decoded.aspectRatio;
