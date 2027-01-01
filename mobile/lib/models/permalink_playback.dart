// ABOUTME: Selects the native clip end for a video opened on its own.
// ABOUTME: A longer clip must never relax playback limits for adjacent posts.

import 'package:models/models.dart';
import 'package:openvine/config/official_accounts.dart' show kHqPubkeyHex;
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish_format.dart';

/// Playback policy for one resolved post. Paginated feeds always use [loop].
enum PermalinkPlayback {
  loop(AppConstants.maxFeedPlaybackDuration),
  recap(yearInReviewMaxPlaybackDuration),
  divineHq(null);

  const PermalinkPlayback(this.clipEnd);

  /// A null end lets the native player play the entire source.
  final Duration? clipEnd;

  /// Use the post's author, never a profile, link hint or reposter. The
  /// short-video kind is also the address supported by campaign pushes.
  static PermalinkPlayback forVideo(VideoEvent video) {
    if (video.pubkey == kHqPubkeyHex &&
        !video.isRepost &&
        NIP71VideoKinds.isAddressableVideoKind(video.referenceKind) &&
        (video.duration ?? 0) >
            AppConstants.maxFeedPlaybackDuration.inSeconds) {
      return divineHq;
    }
    return isYearInReviewVideo(video) ? recap : loop;
  }
}
