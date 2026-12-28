// ABOUTME: Callbacks that judge one parsed video for the repository.
// ABOUTME: They let the app supply its rules without coupling to its services.

import 'package:models/models.dart';
import 'package:videos_repository/videos_repository.dart';

/// One rule of a [VideoVisibilityPolicy] about the video itself.
///
/// Returns `true` if the [video] should be hidden from results. A rule about
/// an account is a [BlockedVideoFilter].
typedef VideoContentFilter = bool Function(VideoEvent video);

/// Filter callback for videos hidden by known NIP-09 deletion tombstones.
///
/// Returns `true` if the [video] should be hidden from results.
typedef DeletedVideoFilter = bool Function(VideoEvent video);

/// Looks up the newest known revision of a video, which may be hidden.
///
/// Returns null when none is newer than [video].
typedef NewerVideoRevisionLookup = VideoEvent? Function(VideoEvent video);

/// Resolver for content-warning labels that should remain visible behind
/// a warning overlay rather than being hidden outright.
typedef VideoWarningLabelsResolver = List<String> Function(VideoEvent video);
