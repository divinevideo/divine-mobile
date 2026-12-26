import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// The text bursts into shards that hang in the air and then fly back
/// together.
class ShatterTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const ShatterTextLook();

  static const int _burstFrame = 10;
  static const int _apartFrame = 20;
  static const int _returnFrame = 30;
  static const int _wholeFrame = 48;

  /// How large a shard is, as a share of the font size.
  static const double _shardShare = 0.5;

  @override
  String get id => 'divine.shatter';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 60;

  /// Just burst, with the text still easy to read.
  @override
  int get stillFrame => _burstFrame + 1;

  /// How far apart the shards are at [frame]: `0` for the whole text, `1` at
  /// most.
  double apartAt(int frame) {
    final step = frame % frameCount;
    if (step <= _burstFrame || step >= _wholeFrame) return 0;
    if (step < _apartFrame) {
      final left = 1 - (step - _burstFrame) / (_apartFrame - _burstFrame);
      return 0.9 * (1 - left * left * left);
    }
    if (step < _returnFrame) {
      return 0.9 + 0.1 * (step - _apartFrame) / (_returnFrame - _apartFrame);
    }
    final back = (step - _returnFrame) / (_wholeFrame - _returnFrame);
    return 0.5 + 0.5 * math.cos(math.pi * back);
  }

  /// How far a shard flies at most, for text at [fontSize].
  static double flight(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.22 + 0.33 * lookStrength(effect));

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    // A shard turns around its middle, which starts within the text.
    final reach = flight(effect, fontSize) + fontSize * _shardShare * 0.7;
    return wholePixels(shadowReach(shadows) + Offset(reach, reach));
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
    final apart = apartAt(frame);
    if (apart <= 0) {
      content
        ..paintShadows(canvas)
        ..paintGlyphs(canvas);
      return;
    }
    final recorder = PictureRecorder();
    final whole = Canvas(recorder);
    content
      ..paintShadows(whole)
      ..paintGlyphs(whole);
    final picture = recorder.endRecording();

    final bounds = content.bounds;
    final reach = flight(effect, fontSize) * apart;
    for (final (index, shard) in _shards(bounds, fontSize).indexed) {
      final middle = (shard[0] + shard[1] + shard[2]) / 3;
      final outwards = Offset(
        2 * (middle.dx - bounds.center.dx) / bounds.width,
        2 * (middle.dy - bounds.center.dy) / bounds.height,
      );
      final astray = Offset(
        2 * steadyNoise(index, 1) - 1,
        2 * steadyNoise(index, 2) - 1,
      );
      final way = (outwards * 0.5 + astray * 0.5) * reach;
      canvas
        ..save()
        ..translate(way.dx, way.dy)
        ..turn(middle, (2 * steadyNoise(index, 3) - 1) * 1.3 * apart)
        ..clipPath(Path()..addPolygon(shard, true))
        ..drawPicture(picture)
        ..restore();
    }
    picture.dispose();
  }

  /// The corners of the shards [bounds] breaks into, which fit together
  /// without a gap.
  static List<List<Offset>> _shards(Rect bounds, double fontSize) {
    final columns = math.max(
      1,
      (bounds.width / (fontSize * _shardShare)).round(),
    );
    final rows = math.max(
      1,
      (bounds.height / (fontSize * _shardShare)).round(),
    );
    final width = bounds.width / columns;
    final height = bounds.height / rows;
    Offset corner(int column, int row) {
      final seed = column * 131 + row;
      double jitter(int salt) => (steadyNoise(seed, salt) - 0.5) * 0.5;
      // The outer corners stand beyond the text, so nothing it draws past
      // its bounds, such as an outline, is lost.
      final dx = column == 0
          ? -0.2
          : column == columns
          ? 0.2
          : jitter(4);
      final dy = row == 0
          ? -0.2
          : row == rows
          ? 0.2
          : jitter(5);
      return bounds.topLeft +
          Offset((column + dx) * width, (row + dy) * height);
    }

    return [
      for (var row = 0; row < rows; row++)
        for (var column = 0; column < columns; column++)
          if (steadyNoise(column * 131 + row, 6) < 0.5) ...[
            [
              corner(column, row),
              corner(column + 1, row),
              corner(column, row + 1),
            ],
            [
              corner(column + 1, row),
              corner(column + 1, row + 1),
              corner(column, row + 1),
            ],
          ] else ...[
            [
              corner(column, row),
              corner(column + 1, row),
              corner(column + 1, row + 1),
            ],
            [
              corner(column, row),
              corner(column + 1, row + 1),
              corner(column, row + 1),
            ],
          ],
    ];
  }
}
