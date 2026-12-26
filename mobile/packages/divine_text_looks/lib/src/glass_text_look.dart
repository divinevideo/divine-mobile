import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextLayerEffect,
        TextLayerEffectContent,
        TextLayerGlass;

/// Letters cut from clear glass with a hint of the text's color: the video
/// bends around their edges, light catches those edges and the letters cast a
/// soft shadow.
///
/// The bend is [glassFor], drawn beneath the text by the editor and by the
/// export; everything else is drawn here.
class GlassTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const GlassTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  @override
  String get id => 'divine.glass';

  /// The edges show what lies beyond them, as the rim of thick glass does.
  @override
  TextLayerGlass glassFor(TextLayerEffect effect, double fontSize) =>
      TextLayerGlass(
        refraction: -fontSize * (0.09 + 0.13 * lookStrength(effect)),
        bevel: fontSize * 0.042,
        blur: fontSize * 0.008,
        dispersion: 0.08,
      );

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) =>
      [
        Shadow(
          color: _black.withValues(alpha: 0.55),
          offset: Offset(0, fontSize * 0.035),
          blurRadius: fontSize * 0.1,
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
    final k = lookStrength(effect);
    final area = content.bounds.inflate(fontSize * 0.8);
    void glyphs() => content.paintGlyphs(canvas);

    content.paintBackground(canvas);
    canvas
      // The shadow would darken the glass from behind.
      ..except(area, draw: () => content.paintShadows(canvas), shape: glyphs)
      // The tint of the glass, which leaves the video clear beneath it.
      ..layered(
        area,
        Paint()..color = _white.withValues(alpha: 0.24 - 0.08 * k),
        glyphs,
      );

    // The upper left edges catch the light, the lower right ones a little of
    // it from the inside.
    final softness = fontSize * 0.008;
    canvas.masked(
      area,
      draw: () {
        _paintEdge(canvas, area, glyphs, (
          inward: Offset(fontSize * 0.024, fontSize * 0.03),
          softness: softness,
          opacity: 1,
        ));
        _paintEdge(canvas, area, glyphs, (
          inward: Offset(-fontSize * 0.016, -fontSize * 0.02),
          softness: softness,
          opacity: 0.6,
        ));
      },
      mask: glyphs,
    );
  }

  /// Lights the edges of [glyphs] that a copy of them moved by
  /// [light]'s `inward` leaves free.
  static void _paintEdge(
    Canvas canvas,
    Rect area,
    void Function() glyphs,
    ({Offset inward, double softness, double opacity}) light,
  ) {
    canvas.layered(
      area,
      Paint()
        ..colorFilter = ColorFilter.mode(
          _white.withValues(alpha: light.opacity),
          BlendMode.srcIn,
        )
        ..imageFilter = ImageFilter.blur(
          sigmaX: light.softness,
          sigmaY: light.softness,
          tileMode: TileMode.decal,
        ),
      () => canvas.except(
        area,
        draw: glyphs,
        shape: () => canvas.shifted(light.inward, glyphs),
      ),
    );
  }
}
