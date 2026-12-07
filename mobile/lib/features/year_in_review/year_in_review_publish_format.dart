import 'package:models/models.dart';

/// Public hashtag shared by the recap publisher and its playback permalink.
const yearInReviewVideoHashtag = 'yearinreview';

/// Whether a post is a full-length recap.
bool isYearInReviewVideo(VideoEvent video) =>
    video.referenceKind == NIP71VideoKinds.addressableNormalVideo &&
    video.hashtags.contains(yearInReviewVideoHashtag);
