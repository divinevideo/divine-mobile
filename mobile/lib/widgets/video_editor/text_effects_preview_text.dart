// ABOUTME: Preview text that draws an outline, a shadow, a gradient fill and
// ABOUTME: a look the way a text layer does, for the title and caption style
// ABOUTME: tiles (#9558, #10398, #11945).

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart' show RelayoutWhenSystemFontsChangeMixin;
import 'package:flutter/widgets.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        TextGradient,
        TextLayerEffectContent,
        TextLayerEffectLetter,
        TextLayerEffectPaint;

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

  /// The outline, which casts the shadows when there is one, unless a look
  /// draws the text in parts.
  TextPainter? _stroke;

  /// Clear glyphs that cast the shadows on their own: beneath a gradient
  /// fill, which would tint them otherwise, and for a look that draws the
  /// text from its parts.
  TextPainter? _shadowCaster;

  void _buildPainters() {
    final config = _config;
    final hasOutline = config.outline.width > 0;
    final gradient = config.gradient;
    final takesApart = config.effectPaint.effect.paintsContent;
    final partedShadows = takesApart ? config.shadows : const <Shadow>[];
    final shadows = takesApart ? const <Shadow>[] : config.shadows;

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
    final castShadows = !hasOutline && gradient != null
        ? config.shadows
        : partedShadows;
    _shadowCaster = castShadows.isNotEmpty
        ? painter(
            TextSpan(
              text: config.text,
              style: config.style.copyWith(
                shadows: castShadows,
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
    final effectPaint = _config.effectPaint;
    if (effectPaint.effect.paintsContent) {
      effectPaint.paintContent(canvas, size, _PreviewContent(this));
    } else {
      effectPaint.paint(canvas, size, _paintText);
    }
    canvas.restore();
  }

  /// Draws the outline, the shadows and the fill onto [canvas].
  void _paintText(Canvas canvas) {
    _stroke?.paint(canvas, Offset.zero);
    _shadowCaster?.paint(canvas, Offset.zero);
    _paintFill(canvas);
  }

  /// Draws the fill onto [canvas].
  void _paintFill(Canvas canvas) {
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

/// The text of a [_RenderLookPaintedText] taken apart, for a look that draws
/// it from its parts.
///
/// Cuts the letters out of the drawn text rather than setting each on its
/// own, as a text layer does. That is close enough at tile size.
class _PreviewContent extends TextLayerEffectContent {
  const _PreviewContent(this._text);

  final _RenderLookPaintedText _text;

  /// Letters of scripts that join, which are only shaped right as a word.
  static final RegExp _joining = RegExp(
    r'[\u0600-\u08FF\u0900-\u0DFF\u0F00-\u109F\u1780-\u18AF'
    r'\uFB50-\uFDFF\uFE70-\uFEFF]',
  );

  @override
  void paintBackground(Canvas canvas) {
    // The pill behind a preview is a widget of its own.
  }

  @override
  void paintShadows(Canvas canvas) =>
      _text._shadowCaster?.paint(canvas, Offset.zero);

  @override
  void paintGlyphs(Canvas canvas) {
    _text._stroke?.paint(canvas, Offset.zero);
    _text._paintFill(canvas);
  }

  @override
  void paintFill(Canvas canvas) => _text._paintFill(canvas);

  @override
  Rect get bounds => Offset.zero & _text._fill.size;

  @override
  List<Rect> get lines => [
    for (final line in _text._fill.computeLineMetrics())
      if (line.width > 0)
        Rect.fromLTWH(
          line.left,
          line.baseline - line.ascent,
          line.width,
          line.ascent + line.descent,
        ),
  ];

  @override
  Path bend(Path path) => path;

  @override
  List<TextLayerEffectLetter> get letters {
    final fill = _text._fill;
    final baselines = [
      for (final line in fill.computeLineMetrics()) line.baseline,
    ];
    final letters = <TextLayerEffectLetter>[];
    for (final range in _letterRanges(_text._config.text)) {
      final boxes = fill.getBoxesForSelection(
        TextSelection(baseOffset: range.start, extentOffset: range.end),
      );
      if (boxes.isEmpty) continue;
      final rect = boxes
          .map((box) => box.toRect())
          .reduce((all, box) => all.expandToInclude(box));
      letters.add(
        TextLayerEffectLetter(
          index: letters.length,
          text: range.textInside(_text._config.text),
          rect: rect,
          baseline: baselines.firstWhere(
            (baseline) => baseline > rect.top,
            orElse: () => rect.bottom,
          ),
        ),
      );
    }
    return letters;
  }

  static List<TextRange> _letterRanges(String text) {
    final ranges = <TextRange>[];
    var offset = 0;
    var joins = false;
    for (final letter in text.characters) {
      final end = offset + letter.length;
      final isJoining = _joining.hasMatch(letter);
      if (letter.trim().isNotEmpty) {
        if (joins && isJoining) {
          ranges.last = TextRange(start: ranges.last.start, end: end);
        } else {
          ranges.add(TextRange(start: offset, end: end));
        }
      }
      joins = isJoining;
      offset = end;
    }
    return ranges;
  }

  /// Never replaces a letter: at the still frame a preview shows, every look
  /// shows the text's own.
  @override
  void paintLetters(
    Canvas canvas, {
    bool Function(TextLayerEffectLetter letter)? where,
    void Function(Canvas canvas, TextLayerEffectLetter letter)? place,
    String? Function(TextLayerEffectLetter letter)? replace,
    Color? fillColor,
  }) {
    final letters = this.letters;
    final passes = [
      paintShadows,
      if (fillColor == null)
        paintGlyphs
      else ...[
        (Canvas canvas) => _text._stroke?.paint(canvas, Offset.zero),
        (Canvas canvas) {
          canvas.saveLayer(
            null,
            Paint()..colorFilter = ColorFilter.mode(fillColor, BlendMode.srcIn),
          );
          paintFill(canvas);
          canvas.restore();
        },
      ],
    ];
    for (final pass in passes) {
      for (final letter in letters) {
        if (where != null && !where(letter)) continue;
        canvas.save();
        place?.call(canvas, letter);
        canvas.clipRect(_cut(letter, letters));
        pass(canvas);
        canvas.restore();
      }
    }
  }

  /// The part of the text [letter] is cut from: its own room, and all of the
  /// room beside a letter at either end of its line.
  Rect _cut(TextLayerEffectLetter letter, List<TextLayerEffectLetter> letters) {
    final onLine = letters.where((other) => other.baseline == letter.baseline);
    final room = letter.rect.height;
    final isLeftmost = onLine.every(
      (other) => other.rect.left >= letter.rect.left,
    );
    final isRightmost = onLine.every(
      (other) => other.rect.right <= letter.rect.right,
    );
    return Rect.fromLTRB(
      letter.rect.left - (isLeftmost ? room : 0),
      letter.rect.top - room / 2,
      letter.rect.right + (isRightmost ? room : 0),
      letter.rect.bottom + room / 2,
    );
  }
}
