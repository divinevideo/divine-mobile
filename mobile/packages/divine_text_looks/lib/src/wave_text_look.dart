import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect;

/// The letters ripple up and down in a wave that runs to the right.
///
/// The text is drawn in narrow vertical strips, each shifted by the wave at
/// its middle, so the strips together bend the line of text.
class WaveTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const WaveTextLook();

  /// How wide a strip is, as a share of the wavelength: narrow enough that
  /// the steps between strips do not show.
  static const double _stripShare = 1 / 24;

  /// How far the outer strips reach past the text, so nothing drawn beyond
  /// it, such as a glow, is cut off.
  static const double _unbounded = 1000000;

  @override
  String get id => 'divine.wave';

  @override
  int get frameRate => 30;

  @override
  int get frameCount => 60;

  /// How far the letters move up and down, for text at [fontSize].
  static double amplitude(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.08 + 0.14 * lookStrength(effect));

  /// How long one wave is, for text at [fontSize]: short enough that even
  /// a short word shows a full wave.
  static double wavelength(double fontSize) => fontSize * 1.6;

  /// How far the letters at [x] move down at [frame]. The wave runs one
  /// wavelength to the right over the loop, so the loop closes without a
  /// jump.
  double offsetAt(
    TextLayerEffect effect,
    double fontSize,
    int frame,
    double x,
  ) {
    final phase = 2 * math.pi * (frame % frameCount) / frameCount;
    return amplitude(effect, fontSize) *
        math.sin(2 * math.pi * x / wavelength(fontSize) - phase);
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    // The text's own shadows move with the letters.
    var cast = 0.0;
    for (final shadow in shadows) {
      // A gaussian blur fades out within three sigma.
      final blur = shadow.blurRadius > 0
          ? Shadow.convertRadiusToSigma(shadow.blurRadius) * 3
          : 0.0;
      cast = math.max(cast, shadow.offset.dy.abs() + blur);
    }
    return Offset(0, (cast + amplitude(effect, fontSize)).ceilToDouble());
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
    final recorder = PictureRecorder();
    paintText(Canvas(recorder));
    final picture = recorder.endRecording();

    final stripWidth = math.max(1, wavelength(fontSize) * _stripShare);
    final count = math.max(1, (size.width / stripWidth).ceil());
    for (var i = 0; i < count; i++) {
      final left = i * stripWidth;
      final middle = math.min(left + stripWidth / 2, size.width);
      final clip = Rect.fromLTRB(
        i == 0 ? -_unbounded : left.toDouble(),
        -_unbounded,
        i == count - 1 ? _unbounded : left + stripWidth.toDouble(),
        _unbounded,
      );
      canvas
        ..save()
        // Without anti-aliasing, neighbouring strips meet without a seam.
        ..clipRect(clip, doAntiAlias: false)
        ..translate(0, offsetAt(effect, fontSize, frame, middle))
        ..drawPicture(picture)
        ..restore();
    }
    picture.dispose();
  }
}
