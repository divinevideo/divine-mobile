import 'package:models/models.dart';

/// Public hashtag shared by the recap publisher and its playback permalink.
const yearInReviewVideoHashtag = 'yearinreview';

/// Longest recap the renderer encodes, which bounds its permalink playback.
///
/// The hashtag is public, so anyone can tag a long video with it.
const yearInReviewMaxPlaybackDuration = Duration(seconds: 89);

/// Whether a post's permalink plays up to [yearInReviewMaxPlaybackDuration]:
/// any kind-34235 post with the recap hashtag, whoever published it.
bool isYearInReviewVideo(VideoEvent video) =>
    video.referenceKind == NIP71VideoKinds.addressableNormalVideo &&
    video.hashtags.contains(yearInReviewVideoHashtag);
