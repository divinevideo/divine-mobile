import 'dart:typed_data';
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Columns of code falling through dark letters, as on an old terminal.
///
/// The signs are drawn from dots rather than set in a font, so they look the
/// same on every device.
class CodeRainTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const CodeRainTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  /// The signs, each five rows of three dots from the top, the leftmost dot
  /// the highest bit.
  static const List<List<int>> _signs = [
    [7, 5, 5, 5, 7],
    [2, 6, 2, 2, 7],
    [7, 1, 7, 4, 7],
    [7, 1, 2, 2, 2],
    [5, 5, 7, 1, 1],
    [7, 0, 7, 2, 4],
    [4, 4, 6, 5, 4],
    [2, 5, 5, 5, 5],
    [5, 5, 5, 1, 2],
    [2, 7, 3, 2, 2],
    [2, 7, 2, 7, 2],
    [5, 5, 1, 1, 6],
    [7, 1, 7, 1, 7],
    [7, 1, 3, 4, 7],
  ];

  /// How far apart the dots of a sign lie, as a share of the font size.
  static const double _dotShare = 0.034;

  /// The room of a sign in dots, with the gap to its neighbours.
  static const int _signWidth = 4;
  static const int _signHeight = 6;

  /// How many rows lie between two drops in a column.
  static const int _period = 11;

  /// How many shades the trail of a drop fades through.
  static const int _shades = 6;

  /// How many frames a sign stands before another one takes its place.
  static const int _signFrames = 5;

  @override
  String get id => 'divine.codeRain';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 45;

  /// How brightly the sign in [column] and [row] shows at [frame]: `1` for
  /// the tip of a drop, then less along its trail, and `0` past it.
  double brightnessAt(
    TextLayerEffect effect,
    int column,
    int row,
    int frame,
  ) {
    // A whole number of drops pass over the loop, so it closes.
    final drops = steadyNoise(column, 3) < 0.6 ? 1 : 2;
    final tip =
        (loopProgress(frame, frameCount) * drops + steadyNoise(column, 4)) *
        _period;
    final behind = (tip - row) % _period;
    final trail = _period * (0.6 + 0.6 * lookStrength(effect));
    return behind < 1 ? 1 : (1 - behind / trail).clamp(0.0, 0.92);
  }

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => width > 0
      ? (width: width, color: color)
      : (width: fontSize * 0.02, color: effect.color);

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) =>
      [
        Shadow(
          color: effect.color.withValues(alpha: effect.color.a * 0.8),
          blurRadius: fontSize * (0.1 + 0.2 * lookStrength(effect)),
        ),
      ];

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
    final area = content.bounds.inflate(fontSize * 0.3);
    content
      ..paintBackground(canvas)
      ..paintShadows(canvas);
    canvas.layered(area, Paint(), () {
      content.paintGlyphs(canvas);
      canvas.layered(
        area,
        Paint()
          ..blendMode = BlendMode.srcATop
          ..colorFilter = ColorFilter.mode(
            Color.lerp(_black, effect.color, 0.16)!,
            BlendMode.srcIn,
          ),
        () => content.paintFill(canvas),
      );
      _paintSigns(effect, canvas, content.bounds, fontSize, frame);
    });
  }

  void _paintSigns(
    TextLayerEffect effect,
    Canvas canvas,
    Rect bounds,
    double fontSize,
    int frame,
  ) {
    final dot = fontSize * _dotShare;
    final columns = (bounds.width / (dot * _signWidth)).ceil();
    final rows = (bounds.height / (dot * _signHeight)).ceil();
    final shades = [for (var i = 0; i <= _shades; i++) <double>[]];
    for (var column = 0; column < columns; column++) {
      for (var row = 0; row < rows; row++) {
        final brightness = brightnessAt(effect, column, row, frame);
        if (brightness <= 0) continue;
        final sign = _signAt(column, row, frame);
        final points = shades[(brightness * _shades).ceil()];
        final left = bounds.left + (column * _signWidth + 0.5) * dot;
        final top = bounds.top + (row * _signHeight + 0.5) * dot;
        for (var y = 0; y < sign.length; y++) {
          for (var x = 0; x < 3; x++) {
            if (sign[y] & (4 >> x) == 0) continue;
            points
              ..add(left + x * dot)
              ..add(top + y * dot);
          }
        }
      }
    }
    for (final (shade, points) in shades.indexed) {
      if (points.isEmpty) continue;
      final isTip = shade == _shades;
      canvas.drawRawPoints(
        PointMode.points,
        Float32List.fromList(points),
        Paint()
          // On the letters only.
          ..blendMode = BlendMode.srcATop
          ..strokeCap = StrokeCap.square
          ..strokeWidth = dot * 0.84
          ..color = isTip
              ? Color.lerp(effect.color, _white, 0.75)!
              : effect.color.withValues(
                  alpha: effect.color.a * (0.15 + 0.85 * shade / _shades),
                ),
      );
    }
  }

  /// The sign in [column] and [row] at [frame]. Each changes at a time of its
  /// own.
  List<int> _signAt(int column, int row, int frame) {
    final seed = column * 131 + row;
    final turn =
        (frame % frameCount + (steadyNoise(seed) * _signFrames).floor()) %
        frameCount ~/
        _signFrames;
    return _signs[(steadyNoise(seed * 17 + turn, 5) * _signs.length).floor()];
  }
}
