// ABOUTME: Looped animated preview of a caption CaptionStyle (font + colors
// ABOUTME: + outline and shadow + animation), cycling two cues so the
// ABOUTME: enter→leave→next transition is visible, shared by the preset grid,
// ABOUTME: custom editor and saved styles.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/caption_preview_cues.dart';
import 'package:openvine/models/video_editor/caption_style.dart';
import 'package:openvine/widgets/video_editor/text_effects_preview_text.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/animation_picker_components.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// Loops two sample [cues] through [style]'s enter and leave animations, so
/// the preview shows the whole transition — one cue animates in, holds,
/// animates out, the next takes over, then it restarts. A word-highlighting
/// style lights up the words of each cue in turn instead, and one that types
/// its text writes each cue letter by letter.
///
/// Composes fade (opacity) and scale the same way the export renderer and
/// `LayerTimelineVisibility` combine per-layer animations, so the preview
/// matches the burned-in result. Captions never slide (see
/// `CaptionAnimationStyle`), so no translation is composed here.
class CaptionStylePreview extends StatelessWidget {
  /// Creates a preview at [loopValue] (0..1) of a [loopMs] loop.
  const CaptionStylePreview({
    required this.style,
    required this.loopValue,
    required this.loopMs,
    required this.width,
    required this.height,
    this.fontSizeFactor = 0.62,
    this.cues = CaptionPreviewCues.fallback,
    super.key,
  });

  /// The style to render.
  final CaptionStyle style;

  /// The two cues the loop shows, one after the other.
  final CaptionPreviewCues cues;

  /// Space kept between the cue and the tile's edges.
  static const _inset = 6.0;

  /// Current loop position, 0..1.
  final double loopValue;

  /// Loop length in milliseconds; animation durations are relative to it.
  final int loopMs;

  /// Preview width.
  final double width;

  /// Preview height.
  final double height;

  /// Multiplier on the editor base font size (tiles use a smaller preview
  /// than the large custom-editor preview).
  final double fontSizeFactor;

  @override
  Widget build(BuildContext context) {
    // The loop is two back-to-back cue windows; only the active cue renders.
    final firstHalf = loopValue < 0.5;
    final text = firstHalf ? cues.first : cues.second;
    final local = (firstHalf ? loopValue : loopValue - 0.5) / 0.5;
    final windowMs = loopMs / 2;
    final (:opacity, :scale) = _transform(local, windowMs);

    final hasPill = style.colorMode != LayerBackgroundMode.onlyColor;
    final textStyle = style.font(
      fontSize:
          VideoEditorConstants.baseFontSize * style.fontScale * fontSizeFactor,
      color: style.color,
    );
    final litWord = _litWord(text, local);
    final caption = Transform.scale(
      scale: scale,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Container(
          padding: hasPill
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
              : EdgeInsets.zero,
          decoration: hasPill
              ? BoxDecoration(
                  color: style.background,
                  borderRadius: BorderRadius.circular(8),
                )
              : null,
          child: _drawsAsLayer
              ? _LayerText(
                  text,
                  style: style,
                  textStyle: textStyle,
                  lineWidth: width - 2 * _inset,
                  litWord: litWord,
                  typedLength: _typedLength(text, local, windowMs),
                )
              : TextEffectsPreviewText(
                  text,
                  textAlign: TextAlign.center,
                  effects: style.effects,
                  style: textStyle,
                  highlightRange: litWord,
                  highlightColor: style.highlightColor,
                ),
        ),
      ),
    );
    return ClipRRect(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [VineTheme.primaryDarkGreen, VineTheme.surfaceBackground],
          ),
        ),
        child: SizedBox(
          width: width,
          height: height,
          child: Padding(
            padding: const EdgeInsets.all(_inset),
            // The cue wraps at the tile's width the way a caption layer wraps
            // at the video's, never inside a word, and a cue that does not
            // fit the tile shrinks to fit: it is always shown whole, as the
            // editor shows it.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _drawsAsLayer
                  ? caption
                  : _WrapBetweenWords(
                      lineWidth: width - 2 * _inset,
                      child: caption,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  /// Whether the caption does more than change the color of its words, which
  /// only the text of an editor layer draws.
  bool get _drawsAsLayer =>
      style.typesText || style.highlightStyle != const TextHighlightStyle();

  /// How much of [text] has typed itself out at [local] (0..1 within its cue
  /// window of [windowMs]), or `null` once all of it has.
  int? _typedLength(String text, double local, double windowMs) {
    if (!style.typesText) return null;
    final window = Duration(milliseconds: windowMs.round());
    final typing = CaptionStyle.typingDuration(text, window);
    final elapsed = window * local;
    if (elapsed >= typing) return null;
    final letters = text.characters;
    final share = elapsed.inMicroseconds / typing.inMicroseconds;
    return letters.take((share * letters.length).ceil()).string.length;
  }

  /// The part of [text] lit at [local] (0..1 within its cue window) by a
  /// word-highlighting style: the words take turns across the window, the
  /// way evenly spoken words would, and those before the current one stay lit
  /// if the style keeps them. `null` for a style without highlights.
  TextRange? _litWord(String text, double local) {
    if (style.highlightColor == null) return null;
    final words = _wordPattern.allMatches(text).toList();
    if (words.isEmpty) return null;
    final lit =
        words[(local * words.length).floor().clamp(0, words.length - 1)];
    return TextRange(
      start: style.keepsSpokenWordsLit ? 0 : lit.start,
      end: lit.end,
    );
  }

  static final _wordPattern = RegExp(r'\S+');

  /// Visual transform of the active cue at [local] (0..1 within its window of
  /// [windowMs]): enter animations play at the start, leave animations at the
  /// end, with a hold in between.
  ({double opacity, double scale}) _transform(double local, double windowMs) {
    var opacity = 1.0;
    var scale = 1.0;

    for (final animation in style.enter) {
      // Cap the enter window so a cue always has a hold before it leaves.
      final frac = (animation.duration.inMilliseconds / windowMs).clamp(
        0.0,
        0.45,
      );
      if (frac <= 0) continue;
      final progress = flutterCurveFor(animation.curve)
          .transform((local / frac).clamp(0.0, 1.0));
      switch (animation.type.name) {
        case 'fade':
          opacity *= progress;
        case 'scale':
          scale *= lerpDouble(animation.scaleFrom ?? 0.5, 1, progress) ?? 1;
      }
    }

    for (final animation in style.leave) {
      final frac = (animation.duration.inMilliseconds / windowMs).clamp(
        0.0,
        0.45,
      );
      if (frac <= 0) continue;
      final start = 1 - frac;
      if (local <= start) continue;
      final progress = flutterCurveFor(animation.curve)
          .transform(((local - start) / frac).clamp(0.0, 1.0));
      switch (animation.type.name) {
        case 'fade':
          opacity *= 1 - progress;
        case 'scale':
          scale *= lerpDouble(1, animation.scaleFrom ?? 0.5, progress) ?? 1;
      }
    }

    return (opacity: opacity, scale: scale);
  }
}

/// A caption drawn by the widget that draws the text layers of the editor, so
/// the marks around a word and the letters typed so far look the way they are
/// burned in.
class _LayerText extends StatelessWidget {
  const _LayerText(
    this.text, {
    required this.style,
    required this.textStyle,
    required this.lineWidth,
    required this.litWord,
    required this.typedLength,
  });

  final String text;
  final CaptionStyle style;

  /// The font, size and color of [style] at the size of the preview.
  final TextStyle textStyle;

  /// The width the text wraps at while its longest word fits.
  final double lineWidth;

  /// The part of [text] that is lit, if any.
  final TextRange? litWord;

  /// How many UTF-16 code units of [text] show, or `null` for all of them.
  final int? typedLength;

  @override
  Widget build(BuildContext context) {
    final effects = style.effects;
    final scale =
        (textStyle.fontSize ?? VideoEditorConstants.baseFontSize) /
        VideoEditorConstants.baseFontSize;
    final lit = litWord;
    return RoundedBackgroundText.rich(
      text: TextSpan(
        style: textStyle.copyWith(
          shadows: [
            for (final shadow in effects.shadows) shadow.scale(scale),
          ],
        ),
        children: [
          if (lit == null)
            TextSpan(text: text)
          else ...[
            TextSpan(text: lit.textBefore(text)),
            TextSpan(
              text: lit.textInside(text),
              style: textStyle.copyWith(color: style.highlightColor),
            ),
            TextSpan(text: lit.textAfter(text)),
          ],
        ],
      ),
      textAlign: TextAlign.center,
      maxTextWidth: double.infinity,
      softMaxWidth: lineWidth,
      outlineWidth: effects.outlineWidth * scale,
      outlineColor: effects.outlineColor,
      reserveEffectSpace: true,
      visibleLength: typedLength,
      // Every word, so the text keeps its size as they take turns.
      highlights: [
        for (final word in CaptionStylePreview._wordPattern.allMatches(text))
          TextRange(start: word.start, end: word.end),
      ],
      activeHighlight: lit,
      highlightStyle: style.highlightStyle,
    );
  }
}

/// Lays its child out at most [lineWidth] wide, widened to the child's
/// longest word.
///
/// A tile is far narrower than a video, so a line of tile width can be
/// narrower than a word that fits the video's width easily, and the text
/// would break that word in two.
class _WrapBetweenWords extends SingleChildRenderObjectWidget {
  const _WrapBetweenWords({required this.lineWidth, required super.child});

  /// The width the child wraps at while its longest word fits.
  final double lineWidth;

  @override
  _RenderWrapBetweenWords createRenderObject(BuildContext context) =>
      _RenderWrapBetweenWords(lineWidth);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderWrapBetweenWords renderObject,
  ) {
    renderObject.lineWidth = lineWidth;
  }
}

class _RenderWrapBetweenWords extends RenderProxyBox {
  _RenderWrapBetweenWords(this._lineWidth);

  double _lineWidth;
  double get lineWidth => _lineWidth;
  set lineWidth(double value) {
    if (_lineWidth == value) return;
    _lineWidth = value;
    markNeedsLayout();
  }

  /// [constraints] narrowed to [lineWidth], or to the child's minimum
  /// intrinsic width, its longest word, when that is wider.
  BoxConstraints _childConstraints(
    RenderBox child,
    BoxConstraints constraints,
  ) {
    final longestWord = child.getMinIntrinsicWidth(double.infinity);
    return BoxConstraints(
      maxWidth: math.max(_lineWidth, longestWord),
    ).enforce(constraints);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    return constraints.constrain(
      child.getDryLayout(_childConstraints(child, constraints)),
    );
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_childConstraints(child, constraints), parentUsesSize: true);
    size = constraints.constrain(child.size);
  }
}
