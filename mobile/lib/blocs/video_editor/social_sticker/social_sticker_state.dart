part of 'social_sticker_cubit.dart';

/// A social sticker as the creator is setting it up.
class SocialStickerState extends Equatable {
  const SocialStickerState({
    required this.data,
    this.otherHashtags = const {},
    this.soundChoices = const [],
    this.personBlocked = false,
  });

  /// The sticker as it would be placed now.
  final SocialStickerData data;

  /// The post's hashtags besides this sticker's: the creator's own and those
  /// of the other hashtag stickers.
  final Set<String> otherHashtags;

  /// The sounds a sound credit can credit: those in the video with a title,
  /// and the one it credits now.
  final List<SocialStickerData> soundChoices;

  /// Whether the last person picked cannot be mentioned, or a crew was
  /// opened with someone on it who cannot be.
  final bool personBlocked;

  /// Whether a crew names as many people as a crew can.
  bool get isCrewFull =>
      data.kind == SocialStickerKind.crew &&
      data.people.length >= VideoStickerRegion.maxCrewSize;

  /// Whether this sticker's hashtag, a hashtag sticker's or an Add yours's,
  /// would take the post past the most hashtags a video can carry.
  bool get isOverHashtagLimit {
    final hashtag = data.hashtag;
    final addsHashtag =
        data.kind == SocialStickerKind.hashtag ||
        data.kind == SocialStickerKind.addYours;
    if (!addsHashtag || hashtag == null || hashtag.isEmpty) return false;
    return !otherHashtags.contains(hashtag) &&
        otherHashtags.length >= HashtagExtractor.maxHashtagsPerVideo;
  }

  /// Whether a countdown counts down to a moment that has passed, such as one
  /// in a draft reopened later.
  bool get isCountdownOver {
    final end = data.countdownEnd;
    return data.kind == SocialStickerKind.countdown &&
        end != null &&
        !end.isAfter(clock.now());
  }

  /// Whether the sticker can be placed as it is.
  bool get canConfirm =>
      data.isComplete && !isOverHashtagLimit && !isCountdownOver;

  SocialStickerState copyWith({
    SocialStickerData? data,
    bool? personBlocked,
  }) => SocialStickerState(
    data: data ?? this.data,
    otherHashtags: otherHashtags,
    soundChoices: soundChoices,
    personBlocked: personBlocked ?? this.personBlocked,
  );

  @override
  List<Object?> get props => [
    data,
    otherHashtags,
    soundChoices,
    personBlocked,
  ];
}
