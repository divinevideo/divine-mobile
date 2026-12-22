import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextGradient, TextLayerEffect;

/// A see-through projection: running scanlines, a soft glow and a jolt now
/// and then.
class HologramTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const HologramTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _violet = Color(0xFF7A5CFF);

  /// How far the text jolts sideways, as a share of the font size, at the
  /// frames it does.
  static const Map<int, double> _jolts = {38: 0.07, 39: -0.05, 40: 0.03};

  /// How many frames a scanline takes to reach the place of the next one.
  static const int _scrollFrames = 15;

  @override
  String get id => 'divine.hologram';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) =>
      [
        Shadow(color: effect.color, blurRadius: fontSize * 0.34),
        Shadow(color: effect.color, blurRadius: fontSize * 0.14),
      ];

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => TextGradient(
    colors: [
      Color.lerp(effect.color, _white, 0.9)!,
      Color.lerp(effect.color, _white, 0.45)!,
      effect.color,
      Color.lerp(effect.color, _violet, 0.5)!,
    ],
    angle: math.pi / 2,
  );

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final jolt = _jolts.values.map((share) => share.abs()).reduce(math.max);
    final cast = shadowReach([...shadows, ...shadowsAt(effect, fontSize, 0)]);
    return wholePixels(cast + Offset(fontSize * jolt, 0));
  }

  @override
  bool get paintsText => true;

  @override
  void paint(
    TextLayerEffect effect,
    Canvas canvas,
    Size size, {
    required double fontSize,
    required int frame,
    required void Function(Canvas canvas) paintText,
  }) {
    final k = lookStrength(effect);
    final bounds = (Offset.zero & size).inflate(fontSize);
    final step = frame % frameCount;
    final spacing = math.max<double>(2, fontSize * 0.1);
    canvas.layered(
      bounds,
      Paint()..color = _white.withValues(alpha: 0.92),
      () {
        canvas
          ..shifted(
            Offset(fontSize * (_jolts[step] ?? 0), 0),
            () => paintText(canvas),
          )
          ..cutScanlines(
            bounds,
            spacing: spacing,
            thickness: spacing * 0.36,
            opacity: 0.3 + 0.5 * k,
            offset: spacing * step / _scrollFrames,
          );
      },
    );
  }
}
