import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextGradient,
        TextLayerEffect,
        TextLayerEffectContent;

/// Letters of dark rock with glowing cracks that swell and cool.
class LavaTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const LavaTextLook();

  /// The crust from top to bottom.
  static const List<Color> _rock = [Color(0xFF75331F), Color(0xFF2C100A)];
  static const Color _rim = Color(0xFFFF7A2E);
  static const Color _magma = Color(0xFFFF4300);
  static const Color _core = Color(0xFFFFE07A);

  /// How large a plate of the crust is, as a share of the font size.
  static const double _plateShare = 0.32;

  /// The share of the cracks that have closed.
  static const double _closed = 0.18;

  /// How many groups of cracks glow each at a time of their own.
  static const int _groups = 6;

  @override
  String get id => 'divine.lava';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 45;

  /// How brightly the cracks of [group] glow at [frame], from `0` to `1`.
  double glowAt(int group, int frame) =>
      0.5 +
      0.5 *
          math.sin(
            2 * math.pi * (loopProgress(frame, frameCount) + group / _groups),
          );

  /// How wide a crack is, for text at [fontSize].
  static double crackWidth(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.022 + 0.036 * lookStrength(effect));

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => const TextGradient(colors: _rock, angle: math.pi / 2);

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => width > 0
      ? (width: width, color: color)
      : (width: fontSize * 0.022, color: _rim);

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) {
    final k = lookStrength(effect);
    // Only the brightness changes, so every frame has the same size.
    final color = _magma.withValues(alpha: 0.6 + 0.4 * glowAt(0, frame));
    return [
      Shadow(color: color, blurRadius: fontSize * (0.08 + 0.08 * k)),
      Shadow(color: color, blurRadius: fontSize * (0.18 + 0.3 * k)),
    ];
  }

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
    content
      ..paintBackground(canvas)
      ..paintShadows(canvas);

    final area = content.bounds.inflate(fontSize * 0.3);
    final width = crackWidth(effect, fontSize);
    Paint crack(Color color, double width) => Paint()
      // On the letters only.
      ..blendMode = BlendMode.srcATop
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width
      ..color = color;

    canvas.layered(area, Paint(), () {
      content.paintGlyphs(canvas);
      for (final (group, path) in _cracks(area, fontSize).indexed) {
        final glow = glowAt(group, frame);
        canvas
          ..drawPath(
            path,
            crack(_magma.withValues(alpha: 0.55 + 0.45 * glow), width * 1.9),
          )
          ..drawPath(
            path,
            crack(
              Color.lerp(_rim, _core, glow)!.withValues(
                alpha: 0.5 + 0.5 * glow,
              ),
              width * 0.8,
            ),
          );
      }
    });
  }

  /// The edges between the plates of the crust in [area], by the group they
  /// glow with.
  static List<Path> _cracks(Rect area, double fontSize) {
    final plate = fontSize * _plateShare;
    final columns = (area.width / plate).ceil() + 1;
    final rows = (area.height / plate).ceil() + 1;
    double jitter(int column, int row, int salt) =>
        (steadyNoise(column * 131 + row, salt) - 0.5) * plate;
    // Every other row stands half a plate aside, like bricks.
    Offset corner(int column, int row) =>
        area.topLeft +
        Offset(
          column * plate +
              (row.isOdd ? plate / 2 : 0) +
              jitter(column, row, 1) * 0.8,
          row * plate + jitter(column, row, 2) * 0.8,
        );

    final groups = [for (var i = 0; i < _groups; i++) Path()];
    void crack(int column, int row, Offset to, int salt) {
      final seed = column * 131 + row;
      if (steadyNoise(seed, salt) < _closed) return;
      final from = corner(column, row);
      final middle =
          (from + to) / 2 +
          Offset(jitter(column, row, salt + 1), jitter(column, row, salt + 2)) *
              0.45;
      groups[(steadyNoise(seed, salt + 3) * _groups).floor()]
        ..moveTo(from.dx, from.dy)
        ..lineTo(middle.dx, middle.dy)
        ..lineTo(to.dx, to.dy);
    }

    for (var row = 0; row < rows; row++) {
      for (var column = -1; column < columns; column++) {
        crack(column, row, corner(column + 1, row), 10);
        crack(column, row, corner(column, row + 1), 20);
      }
    }
    return groups;
  }
}
