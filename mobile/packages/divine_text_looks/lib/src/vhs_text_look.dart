import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// A worn video tape: colors that run apart, scanlines and a torn band that
/// wanders down the picture.
class VhsTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const VhsTextLook();

  /// The channels of the picture, each with where it slips to, as a share of
  /// the color split.
  static const List<(ColorFilter, double)> _channels = [
    (
      ColorFilter.matrix([
        1, 0, 0, 0, 0, //
        0, 0, 0, 0, 0, //
        0, 0, 0, 0, 0, //
        0, 0, 0, 1, 0, //
      ]),
      -1,
    ),
    (
      ColorFilter.matrix([
        0, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 0, 0, 0, //
        0, 0, 0, 1, 0, //
      ]),
      0,
    ),
    (
      ColorFilter.matrix([
        0, 0, 0, 0, 0, //
        0, 0, 0, 0, 0, //
        0, 0, 1, 0, 0, //
        0, 0, 0, 1, 0, //
      ]),
      1.2,
    ),
  ];

  /// How many strips the torn band is made of.
  static const int _tears = 7;

  @override
  String get id => 'divine.vhs';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 45;

  /// The torn band in the lower half of the text.
  @override
  int get stillFrame => 27;

  /// How far the red and the blue picture slip, for text at [fontSize].
  static double split(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.025 + 0.05 * lookStrength(effect));

  /// How far a strip of the torn band is shifted at most, for text at
  /// [fontSize].
  static double tear(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.08 + 0.2 * lookStrength(effect));

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    Offset(split(effect, fontSize) * 1.2 + tear(effect, fontSize), 0),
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
    content
      ..paintBackground(canvas)
      ..paintShadows(canvas);

    final step = frame % frameCount;
    final slip = split(effect, fontSize);
    final area = content.bounds.inflate(
      fontSize * 0.3 + reachFor(effect, fontSize).dx,
    );
    final recorder = PictureRecorder();
    final tape = Canvas(recorder);
    for (final (channel, share) in _channels) {
      tape.layered(
        area,
        Paint()
          ..colorFilter = channel
          // Where the channels meet they add up to the text's own color.
          ..blendMode = BlendMode.plus,
        () => tape.shifted(
          Offset(slip * share, 0),
          () => content.paintGlyphs(tape),
        ),
      );
    }
    final picture = recorder.endRecording();

    final bandHeight = fontSize * 0.34;
    final travel = area.height + bandHeight;
    final bandTop =
        area.top - bandHeight + travel * loopProgress(step, frameCount);
    final band = Rect.fromLTWH(area.left, bandTop, area.width, bandHeight);
    canvas.layered(area, Paint(), () {
      final whole = [
        Rect.fromLTRB(area.left, area.top, area.right, band.top),
        Rect.fromLTRB(area.left, band.bottom, area.right, area.bottom),
      ];
      for (final part in whole) {
        if (part.height <= 0) continue;
        _drawPart(canvas, picture, part, 0);
      }
      final height = bandHeight / _tears;
      for (var i = 0; i < _tears; i++) {
        final share = 2 * steadyNoise(step, i) - 1;
        // Torn furthest in the middle of the band.
        final depth = math.sin(math.pi * (i + 0.5) / _tears);
        _drawPart(
          canvas,
          picture,
          Rect.fromLTWH(area.left, bandTop + i * height, area.width, height),
          tear(effect, fontSize) * share * depth,
        );
      }
      final spacing = math.max<double>(2, fontSize * 0.075);
      canvas.cutScanlines(
        area,
        spacing: spacing,
        thickness: spacing * 0.36,
        opacity: 0.4,
      );
    });
    picture.dispose();
  }

  /// Draws what [picture] shows in [part], shifted sideways by [shift].
  static void _drawPart(
    Canvas canvas,
    Picture picture,
    Rect part,
    double shift,
  ) {
    canvas
      ..save()
      // Without anti-aliasing, neighbouring parts meet without a seam.
      ..clipRect(part, doAntiAlias: false)
      ..translate(shift, 0)
      ..drawPicture(picture)
      ..restore();
  }
}
