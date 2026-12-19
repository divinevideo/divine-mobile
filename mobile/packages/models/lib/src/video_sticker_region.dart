// ABOUTME: An area of a published video a viewer can tap: a sticker that opens
// ABOUTME: a page, profile, list, challenge, sound or the like, or answers.

import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:models/src/audio_event.dart';
import 'package:models/src/nostr_hex_utils.dart';
import 'package:text_sanitizer/text_sanitizer.dart';

/// What a tappable sticker on a video opens or takes a vote on.
enum VideoStickerKind {
  /// A web page.
  link,

  /// A profile, by its hex pubkey.
  mention,

  /// The feed of a hashtag.
  hashtag,

  /// A NIP-51 video list, by its address `30005:<pubkey>:<d>`, shown by its
  /// title. A tap opens the list.
  playlist,

  /// The page of the credited sound, or of the video's own sound, the one
  /// its audio reference names, when the target is empty.
  sound,

  /// A place, by its full name such as "Zermatt, Wallis, Schweiz", which the
  /// viewer's map app searches for. The sticker keeps no coordinates.
  place,

  /// A countdown to a moment, by its Unix time in seconds. The Divine player
  /// shows the time left; a tap sets a reminder for when it ends.
  countdown,

  /// The comment or video this video replies to, by its hex event id.
  reply,

  /// A question with two to four answers a viewer votes on, by the hex id of
  /// its NIP-88 `kind:1068` poll event.
  poll,

  /// A poll with one correct answer, which a viewer sees once they answered.
  quiz,

  /// An emoji a viewer drags along a scale from 0 to 100 to rate a question,
  /// published as a poll of eleven steps.
  slider,

  /// A question viewers answer in a private message to the video's creator.
  question,

  /// A prompt such as "Show your desk setup" viewers answer with a video of
  /// their own, which joins it by the hashtag the answers share and by
  /// naming the chain's first video as what inspired it. The target is that
  /// first video's address, or empty when this video starts the chain.
  prompt,

  /// This video's video replies: their avatars, how many there are and the
  /// latest ones' thumbnails. A tap opens them.
  replies,

  /// A NIP-52 calendar event viewers say they come to, by its address,
  /// `31923:<pubkey>:<d>`: its title and when it starts, who is coming and
  /// the button that says the viewer comes too.
  rsvp,

  /// Several people at once, by their hex pubkeys. A tap lists them.
  crew,

  /// A Divine challenge, by the address of its definition,
  /// `31923:<pubkey>:<d>`, shown by its title. A tap opens the challenge.
  challenge;

  /// Whether a viewer votes on the sticker rather than opening something.
  bool get isPoll => this == poll || this == quiz || this == slider;

  /// Whether viewers answer the sticker, by a vote, a private message, a
  /// video of their own or an RSVP, rather than opening what it shows.
  bool get takesAnswers =>
      isPoll || this == question || this == prompt || this == rsvp;

  /// Whether viewers answer the sticker with a video of their own: a prompt
  /// they join, or the video replies a replies sticker shows. Only these
  /// carry a [VideoStickerAudience].
  bool get takesVideoAnswers => this == prompt || this == replies;
}

/// Who may answer a sticker viewers answer with a video of their own, a
/// [VideoStickerKind.prompt] or a [VideoStickerKind.replies] sticker.
///
/// Nothing keeps another client from publishing an answer, so the Divine
/// player holds to it: it offers the camera only to whoever may answer, and
/// shows and counts only their answers.
enum VideoStickerAudience {
  /// Anyone. The sticker is drawn into the video's frames like any other.
  everyone,

  /// The sticker's owner and the people they follow.
  following,

  /// The sticker's owner alone.
  creator;

  /// Whether only some viewers may answer. Such a sticker is left out of the
  /// video's frames, and the player shows it to whoever may answer and to
  /// everyone else only once someone answered.
  bool get isRestricted => this != everyone;

  /// Whether [pubkey] may answer a sticker [owner] owns, who follows
  /// [ownerFollows]. All three are hex public keys.
  bool admits(
    String pubkey, {
    required String owner,
    Set<String> ownerFollows = const {},
  }) => switch (this) {
    everyone => true,
    following => pubkey == owner || ownerFollows.contains(pubkey),
    creator => pubkey == owner,
  };
}

/// A sticker on a published video that opens what it points to when tapped,
/// or takes a vote.
///
/// The area is the sticker as it stands on the video frame: its centre and
/// size as fractions of the frame's width and height, turned by [rotation]
/// around that centre. It holds still for as long as the sticker shows, from
/// [start] to [end] on the published video, which is why a sticker that moves
/// gets no area.
///
/// Published as a `sticker` tag of kind, target, `"cx cy w h"`, degrees,
/// start and end in milliseconds, style, the text the sticker shows and, for
/// a prompt or replies sticker only some may answer, its [audience], for
/// example `["sticker", "link", "https://divine.video/", "0.5 0.3 0.4 0.06",
/// "0", "1500", "4200", "light", "divine.video"]`. A missing start or end
/// means the sticker shows from the video's start or until its end; without a
/// style and text a viewer still gets the area, just not the sticker drawn
/// over it. A poll, quiz or slider needs both: without them it shows only as
/// it is in the frames.
///
/// A sticker only some may answer is in no frame, and is published without a
/// style: an app that does not know [audience] would show it to everyone, and
/// without a style it draws nothing.
class VideoStickerRegion extends Equatable {
  /// Creates the area of a tappable sticker.
  const VideoStickerRegion({
    required this.kind,
    required this.target,
    required this.centerX,
    required this.centerY,
    required this.width,
    required this.height,
    this.rotation = 0,
    this.start,
    this.end,
    this.style,
    this.label,
    this.audience = VideoStickerAudience.everyone,
  });

  /// The name of the event tag a region is published in.
  static const String tagName = 'sticker';

  /// What a tap opens or votes on.
  final VideoStickerKind kind;

  /// The web address, hex pubkey or hashtag (without `#`) a tap opens; for a
  /// [VideoStickerKind.sound], the id of the credited sound's page (see
  /// [AudioEvent.soundPageId]), or empty for the video's own sound; for a
  /// [VideoStickerKind.place], the place's full name; for a
  /// [VideoStickerKind.countdown], the Unix time in seconds it counts down
  /// to; for a [VideoStickerKind.reply], the hex id of the comment or video
  /// it replies to; for a poll, quiz or slider, the hex id of its poll event,
  /// or empty before it is published; for a [VideoStickerKind.prompt], the
  /// address of the chain's first video, or empty on that video itself;
  /// empty for a [VideoStickerKind.question] or [VideoStickerKind.replies];
  /// for a [VideoStickerKind.rsvp], the address of its calendar event, or
  /// empty before it is published; for a [VideoStickerKind.crew], the hex
  /// pubkeys of its people, separated by a space (see [crewPubkeys]); for a
  /// [VideoStickerKind.playlist], the address of its list; and for a
  /// [VideoStickerKind.challenge], the address of its definition.
  final String target;

  /// The sticker's centre, as a fraction of the frame's width.
  final double centerX;

  /// The sticker's centre, as a fraction of the frame's height.
  final double centerY;

  /// The sticker's width before it is turned, as a fraction of the frame's
  /// width.
  final double width;

  /// The sticker's height before it is turned, as a fraction of the frame's
  /// height.
  final double height;

  /// How far the sticker is turned clockwise around its centre, in radians.
  final double rotation;

  /// When the sticker appears on the published video; `null` from its start.
  final Duration? start;

  /// When the sticker disappears; `null` once the video ends.
  final Duration? end;

  /// The name of the look the sticker was drawn in, such as `light`.
  final String? style;

  /// The text the sticker shows: a link's title or domain, a name, or a
  /// hashtag as it was typed, without its `@` or `#`; for a sound, its title,
  /// artist and line of lyrics, one per line; a place's name; a countdown's
  /// title; for a reply, the name of whom it replies to and their comment,
  /// one per line; for a poll or a quiz, its question and then its answers,
  /// one per line; for a slider, its question and then its emoji; a
  /// question's question; a prompt's prompt and then its hashtag, without
  /// its `#`, one per line; the title of a replies sticker, a playlist or a
  /// challenge; for an RSVP, its title and then the Unix time in seconds it
  /// starts at, one per line; for a crew, the name of each of its people, one
  /// per line, in the order of its target.
  final String? label;

  /// Who may answer a prompt or replies sticker;
  /// [VideoStickerAudience.everyone] for any other kind.
  final VideoStickerAudience audience;

  /// The longest [label] a tag may carry.
  static const int maxLabelLength = 300;

  /// The longest full name of a place a tag may carry.
  static const int maxPlaceLength = 200;

  /// The fewest people a [VideoStickerKind.crew] names; one is a mention.
  static const int minCrewSize = 2;

  /// The most people a [VideoStickerKind.crew] names.
  static const int maxCrewSize = 10;

  /// The hex pubkeys of a [VideoStickerKind.crew]'s people, in the order it
  /// shows them, or empty for any other kind.
  List<String> get crewPubkeys =>
      kind == VideoStickerKind.crew && target.isNotEmpty
      ? target.split(' ')
      : const [];

  /// The moment a [VideoStickerKind.countdown] counts down to, or `null` for
  /// any other kind.
  DateTime? get countdownEnd {
    final seconds = kind == VideoStickerKind.countdown
        ? int.tryParse(target)
        : null;
    if (seconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      seconds * Duration.millisecondsPerSecond,
      isUtc: true,
    );
  }

  /// When a [VideoStickerKind.rsvp]'s event starts, from the second line of
  /// its [label], or `null` for any other kind.
  DateTime? get rsvpStart {
    final seconds = kind == VideoStickerKind.rsvp
        ? int.tryParse(labelLines.elementAtOrNull(1) ?? '')
        : null;
    if (seconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      seconds * Duration.millisecondsPerSecond,
      isUtc: true,
    );
  }

  /// The author, as lowercase hex, and the d-tag of the list a
  /// [VideoStickerKind.playlist] opens, or `null` for any other kind.
  ({String pubkey, String listId})? get listCoordinate {
    if (kind != VideoStickerKind.playlist) return null;
    final parts = target.split(':');
    if (parts.length < 3) return null;
    return (pubkey: parts[1], listId: parts.skip(2).join(':'));
  }

  /// The organizer, as lowercase hex, and the d-tag of the challenge a
  /// [VideoStickerKind.challenge] opens, or `null` for any other kind.
  ({String pubkey, String identifier})? get challengeCoordinate {
    if (kind != VideoStickerKind.challenge) return null;
    final parts = target.split(':');
    if (parts.length < 3) return null;
    return (pubkey: parts[1], identifier: parts.skip(2).join(':'));
  }

  /// The lines of [label], which a poll, quiz or slider shows: its question
  /// first, then its answers or its emoji.
  List<String> get labelLines => label?.split('\n') ?? const [];

  /// The hashtag, without its `#`, a [VideoStickerKind.prompt]'s answers
  /// share, or `null` for any other kind.
  String? get promptHashtag =>
      kind == VideoStickerKind.prompt ? labelLines.elementAtOrNull(1) : null;

  /// The address of the first video of a [VideoStickerKind.prompt]'s chain,
  /// [videoAddress] when this one starts it; `null` for any other kind.
  String? promptChainRoot(String videoAddress) =>
      kind != VideoStickerKind.prompt
      ? null
      : target.isEmpty
      ? videoAddress
      : target;

  /// This region pointing at [target] instead, such as a poll's event id once
  /// the poll is published.
  VideoStickerRegion withTarget(String target) => VideoStickerRegion(
    kind: kind,
    target: target,
    centerX: centerX,
    centerY: centerY,
    width: width,
    height: height,
    rotation: rotation,
    start: start,
    end: end,
    style: style,
    label: label,
    audience: audience,
  );

  /// Whether the sticker shows at [position] of the published video.
  bool isShownAt(Duration position) {
    final start = this.start;
    final end = this.end;
    return (start == null || position >= start) &&
        (end == null || position < end);
  }

  /// Whether any of the sticker can lie on the frame, measured generously by
  /// the circle around it, however it is turned.
  bool get isOnFrame {
    final reach = width + height;
    return centerX + reach > 0 &&
        centerX - reach < 1 &&
        centerY + reach > 0 &&
        centerY - reach < 1;
  }

  /// The event tag this region is published in.
  List<String> toTag() {
    final tag = [
      tagName,
      kind.name,
      target,
      [centerX, centerY, width, height].map(_fraction).join(' '),
      _degrees(rotation),
      '${start?.inMilliseconds ?? ''}',
      '${end?.inMilliseconds ?? ''}',
      style ?? '',
      label ?? '',
      if (kind.takesVideoAnswers && audience.isRestricted) audience.name,
    ];
    while (tag.last.isEmpty) {
      tag.removeLast();
    }
    return tag;
  }

  /// The region [tag] publishes, or `null` when it is no sticker tag or
  /// names something a viewer could not safely open, is a poll, quiz or
  /// slider whose label lays out no vote, a playlist or challenge without its
  /// title on one line, or a crew whose label does not name each of its
  /// people.
  static VideoStickerRegion? fromTag(List<String> tag) {
    if (tag.length < 5 || tag[0] != tagName) return null;
    final kind = VideoStickerKind.values.asNameMap()[tag[1]];
    if (kind == null) return null;
    final target = _target(kind, tag[2]);
    if (target == null) return null;

    final area = tag[3].trim().split(RegExp(r'\s+')).map(double.tryParse);
    if (area.length != 4 || area.any((v) => v == null || !v.isFinite)) {
      return null;
    }
    final [centerX!, centerY!, width!, height!] = area.toList();
    if (width <= 0 || height <= 0 || width > 4 || height > 4) return null;

    final degrees = double.tryParse(tag[4].trim());
    if (degrees == null || !degrees.isFinite) return null;

    final start = _milliseconds(tag.elementAtOrNull(5));
    final end = _milliseconds(tag.elementAtOrNull(6));
    if (start == false || end == false) return null;
    if (start is Duration && end is Duration && end <= start) return null;

    final style = tag.elementAtOrNull(7)?.trim() ?? '';
    // Drawn as text, which an unpaired surrogate would break.
    final label = sanitizeUtf16(tag.elementAtOrNull(8)?.trim() ?? '');
    // A vote needs the question and what there is to pick, to lay out, and
    // the other stickers taking answers what they ask.
    if (kind.isPoll && !_isPollLabel(kind, label)) return null;
    if (kind == VideoStickerKind.rsvp) {
      if (!_isRsvpLabel(label)) return null;
    } else if (!kind.isPoll &&
        kind.takesAnswers &&
        !_isPromptLabel(kind, label)) {
      return null;
    }
    if ((kind == VideoStickerKind.replies ||
            kind == VideoStickerKind.playlist ||
            kind == VideoStickerKind.challenge) &&
        !_isOneLine(label)) {
      return null;
    }
    // A crew names each of its people, so a reader can name them before
    // their profiles are in.
    if (kind == VideoStickerKind.crew &&
        !_isCrewLabel(label, target.split(' ').length)) {
      return null;
    }
    final audience = kind.takesVideoAnswers
        ? _audience(tag.elementAtOrNull(9))
        : VideoStickerAudience.everyone;
    // One a later version restricts in a way this one does not know must not
    // show to everyone.
    if (audience == null) return null;
    final region = VideoStickerRegion(
      kind: kind,
      target: target,
      centerX: centerX,
      centerY: centerY,
      width: width,
      height: height,
      // Whole turns dropped first: a huge angle would overflow to infinity.
      rotation: degrees.remainder(360) * math.pi / 180,
      start: start is Duration ? start : null,
      end: end is Duration ? end : null,
      style: style.isEmpty ? null : style,
      label: label.isEmpty || label.length > maxLabelLength ? null : label,
      audience: audience,
    );
    // Off the frame, a huge centre would overflow once laid out.
    return region.isOnFrame ? region : null;
  }

  /// The regions among [tags], in order.
  static List<VideoStickerRegion> fromTags(Iterable<List<String>> tags) => [
    for (final tag in tags) ?fromTag(tag),
  ];

  /// The most answers a poll or a quiz can have.
  static const int maxPollOptions = 4;

  /// Whether [label] lays out a [kind] vote: a question and two to
  /// [maxPollOptions] answers, or for a slider a question and its emoji, each
  /// on a line of its own, within [maxLabelLength].
  static bool _isPollLabel(VideoStickerKind kind, String label) {
    final lines = label.split('\n');
    if (label.length > maxLabelLength ||
        lines.any((line) => line.trim().isEmpty)) {
      return false;
    }
    return kind == VideoStickerKind.slider
        ? lines.length == 2
        : lines.length >= 3 && lines.length <= maxPollOptions + 1;
  }

  /// Whether [label] lays out a [kind] question, one line, or a prompt and
  /// then the hashtag its answers share, within [maxLabelLength].
  static bool _isPromptLabel(VideoStickerKind kind, String label) {
    if (kind == VideoStickerKind.question) return _isOneLine(label);
    final lines = label.split('\n');
    if (lines.length != 2 || label.length > maxLabelLength) return false;
    final [prompt, hashtag] = lines;
    return prompt.trim().isNotEmpty && _target(.hashtag, hashtag) == hashtag;
  }

  /// Whether [label] lays out an RSVP: its title and then the Unix time in
  /// seconds its event starts at, within [maxLabelLength].
  static bool _isRsvpLabel(String label) {
    final lines = label.split('\n');
    if (lines.length != 2 || label.length > maxLabelLength) return false;
    final [title, start] = lines;
    return title.trim().isNotEmpty && _target(.countdown, start) == start;
  }

  /// Whether [label] names [people] people, each on a line of their own,
  /// within [maxLabelLength].
  static bool _isCrewLabel(String label, int people) {
    final lines = label.split('\n');
    return label.length <= maxLabelLength &&
        lines.length == people &&
        lines.every((line) => line.trim().isNotEmpty);
  }

  /// Whether [label] is one line of text within [maxLabelLength].
  static bool _isOneLine(String label) =>
      label.trim().isNotEmpty &&
      !label.contains('\n') &&
      label.length <= maxLabelLength;

  /// Whether [value] is the address of a video, `<kind>:<pubkey>:<d>`, the
  /// way a prompt names its chain's first video.
  static bool isVideoAddress(String value) {
    final parts = value.split(':');
    if (parts.length < 3 || value.length > maxVideoAddressLength) return false;
    final dTag = parts.skip(2).join(':');
    return _videoKinds.contains(parts[0]) &&
        NostrHexUtils.isValidPubkey(parts[1]) &&
        dTag.isNotEmpty &&
        !dTag.contains(RegExp(r'[\u0000-\u001f\u007f]'));
  }

  /// Whether [value] is the address of a time-based calendar event,
  /// `31923:<pubkey>:<d>`, the way an RSVP names its event and a challenge
  /// sticker the definition of its challenge.
  static bool isCalendarEventAddress(String value) {
    final parts = value.split(':');
    if (parts.length < 3 || value.length > maxVideoAddressLength) return false;
    final dTag = parts.skip(2).join(':');
    return parts[0] == '31923' &&
        NostrHexUtils.isValidPubkey(parts[1]) &&
        dTag.isNotEmpty &&
        !dTag.contains(RegExp(r'[\u0000-\u001f\u007f]'));
  }

  /// Whether [value] is the address of a video list, `30005:<pubkey>:<d>`,
  /// the way a playlist names its list, with the pubkey in lowercase.
  static bool isVideoListAddress(String value) {
    final parts = value.split(':');
    if (parts.length < 3 || value.length > maxVideoAddressLength) return false;
    final dTag = parts.skip(2).join(':');
    return parts[0] == videoListKind &&
        NostrHexUtils.isValidPubkey(parts[1]) &&
        parts[1] == parts[1].toLowerCase() &&
        dTag.isNotEmpty &&
        !dTag.contains(RegExp(r'[\u0000-\u001f\u007f]'));
  }

  /// The kind of a NIP-51 video list, the only one a playlist opens.
  static const String videoListKind = '30005';

  /// The kinds of the addressable videos a prompt's chain can start with.
  static const Set<String> _videoKinds = {'34235', '34236'};

  /// The longest address of a video a tag may carry.
  static const int maxVideoAddressLength = 300;

  /// [raw] as the target of a [kind] sticker, or `null` when it is not one:
  /// a link only to an http(s) page of a named host, a mention only to a
  /// pubkey, a hashtag only as one word, a sound only by a library or event
  /// id, and otherwise by nothing, meaning the video's own sound, a place
  /// only by a name on one line, a countdown only to a moment between 1970
  /// and the year 10000, a reply only to an event id, a poll, quiz or slider
  /// by its event id, and otherwise by nothing, meaning no vote, a prompt by
  /// the address of its chain's first video, or by nothing when it is that
  /// video, a question or a replies sticker always by nothing, an RSVP by
  /// the address of its calendar event, or by nothing before that is
  /// published, a playlist only by the address of a video list, its pubkey
  /// lowercased, a challenge only by the address of its definition, its
  /// pubkey lowercased, and a crew only by [minCrewSize] to [maxCrewSize]
  /// different pubkeys.
  static String? _target(VideoStickerKind kind, String raw) {
    final value = raw.trim();
    switch (kind) {
      case VideoStickerKind.link:
        final uri = Uri.tryParse(value);
        if (uri == null ||
            !(uri.isScheme('https') || uri.isScheme('http')) ||
            uri.host.isEmpty) {
          return null;
        }
        return uri.toString();
      case VideoStickerKind.mention:
        final pubkey = value.toLowerCase();
        return NostrHexUtils.isValidPubkey(pubkey) ? pubkey : null;
      case VideoStickerKind.hashtag:
        final hashtag = value.startsWith('#') ? value.substring(1) : value;
        if (hashtag.isEmpty ||
            hashtag.length > 100 ||
            hashtag.contains(RegExp(r'[\s#/?]'))) {
          return null;
        }
        return sanitizeUtf16(hashtag.toLowerCase());
      case VideoStickerKind.sound:
        // The credited sound's own page, or none for the video's own sound.
        if (RegExp(
          '^${AudioEvent.bundledMarker}_[a-z0-9_]+\$',
        ).hasMatch(value)) {
          return value;
        }
        final eventId = value.toLowerCase();
        return NostrHexUtils.isValidEventId(eventId) ? eventId : '';
      case VideoStickerKind.place:
        // Handed to a map app's search, and drawn nowhere else.
        if (value.isEmpty ||
            value.length > maxPlaceLength ||
            value.contains(RegExp(r'[\u0000-\u001f\u007f]'))) {
          return null;
        }
        return sanitizeUtf16(value);
      case VideoStickerKind.countdown:
        final seconds = int.tryParse(value);
        if (seconds == null || seconds <= 0 || seconds >= _maxCountdownEnd) {
          return null;
        }
        return '$seconds';
      case VideoStickerKind.reply:
        final eventId = value.toLowerCase();
        return NostrHexUtils.isValidEventId(eventId) ? eventId : null;
      case VideoStickerKind.poll ||
          VideoStickerKind.quiz ||
          VideoStickerKind.slider:
        final eventId = value.toLowerCase();
        return NostrHexUtils.isValidEventId(eventId) ? eventId : '';
      case VideoStickerKind.prompt:
        if (value.isEmpty) return '';
        return isVideoAddress(value) ? value : null;
      case VideoStickerKind.question || VideoStickerKind.replies:
        return '';
      case VideoStickerKind.rsvp:
        if (value.isEmpty) return '';
        return isCalendarEventAddress(value) ? value : null;
      case VideoStickerKind.crew:
        final pubkeys = value.toLowerCase().split(RegExp(r'\s+'));
        if (pubkeys.length < minCrewSize ||
            pubkeys.length > maxCrewSize ||
            pubkeys.toSet().length != pubkeys.length ||
            !pubkeys.every(NostrHexUtils.isValidPubkey)) {
          return null;
        }
        return pubkeys.join(' ');
      case VideoStickerKind.playlist:
        final parts = value.split(':');
        if (parts.length < 3) return null;
        final address = [
          parts[0],
          parts[1].toLowerCase(),
          ...parts.skip(2),
        ].join(':');
        return isVideoListAddress(address) ? address : null;
      case VideoStickerKind.challenge:
        final parts = value.split(':');
        if (parts.length < 3) return null;
        final address = [
          parts[0],
          parts[1].toLowerCase(),
          ...parts.skip(2),
        ].join(':');
        return isCalendarEventAddress(address) ? address : null;
    }
  }

  /// [raw] as who may answer: everyone when absent or empty, `null` when it
  /// names no audience this version knows.
  static VideoStickerAudience? _audience(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return VideoStickerAudience.everyone;
    return VideoStickerAudience.values.asNameMap()[value];
  }

  /// The start of the year 10000 in Unix seconds, past which a date no longer
  /// fits a four-digit year.
  static const int _maxCountdownEnd = 253402300800;

  /// [raw] as a time on the video: `null` when absent or empty, `false` when
  /// it is no whole number of milliseconds of zero or more.
  static Object? _milliseconds(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    final milliseconds = int.tryParse(value);
    if (milliseconds == null || milliseconds < 0) return false;
    return Duration(milliseconds: milliseconds);
  }

  /// [value] to a ten-thousandth, about a tenth of a pixel across a 1080p
  /// frame, without trailing zeros.
  static String _fraction(double value) => _trimmed(value.toStringAsFixed(4));

  static String _degrees(double radians) =>
      _trimmed((radians * 180 / math.pi).toStringAsFixed(1));

  static String _trimmed(String fixed) {
    if (!fixed.contains('.')) return fixed;
    final trimmed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
    return trimmed == '-0' ? '0' : trimmed;
  }

  @override
  List<Object?> get props => [
    kind,
    target,
    centerX,
    centerY,
    width,
    height,
    rotation,
    start,
    end,
    style,
    label,
    audience,
  ];
}
