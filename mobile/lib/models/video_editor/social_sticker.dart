// ABOUTME: A social or interactive sticker (a mention, crew, playlist, poll,
// ABOUTME: RSVP and more), kept in its layer's meta, and what it adds to the post.

import 'dart:convert';

import 'package:challenge_protocol/challenge_protocol.dart'
    show ChallengeDefinition, NostrEvent, parseChallengeEvent;
import 'package:characters/characters.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:models/models.dart'
    show
        AudioEvent,
        CuratedList,
        NostrHexUtils,
        UserProfile,
        VideoStickerAudience,
        VideoStickerKind,
        VideoStickerRegion;
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/sticker_text_glyphs.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:poll_repository/poll_repository.dart' show Poll;
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:rsvp_repository/rsvp_repository.dart' show CalendarEvent;
import 'package:uuid/uuid.dart';

/// The [infoStickerLayerKindKey] value of a social sticker layer.
const String socialStickerLayerKind = 'divine.socialSticker';

/// What a social sticker points to.
enum SocialStickerKind {
  /// A person, who is mentioned in the post.
  mention,

  /// Several people at once, each mentioned in the post: their avatars and
  /// names on one pill. A tap in the player lists them.
  crew,

  /// A hashtag, which is added to the post's tags.
  hashtag,

  /// A web page, shown by a short title or its domain, whose address is
  /// added to the post.
  link,

  /// One of the creator's video lists, shown by its title. A tap opens the
  /// list.
  playlist,

  /// The Divine challenge the video is recorded for, shown by its title. A
  /// tap opens the challenge, where viewers can join in.
  challenge,

  /// The title and artist of a sound used in the video.
  soundCredit,

  /// A title and the moment it counts down to. The Divine player shows the
  /// time left over it, and a tap sets a reminder for when it ends.
  countdown,

  /// The comment or video this video replies to: who wrote it and what they
  /// wrote, or the video's thumbnail. A tap opens it.
  reply,

  /// A question with two to four answers viewers vote on, and see the
  /// results of once they did.
  poll,

  /// A poll with one right answer, which viewers see once they answered.
  quiz,

  /// A question viewers rate by dragging an emoji along a slider; they see
  /// where everyone put it on average.
  slider,

  /// A question such as "Ask me anything" viewers answer in a private
  /// message to the creator.
  question,

  /// A prompt such as "Show your desk setup" viewers answer with a video of
  /// their own, which joins its chain by the hashtag the answers share. The
  /// Divine player shows who joined.
  addYours,

  /// The video's video replies: the Divine player shows their avatars, how
  /// many there are and the latest ones' thumbnails, and a tap opens them.
  replies,

  /// A title and the moment an event starts, published as a NIP-52 calendar
  /// event. The Divine player shows who is coming, and a tap says the viewer
  /// comes too and sets a reminder for when it starts.
  rsvp;

  /// Whether viewers vote on the sticker.
  bool get isPoll => this == poll || this == quiz || this == slider;

  /// Whether the sticker is a card viewers act on in the player: a vote, a
  /// question, an Add yours, the replies or an RSVP. A video carries one,
  /// which stays clear of the feed's buttons and caption and above every
  /// other layer.
  bool get isInteractiveCard =>
      isPoll ||
      this == question ||
      this == addYours ||
      this == replies ||
      this == rsvp;

  /// Whether the sticker counts down to a moment it shows: a countdown, or
  /// an RSVP to the moment its event starts.
  bool get hasMoment => this == countdown || this == rsvp;

  /// Whether viewers answer the sticker with a video of their own, so its
  /// creator can choose who may; see [SocialStickerData.audience].
  bool get takesVideoAnswers => this == addYours || this == replies;

  /// The looks a sticker of this kind can take, the default first.
  ///
  /// A countdown takes only solid looks, so the player's copy can hide its
  /// date in the frames; the interactive cards take their one white card,
  /// which the copy draws the votes, who joined or the replies on over the
  /// frames; a reply's card takes a light or a dark one.
  List<InfoStickerStyle> get styles => switch (this) {
    countdown => const [
      InfoStickerStyle.light,
      InfoStickerStyle.brand,
      InfoStickerStyle.highlight,
    ],
    poll ||
    quiz ||
    slider ||
    question ||
    addYours ||
    replies ||
    rsvp => const [InfoStickerStyle.light],
    reply => const [InfoStickerStyle.light, InfoStickerStyle.dark],
    _ => InfoStickerStyle.pills,
  };
}

/// How a sound credit shows its sound.
enum SocialStickerSoundDesign {
  /// A music note before the title and artist.
  note,

  /// A vinyl record before the title and artist.
  vinyl,

  /// A cassette tape before the title and artist.
  cassette,

  /// Equalizer bars before the title and artist.
  equalizer,

  /// A music player: the title and artist above a progress bar and its
  /// controls.
  player,
}

/// What a social sticker layer shows and how it looks.
///
/// Stored in both meta slots of its `WidgetLayer`, like an info sticker. A
/// mention, a hashtag and a link also go into the published event; see
/// [SocialStickerCredits]. A reply keeps the name, text and picture of what it
/// replies to as they were when the reply camera was opened.
class SocialStickerData extends Equatable {
  const SocialStickerData({
    required this.kind,
    this.style = InfoStickerStyle.light,
    this.pubkey,
    this.name,
    this.hashtag,
    this.url,
    this.linkTitle,
    this.playlistAddress,
    this.playlistTitle,
    this.challengeAddress,
    this.challengeTitle,
    this.soundTitle,
    this.soundArtist,
    this.soundId,
    this.soundDesign = SocialStickerSoundDesign.note,
    this.lyric,
    this.countdownTitle,
    this.countdownEnd,
    this.localeName,
    this.use24HourFormat = false,
    this.replyEventId,
    this.replyText,
    this.replyImageUrl,
    this.replyToVideo = false,
    this.pollQuestion,
    this.pollOptions = const [],
    this.quizAnswer,
    this.sliderEmoji,
    this.prompt,
    this.chainRoot,
    this.audience = VideoStickerAudience.everyone,
    this.rsvpId,
    this.people = const [],
  });

  /// A new poll or quiz of [kind] with two empty answers, or a new slider
  /// rated with the first of [sliderEmojis].
  factory SocialStickerData.poll(SocialStickerKind kind) => SocialStickerData(
    kind: kind,
    pollOptions: kind == SocialStickerKind.slider ? const [] : const ['', ''],
    quizAnswer: kind == SocialStickerKind.quiz ? 0 : null,
    sliderEmoji: kind == SocialStickerKind.slider ? sliderEmojis.first : null,
  );

  /// The emoji a slider can be rated with.
  static const List<String> sliderEmojis = [
    '😍',
    '😂',
    '😋',
    '🔥',
    '😮',
    '😢',
    '👏',
    '💯',
  ];

  /// The most characters a poll's question can have.
  static const int maxPollQuestionLength = 80;

  /// The most characters an answer of a poll can have.
  static const int maxPollOptionLength = 32;

  /// A new question, Add yours or replies sticker asking or titled [prompt],
  /// which for an Add yours shares [hashtag] among its answers.
  factory SocialStickerData.interactive(
    SocialStickerKind kind, {
    String? prompt,
    String? hashtag,
  }) => SocialStickerData(kind: kind, prompt: prompt, hashtag: hashtag);

  /// The most characters a question, an Add yours prompt or a replies
  /// sticker's title can have.
  static const int maxPromptLength = 80;

  /// [prompt] as the hashtag an Add yours starts with: its words run
  /// together, as a video's hashtag is written, or `null` when that makes no
  /// hashtag.
  static String? hashtagForPrompt(String prompt) =>
      HashtagExtractor.normalizeVideoHashtag(
        prompt.replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ''),
      );

  /// A mention of [profile] in [style], by their handle or, without one, by
  /// their name.
  factory SocialStickerData.mentionOf(
    UserProfile profile, {
    InfoStickerStyle style = InfoStickerStyle.light,
  }) {
    final handle = profile.handle;
    return SocialStickerData(
      kind: SocialStickerKind.mention,
      style: style,
      pubkey: profile.pubkey,
      name: handle.isNotEmpty
          ? handle.replaceFirst('@', '')
          : profile.bestDisplayName,
    );
  }

  /// A crew of [profiles] in [style], each by their name.
  factory SocialStickerData.crewOf(
    Iterable<UserProfile> profiles, {
    InfoStickerStyle style = InfoStickerStyle.light,
  }) => SocialStickerData(
    kind: SocialStickerKind.crew,
    style: style,
    people: [for (final profile in profiles) SocialStickerPerson.of(profile)],
  );

  /// The credit for [sound], or `null` when it has no title to credit.
  ///
  /// The artist is credited when the sound names one; a third of Divine's
  /// own library does not. A sound from that library keeps its artist in
  /// [AudioEvent.source]; for any other sound that field names where the
  /// sound came from rather than who made it.
  static SocialStickerData? soundCreditFor(AudioEvent sound) {
    final title = sound.title?.trim();
    if (title == null || title.isEmpty) return null;
    final artist =
        (sound.creatorName ??
                sound.externalSource?.creatorName ??
                (sound.isBundled ? sound.source : null))
            ?.trim();
    return SocialStickerData(
      kind: SocialStickerKind.soundCredit,
      soundTitle: title,
      soundArtist: (artist?.isEmpty ?? true) ? null : artist,
      soundId: sound.soundPageId,
    );
  }

  /// The credits for the distinct sounds among [sounds] that have a title,
  /// in order; a sound used twice is offered once.
  static List<SocialStickerData> soundCreditsFor(Iterable<AudioEvent> sounds) {
    final credits = <SocialStickerData>[];
    for (final credit in sounds.map(soundCreditFor).nonNulls) {
      if (!credits.any(credit.isSameSound)) credits.add(credit);
    }
    return credits;
  }

  /// [raw] as the web address a link sticker opens, with `https://` added
  /// when it names no scheme, or `null` when it is no http(s) address of a
  /// named host.
  ///
  /// The same rules a profile's website follows; anything more, such as a
  /// warning before a viewer leaves Divine, belongs to the tap target that
  /// opens it.
  static String? normalizeLinkUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.contains(RegExp(r'\s'))) return null;
    final hasScheme = trimmed.contains(RegExp('^[a-zA-Z][a-zA-Z0-9+.-]*://'));
    final uri = Uri.tryParse(hasScheme ? trimmed : 'https://$trimmed');
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      return null;
    }
    final host = uri.host;
    if (host.isEmpty || !host.contains('.') || host.endsWith('.')) {
      return null;
    }
    return uri.toString();
  }

  /// The most characters a line of lyrics can have.
  static const int maxLyricLength = 80;

  /// The most characters a link's title can have.
  static const int maxLinkTitleLength = 40;

  /// The most characters a playlist's title can have.
  static const int maxPlaylistTitleLength = 40;

  /// A playlist in [style] pointing to [list], which [owner], a hex public
  /// key, wrote unless the list names its own author, and showing its name
  /// cut to [maxPlaylistTitleLength].
  factory SocialStickerData.playlistOf(
    CuratedList list, {
    required String owner,
    InfoStickerStyle style = InfoStickerStyle.light,
  }) {
    final name = list.name.replaceAll(RegExp(r'\s+'), ' ').trim();
    final chars = name.characters;
    return SocialStickerData(
      kind: SocialStickerKind.playlist,
      style: style,
      playlistAddress: playlistAddressOf(list, owner: owner),
      playlistTitle: chars.length <= maxPlaylistTitleLength
          ? name
          : chars.take(maxPlaylistTitleLength).toString().trimRight(),
    );
  }

  /// The address a playlist opens [list] by, `30005:<pubkey>:<d>`, naming
  /// [owner] when the list names no author of its own.
  static String playlistAddressOf(CuratedList list, {required String owner}) =>
      [
        VideoStickerRegion.videoListKind,
        (list.pubkey ?? owner).toLowerCase(),
        list.id,
      ].join(':');

  /// [lists] in the order a playlist offers them: the ones it can point to
  /// first, then the private ones, each the most recently changed first.
  static List<CuratedList> playlistChoices(Iterable<CuratedList> lists) =>
      lists.toList()..sort(
        (a, b) => canPointTo(a) == canPointTo(b)
            ? b.updatedAt.compareTo(a.updatedAt)
            : canPointTo(a)
            ? -1
            : 1,
      );

  /// Whether a playlist can point to [list]: a public one, whose videos a
  /// viewer can see. A private list's videos are encrypted to its owner.
  static bool canPointTo(CuratedList list) => list.publicationTarget.isPublic;

  /// The most characters a challenge's title shows.
  static const int maxChallengeTitleLength = 40;

  /// A challenge in [style] pointing to the challenge [definition], its
  /// signed definition, defines and showing its title on one line, cut to
  /// fit; `null` when [definition] is no valid definition of a challenge, or
  /// of one a published sticker could not open.
  static SocialStickerData? challengeOf(
    NostrEvent definition, {
    InfoStickerStyle style = InfoStickerStyle.light,
  }) {
    final parsed = parseChallengeEvent(definition).value;
    if (parsed is! ChallengeDefinition) return null;
    final title = parsed.title.replaceAll(RegExp(r'\s+'), ' ').trim();
    final sticker = SocialStickerData(
      kind: SocialStickerKind.challenge,
      style: style,
      challengeAddress: parsed.coordinate,
      challengeTitle: _fitChallengeTitle(title),
    );
    return _opensItsChallenge(sticker) ? sticker : null;
  }

  /// Whether a viewer's app can read [challenge] back from its tag and link
  /// to it. A definition's d-tag can be anything; a tag's and an naddr's
  /// cannot.
  static bool _opensItsChallenge(SocialStickerData challenge) {
    final target = challenge.tapTarget;
    if (target == null) return false;
    final region = VideoStickerRegion.fromTag(
      VideoStickerRegion(
        kind: challenge.tapKind,
        target: target,
        centerX: 0.5,
        centerY: 0.5,
        width: 0.5,
        height: 0.5,
        label: challenge.tapLabel,
      ).toTag(),
    );
    final identifier = region?.challengeCoordinate?.identifier;
    return identifier != null &&
        region?.target == target &&
        // An naddr gives each field a single byte for its length.
        utf8.encode(identifier).length <= 255;
  }

  /// [title], cut to end in an ellipsis when it has more characters than a
  /// challenge shows, or more code units than a sticker tag's label holds: a
  /// single emoji can take more than ten.
  static String _fitChallengeTitle(String title) {
    bool fits(String text) =>
        text.characters.length <= maxChallengeTitleLength &&
        text.length <= VideoStickerRegion.maxLabelLength;
    if (fits(title)) return title;
    var kept = title.characters.take(maxChallengeTitleLength - 1);
    String cut() => '${kept.toString().trimRight()}…';
    while (kept.isNotEmpty && !fits(cut())) {
      kept = kept.skipLast(1);
    }
    return cut();
  }

  /// The most characters a countdown's title can have.
  static const int maxCountdownTitleLength = 40;

  /// A new countdown, in [style], writing its date in [localeName], its time
  /// on a 24-hour clock when [use24HourFormat], and counting down to the full
  /// hour after a day from [now].
  factory SocialStickerData.countdown({
    required DateTime now,
    String? localeName,
    bool use24HourFormat = false,
    InfoStickerStyle style = InfoStickerStyle.light,
  }) => SocialStickerData(
    kind: SocialStickerKind.countdown,
    style: style,
    localeName: localeName,
    use24HourFormat: use24HourFormat,
    countdownEnd: defaultCountdownEnd(now).toUtc(),
  );

  /// The sticker showing what [context] replies to, from the snapshot taken
  /// when the reply camera was opened, or `null` when it has none. The comment
  /// is kept on one line and cut to [maxReplyTextLength].
  static SocialStickerData? replyTo(
    VideoReplyContext context, {
    InfoStickerStyle style = InfoStickerStyle.light,
  }) {
    final name = context.replyToName?.trim();
    if (name == null || name.isEmpty) return null;
    final text = context.replyToText?.replaceAll(RegExp(r'\s+'), ' ').trim();
    final chars = text?.characters;
    final imageUrl = context.replyToImageUrl?.trim();
    return SocialStickerData(
      kind: SocialStickerKind.reply,
      style: style,
      pubkey: context.replyToPubkey,
      name: name,
      replyEventId: context.replyToEventId,
      replyText: chars == null || chars.isEmpty
          ? null
          : chars.length <= maxReplyTextLength
          ? text
          : '${chars.take(maxReplyTextLength - 1).toString().trimRight()}…',
      replyImageUrl: imageUrl == null || imageUrl.isEmpty ? null : imageUrl,
      replyToVideo: !context.isReplyToComment,
    );
  }

  /// A new RSVP, writing its date in [localeName] and its time on a 24-hour
  /// clock when [use24HourFormat], starting at the full hour after a day from
  /// [now], with a calendar event of its own; [id] names it for a test.
  factory SocialStickerData.rsvp({
    required DateTime now,
    String? localeName,
    bool use24HourFormat = false,
    String? id,
  }) => SocialStickerData(
    kind: SocialStickerKind.rsvp,
    localeName: localeName,
    use24HourFormat: use24HourFormat,
    countdownEnd: defaultCountdownEnd(now).toUtc(),
    rsvpId: id ?? const Uuid().v4(),
  );

  /// The meta key an RSVP keeps its calendar event's `d` tag under.
  static const String rsvpIdMetaKey = 'rsvpId';

  /// [saved], an editor's saved state or parameters, with every RSVP's
  /// calendar event id swapped for the one [newIdOf] gives it, as when a
  /// draft is copied into a project of its own: published as it was, the
  /// copy's event would replace the original's and share its RSVPs.
  static Map<String, dynamic> withNewRsvpIds(
    Map<String, dynamic> saved,
    String Function(String id) newIdOf,
  ) {
    Object? swap(Object? value) => switch (value) {
      Map<String, dynamic>() => {
        for (final MapEntry(:key, value: inner) in value.entries)
          key: key == rsvpIdMetaKey && inner is String
              ? newIdOf(inner)
              : swap(inner),
      },
      List<dynamic>() => [for (final item in value) swap(item)],
      _ => value,
    };
    return swap(saved)! as Map<String, dynamic>;
  }

  /// The full hour after a day from [now], where a new countdown starts.
  static DateTime defaultCountdownEnd(DateTime now) {
    final local = now.toLocal();
    return DateTime(local.year, local.month, local.day + 1, local.hour + 1);
  }

  /// The most characters of a comment a reply shows.
  static const int maxReplyTextLength = 140;

  /// What the sticker points to.
  final SocialStickerKind kind;

  /// How the sticker looks; one of its kind's [SocialStickerKind.styles].
  final InfoStickerStyle style;

  /// The hex public key of the person a mention names, or of the one who
  /// wrote what a reply replies to.
  final String? pubkey;

  /// The handle or name a mention shows after its `@`, or a reply shows for
  /// whoever wrote what it replies to, as it was when the creator picked the
  /// person or recorded the reply.
  final String? name;

  /// The hashtag a hashtag sticker shows, normalized and without its `#`.
  final String? hashtag;

  /// The web address a link sticker points to, as [normalizeLinkUrl] wrote
  /// it.
  final String? url;

  /// The short title a link sticker shows instead of its domain.
  final String? linkTitle;

  /// The address of the video list a playlist opens, `30005:<pubkey>:<d>`.
  final String? playlistAddress;

  /// The title a playlist shows, its list's name unless the creator changed
  /// it.
  final String? playlistTitle;

  /// The address of the challenge a challenge sticker opens,
  /// `31923:<pubkey>:<d>`: the organizer and the d-tag of its definition.
  final String? challengeAddress;

  /// The title a challenge sticker shows, its challenge's as it was when the
  /// video was recorded for it.
  final String? challengeTitle;

  /// The title of the credited sound.
  final String? soundTitle;

  /// The artist of the credited sound.
  final String? soundArtist;

  /// The id the credited sound's page opens it by, so a tap on the published
  /// sticker opens that sound; see [AudioEvent.soundPageId].
  final String? soundId;

  /// How a sound credit shows its sound.
  final SocialStickerSoundDesign soundDesign;

  /// A line of lyrics the creator added under a sound credit.
  final String? lyric;

  /// The title a countdown shows over its date, such as "Summer", or the
  /// title of an RSVP's event.
  final String? countdownTitle;

  /// The moment a countdown counts down to, or an RSVP's event starts, in
  /// UTC.
  final DateTime? countdownEnd;

  /// The locale a countdown or an RSVP writes its date in, as
  /// `Locale.toString` gives it, so a draft reopened in another language
  /// looks the way it was published.
  final String? localeName;

  /// Whether a countdown or an RSVP writes its time on a 24-hour clock, as
  /// the phone did when it was made.
  final bool use24HourFormat;

  /// The hex id of the comment or video a reply replies to.
  final String? replyEventId;

  /// The text of the comment a reply replies to, cut to
  /// [maxReplyTextLength]; `null` for a reply to a video.
  final String? replyText;

  /// The picture a reply shows: the avatar of whoever wrote the comment, or
  /// the thumbnail of the video.
  final String? replyImageUrl;

  /// Whether a reply replies to a video rather than to a comment.
  final bool replyToVideo;

  /// The question a poll, quiz or slider asks.
  final String? pollQuestion;

  /// The answers of a poll or a quiz, in the order they show; a new answer
  /// starts empty.
  final List<String> pollOptions;

  /// The index among [pollOptions] of a quiz's right answer.
  final int? quizAnswer;

  /// The emoji a slider is rated with.
  final String? sliderEmoji;

  /// What a question asks, what an Add yours prompts its answers to show, or
  /// the title of a replies sticker.
  final String? prompt;

  /// The address of the first video of the chain an Add yours answers, or
  /// `null` when this video starts its chain. An answer carries the same
  /// sticker with the same chain, so every video in it counts the others.
  final String? chainRoot;

  /// Who may answer an Add yours or replies sticker with a video;
  /// [VideoStickerAudience.everyone] for any other kind. An answer to an Add
  /// yours keeps the one its chain started with.
  final VideoStickerAudience audience;

  /// The `d` tag of an RSVP's calendar event, chosen when the sticker is made
  /// and kept, so publishing the video again replaces the event and keeps the
  /// RSVPs on it.
  final String? rsvpId;

  /// The people a crew names, in the order it shows them.
  final List<SocialStickerPerson> people;

  /// Whether the sticker stays out of the video's frames: an Add yours or
  /// replies sticker only some may answer, which the player shows to them
  /// and to everyone else once someone answered.
  bool get isLeftOutOfFrames => kind.takesVideoAnswers && audience.isRestricted;

  /// The domain of a link's address, without `www.`, as the sticker shows
  /// it when it has no title.
  String? get linkDomain {
    final host = Uri.tryParse(url ?? '')?.host;
    if (host == null || host.isEmpty) return null;
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  /// Whether the sticker moves with the video: a record or a cassette's reels
  /// turning, an equalizer following the sound, a player's bar running.
  bool get isAnimated =>
      kind == SocialStickerKind.soundCredit &&
      soundDesign != SocialStickerSoundDesign.note;

  /// The text the sticker draws, its link or note mark aside. A countdown's
  /// date is left out: the copy the player draws over it covers it with the
  /// time left.
  String get _drawnText => [
    name,
    for (final person in people) person.name,
    hashtag,
    linkTitle ?? linkDomain,
    playlistTitle,
    challengeTitle,
    soundTitle,
    soundArtist,
    lyric,
    countdownTitle,
    replyText,
    pollQuestion,
    ...pollOptions,
    sliderEmoji,
    prompt,
  ].nonNulls.join('\n');

  /// Whether the sticker's text is in the sticker font but for its emoji,
  /// which look the same on every phone only in the sticker emoji font. Text
  /// with a character neither font has does not count: another phone draws
  /// it differently anyway.
  bool get hasEmoji => StickerTextGlyphs.of(_drawnText) == .emoji;

  /// Whether the sticker's text allows a sharp copy over the same sticker in
  /// a video's frames. A solid pill hides the sticker beneath, so its text
  /// can be in any script and its emoji in any font. The frames show through
  /// any other look, so its text needs glyphs every phone draws alike: all in
  /// the sticker font, with emoji in the loaded sticker emoji font. Whether
  /// the sticker holds still is up to the caller; see [isAnimated]. A reply
  /// or a crew is never drawn again: its pictures are not in the event.
  bool canBeRedrawn({required bool emojiFontLoaded}) =>
      kind != SocialStickerKind.reply &&
      kind != SocialStickerKind.crew &&
      (style.hasSolidPill ||
          StickerTextGlyphs.of(
            _drawnText,
          ).isDrawnAlike(emojiFontLoaded: emojiFontLoaded));

  /// Whether the sticker moves with how loud the video's sound is.
  bool get listensToSound =>
      kind == SocialStickerKind.soundCredit &&
      soundDesign == SocialStickerSoundDesign.equalizer;

  /// Whether this credits the same sound as [other].
  bool isSameSound(SocialStickerData other) =>
      soundTitle == other.soundTitle && soundArtist == other.soundArtist;

  /// Whether the sticker has everything it needs to be placed.
  bool get isComplete => switch (kind) {
    SocialStickerKind.mention =>
      NostrHexUtils.isValidPubkey(pubkey ?? '') && (name?.isNotEmpty ?? false),
    SocialStickerKind.crew => _isCompleteCrew,
    SocialStickerKind.hashtag =>
      HashtagExtractor.normalizeVideoHashtag(hashtag ?? '') != null,
    SocialStickerKind.link => normalizeLinkUrl(url ?? '') != null,
    SocialStickerKind.playlist =>
      VideoStickerRegion.isVideoListAddress(playlistAddress ?? '') &&
          _hasPlaylistTitle,
    SocialStickerKind.challenge =>
      VideoStickerRegion.isCalendarEventAddress(challengeAddress ?? '') &&
          _hasChallengeTitle,
    SocialStickerKind.soundCredit => soundTitle?.isNotEmpty ?? false,
    SocialStickerKind.countdown =>
      (countdownTitle?.trim().isNotEmpty ?? false) && countdownEnd != null,
    SocialStickerKind.reply =>
      NostrHexUtils.isValidEventId(replyEventId?.toLowerCase() ?? '') &&
          (name?.isNotEmpty ?? false),
    SocialStickerKind.poll ||
    SocialStickerKind.quiz ||
    SocialStickerKind.slider => _isCompletePoll,
    SocialStickerKind.question || SocialStickerKind.replies => _hasPrompt,
    SocialStickerKind.addYours =>
      _hasPrompt &&
          HashtagExtractor.normalizeVideoHashtag(hashtag ?? '') != null,
    SocialStickerKind.rsvp =>
      (countdownTitle?.trim().isNotEmpty ?? false) &&
          !countdownTitle!.contains('\n') &&
          countdownEnd != null &&
          (rsvpId?.isNotEmpty ?? false),
  };

  /// Whether a crew names [VideoStickerRegion.minCrewSize] to
  /// [VideoStickerRegion.maxCrewSize] different people, each by a name on
  /// one line, and their names fit a sticker tag's label.
  bool get _isCompleteCrew {
    final pubkeys = {
      for (final person in people) person.pubkey.toLowerCase(),
    };
    return people.length >= VideoStickerRegion.minCrewSize &&
        people.length <= VideoStickerRegion.maxCrewSize &&
        pubkeys.length == people.length &&
        pubkeys.every(NostrHexUtils.isValidPubkey) &&
        people.every(
          (person) =>
              person.name.trim().isNotEmpty && !person.name.contains('\n'),
        ) &&
        (tapLabel?.length ?? 0) <= VideoStickerRegion.maxLabelLength;
  }

  /// Whether a playlist has a title, on one line no longer than
  /// [maxPlaylistTitleLength].
  bool get _hasPlaylistTitle {
    final text = playlistTitle?.trim() ?? '';
    return text.isNotEmpty &&
        !text.contains('\n') &&
        text.characters.length <= maxPlaylistTitleLength;
  }

  /// Whether a challenge has a title, on one line no longer than
  /// [maxChallengeTitleLength] that fits a sticker tag's label.
  bool get _hasChallengeTitle {
    final text = challengeTitle?.trim() ?? '';
    return text.isNotEmpty &&
        !text.contains('\n') &&
        text.characters.length <= maxChallengeTitleLength &&
        text.length <= VideoStickerRegion.maxLabelLength;
  }

  /// Whether a question, Add yours or replies sticker has what it asks or is
  /// titled, on one line no longer than [maxPromptLength].
  bool get _hasPrompt {
    final text = prompt?.trim() ?? '';
    return text.isNotEmpty &&
        !text.contains('\n') &&
        text.characters.length <= maxPromptLength;
  }

  /// Whether a poll, quiz or slider has its question and what there is to
  /// pick, a quiz its right answer, and all of it fits a sticker tag, whose
  /// label holds the question and each answer on a line of its own.
  bool get _isCompletePoll {
    if (pollQuestion?.trim().isEmpty ?? true) return false;
    if ([
      pollQuestion!,
      ...pollOptions,
    ].any((text) => text.trim().contains('\n'))) {
      return false;
    }
    final label = tapLabel ?? '';
    if (label.length > VideoStickerRegion.maxLabelLength) return false;
    if (kind == SocialStickerKind.slider) {
      return sliderEmoji?.isNotEmpty ?? false;
    }
    final answers = pollOptions.map((option) => option.trim()).toList();
    final quizAnswer = this.quizAnswer;
    return answers.length >= Poll.minOptions &&
        answers.length <= Poll.maxOptions &&
        answers.every((answer) => answer.isNotEmpty) &&
        (kind != SocialStickerKind.quiz ||
            (quizAnswer != null &&
                quizAnswer >= 0 &&
                quizAnswer < answers.length));
  }

  /// The poll a poll, quiz or slider is published as, or `null` for any other
  /// sticker or one that is not complete.
  Poll? toPoll() {
    if (!kind.isPoll || !isComplete) return null;
    final question = pollQuestion!.trim();
    return kind == SocialStickerKind.slider
        ? Poll.slider(question: question, emoji: sliderEmoji!)
        : Poll.choice(
            question: question,
            answers: [for (final option in pollOptions) option.trim()],
            answerIndex: kind == SocialStickerKind.quiz ? quizAnswer : null,
          );
  }

  /// The calendar event an RSVP is published as, or `null` for any other
  /// sticker or one that is not complete.
  CalendarEvent? toCalendarEvent() {
    if (kind != SocialStickerKind.rsvp || !isComplete) return null;
    return CalendarEvent(
      id: rsvpId!,
      title: countdownTitle!.trim(),
      start: countdownEnd!,
    );
  }

  /// What a tap on the sticker opens on the published video.
  VideoStickerKind get tapKind => switch (kind) {
    SocialStickerKind.link => VideoStickerKind.link,
    SocialStickerKind.playlist => VideoStickerKind.playlist,
    SocialStickerKind.challenge => VideoStickerKind.challenge,
    SocialStickerKind.mention => VideoStickerKind.mention,
    SocialStickerKind.crew => VideoStickerKind.crew,
    SocialStickerKind.hashtag => VideoStickerKind.hashtag,
    SocialStickerKind.soundCredit => VideoStickerKind.sound,
    SocialStickerKind.countdown => VideoStickerKind.countdown,
    SocialStickerKind.reply => VideoStickerKind.reply,
    SocialStickerKind.poll => VideoStickerKind.poll,
    SocialStickerKind.quiz => VideoStickerKind.quiz,
    SocialStickerKind.slider => VideoStickerKind.slider,
    SocialStickerKind.question => VideoStickerKind.question,
    SocialStickerKind.addYours => VideoStickerKind.prompt,
    SocialStickerKind.replies => VideoStickerKind.replies,
    SocialStickerKind.rsvp => VideoStickerKind.rsvp,
  };

  /// The web address, hex pubkey, hashtag, list or challenge address a tap on
  /// the published sticker opens; for a sound credit its sound's page id, or
  /// empty when it has none and opens the video's own sound; a countdown's
  /// end in Unix seconds; a reply's event id; empty for a poll, quiz or
  /// slider, whose poll gets its id only when it is published, and for an
  /// RSVP, whose calendar event gets its address only then; an Add yours's
  /// [chainRoot], or empty when this video starts its chain; empty for a
  /// question or a replies sticker, which act on the video itself; a crew's
  /// hex pubkeys, separated by a space; `null` when it is not complete.
  String? get tapTarget => switch (kind) {
    SocialStickerKind.link => normalizeLinkUrl(url ?? ''),
    SocialStickerKind.playlist => isComplete ? playlistAddress : null,
    SocialStickerKind.challenge => isComplete ? challengeAddress : null,
    SocialStickerKind.mention =>
      NostrHexUtils.isValidPubkey(pubkey ?? '') ? pubkey!.toLowerCase() : null,
    SocialStickerKind.crew =>
      isComplete
          ? [for (final person in people) person.pubkey.toLowerCase()].join(' ')
          : null,
    SocialStickerKind.hashtag => HashtagExtractor.normalizeVideoHashtag(
      hashtag ?? '',
    ),
    SocialStickerKind.soundCredit => isComplete ? soundId ?? '' : null,
    SocialStickerKind.countdown =>
      isComplete
          ? '${countdownEnd!.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond}'
          : null,
    SocialStickerKind.reply => isComplete ? replyEventId!.toLowerCase() : null,
    SocialStickerKind.poll ||
    SocialStickerKind.quiz ||
    SocialStickerKind.slider ||
    SocialStickerKind.question ||
    SocialStickerKind.replies ||
    SocialStickerKind.rsvp => isComplete ? '' : null,
    SocialStickerKind.addYours => isComplete ? chainRoot ?? '' : null,
  };

  /// The text the sticker shows, without its `@` or `#`, so the published
  /// video can draw it again over itself: a playlist's or a challenge's
  /// title; for a sound
  /// credit its title, artist and line of lyrics, one per line; for a reply
  /// the name and comment it shows, one per line; for a poll or a quiz its
  /// question and answers, and for a slider its question and emoji, one per
  /// line; what a question asks; an Add yours's prompt and hashtag, one per
  /// line; the title of a replies sticker; an RSVP's title and the Unix time
  /// in seconds its event starts at, one per line; a crew's names, one per
  /// line.
  String? get tapLabel => switch (kind) {
    SocialStickerKind.link => linkTitle ?? linkDomain,
    SocialStickerKind.playlist => playlistTitle?.trim(),
    SocialStickerKind.challenge => challengeTitle?.trim(),
    SocialStickerKind.mention => name,
    SocialStickerKind.crew => [
      for (final person in people) person.name.trim(),
    ].join('\n'),
    SocialStickerKind.hashtag => hashtag,
    SocialStickerKind.soundCredit => [
      soundTitle ?? '',
      soundArtist ?? '',
      lyric ?? '',
    ].join('\n').trimRight(),
    SocialStickerKind.countdown => countdownTitle?.trim(),
    SocialStickerKind.reply => [?name, ?replyText].join('\n'),
    SocialStickerKind.poll || SocialStickerKind.quiz => [
      pollQuestion?.trim() ?? '',
      for (final option in pollOptions) option.trim(),
    ].join('\n'),
    SocialStickerKind.slider => [
      pollQuestion?.trim() ?? '',
      sliderEmoji ?? '',
    ].join('\n'),
    SocialStickerKind.question || SocialStickerKind.replies => prompt?.trim(),
    SocialStickerKind.addYours => [
      prompt?.trim() ?? '',
      HashtagExtractor.normalizeVideoHashtag(hashtag ?? '') ?? '',
    ].join('\n'),
    SocialStickerKind.rsvp => [
      countdownTitle?.trim() ?? '',
      if (countdownEnd case final start?)
        '${start.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond}',
    ].join('\n'),
  };

  /// Whether the sound credit [region] publishes credits [sound], read from
  /// the title and artist on its first two lines.
  static bool regionCreditsSound(VideoStickerRegion region, AudioEvent sound) {
    final credit = soundCreditFor(sound);
    final lines = (region.label ?? '').split('\n');
    final artist = lines.elementAtOrNull(1) ?? '';
    return region.kind == VideoStickerKind.sound &&
        credit != null &&
        lines.first == credit.soundTitle &&
        (artist.isEmpty ? null : artist) == credit.soundArtist;
  }

  /// The sticker [region] of a published video shows, rebuilt from the look
  /// and text it was published with, or `null` when it names no look this
  /// app draws for its kind, carries no text, or is no social sticker the
  /// player draws again. A sound credit comes back as the still note design,
  /// the only one published with a look.
  static SocialStickerData? ofRegion(VideoStickerRegion region) {
    final kind = switch (region.kind) {
      VideoStickerKind.link => SocialStickerKind.link,
      VideoStickerKind.playlist => SocialStickerKind.playlist,
      VideoStickerKind.challenge => SocialStickerKind.challenge,
      VideoStickerKind.mention => SocialStickerKind.mention,
      VideoStickerKind.hashtag => SocialStickerKind.hashtag,
      VideoStickerKind.sound => SocialStickerKind.soundCredit,
      VideoStickerKind.countdown => SocialStickerKind.countdown,
      VideoStickerKind.poll => SocialStickerKind.poll,
      VideoStickerKind.quiz => SocialStickerKind.quiz,
      VideoStickerKind.slider => SocialStickerKind.slider,
      VideoStickerKind.question => SocialStickerKind.question,
      VideoStickerKind.prompt => SocialStickerKind.addYours,
      VideoStickerKind.replies => SocialStickerKind.replies,
      VideoStickerKind.rsvp => SocialStickerKind.rsvp,
      // Never drawn again: a reply's or a crew's pictures are not in the tag.
      VideoStickerKind.place ||
      VideoStickerKind.reply ||
      VideoStickerKind.crew => null,
    };
    // One only some may answer is in no frame, and published with no look:
    // it takes its kind's only one.
    final style =
        InfoStickerStyle.values.asNameMap()[region.style] ??
        (region.audience.isRestricted ? kind?.styles.first : null);
    final label = region.label;
    if (kind == null || style == null || !kind.styles.contains(style)) {
      return null;
    }
    if (label == null) return null;
    return switch (region.kind) {
      VideoStickerKind.link => SocialStickerData(
        kind: SocialStickerKind.link,
        style: style,
        url: region.target,
        linkTitle: label,
      ),
      VideoStickerKind.playlist => SocialStickerData(
        kind: SocialStickerKind.playlist,
        style: style,
        playlistAddress: region.target,
        playlistTitle: label,
      ),
      VideoStickerKind.challenge => SocialStickerData(
        kind: SocialStickerKind.challenge,
        style: style,
        challengeAddress: region.target,
        challengeTitle: label,
      ),
      VideoStickerKind.mention => SocialStickerData(
        kind: SocialStickerKind.mention,
        style: style,
        pubkey: region.target,
        name: label,
      ),
      VideoStickerKind.hashtag => SocialStickerData(
        kind: SocialStickerKind.hashtag,
        style: style,
        hashtag: label,
      ),
      VideoStickerKind.sound => SocialStickerData._soundOf(
        style,
        label.split('\n'),
        soundId: region.target,
      ),
      VideoStickerKind.countdown => SocialStickerData(
        kind: SocialStickerKind.countdown,
        style: style,
        countdownTitle: label,
        countdownEnd: region.countdownEnd,
      ),
      VideoStickerKind.poll || VideoStickerKind.quiz => SocialStickerData(
        kind: kind,
        style: style,
        pollQuestion: region.labelLines.first,
        pollOptions: region.labelLines.skip(1).toList(),
      ),
      VideoStickerKind.slider => SocialStickerData(
        kind: kind,
        style: style,
        pollQuestion: region.labelLines.first,
        sliderEmoji: region.labelLines.last,
      ),
      VideoStickerKind.question ||
      VideoStickerKind.replies => SocialStickerData(
        kind: kind,
        style: style,
        prompt: label,
        audience: region.audience,
      ),
      VideoStickerKind.prompt => SocialStickerData(
        kind: kind,
        style: style,
        prompt: region.labelLines.first,
        hashtag: region.promptHashtag,
        chainRoot: region.target.isEmpty ? null : region.target,
        audience: region.audience,
      ),
      VideoStickerKind.rsvp => SocialStickerData(
        kind: kind,
        style: style,
        countdownTitle: region.labelLines.first,
        countdownEnd: region.rsvpStart,
        rsvpId: CalendarEvent.idOfAddress(region.target),
      ),
      VideoStickerKind.place ||
      VideoStickerKind.reply ||
      VideoStickerKind.crew => null,
    };
  }

  /// The still note design of a sound credit showing [lines]: its title,
  /// artist and line of lyrics, crediting the sound [soundId] names, when it
  /// names one.
  factory SocialStickerData._soundOf(
    InfoStickerStyle style,
    List<String> lines, {
    required String soundId,
  }) {
    String? line(int index) {
      final text = lines.elementAtOrNull(index) ?? '';
      return text.isEmpty ? null : text;
    }

    return SocialStickerData(
      kind: SocialStickerKind.soundCredit,
      style: style,
      soundTitle: line(0),
      soundArtist: line(1),
      soundId: soundId.isEmpty ? null : soundId,
      lyric: line(2),
    );
  }

  /// The meta stored on the layer.
  Map<String, dynamic> toMeta() => {
    infoStickerLayerKindKey: socialStickerLayerKind,
    'socialKind': kind.name,
    'style': style.name,
    'pubkey': ?pubkey,
    'name': ?name,
    'hashtag': ?hashtag,
    'url': ?url,
    'linkTitle': ?linkTitle,
    'playlistAddress': ?playlistAddress,
    'playlistTitle': ?playlistTitle,
    'challengeAddress': ?challengeAddress,
    'challengeTitle': ?challengeTitle,
    'soundTitle': ?soundTitle,
    'soundArtist': ?soundArtist,
    'soundId': ?soundId,
    'soundDesign': soundDesign.name,
    'lyric': ?lyric,
    'countdownTitle': ?countdownTitle,
    'countdownEnd': ?countdownEnd?.toUtc().toIso8601String(),
    'locale': ?localeName,
    if (use24HourFormat) 'use24HourFormat': true,
    'replyEventId': ?replyEventId,
    'replyText': ?replyText,
    'replyImageUrl': ?replyImageUrl,
    if (replyToVideo) 'replyToVideo': true,
    'pollQuestion': ?pollQuestion,
    if (pollOptions.isNotEmpty) 'pollOptions': pollOptions,
    'quizAnswer': ?quizAnswer,
    'sliderEmoji': ?sliderEmoji,
    'prompt': ?prompt,
    'chainRoot': ?chainRoot,
    if (kind.takesVideoAnswers && audience.isRestricted)
      'audience': audience.name,
    rsvpIdMetaKey: ?rsvpId,
    if (people.isNotEmpty)
      'people': [for (final person in people) person.toMeta()],
  };

  /// This sticker with what is given changed.
  SocialStickerData copyWith({
    InfoStickerStyle? style,
    String? pubkey,
    String? name,
    String? hashtag,
    String? playlistTitle,
    String? soundTitle,
    String? soundArtist,
    SocialStickerSoundDesign? soundDesign,
    String? lyric,
    String? countdownTitle,
    DateTime? countdownEnd,
    String? localeName,
    bool? use24HourFormat,
    String? pollQuestion,
    List<String>? pollOptions,
    int? quizAnswer,
    String? sliderEmoji,
    String? prompt,
    VideoStickerAudience? audience,
    List<SocialStickerPerson>? people,
  }) => SocialStickerData(
    kind: kind,
    style: style ?? this.style,
    pubkey: pubkey ?? this.pubkey,
    name: name ?? this.name,
    hashtag: hashtag ?? this.hashtag,
    url: url,
    linkTitle: linkTitle,
    playlistAddress: playlistAddress,
    playlistTitle: playlistTitle ?? this.playlistTitle,
    challengeAddress: challengeAddress,
    challengeTitle: challengeTitle,
    soundTitle: soundTitle ?? this.soundTitle,
    soundArtist: soundArtist ?? this.soundArtist,
    soundId: soundId,
    soundDesign: soundDesign ?? this.soundDesign,
    lyric: lyric ?? this.lyric,
    countdownTitle: countdownTitle ?? this.countdownTitle,
    countdownEnd: countdownEnd ?? this.countdownEnd,
    localeName: localeName ?? this.localeName,
    use24HourFormat: use24HourFormat ?? this.use24HourFormat,
    replyEventId: replyEventId,
    replyText: replyText,
    replyImageUrl: replyImageUrl,
    replyToVideo: replyToVideo,
    pollQuestion: pollQuestion ?? this.pollQuestion,
    pollOptions: pollOptions ?? this.pollOptions,
    quizAnswer: quizAnswer ?? this.quizAnswer,
    sliderEmoji: sliderEmoji ?? this.sliderEmoji,
    prompt: prompt ?? this.prompt,
    chainRoot: chainRoot,
    audience: audience ?? this.audience,
    rsvpId: rsvpId,
    people: people ?? this.people,
  );

  /// This sound credit crediting the sound [sound] credits instead: its
  /// title, artist and page id together, which [copyWith] could not clear
  /// when the new sound has no artist or id.
  SocialStickerData withSound(SocialStickerData sound) => SocialStickerData(
    kind: kind,
    style: style,
    soundTitle: sound.soundTitle,
    soundArtist: sound.soundArtist,
    soundId: sound.soundId,
    soundDesign: soundDesign,
    lyric: lyric,
  );

  /// This sound credit with [lyric] as its line of lyrics, or with none when
  /// it is blank; [copyWith] cannot unset it.
  SocialStickerData withLyric(String lyric) {
    final line = lyric.trim();
    return SocialStickerData(
      kind: kind,
      style: style,
      soundTitle: soundTitle,
      soundArtist: soundArtist,
      soundId: soundId,
      soundDesign: soundDesign,
      lyric: line.isEmpty ? null : line,
    );
  }

  /// This link pointing to [url] as it was typed, normalized when it is an
  /// address, and showing [title] when that is not blank.
  SocialStickerData withLink({required String url, required String title}) {
    final heading = title.trim();
    return SocialStickerData(
      kind: kind,
      style: style,
      url: normalizeLinkUrl(url),
      linkTitle: heading.isEmpty ? null : heading,
    );
  }

  /// Whether [meta] describes a social sticker.
  static bool isSocialStickerMeta(Map<String, dynamic>? meta) =>
      meta != null && meta[infoStickerLayerKindKey] == socialStickerLayerKind;

  /// Whether [layer] is a social sticker, checked on the kind alone.
  static bool isSocialStickerLayer(Layer layer) =>
      layer is WidgetLayer &&
      (isSocialStickerMeta(layer.exportConfigs.meta) ||
          isSocialStickerMeta(layer.meta));

  /// The sticker [meta] describes, or `null` when it describes none or names
  /// a kind this version does not know.
  static SocialStickerData? fromMeta(Map<String, dynamic>? meta) {
    if (meta == null || !isSocialStickerMeta(meta)) return null;
    final kind = SocialStickerKind.values
        .where((value) => value.name == meta['socialKind'])
        .firstOrNull;
    if (kind == null) return null;
    final style = InfoStickerStyle.values
        .where((value) => value.name == meta['style'])
        .firstOrNull;
    String? text(String key) => switch (meta[key]) {
      final String value => value,
      _ => null,
    };
    return SocialStickerData(
      kind: kind,
      style: style != null && kind.styles.contains(style)
          ? style
          : kind.styles.first,
      pubkey: text('pubkey'),
      name: text('name'),
      hashtag: text('hashtag'),
      url: text('url'),
      linkTitle: text('linkTitle'),
      playlistAddress: text('playlistAddress'),
      playlistTitle: text('playlistTitle'),
      challengeAddress: text('challengeAddress'),
      challengeTitle: text('challengeTitle'),
      soundTitle: text('soundTitle'),
      soundArtist: text('soundArtist'),
      soundId: text('soundId'),
      soundDesign:
          SocialStickerSoundDesign.values
              .where((value) => value.name == meta['soundDesign'])
              .firstOrNull ??
          SocialStickerSoundDesign.note,
      lyric: text('lyric'),
      countdownTitle: text('countdownTitle'),
      countdownEnd: DateTime.tryParse(text('countdownEnd') ?? '')?.toUtc(),
      localeName: text('locale'),
      use24HourFormat: meta['use24HourFormat'] == true,
      replyEventId: text('replyEventId'),
      replyText: text('replyText'),
      replyImageUrl: text('replyImageUrl'),
      replyToVideo: meta['replyToVideo'] == true,
      pollQuestion: text('pollQuestion'),
      pollOptions: switch (meta['pollOptions']) {
        final List<dynamic> options => options.whereType<String>().toList(),
        _ => const [],
      },
      quizAnswer: switch (meta['quizAnswer']) {
        final int index => index,
        _ => null,
      },
      sliderEmoji: text('sliderEmoji'),
      prompt: text('prompt'),
      chainRoot: text('chainRoot'),
      audience: kind.takesVideoAnswers
          ? _draftAudience(meta['audience'])
          : VideoStickerAudience.everyone,
      rsvpId: text(rsvpIdMetaKey),
      people: switch (meta['people']) {
        final List<dynamic> people =>
          people.map(SocialStickerPerson.fromMeta).nonNulls.toList(),
        _ => const [],
      },
    );
  }

  /// Who may answer, as a draft saved it: everyone when it names no one,
  /// and only the creator when it names an audience this version does not
  /// know, so a draft from a newer version stays out of the frames instead
  /// of being drawn in for everyone.
  static VideoStickerAudience _draftAudience(Object? saved) => saved == null
      ? VideoStickerAudience.everyone
      : VideoStickerAudience.values.asNameMap()[saved] ??
            VideoStickerAudience.creator;

  /// The sticker [layer] shows, read from whichever of its two meta slots
  /// holds it.
  static SocialStickerData? of(Layer layer) {
    if (layer is! WidgetLayer) return null;
    return fromMeta(layer.exportConfigs.meta) ?? fromMeta(layer.meta);
  }

  @override
  List<Object?> get props => [
    kind,
    style,
    pubkey,
    name,
    hashtag,
    url,
    linkTitle,
    playlistAddress,
    playlistTitle,
    challengeAddress,
    challengeTitle,
    soundTitle,
    soundArtist,
    soundId,
    soundDesign,
    lyric,
    countdownTitle,
    countdownEnd,
    localeName,
    use24HourFormat,
    replyEventId,
    replyText,
    replyImageUrl,
    replyToVideo,
    pollQuestion,
    pollOptions,
    quizAnswer,
    sliderEmoji,
    prompt,
    chainRoot,
    audience,
    rsvpId,
    people,
  ];
}

/// What the social stickers on a video add to its post: a `t` tag for each
/// hashtag, an Add yours's included, a mention `p` tag for each person, a
/// crew's people included, an `r` tag for each link, the poll its poll, quiz
/// or slider is published as, and the calendar event its RSVP is published
/// as.
///
/// Read from the layers whenever it is needed rather than kept on the draft,
/// so a sticker deleted from the video takes its tag with it.
class SocialStickerCredits extends Equatable {
  const SocialStickerCredits({
    this.hashtags = const {},
    this.mentionPubkeys = const {},
    this.links = const {},
    this.poll,
    this.calendarEvent,
  });

  /// The credits of the stickers at the current step of the saved history.
  /// An unreadable history throws instead of silently omitting its stickers.
  factory SocialStickerCredits.fromEditorHistory(
    Map<String, dynamic> editorStateHistory,
  ) {
    if (editorStateHistory.isEmpty) return const SocialStickerCredits();
    final history = ImportStateHistory.fromMap(
      editorStateHistory,
      configs: ImportEditorConfigs(
        // The stickers are read from the layers' meta, never drawn.
        widgetLoader: (id, {meta}) => const SizedBox(),
      ),
    );
    final position = history.editorPosition;
    if (position < 0 || position >= history.stateHistory.length) {
      return const SocialStickerCredits();
    }
    return SocialStickerCredits.of(history.stateHistory[position].layers);
  }

  /// The credits of the social stickers among [layers].
  factory SocialStickerCredits.of(Iterable<Layer> layers) {
    final hashtags = <String>{};
    final mentionPubkeys = <String>{};
    final links = <String>{};
    Poll? poll;
    CalendarEvent? calendarEvent;
    for (final sticker in layers.map(SocialStickerData.of).nonNulls) {
      if (!sticker.isComplete) continue;
      switch (sticker.kind) {
        case SocialStickerKind.mention:
          mentionPubkeys.add(sticker.pubkey!.toLowerCase());
        case SocialStickerKind.crew:
          mentionPubkeys.addAll(
            sticker.people.map((person) => person.pubkey.toLowerCase()),
          );
        case SocialStickerKind.hashtag || SocialStickerKind.addYours:
          // An Add yours's answers find each other by its hashtag.
          hashtags.add(
            HashtagExtractor.normalizeVideoHashtag(sticker.hashtag!)!,
          );
        case SocialStickerKind.link:
          links.add(SocialStickerData.normalizeLinkUrl(sticker.url!)!);
        case SocialStickerKind.playlist || SocialStickerKind.challenge:
          // Opened from its sticker alone: nothing to add to the post. A
          // video recorded for a challenge joins it by an entry of its own.
          break;
        case SocialStickerKind.soundCredit:
          // The sound is credited in the event through its own tags already.
          break;
        case SocialStickerKind.countdown || SocialStickerKind.reply:
          // A countdown adds nothing, and what a reply replies to is in the
          // event through the reply's own tags.
          break;
        case SocialStickerKind.poll ||
            SocialStickerKind.quiz ||
            SocialStickerKind.slider:
          // A video carries one; the editor offers no second.
          poll ??= sticker.toPoll();
        case SocialStickerKind.question || SocialStickerKind.replies:
          // Answered in private messages, or made of the video's own
          // replies: nothing to add to the post.
          break;
        case SocialStickerKind.rsvp:
          // A video carries one; the editor offers no second.
          calendarEvent ??= sticker.toCalendarEvent();
      }
    }
    return SocialStickerCredits(
      hashtags: hashtags,
      mentionPubkeys: mentionPubkeys,
      links: links,
      poll: poll,
      calendarEvent: calendarEvent,
    );
  }

  /// The hashtags of the hashtag stickers, in the order they were placed.
  final Set<String> hashtags;

  /// The hex public keys of the people the mention and crew stickers name.
  final Set<String> mentionPubkeys;

  /// The web addresses of the link stickers.
  final Set<String> links;

  /// The poll the video's poll, quiz or slider is published as, before it is
  /// signed.
  final Poll? poll;

  /// The calendar event the video's RSVP is published as, before it is
  /// signed.
  final CalendarEvent? calendarEvent;

  /// [tags] after the stickers' hashtags, as many as a video can carry. The
  /// stickers' come first: they are drawn into the video, the others are not.
  List<String> hashtagsWith(Iterable<String> tags) =>
      HashtagExtractor.normalizeVideoHashtags([...hashtags, ...tags]);

  @override
  List<Object?> get props => [
    hashtags,
    mentionPubkeys,
    links,
    poll,
    calendarEvent,
  ];
}

/// One of the people a crew sticker names: who they are, the name it shows
/// for them and their avatar, as they were when the creator picked them.
class SocialStickerPerson extends Equatable {
  const SocialStickerPerson({
    required this.pubkey,
    required this.name,
    this.pictureUrl,
  });

  /// [profile] by their name, kept on one line and cut to [maxNameLength]
  /// characters and [maxNameUnits] code units.
  ///
  /// A name that is blank on one line falls back to their handle, then to the
  /// name the app makes up for them.
  factory SocialStickerPerson.of(UserProfile profile) {
    final name = [
      profile.bestDisplayName,
      ?profile.name,
      profile.defaultDisplayName,
    ].map(_oneLine).firstWhere((name) => name.isNotEmpty, orElse: () => '');
    final picture = profile.picture?.trim();
    return SocialStickerPerson(
      pubkey: profile.pubkey,
      name: _fitted(name),
      pictureUrl: picture == null || picture.isEmpty ? null : picture,
    );
  }

  /// [name] with every run of whitespace a single space, trimmed.
  static String _oneLine(String name) =>
      UserProfile.sanitizeDisplayName(name)
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();

  /// [name], or as much of it as fits with an ellipsis after it.
  static String _fitted(String name) {
    final chars = name.characters;
    if (chars.length <= maxNameLength && name.length <= maxNameUnits) {
      return name;
    }
    final kept = StringBuffer();
    var count = 0;
    for (final char in chars) {
      if (count == maxNameLength - 1 ||
          kept.length + char.length + 1 > maxNameUnits) {
        break;
      }
      kept.write(char);
      count++;
    }
    return '${kept.toString().trimRight()}…';
  }

  /// The person stored in [meta], or `null` when it holds no one.
  static SocialStickerPerson? fromMeta(Object? meta) {
    if (meta is! Map) return null;
    final pubkey = meta['pubkey'];
    final name = meta['name'];
    final picture = meta['picture'];
    if (pubkey is! String || name is! String) return null;
    return SocialStickerPerson(
      pubkey: pubkey,
      name: name,
      pictureUrl: picture is String ? picture : null,
    );
  }

  /// The most characters a name on a crew can have.
  static const int maxNameLength = 24;

  /// The most UTF-16 code units a name on a crew can take, so the names of
  /// the most people a crew can name, one per line, fit a sticker tag's
  /// label, which counts its length in those units. An emoji takes two.
  static const int maxNameUnits =
      (VideoStickerRegion.maxLabelLength -
          (VideoStickerRegion.maxCrewSize - 1)) ~/
      VideoStickerRegion.maxCrewSize;

  /// Their hex public key.
  final String pubkey;

  /// The name the crew shows for them.
  final String name;

  /// Their avatar, or `null` when they have none.
  final String? pictureUrl;

  /// What is stored in the layer's meta.
  Map<String, dynamic> toMeta() => {
    'pubkey': pubkey,
    'name': name,
    'picture': ?pictureUrl,
  };

  @override
  List<Object?> get props => [pubkey, name, pictureUrl];
}
