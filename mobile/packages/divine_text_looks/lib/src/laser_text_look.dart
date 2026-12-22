import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// A laser burns the text in from left to right, line by line; the letters
/// glow where it has just been and then cool to their own color.
class LaserTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const LaserTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _spark = Color(0xFFFFD166);

  /// The frames the laser takes to burn the whole text in.
  static const int _burnFrames = 26;

  /// The frames a spot takes to cool.
  static const int _coolFrames = 9;

  /// The frames the text takes to fade at the end of the loop.
  static const int _fadeFrames = 8;

  /// How much of the letters shows before the laser reaches them.
  static const double _trace = 0.16;

  /// How many steps the glow behind the laser cools in.
  static const int _coolSteps = 12;

  /// How many sparks fly at a time.
  static const int _sparks = 14;

  @override
  String get id => 'divine.laser';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// The whole text burnt in, its end still hot.
  @override
  int get stillFrame => _burnFrames;

  /// How much of line [line] of [count] is burnt in at [step] of the loop,
  /// from `0` to `1`.
  double burntAt(num step, {required int line, required int count}) =>
      (step / _burnFrames * count - line).clamp(0.0, 1.0);

  /// How strongly the burnt letters show at [frame], from `0` to `1`.
  double opacityAt(int frame) {
    final left = frameCount - frame % frameCount;
    final share = math.min<double>(1, left / (_fadeFrames + 1));
    return share * share;
  }

  /// How far beyond the corner of the text the laser comes from, for text at
  /// [fontSize].
  static Offset _source(double fontSize) =>
      Offset(fontSize * 0.3, fontSize * 0.45);

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) {
    final k = lookStrength(effect);
    return [
      Shadow(color: effect.color, blurRadius: fontSize * (0.05 + 0.07 * k)),
      Shadow(color: effect.color, blurRadius: fontSize * (0.12 + 0.28 * k)),
    ];
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(_source(fontSize) + Offset(fontSize * 0.1, 0));

  @override
  bool get paintsContent => true;

  @override
  void paintContent(
    TextLayerEffect effect,
    Canvas canvas,
    Size size, {
    required double fontSize,
    required int frame,
    required TextLayerEffectContent content,
  }) {
    content.paintBackground(canvas);
    final lines = content.lines;
    if (lines.isEmpty) return;
    final step = frame % frameCount;
    final area = content.bounds.inflate(fontSize);

    canvas
      ..layered(
        area,
        Paint()..color = _white.withValues(alpha: _trace),
        () => content.paintGlyphs(canvas),
      )
      ..layered(
        area,
        Paint()..color = _white.withValues(alpha: opacityAt(frame)),
        () {
          canvas.clipped(
            _burnt(content, lines, from: null, to: step, room: fontSize),
            () => content
              ..paintShadows(canvas)
              ..paintGlyphs(canvas),
          );
          _paintHeat(effect, canvas, content, lines, area, fontSize, step);
        },
      );
    if (step < _burnFrames) {
      _paintBeam(effect, canvas, content, lines, fontSize, step);
    }
  }

  /// The part of the text burnt in between the steps [from], or the start,
  /// and [to].
  Path _burnt(
    TextLayerEffectContent content,
    List<Rect> lines, {
    required num? from,
    required num to,
    required double room,
  }) {
    final path = Path();
    for (final (index, line) in lines.indexed) {
      final start = from == null
          ? 0.0
          : burntAt(from, line: index, count: lines.length);
      final end = burntAt(to, line: index, count: lines.length);
      if (end <= start) continue;
      path.addPath(
        content.bend(
          Path()..addRect(
            Rect.fromLTRB(
              // Room for what the letters draw past the ends of the line.
              start == 0 ? line.left - room : line.left + line.width * start,
              line.top - (index == 0 ? room : 0),
              end == 1 ? line.right + room : line.left + line.width * end,
              line.bottom + (index == lines.length - 1 ? room : 0),
            ),
          ),
        ),
        Offset.zero,
      );
    }
    return path;
  }

  /// Draws the glow of the letters the laser has just been on.
  void _paintHeat(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    List<Rect> lines,
    Rect area,
    double fontSize,
    int step,
  ) {
    if (step >= _burnFrames + _coolFrames) return;
    final hot = Color.lerp(effect.color, _white, 0.7)!;
    canvas.masked(
      area,
      draw: () {
        for (var i = 0; i < _coolSteps; i++) {
          final age = _coolFrames * i / _coolSteps;
          final heat = 1 - (i + 0.5) / _coolSteps;
          canvas.drawPath(
            _burnt(
              content,
              lines,
              from: step - age - _coolFrames / _coolSteps,
              to: step - age,
              room: fontSize * 0.2,
            ),
            Paint()
              ..color = Color.lerp(effect.color, hot, heat)!.withValues(
                alpha: heat,
              ),
          );
        }
      },
      mask: () => content.paintGlyphs(canvas),
    );
  }

  void _paintBeam(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    List<Rect> lines,
    double fontSize,
    int step,
  ) {
    final row = math.min(
      lines.length - 1,
      step * lines.length ~/ _burnFrames,
    );
    final line = lines[row];
    final hit = content.bentPoint(
      Offset(
        line.left + line.width * burntAt(step, line: row, count: lines.length),
        line.center.dy + math.sin(step * 1.9) * line.height * 0.24,
      ),
    );
    final reach = _source(fontSize);
    final source = content.bounds.topRight + Offset(reach.dx, -reach.dy);
    for (final (width, opacity) in [(0.11, 0.25), (0.055, 0.6), (0.025, 1.0)]) {
      canvas.drawLine(
        source,
        hit,
        Paint()
          ..strokeWidth = fontSize * width
          // Fades in from nowhere, so it does not start at an edge.
          ..shader = Gradient.linear(source, hit, [
            effect.color.withValues(alpha: 0),
            Color.lerp(
              effect.color,
              _white,
              opacity == 1 ? 0.6 : 0,
            )!.withValues(alpha: opacity),
          ]),
      );
    }
    final flare = fontSize * 0.2;
    canvas.drawCircle(
      hit,
      flare,
      Paint()
        ..shader = Gradient.radial(
          hit,
          flare,
          [_white, effect.color, effect.color.withValues(alpha: 0)],
          [0, 0.4, 1],
        ),
    );
    for (var i = 0; i < _sparks; i++) {
      final flown = (step / 7 + steadyNoise(i, 1)) % 1;
      final spread = steadyNoise(i, 2 + step ~/ 7) - 0.6;
      canvas.drawCircle(
        hit +
            Offset(
                  -flown * steadyNoise(i, 3) * 0.55,
                  spread * flown * 0.7 + flown * flown * 0.35,
                ) *
                fontSize,
        fontSize * 0.028 * (1 - flown),
        Paint()..color = _spark,
      );
    }
  }
}
