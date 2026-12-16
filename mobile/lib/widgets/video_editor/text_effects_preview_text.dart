// ABOUTME: Preview text that draws an outline, a shadow, a gradient fill and
// ABOUTME: a look the way a text layer does, for the title and caption style
// ABOUTME: tiles (#9558, #10398, #11945).

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart' show RelayoutWhenSystemFontsChangeMixin;
import 'package:flutter/widgets.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show TextGradient, TextLayerEffectPaint;

/// [text] in [style] with [effects]: the outline under the glyphs and the
/// shadow beneath both, scaled to the rendered font size as a text layer
/// scales them, and the look of [effects] at its still frame.
///
/// The shadow follows the bare glyphs rather than the outlined ones, which
/// is close enough at tile size and avoids an offscreen layer per tile.
///
/// A look that draws the text itself, such as the wave, draws all of it.
class TextEffectsPreviewText extends StatelessWidget {
  /// Creates the preview text.
  const TextEffectsPreviewText(
    this.text, {
    required this.style,
    required this.effects,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.highlightRange,
    this.highlightColor,
    this.gradient,
    super.key,
  });

  /// The text to show.
  final String text;

  /// The text style; its font size decides how large the effects draw.
  final TextStyle style;

  /// The outline, shadow and look to draw.
  final TextEffects effects;

  /// See [Text.textAlign].
  final TextAlign? textAlign;

  /// See [Text.maxLines].
  final int? maxLines;

  /// See [Text.overflow].
  final TextOverflow? overflow;

  /// The part of [text] filled with [highlightColor], such as the word a
  /// karaoke caption is on. Only the fill changes; the outline and shadow
  /// stay as they are.
  final TextRange? highlightRange;

  /// The fill color of [highlightRange].
  final Color? highlightColor;

  /// A color gradient that fills the glyphs, [highlightRange] included, in
  /// place of the color of [style]; the outline and shadow keep their own
  /// colors.
  final TextGradient? gradient;

  @override
  Widget build(BuildContext context) {
    final fontSize = style.fontSize ?? VideoEditorConstants.baseFontSize;
    final scale = fontSize / VideoEditorConstants.baseFontSize;
    final look = effects.look;
    final shadows = [
      for (final shadow in effects.shadows) shadow.scale(scale),
      // A text layer draws the shadows of its look after its own.
      ...?look?.shadowsAt(fontSize, frame: look.stillFrame),
    ];
    // A hollow look draws its own outline.
    final ownOutline = (
      width: effects.outlineWidth * scale,
      color: effects.outlineColor,
    );
    final outline =
        look?.outlineFor(
          fontSize,
          width: ownOutline.width,
          color: ownOutline.color,
        ) ??
        ownOutline;

    Text line(TextStyle style) {
      final range = highlightRange;
      final color = highlightColor;
      final lit =
          range != null &&
          color != null &&
          range.isValid &&
          !range.isCollapsed &&
          range.end <= text.length;
      if (!lit) {
        return Text(
          text,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
        );
      }
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: range.textBefore(text)),
            TextSpan(
              text: range.textInside(text),
              style: style.copyWith(color: color),
            ),
            TextSpan(text: range.textAfter(text)),
          ],
        ),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final gradient =
        look?.gradientAt(
          look.stillFrame,
          textColor: style.color ?? VineTheme.whiteText,
          gradient: this.gradient,
        ) ??
        this.gradient;
    final hasGradient = gradient != null && gradient.isValid;

    if (look != null && look.paintsText) {
      final range = highlightRange;
      return _LookPaintedText(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
        textAlign: textAlign ?? TextAlign.start,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: maxLines,
        ellipsis: overflow == TextOverflow.ellipsis ? '\u2026' : null,
        shadows: shadows,
        outline: outline,
        gradient: hasGradient ? gradient : null,
        highlightRange:
            range != null &&
                range.isValid &&
                !range.isCollapsed &&
                range.end <= text.length
            ? range
            : null,
        highlightColor: highlightColor,
        effectPaint: TextLayerEffectPaint(
          effect: look,
          fontSize: fontSize,
          frame: look.stillFrame,
        ),
      );
    }

    Widget fill(TextStyle style) {
      if (!hasGradient) return line(style);
      return ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: gradient.createShader,
        child: line(style),
      );
    }

    if (outline.width <= 0) {
      if (!hasGradient) return line(style.copyWith(shadows: shadows));
      // The gradient would tint the shadow as well, so clear glyphs cast it
      // beneath the gradient ones.
      return Stack(
        children: [
          line(style.copyWith(shadows: shadows, color: VineTheme.transparent)),
          fill(style),
        ],
      );
    }

    return Stack(
      children: [
        line(
          style.copyWith(
            shadows: shadows,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              // Half of the stroke lies inside the glyph, under the fill.
              ..strokeWidth = outline.width * 2
              ..strokeJoin = StrokeJoin.round
              ..color = outline.color,
          ),
        ),
        fill(style),
      ],
    );
  }
}

/// The text of a [TextEffectsPreviewText] drawn by a look that draws the text
/// itself: the look gets everything else the preview draws, the outline, the
/// shadows and the fill, and draws it its own way.
class _LookPaintedText extends LeafRenderObjectWidget {
  const _LookPaintedText({
    required this.text,
    required this.style,
    required this.textAlign,
    required this.textDirection,
    required this.textScaler,
    required this.maxLines,
    required this.ellipsis,
    required this.shadows,
    required this.outline,
    required this.gradient,
    required this.highlightRange,
    required this.highlightColor,
    required this.effectPaint,
  });

  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final TextDirection textDirection;
  final TextScaler textScaler;
  final int? maxLines;
  final String? ellipsis;
  final List<Shadow> shadows;
  final ({double width, Color color}) outline;
  final TextGradient? gradient;
  final TextRange? highlightRange;
  final Color? highlightColor;
  final TextLayerEffectPaint effectPaint;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLookPaintedText(this);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLookPaintedText renderObject,
  ) {
    renderObject.config = this;
  }
}

class _RenderLookPaintedText extends RenderBox
    with RelayoutWhenSystemFontsChangeMixin {
  _RenderLookPaintedText(this._config) {
    _buildPainters();
  }

  _LookPaintedText _config;
  _LookPaintedText get config => _config;
  set config(_LookPaintedText value) {
    _config = value;
    _disposePainters();
    _buildPainters();
    markNeedsLayout();
  }

  /// The glyphs in their fill.
  late TextPainter _fill;

  /// The outline, which casts the shadows when there is one.
  TextPainter? _stroke;

  /// Clear glyphs that cast the shadows beneath a gradient fill, which
  /// would tint them otherwise.
  TextPainter? _shadowCaster;

  void _buildPainters() {
    final config = _config;
    final hasOutline = config.outline.width > 0;
    final gradient = config.gradient;
    final shadows = config.shadows;

    TextPainter painter(InlineSpan span) => TextPainter(
      text: span,
      textAlign: config.textAlign,
      textDirection: config.textDirection,
      textScaler: config.textScaler,
      maxLines: config.maxLines,
      ellipsis: config.ellipsis,
    );

    final range = config.highlightRange;
    final highlight = config.highlightColor;
    final fillStyle = config.style.copyWith(
      shadows: hasOutline || gradient != null ? const [] : shadows,
    );
    _fill = painter(
      range == null || highlight == null || gradient != null
          ? TextSpan(text: config.text, style: fillStyle)
          : TextSpan(
              style: fillStyle,
              children: [
                TextSpan(text: range.textBefore(config.text)),
                TextSpan(
                  text: range.textInside(config.text),
                  style: fillStyle.copyWith(color: highlight),
                ),
                TextSpan(text: range.textAfter(config.text)),
              ],
            ),
    );
    _stroke = hasOutline
        ? painter(
            TextSpan(
              text: config.text,
              style: config.style.copyWith(
                shadows: shadows,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  // Half of the stroke lies inside the glyph, under the fill.
                  ..strokeWidth = config.outline.width * 2
                  ..strokeJoin = StrokeJoin.round
                  ..color = config.outline.color,
              ),
            ),
          )
        : null;
    _shadowCaster = !hasOutline && gradient != null && shadows.isNotEmpty
        ? painter(
            TextSpan(
              text: config.text,
              style: config.style.copyWith(
                shadows: shadows,
                color: VineTheme.transparent,
              ),
            ),
          )
        : null;
  }

  /// A font loaded after the first layout, such as an editor font
  /// google_fonts downloads, changes the glyphs and their size, as it does
  /// for a [RichText].
  @override
  void systemFontsDidChange() {
    super.systemFontsDidChange();
    _fill.markNeedsLayout();
    _stroke?.markNeedsLayout();
    _shadowCaster?.markNeedsLayout();
  }

  void _disposePainters() {
    _fill.dispose();
    _stroke?.dispose();
    _shadowCaster?.dispose();
  }

  void _layoutPainters(double maxWidth) {
    _fill.layout(maxWidth: maxWidth);
    _stroke?.layout(maxWidth: maxWidth);
    _shadowCaster?.layout(maxWidth: maxWidth);
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    _fill.layout();
    return _fill.minIntrinsicWidth;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    _fill.layout();
    return _fill.maxIntrinsicWidth;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    _fill.layout(maxWidth: width);
    return _fill.height;
  }

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    _layoutPainters(constraints.maxWidth);
    return _fill.computeDistanceToActualBaseline(baseline);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    _fill.layout(maxWidth: constraints.maxWidth);
    return constraints.constrain(_fill.size);
  }

  @override
  void performLayout() {
    _layoutPainters(constraints.maxWidth);
    size = constraints.constrain(_fill.size);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    _config.effectPaint.paint(canvas, size, _paintText);
    canvas.restore();
  }

  /// Draws the outline, the shadows and the fill onto [canvas].
  void _paintText(Canvas canvas) {
    _stroke?.paint(canvas, Offset.zero);
    _shadowCaster?.paint(canvas, Offset.zero);
    final gradient = _config.gradient;
    if (gradient == null) {
      _fill.paint(canvas, Offset.zero);
      return;
    }
    final bounds = Offset.zero & size;
    // Glyphs can reach past the box, such as italics.
    final layer = bounds.inflate(_fill.preferredLineHeight);
    canvas.saveLayer(layer, Paint());
    _fill.paint(canvas, Offset.zero);
    canvas
      ..drawRect(
        layer,
        Paint()
          ..shader = gradient.createShader(bounds)
          ..blendMode = BlendMode.srcIn,
      )
      ..restore();
  }

  @override
  void dispose() {
    _disposePainters();
    super.dispose();
  }
}
