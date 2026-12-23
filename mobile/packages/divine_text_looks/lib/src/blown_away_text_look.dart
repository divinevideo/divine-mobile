import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// The text crumbles into sand that the wind carries off, and then gathers
/// again.
class BlownAwayTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const BlownAwayTextLook();

  static const int _startFrame = 8;
  static const int _goneFrame = 30;
  static const int _returnFrame = 33;
  static const int _wholeFrame = 54;

  /// How large a grain is, as a share of the font size, and how many the text
  /// itself has at most.
  static const double _grainShare = 0.036;
  static const int _mostGrains = 9000;

  /// How much later the last grain lets go than the first, as a share of the
  /// loop's way out, on top of the time the wind takes to reach it.
  static const double _spread = 0.12;

  /// How long a grain flies, as a share of the way out.
  static const double _flight = 0.42;

  @override
  String get id => 'divine.blownAway';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// The end of the text in the air, the rest still easy to read.
  @override
  int get stillFrame => _startFrame + 8;

  /// How far the wind has come at [frame]: `0` for the whole text, `1` once
  /// all of it is gone.
  double goneAt(int frame) {
    final step = frame % frameCount;
    if (step <= _startFrame || step >= _wholeFrame) return 0;
    if (step < _goneFrame) {
      return (step - _startFrame) / (_goneFrame - _startFrame);
    }
    if (step <= _returnFrame) return 1;
    return (_wholeFrame - step) / (_wholeFrame - _returnFrame);
  }

  /// How far the grain [index] has flown once the wind has come as far as
  /// [gone], from `0` where it still sticks to `1` where it has vanished.
  ///
  /// [place] is where it sits in the text, from `0` at its left end to `1` at
  /// its right one, which the wind takes first.
  double flownAt(double gone, double place, int index) {
    final leaves =
        (1 - place) * (1 - _flight - _spread) + _spread * steadyNoise(index, 1);
    return ((gone - leaves) / _flight).clamp(0.0, 1.0);
  }

  /// How far the wind carries a grain, for text at [fontSize].
  static double drift(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.5 + 0.9 * lookStrength(effect));

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final way = drift(effect, fontSize);
    return wholePixels(shadowReach(shadows) + Offset(way, way * 0.4));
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
    content.paintBackground(canvas);
    void whole(Canvas canvas) => content
      ..paintShadows(canvas)
      ..paintGlyphs(canvas);
    final gone = goneAt(frame);
    if (gone <= 0) {
      whole(canvas);
      return;
    }
    final bounds = content.bounds;
    // Room for the shadow of the text, which crumbles with it.
    final area = bounds.inflate(fontSize);
    // Measured without that room, which would make the grains coarser.
    final grain = squareSize(
      bounds.inflate(fontSize * 0.2),
      fontSize * _grainShare,
      most: _mostGrains,
    );
    final columns = (area.width / grain).ceil();
    double place(int column) => bounds.width > 0
        ? ((area.left + column * grain - bounds.left) / bounds.width).clamp(
            0.0,
            1.0,
          )
        : 1.0;
    // The columns no grain has left yet are drawn whole, as sharp as ever.
    final firm =
        [
          for (var column = 0; column < columns; column++)
            if (gone > (1 - place(column)) * (1 - _flight - _spread)) column,
        ].firstOrNull ??
        columns;
    final way = drift(effect, fontSize);
    canvas
      ..clipped(
        Path()..addRect(
          Rect.fromLTRB(
            area.left - fontSize,
            area.top - fontSize,
            area.left + firm * grain,
            area.bottom + fontSize,
          ),
        ),
        () => whole(canvas),
      )
      ..inSquares(
        area,
        grain,
        draw: whole,
        place: (column, row) {
          if (column < firm) return null;
          final index = row * columns + column;
          final flown = flownAt(gone, place(column), index);
          if (flown >= 1) return null;
          // Picked up slowly, then faster and faster.
          final along = flown * flown * (0.55 + 0.45 * steadyNoise(index, 2));
          final lift =
              flown * (0.9 * steadyNoise(index, 3) - 0.25) +
              0.12 * flown * math.sin(9 * flown + index);
          return (
            move: Offset(along, -lift * 0.4) * way,
            opacity: 1 - flown * flown,
          );
        },
      );
  }
}
