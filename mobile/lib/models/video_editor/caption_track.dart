// ABOUTME: Caption track model for the video editor.
// ABOUTME: Cues are timed text with word timings; the track carries burn-in,
// ABOUTME: preset, language.

import 'package:caption_generator/caption_generator.dart';
import 'package:equatable/equatable.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/caption_style.dart';
import 'package:openvine/services/subtitle_service.dart';

/// A single caption cue: one piece of timed text on the video timeline.
class CaptionCue extends Equatable {
  /// Creates a cue with a stable [id] covering [start] to [end].
  const CaptionCue({
    required this.id,
    required this.text,
    required this.start,
    required this.end,
    this.words = const [],
  });

  /// Decodes a cue from its [toJson] map.
  ///
  /// Throws a [FormatException] when required keys are missing or mistyped.
  factory CaptionCue.fromJson(Map<Object?, Object?> json) {
    final id = json['id'];
    final text = json['text'];
    final startMs = json['startMs'];
    final endMs = json['endMs'];
    if (id is! String || text is! String || startMs is! int || endMs is! int) {
      throw FormatException('Malformed caption cue: $json');
    }
    return CaptionCue(
      id: id,
      text: text,
      start: Duration(milliseconds: startMs),
      end: Duration(milliseconds: endMs),
      words: _wordsFromJson(json['words']),
    );
  }

  /// Creates a cue from a recognizer [segment] with the given [id], keeping
  /// the segment's word timings.
  factory CaptionCue.fromSegment(CaptionSegment segment, {required String id}) {
    return CaptionCue(
      id: id,
      text: segment.text,
      start: segment.start,
      end: segment.end,
      words: segment.words,
    );
  }

  /// Decodes stored [words], or none when they are absent or malformed:
  /// [wordTimings] can always spread the text again, so a damaged word list
  /// must not cost the whole caption track.
  static List<CaptionSegment> _wordsFromJson(Object? raw) {
    if (raw is! List) return const [];
    final words = <CaptionSegment>[];
    for (final word in raw) {
      if (word is! Map<Object?, Object?>) return const [];
      try {
        words.add(CaptionSegment.fromMap(word));
      } on FormatException {
        return const [];
      }
    }
    return words;
  }

  /// Stable identifier, used to address the cue from timeline items.
  final String id;

  /// The caption text shown while the cue is active.
  final String text;

  /// Where the cue starts on the video timeline.
  final Duration start;

  /// Where the cue ends on the video timeline.
  final Duration end;

  /// When each word of [text] is spoken, in timeline order, as the
  /// recognizer reported it. Empty for cues without recognized timings — typed
  /// by hand, heavily edited, or from drafts saved before word timings were
  /// kept; [wordTimings] then spreads the text over the cue.
  final List<CaptionSegment> words;

  /// How long the cue is visible.
  Duration get duration => end - start;

  /// Whether the cue is on screen at [time].
  bool isShownAt(Duration time) => time >= start && time < end;

  /// A moment at which the cue can be seen: just after its start, past the
  /// animation it comes in with.
  Duration get previewTime {
    const leadIn = Duration(milliseconds: 300);
    final half = duration ~/ 2;
    return start + (half < leadIn ? half : leadIn);
  }

  /// The words of [text] with their timings: [words] while they match the
  /// text, otherwise the text spread over the cue by word length.
  List<CaptionSegment> get wordTimings {
    final texts = splitCaptionWords(text);
    final matches =
        words.length == texts.length &&
        words.indexed.every((entry) => entry.$2.text == texts[entry.$1]);
    return matches ? words : spreadCaptionWords(text, start: start, end: end);
  }

  /// This cue showing [text].
  ///
  /// An edit that keeps the number of words, such as fixing a misheard word,
  /// keeps every word's recognized timing. While the count differs, which
  /// word went where is unknown and [wordTimings] spreads the text instead;
  /// the timings are kept, not dropped, because the text is edited one
  /// keystroke at a time, so deleting a word and typing it back passes
  /// through a different count and must still end with the timings it
  /// started with.
  CaptionCue withText(String text) {
    final texts = splitCaptionWords(text);
    return CaptionCue(
      id: id,
      text: text,
      start: start,
      end: end,
      words: words.length == texts.length
          ? [
              for (final (index, word) in words.indexed)
                CaptionSegment(
                  text: texts[index],
                  start: word.start,
                  end: word.end,
                ),
            ]
          : words,
    );
  }

  /// This cue shown from [start] to [end].
  ///
  /// When [moved], the whole cue was dragged along the timeline, which lines
  /// the caption up with the speech, so its words move along by the change
  /// of [start]. Otherwise it was trimmed or extended and the words stay
  /// where they are spoken: a word that starts after the new end never
  /// lights up, and the last word that started before the new start stays
  /// lit from the first frame until the next one begins.
  ///
  /// Whether it moved is the caller's to say: the timeline can clamp a
  /// moved cue's end to the end of the video, so the length alone cannot
  /// tell a move from a trim.
  CaptionCue withTiming({Duration? start, Duration? end, bool moved = false}) {
    final newStart = start ?? this.start;
    final newEnd = end ?? this.end;
    final shift = newStart - this.start;
    return CaptionCue(
      id: id,
      text: text,
      start: newStart,
      end: newEnd,
      words: moved && shift != Duration.zero
          ? [
              for (final word in words)
                CaptionSegment(
                  text: word.text,
                  start: word.start + shift,
                  end: word.end + shift,
                ),
            ]
          : words,
    );
  }

  static const Duration _minDuration =
      VideoEditorConstants.minCaptionCueDuration;

  /// Whether [splitBefore] can cut this cue: it has a word for each half and
  /// lasts long enough for two cues.
  bool get canSplit =>
      splitCaptionWords(text).length > 1 && duration >= _minDuration * 2;

  /// This cue cut in two where word number [wordIndex] is spoken: this cue up
  /// to that word, and a cue with the id [secondId] from it on. Each half
  /// keeps the recognized timings of its words.
  ///
  /// [wordIndex] must leave a word in both halves, and the cue must
  /// [canSplit].
  (CaptionCue, CaptionCue) splitBefore(
    int wordIndex, {
    required String secondId,
  }) {
    final spans = _wordPattern.allMatches(text).toList();
    assert(canSplit, 'A cue needs two words and time for two cues.');
    assert(
      wordIndex > 0 && wordIndex < spans.length,
      'The split must leave a word in both halves.',
    );
    final timings = wordTimings;
    final hasTimings = identical(timings, words);
    var cut = timings[wordIndex].start;
    if (cut < start + _minDuration) cut = start + _minDuration;
    if (cut > end - _minDuration) cut = end - _minDuration;
    final offset = spans[wordIndex].start;
    return (
      copyWith(
        text: text.substring(0, offset).trimRight(),
        end: cut,
        words: hasTimings ? timings.sublist(0, wordIndex) : const [],
      ),
      CaptionCue(
        id: secondId,
        text: text.substring(offset),
        start: cut,
        end: end,
        words: hasTimings ? timings.sublist(wordIndex) : const [],
      ),
    );
  }

  /// This cue and [next] as one, shown from where the first of them starts to
  /// where the last of them ends. The text reads in the order they are shown,
  /// which a caption moved past its neighbour changes. Recognized word timings
  /// of either survive.
  CaptionCue mergedWith(CaptionCue next) {
    final (first, second) = next.start < start ? (next, this) : (this, next);
    return copyWith(
      text: [
        for (final part in [first.text.trim(), second.text.trim()])
          if (part.isNotEmpty) part,
      ].join(' '),
      start: first.start,
      end: next.end > end ? next.end : end,
      words: words.isEmpty && next.words.isEmpty
          ? const []
          : [...first.wordTimings, ...second.wordTimings],
    );
  }

  static final _wordPattern = RegExp(r'\S+');

  /// This cue as a [SubtitleCue] for the VTT pipeline.
  SubtitleCue toSubtitleCue() => SubtitleCue(
    start: start.inMilliseconds,
    end: end.inMilliseconds,
    text: text,
  );

  /// Encodes this cue for draft/history storage.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'text': text,
    'startMs': start.inMilliseconds,
    'endMs': end.inMilliseconds,
    if (words.isNotEmpty) 'words': [for (final word in words) word.toMap()],
  };

  /// Copy with the given fields replaced. The words are kept as they are;
  /// use [withText] and [withTiming] to keep them in step with an edit.
  CaptionCue copyWith({
    String? text,
    Duration? start,
    Duration? end,
    List<CaptionSegment>? words,
  }) => CaptionCue(
    id: id,
    text: text ?? this.text,
    start: start ?? this.start,
    end: end ?? this.end,
    words: words ?? this.words,
  );

  @override
  List<Object?> get props => [id, text, start, end, words];
}

/// The video's caption track as stored in editor history meta.
///
/// [cues] is always the source of truth: captions are always published as a
/// WebVTT closed-caption track (Blossom VTT + kind 39307 + `text-track`
/// tags). [burnIn] is an additional choice — when `true` the cues are *also*
/// rasterized into the exported video, styled either by the built-in
/// [presetId] or, when set, the user-defined [customStyle].
class CaptionTrack extends Equatable {
  /// Creates a caption track.
  const CaptionTrack({
    required this.presetId,
    required this.languageTag,
    this.burnIn = false,
    this.customStyle,
    this.cues = const [],
  });

  /// Decodes a track from its [toJson] map.
  ///
  /// Throws a [FormatException] when the map is malformed.
  factory CaptionTrack.fromJson(Map<Object?, Object?> json) {
    final presetId = json['presetId'];
    final languageTag = json['languageTag'];
    final rawCues = json['cues'];
    if (presetId is! String || languageTag is! String || rawCues is! List) {
      throw FormatException('Malformed caption track: $json');
    }
    final rawBurnIn = json['burnIn'];
    return CaptionTrack(
      // Legacy drafts stored a `mode` string instead of a `burnIn` bool.
      burnIn: rawBurnIn is bool ? rawBurnIn : json['mode'] == 'burnIn',
      presetId: presetId,
      languageTag: languageTag,
      customStyle: CaptionCustomStyle.fromJson(json['customStyle']),
      cues: [
        for (final cue in rawCues)
          CaptionCue.fromJson(cue! as Map<Object?, Object?>),
      ],
    );
  }

  /// Whether the cues are additionally burned into the exported video.
  final bool burnIn;

  /// The built-in style/animation preset id (see `CaptionStylePreset`). Used
  /// for the burned-in look when [customStyle] is `null`.
  final String presetId;

  /// The user-defined style, taking precedence over [presetId] when set.
  final CaptionCustomStyle? customStyle;

  /// BCP-47 tag of the caption language (e.g. `en-US`).
  final String languageTag;

  /// The cues, ordered by start time.
  final List<CaptionCue> cues;

  /// Encodes this track for draft/history storage.
  Map<String, Object?> toJson() => <String, Object?>{
    'burnIn': burnIn,
    'presetId': presetId,
    'languageTag': languageTag,
    if (customStyle != null) 'customStyle': customStyle!.toJson(),
    'cues': [for (final cue in cues) cue.toJson()],
  };

  /// Clips cues to [start]–[end] and puts them on that window's local clock.
  ///
  /// As with [CaptionCue.withTiming], text stays intact across a cut. Word
  /// timings keep their speech positions, including words before the window.
  CaptionTrack inWindow(Duration start, Duration end) => copyWith(
    cues: [
      for (final cue in cues)
        if (cue.end > start && cue.start < end)
          cue
              .withTiming(
                start: cue.start < start ? start : cue.start,
                end: cue.end > end ? end : cue.end,
              )
              .withTiming(
                start: (cue.start < start ? start : cue.start) - start,
                end: (cue.end > end ? end : cue.end) - start,
                moved: true,
              ),
    ],
  );

  /// Copy with the given fields replaced. Pass [clearCustomStyle] to drop a
  /// custom style (selecting a built-in preset again).
  CaptionTrack copyWith({
    bool? burnIn,
    String? presetId,
    String? languageTag,
    CaptionCustomStyle? customStyle,
    bool clearCustomStyle = false,
    List<CaptionCue>? cues,
  }) => CaptionTrack(
    burnIn: burnIn ?? this.burnIn,
    presetId: presetId ?? this.presetId,
    languageTag: languageTag ?? this.languageTag,
    customStyle: clearCustomStyle ? null : (customStyle ?? this.customStyle),
    cues: cues ?? this.cues,
  );

  @override
  List<Object?> get props => [
    burnIn,
    presetId,
    customStyle,
    languageTag,
    cues,
  ];
}
