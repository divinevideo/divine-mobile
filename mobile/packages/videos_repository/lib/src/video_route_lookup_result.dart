// ABOUTME: Outcome of resolving a /video/<route-id> deep link.
// ABOUTME: Separates "no source had it" from "a source had it, filters hid it".

import 'package:models/models.dart';

/// Result of a route-id video lookup.
///
/// A plain `VideoEvent?` cannot express the difference between a video that
/// no source could supply and one that every source supplied but the
/// viewer's content filters removed. Both render as "video not found",
/// which is a lie for the second case and leaves the viewer with no way to
/// act — the video exists, plays, and is often their own.
sealed class VideoRouteLookupResult {
  const VideoRouteLookupResult();
}

/// A playable video the viewer is allowed to see.
final class VideoRouteFound extends VideoRouteLookupResult {
  /// Creates a result carrying the playable [video].
  ///
  /// When [hydration] is non-null, bulk-stats hydration is still finishing
  /// (or retrying after a transient failure) in the background; see
  /// [hydration] for what it yields.
  const VideoRouteFound(this.video, {this.hydration});

  /// The resolved video (may be playable before background stats hydration
  /// completes).
  final VideoEvent video;

  /// Optional background bulk-stats hydration continuation.
  ///
  /// Non-null when the lookup returned the playable video before stats
  /// hydration finished (for example, when bulk-stats exceeded the initial
  /// wait timeout or scheduled a transient retry). Yields the refreshed video,
  /// the same video when no stats came back, [VideoRouteHiddenByFilter] when
  /// the viewer's settings now hide it, or null when they need a proof verdict
  /// that never came.
  final Future<VideoRouteLookupResult?>? hydration;
}

/// A video that resolved and parsed, then was removed by the viewer's
/// content preferences.
///
/// Carries [video] so the presentation layer can explain *which* preference
/// is responsible (for example by checking the media host against the
/// "only show Divine-hosted videos" setting) without this package having to
/// know what the app's filters mean.
final class VideoRouteHiddenByFilter extends VideoRouteLookupResult {
  /// Creates a result carrying the [video] a content filter removed.
  const VideoRouteHiddenByFilter(this.video);

  /// The parsed video, so callers can explain which preference hid it.
  final VideoEvent video;
}

/// No source supplied the video.
final class VideoRouteMissing extends VideoRouteLookupResult {
  /// Creates a result meaning no source supplied the video.
  const VideoRouteMissing();
}
