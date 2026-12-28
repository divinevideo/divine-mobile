import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

/// What every look that is more than a color or a shadow has to keep to.
void main() {
  const looks = <CustomTextLayerEffect>[
    DivineTextLooks.flicker,
    DivineTextLooks.eclipse,
    DivineTextLooks.hologram,
    DivineTextLooks.fire,
    DivineTextLooks.gold,
    DivineTextLooks.fillUp,
    DivineTextLooks.drip,
    DivineTextLooks.pixel,
    DivineTextLooks.comic,
    DivineTextLooks.vhs,
    DivineTextLooks.jelly,
    DivineTextLooks.underwater,
    DivineTextLooks.zoomTrail,
    DivineTextLooks.snowedIn,
    DivineTextLooks.dancing,
    DivineTextLooks.glass,
    DivineTextLooks.marker,
    DivineTextLooks.scramble,
    DivineTextLooks.lava,
    DivineTextLooks.codeRain,
    DivineTextLooks.laser,
    DivineTextLooks.spotlight,
    DivineTextLooks.splitFlap,
    DivineTextLooks.earthquake,
    DivineTextLooks.shatter,
    DivineTextLooks.coinFlip,
    DivineTextLooks.domino,
    DivineTextLooks.onStrings,
    DivineTextLooks.ransomNote,
    DivineTextLooks.magnifier,
    DivineTextLooks.leopard,
    DivineTextLooks.discoBall,
    DivineTextLooks.bricks,
    DivineTextLooks.watercolor,
    DivineTextLooks.sprayPaint,
    DivineTextLooks.synthwave,
    DivineTextLooks.tumble,
    DivineTextLooks.blownAway,
    DivineTextLooks.googlyEyes,
    DivineTextLooks.littleLegs,
    DivineTextLooks.redacted,
    DivineTextLooks.clouds,
    DivineTextLooks.wordTiles,
    DivineTextLooks.sparkler,
    DivineTextLooks.contourLines,
    DivineTextLooks.slotMachine,
    DivineTextLooks.popcorn,
    DivineTextLooks.whirlwind,
    DivineTextLooks.parachutes,
  ];

  /// The looks whose color the user picks, the ones that only add a shadow or
  /// an outline included. The square letters of the test font hide the legs of
  /// [DivineTextLooks.littleLegs] and the puffs of [DivineTextLooks.popcorn],
  /// so their own tests check their color.
  const colored = <CustomTextLayerEffect>[
    DivineTextLooks.hollow,
    DivineTextLooks.echo,
    DivineTextLooks.breathe,
    DivineTextLooks.flicker,
    DivineTextLooks.eclipse,
    DivineTextLooks.hologram,
    DivineTextLooks.fillUp,
    DivineTextLooks.drip,
    DivineTextLooks.comic,
    DivineTextLooks.jelly,
    DivineTextLooks.underwater,
    DivineTextLooks.zoomTrail,
    DivineTextLooks.snowedIn,
    DivineTextLooks.marker,
    DivineTextLooks.scramble,
    DivineTextLooks.codeRain,
    DivineTextLooks.laser,
    DivineTextLooks.spotlight,
    DivineTextLooks.splitFlap,
    DivineTextLooks.coinFlip,
    DivineTextLooks.onStrings,
    DivineTextLooks.magnifier,
    DivineTextLooks.leopard,
    DivineTextLooks.discoBall,
    DivineTextLooks.sprayPaint,
    DivineTextLooks.redacted,
    DivineTextLooks.clouds,
    DivineTextLooks.wordTiles,
    DivineTextLooks.sparkler,
    DivineTextLooks.contourLines,
    DivineTextLooks.slotMachine,
    DivineTextLooks.whirlwind,
    DivineTextLooks.parachutes,
  ];

  group('color', () {
    for (final look in colored) {
      testWidgets('shows in ${look.id} on light and on dark text', (
        tester,
      ) async {
        for (final textColor in const [Color(0xFFFFFFFF), Color(0xFF000000)]) {
          final red = await renderLook(
            tester,
            look,
            textColor: textColor,
            color: const Color(0xFFFF0000),
            intensity: 0.5,
          );
          final blue = await renderLook(
            tester,
            look,
            textColor: textColor,
            color: const Color(0xFF0000FF),
            intensity: 0.5,
          );

          expect(
            red.differenceTo(blue),
            greaterThan(300),
            reason: '$textColor',
          );
        }
      });
    }
  });

  for (final look in looks) {
    group(look.id, () {
      /// A few frames spread over the loop, or the only one.
      final frames = {
        for (var i = 0; i < 5; i++) look.frameCount * i ~/ 5,
        look.stillFrame,
      };

      testWidgets('stays within the room it reserves', (tester) async {
        for (final intensity in [0.0, 1.0]) {
          for (final curvature in [0.0, 0.5]) {
            for (final frame in frames) {
              final rendered = await renderLook(
                tester,
                look,
                intensity: intensity,
                curvature: curvature,
                frame: frame,
              );

              final drawn = rendered.drawn;
              final reason =
                  'frame $frame at $intensity, bent by $curvature: '
                  '$drawn in ${rendered.reserved}';
              expect(drawn.isEmpty, isFalse, reason: reason);
              expect(
                rendered.reserved.inflate(1).expandToInclude(drawn),
                rendered.reserved.inflate(1),
                reason: reason,
              );
            }
          }
        }
      });

      testWidgets('moves only if it says so, and closes its loop', (
        tester,
      ) async {
        final loop = [
          for (var frame = 0; frame < look.frameCount; frame++)
            await renderLook(tester, look, frame: frame),
        ];

        final moves = loop.any((frame) => frame.differenceTo(loop.first) > 20);
        expect(moves, look.frameCount > 1);
        if (moves) {
          expectClosedLoop(
            look.frameCount,
            (from, to) => loop[to].differenceTo(loop[from]),
          );
        }
      });

      testWidgets('keeps the background of the text', (tester) async {
        final plain = await renderLook(tester, look);
        final filled = await renderLook(
          tester,
          look,
          background: const Color(0xFF0000FF),
        );

        expect(filled.differenceTo(plain), greaterThan(100));
      });

      testWidgets('keeps the shadow of the text', (tester) async {
        Future<RenderedLook> shadow(Color color) => renderLook(
          tester,
          look,
          shadows: [Shadow(color: color, offset: const Offset(0, 12))],
        );

        final red = await shadow(const Color(0xFFFF0000));
        final blue = await shadow(const Color(0xFF0000FF));

        expect(red.differenceTo(blue), greaterThan(100));
      });
    });
  }
}
