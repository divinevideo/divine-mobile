// ABOUTME: Caption render style (font + colors + outline and shadow +
// ABOUTME: animation) and the serializable custom-style descriptor users
// ABOUTME: configure themselves.

import 'package:characters/characters.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as pve;

/// A curated caption animation, chosen as one unit (the primitives are those
/// pro_video_editor renders natively, so preview and export always match).
///
/// Slide is intentionally excluded for captions: the renderer slides a layer
/// fully off the video frame, which reads as distracting for subtitles.
enum CaptionAnimationStyle {
  /// Cue appears and disappears instantly.
  none,

  /// Soft fade in and out.
  fade,

  /// Scales up with a bounce.
  pop,

  /// Scales up with an elastic spring.
  spring,

  /// Appears and disappears instantly, lighting up each word in the style's
  /// highlight color while it is spoken ("karaoke").
  highlight;

  /// Whether this style lights up the words as they are spoken.
  bool get highlightsWords => this == CaptionAnimationStyle.highlight;

  /// The enter/leave animations this style resolves to.
  ///
  /// [highlight] has none: it appears and disappears instantly.
  ({List<pve.LayerAnimation> enter, List<pve.LayerAnimation> leave})
  resolve() => switch (this) {
    CaptionAnimationStyle.none ||
    CaptionAnimationStyle.highlight => (enter: const [], leave: const []),
    CaptionAnimationStyle.fade => (
      enter: const [
        pve.LayerAnimation(
          type: pve.LayerAnimationType.fade,
          phase: pve.AnimationPhase.animateIn,
          duration: Duration(milliseconds: 200),
          curve: pve.AnimationCurve.easeOut,
        ),
      ],
      leave: const [
        pve.LayerAnimation(
          type: pve.LayerAnimationType.fade,
          phase: pve.AnimationPhase.animateOut,
          duration: Duration(milliseconds: 200),
          curve: pve.AnimationCurve.easeIn,
        ),
      ],
    ),
    CaptionAnimationStyle.pop => (
      enter: const [
        pve.LayerAnimation(
          type: pve.LayerAnimationType.scale,
          phase: pve.AnimationPhase.animateIn,
          duration: Duration(milliseconds: 450),
          curve: pve.AnimationCurve.bounceOut,
          scaleFrom: 0.6,
        ),
        pve.LayerAnimation(
          type: pve.LayerAnimationType.fade,
          phase: pve.AnimationPhase.animateIn,
          duration: Duration(milliseconds: 150),
        ),
      ],
      leave: const [
        pve.LayerAnimation(
          type: pve.LayerAnimationType.fade,
          phase: pve.AnimationPhase.animateOut,
          duration: Duration(milliseconds: 150),
        ),
      ],
    ),
    CaptionAnimationStyle.spring => (
      enter: const [
        pve.LayerAnimation(
          type: pve.LayerAnimationType.scale,
          phase: pve.AnimationPhase.animateIn,
          duration: Duration(milliseconds: 600),
          curve: pve.AnimationCurve.elasticOut,
          scaleFrom: 0.3,
        ),
      ],
      leave: const [
        pve.LayerAnimation(
          type: pve.LayerAnimationType.fade,
          phase: pve.AnimationPhase.animateOut,
          duration: Duration(milliseconds: 150),
        ),
      ],
    ),
  };

  /// Parses a serialized [name], defaulting to [fade] for unknown input.
  static CaptionAnimationStyle fromName(String? name) =>
      CaptionAnimationStyle.values.firstWhere(
        (style) => style.name == name,
        orElse: () => CaptionAnimationStyle.fade,
      );
}

/// A caption look: font, colors, and animation as one fixed render unit.
///
/// Built-in presets and user-defined custom styles both resolve to this;
/// [buildLayer] turns a cue into its burned-in editor layer.
class CaptionStyle {
  /// Creates a style.
  const CaptionStyle({
    required this.font,
    required this.color,
    required this.background,
    required this.colorMode,
    required this.enter,
    required this.leave,
    this.fontScale = 1,
    this.highlightColor,
    this.highlightStyle = const TextHighlightStyle(),
    this.keepsSpokenWordsLit = false,
    this.effects = TextEffects.none,
  });

  /// The Google Font this style renders with.
  final TextFont font;

  /// Text color.
  final Color color;

  /// Pill/background color (used when [colorMode] draws a background).
  final Color background;

  /// How [color] and [background] combine on the text layer.
  final LayerBackgroundMode colorMode;

  /// Animations played when a cue appears.
  final List<pve.LayerAnimation> enter;

  /// Animations played when a cue disappears.
  final List<pve.LayerAnimation> leave;

  /// Multiplier on the editor's base font size.
  final double fontScale;

  /// The color each word lights up in while it is spoken, or `null` when the
  /// style does not highlight words.
  final Color? highlightColor;

  /// How the lit words stand out beyond [highlightColor], such as by a box
  /// behind them, or by hiding the words that are not spoken yet.
  final TextHighlightStyle highlightStyle;

  /// Whether the words spoken so far all stay lit, instead of only the one
  /// being spoken.
  final bool keepsSpokenWordsLit;

  /// The outline and shadow drawn around the caption text.
  final TextEffects effects;

  /// Whether this style lights up the words as they are spoken.
  bool get highlightsWords => highlightColor != null;

  /// Whether a cue types itself out instead of appearing whole.
  bool get typesText =>
      enter.any((a) => a.type == pve.LayerAnimationType.typewriter);

  /// How long each letter takes while a cue types itself out.
  static const Duration _typingPerLetter = Duration(milliseconds: 45);

  /// The share of a cue its text types itself out over at most, so the whole
  /// text can still be read before the cue disappears.
  static const double _maxTypingShare = 0.7;

  /// How long [text] takes to type itself out in a cue that lasts [duration].
  static Duration typingDuration(String text, Duration duration) {
    final typed =
        _typingPerLetter * text.replaceAll(_whitespace, '').characters.length;
    final longest = duration * _maxTypingShare;
    return typed < longest ? typed : longest;
  }

  /// The words of [cue] this style lights up, each while it is spoken, or
  /// until the cue ends if the style [keepsSpokenWordsLit]. Empty for a style
  /// that does not highlight words.
  ///
  /// A style that hides words shows each of them only while it is lit, so in
  /// a cue trimmed to a part of its speech the words outside it would be
  /// missing. There the words are spread over the cue instead.
  List<TextHighlight> wordHighlights(CaptionCue cue) {
    if (!highlightsWords) return const [];
    final hidesWords = highlightStyle.visibility != TextHighlightVisibility.all;
    var words = captionWordHighlights(cue);
    if (hidesWords && !_showsEveryWord(words, cue.text)) {
      words = captionWordHighlights(cue.copyWith(words: const []));
    }
    return [
      for (final (index, word) in words.indexed)
        word.copyWith(
          start: keepsSpokenWordsLit ? 0 : null,
          // While no word is lit a layer shows its whole text, so the first
          // word starts with the cue and the last one outlasts it: a draft
          // stores whole milliseconds, which can end a word before its cue.
          startTime: hidesWords && index == 0 ? Duration.zero : null,
          endTime: hidesWords && index == words.length - 1
              ? word.endTime + const Duration(milliseconds: 1)
              : null,
        ),
    ];
  }

  /// Whether every word of [text] is on screen at some point while
  /// [highlights] light up under a [highlightStyle] that hides words.
  bool _showsEveryWord(List<TextHighlight> highlights, String text) {
    if (highlights.isEmpty) return false;
    int wordsIn(int start, int end) =>
        _wordPattern.allMatches(text.substring(start, end)).length;
    final shown =
        highlightStyle.visibility == TextHighlightVisibility.upToHighlight
        ? wordsIn(0, highlights.last.end)
        : highlights.fold(0, (sum, lit) => sum + wordsIn(lit.start, lit.end));
    return shown == wordsIn(0, text.length);
  }

  /// [animations] of [cue]'s layer with the typing of this style fitted to
  /// the cue: a fixed duration would crawl through a short text, race through
  /// a long one and not finish in a short cue.
  List<LayerAnimation> fitAnimations(
    List<LayerAnimation> animations,
    CaptionCue cue,
  ) {
    if (!typesText) return animations;
    return [
      for (final animation in animations)
        if (animation.type == LayerAnimationType.typewriter)
          animation.copyWith(duration: typingDuration(cue.text, cue.duration))
        else
          animation,
    ];
  }

  /// Vertical placement of caption cues: fraction of the frame's height below
  /// its center, keeping captions in the lower third without touching the
  /// edge.
  static const double _bottomOffsetFactor = 0.32;

  /// Builds the burned-in editor layer for [cue].
  ///
  /// [frameSize] is the part of the editor canvas the export keeps, centred
  /// on it, in the canvas's pixels. A square video keeps less of a 9:16
  /// recording's canvas than a 9:16 one, so placed against the whole canvas
  /// its captions would land below the frame.
  TextLayer buildLayer(
    CaptionCue cue, {
    required Size frameSize,
  }) {
    return TextLayer(
      text: cue.text,
      textStyle: effects.applyToStyle(font()),
      outlineWidth: effects.outlineWidth,
      outlineColor: effects.outlineColor,
      colorMode: colorMode,
      color: color,
      // The layer paints its background whatever the mode, so a style
      // without a pill must hand it no color; [background] stays on the
      // style for when the pill is switched back on.
      background: colorMode == LayerBackgroundMode.onlyColor
          ? VineTheme.transparent
          : background,
      align: TextAlign.center,
      fontScale: fontScale,
      offset: Offset(0, frameSize.height * _bottomOffsetFactor),
      startTime: cue.start,
      endTime: cue.end,
      animations: fitAnimations(
        [...enter, ...leave].toLayerAnimations(),
        cue,
      ),
      highlights: wordHighlights(cue),
      highlightColor: highlightColor ?? kDefaultTextHighlightColor,
      highlightStyle: highlightStyle,
      meta: {
        VideoEditorConstants.captionCueMetaKey: true,
        VideoEditorConstants.captionCueIdMetaKey: cue.id,
      },
    );
  }
}

/// Each word of [cue]'s text with the time it lights up: from when it is
/// spoken until the next word starts, and the last one until the cue ends.
/// What a layer shows is up to its style, see [CaptionStyle.wordHighlights].
///
/// Holding a word through the short pause before the next one keeps the
/// highlight from blinking off between words. Times are measured from the cue
/// start, as [TextHighlight] expects of a layer that starts with its cue.
List<TextHighlight> captionWordHighlights(CaptionCue cue) {
  final words = cue.wordTimings;
  // wordTimings splits the text at whitespace too, so word i is span i.
  final spans = _wordPattern.allMatches(cue.text).toList();

  final duration = cue.duration;
  Duration offsetOf(Duration time) {
    final offset = time - cue.start;
    if (offset < Duration.zero) return Duration.zero;
    return offset > duration ? duration : offset;
  }

  final highlights = <TextHighlight>[];
  var first = 0;
  while (first < spans.length) {
    // Words the recognizer starts at the same moment light up together;
    // otherwise all but the last of them would get no time at all.
    var last = first;
    while (last + 1 < words.length &&
        words[last + 1].start == words[first].start) {
      last++;
    }
    final from = offsetOf(words[first].start);
    final to = offsetOf(
      last + 1 < words.length ? words[last + 1].start : cue.end,
    );
    if (to > from) {
      highlights.add(
        TextHighlight(
          start: spans[first].start,
          end: spans[last].end,
          startTime: from,
          endTime: to,
        ),
      );
    }
    first = last + 1;
  }
  return highlights;
}

final _wordPattern = RegExp(r'\S+');
final _whitespace = RegExp(r'\s+');

/// A user-configured caption style, serialized into the caption track.
///
/// Unlike a built-in preset (referenced by id), a custom style stores its own
/// font, colors, and animation choice so it survives draft round-trips.
class CaptionCustomStyle extends Equatable {
  /// Creates a custom style.
  const CaptionCustomStyle({
    required this.fontIndex,
    required this.color,
    required this.background,
    required this.colorMode,
    required this.animation,
    this.fontScale = 1,
    this.highlightColor = defaultHighlightColor,
    this.effects = TextEffects.none,
  });

  /// The default custom style: the first font, white on a dark pill, fading.
  factory CaptionCustomStyle.initial() => CaptionCustomStyle(
    fontIndex: 0,
    color: VideoEditorConstants.colors[0],
    background: VineTheme.scrim65,
    colorMode: LayerBackgroundMode.backgroundAndColor,
    animation: CaptionAnimationStyle.fade,
  );

  /// The highlight color a style starts with: the editor's yellow, the
  /// classic karaoke look on white or black text.
  static const Color defaultHighlightColor = VideoEditorConstants.primaryColor;

  /// Decodes a custom style from its [toJson] map, or `null` when the map is
  /// absent or malformed (an old draft still opens with a preset).
  static CaptionCustomStyle? fromJson(Object? json) {
    if (json is! Map) return null;
    final fontIndex = json['fontIndex'];
    final color = json['color'];
    final background = json['background'];
    if (fontIndex is! int || color is! int || background is! int) return null;
    return CaptionCustomStyle(
      fontIndex: fontIndex,
      color: colorFromArgb32(color),
      background: colorFromArgb32(background),
      colorMode: LayerBackgroundMode.values.firstWhere(
        (mode) => mode.name == json['colorMode'],
        orElse: () => LayerBackgroundMode.backgroundAndColor,
      ),
      animation: CaptionAnimationStyle.fromName(json['animation'] as String?),
      fontScale: (json['fontScale'] as num?)?.toDouble() ?? 1,
      highlightColor: switch (json['highlightColor']) {
        final int argb => colorFromArgb32(argb),
        _ => defaultHighlightColor,
      },
      effects: TextEffects.fromJson(json['effects']),
    );
  }

  /// Index into [VideoEditorConstants.textFonts].
  final int fontIndex;

  /// Text color.
  final Color color;

  /// Pill/background color.
  final Color background;

  /// How [color] and [background] combine.
  final LayerBackgroundMode colorMode;

  /// The chosen animation.
  final CaptionAnimationStyle animation;

  /// Multiplier on the editor's base font size.
  final double fontScale;

  /// The color each word lights up in while it is spoken. Only used when
  /// [animation] highlights words.
  final Color highlightColor;

  /// The outline and shadow drawn around the caption text.
  final TextEffects effects;

  /// Whether the style draws a background pill.
  bool get hasBackground => colorMode != LayerBackgroundMode.onlyColor;

  /// The font, resolved and index-clamped so a stale draft still renders.
  TextFont get font =>
      VideoEditorConstants.textFonts[fontIndex.clamp(
        0,
        VideoEditorConstants.textFonts.length - 1,
      )];

  /// Resolves this descriptor into a renderable [CaptionStyle].
  CaptionStyle resolve() {
    final animations = animation.resolve();
    return CaptionStyle(
      font: font,
      color: color,
      background: background,
      colorMode: colorMode,
      fontScale: fontScale,
      effects: effects,
      enter: animations.enter,
      leave: animations.leave,
      highlightColor: animation.highlightsWords ? highlightColor : null,
    );
  }

  /// Encodes this style for draft/history storage.
  Map<String, Object?> toJson() => <String, Object?>{
    'fontIndex': fontIndex,
    'color': color.toARGB32(),
    'background': background.toARGB32(),
    'colorMode': colorMode.name,
    'animation': animation.name,
    'fontScale': fontScale,
    'highlightColor': highlightColor.toARGB32(),
    'effects': effects.toJson(),
  };

  /// Copy with the given fields replaced.
  CaptionCustomStyle copyWith({
    int? fontIndex,
    Color? color,
    Color? background,
    LayerBackgroundMode? colorMode,
    CaptionAnimationStyle? animation,
    double? fontScale,
    Color? highlightColor,
    TextEffects? effects,
  }) => CaptionCustomStyle(
    fontIndex: fontIndex ?? this.fontIndex,
    color: color ?? this.color,
    background: background ?? this.background,
    colorMode: colorMode ?? this.colorMode,
    animation: animation ?? this.animation,
    fontScale: fontScale ?? this.fontScale,
    highlightColor: highlightColor ?? this.highlightColor,
    effects: effects ?? this.effects,
  );

  @override
  List<Object?> get props => [
    fontIndex,
    color,
    background,
    colorMode,
    animation,
    fontScale,
    highlightColor,
    effects,
  ];
}
