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

/// Letters under water: they sway from side to side while bubbles rise past
/// them.
///
/// The text is drawn in flat strips. Each is sheared to follow the wave from
/// its top edge to its bottom, so neighbouring strips meet without steps.
class UnderwaterTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const UnderwaterTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  /// How many strips one wave is drawn in.
  static const int _stripsPerWave = 20;

  @override
  String get id => 'divine.underwater';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// How far the letters sway to each side, for text at [fontSize].
  static double amplitude(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.03 + 0.06 * lookStrength(effect));

  /// How high one wave is, for text at [fontSize].
  static double wavelength(double fontSize) => fontSize * 0.85;

  /// How far the letters at height [y] sway to the right at [frame]. Two
  /// waves run up over the loop, so it closes without a jump.
  double offsetAt(
    TextLayerEffect effect,
    double fontSize,
    int frame,
    double y,
  ) =>
      amplitude(effect, fontSize) *
      math.sin(
        2 *
            math.pi *
            (y / wavelength(fontSize) + 2 * loopProgress(frame, frameCount)),
      );

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => TextGradient(
    colors: [
      Color.lerp(effect.color, _white, 0.8)!,
      effect.color,
      Color.lerp(effect.color, _black, 0.35)!,
    ],
    angle: math.pi / 2,
  );

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    shadowReach(shadows) + Offset(amplitude(effect, fontSize), fontSize * 0.12),
  );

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
    final recorder = PictureRecorder();
    final still = Canvas(recorder);
    content
      ..paintShadows(still)
      ..paintGlyphs(still);
    final picture = recorder.endRecording();

    final area = (Offset.zero & size)
        .expandToInclude(content.bounds)
        .inflate(
          fontSize,
        );
    final height = math.max<double>(1, wavelength(fontSize) / _stripsPerWave);
    for (var top = area.top; top < area.bottom; top += height) {
      final atTop = offsetAt(effect, fontSize, frame, top);
      final slope =
          (offsetAt(effect, fontSize, frame, top + height) - atTop) / height;
      canvas
        ..save()
        // Without anti-aliasing, neighbouring strips meet without a seam.
        ..clipRect(
          Rect.fromLTRB(area.left, top, area.right, top + height),
          doAntiAlias: false,
        )
        ..translate(atTop - slope * top, 0)
        ..skew(slope, 0)
        ..drawPicture(picture)
        ..restore();
    }
    picture.dispose();
    _paintBubbles(canvas, content.bounds, fontSize, frame);
  }

  void _paintBubbles(Canvas canvas, Rect bounds, double fontSize, int frame) {
    final time = loopProgress(frame, frameCount);
    final count = (bounds.width / fontSize * 1.6).ceil().clamp(3, 40);
    for (var i = 0; i < count; i++) {
      final risen = (time + steadyNoise(i, 1)) % 1;
      final radius = fontSize * (0.022 + 0.045 * steadyNoise(i, 2));
      final sway = math.sin(2 * math.pi * (3 * time + steadyNoise(i, 3)));
      final center = Offset(
        bounds.left +
            bounds.width * (i + steadyNoise(i, 4)) / count +
            sway * fontSize * 0.03,
        bounds.bottom - bounds.height * risen,
      );
      // Fades in at the bottom and bursts at the top.
      final opacity = math.min<double>(1, math.min(risen, 1 - risen) * 7);
      canvas
        ..drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max<double>(0.6, fontSize * 0.014)
            ..color = _white.withValues(alpha: 0.85 * opacity),
        )
        ..drawCircle(
          center - Offset(radius * 0.35, radius * 0.35),
          radius * 0.24,
          Paint()..color = _white.withValues(alpha: 0.9 * opacity),
        );
    }
  }
}
