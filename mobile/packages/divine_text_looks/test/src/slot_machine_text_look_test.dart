import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/letter_content.dart';

void main() {
  group(SlotMachineTextLook, () {
    const look = DivineTextLooks.slotMachine;
    const effect = TextLayerEffect.custom('divine.slotMachine');

    group('turnedAt', () {
      test('stops the reels one after the other', () {
        final stops = [
          for (var i = 0; i < 5; i++) SlotMachineTextLook.stopsAt(i, 5),
        ];

        expect(stops, [...stops]..sort());
        expect(stops.toSet(), hasLength(5));
        expect(stops.last, lessThan(look.stillFrame));
      });

      test('starts at the right letter and ends at it again', () {
        for (final index in [0, 4]) {
          final turns = SlotMachineTextLook.turnsFor(effect, index, 5);

          expect(turns, greaterThan(1));
          expect(look.turnedAt(effect, 0, index, 5), 0);
          expect(look.turnedAt(effect, look.stillFrame, index, 5), turns);
        }
      });

      test('swings back and forth before it stands still', () {
        final stop = SlotMachineTextLook.stopsAt(0, 5);
        final turns = SlotMachineTextLook.turnsFor(effect, 0, 5);
        final settling = [
          for (var i = 1; i < 9; i++) look.turnedAt(effect, stop + i, 0, 5),
        ];

        expect(settling.any((turned) => turned > turns), isTrue);
        expect(settling.any((turned) => turned < turns), isTrue);
      });
    });

    group('turnsFor', () {
      test('turns the reels faster the stronger it is', () {
        int turns(double intensity) => SlotMachineTextLook.turnsFor(
          TextLayerEffect.custom('divine.slotMachine', intensity: intensity),
          4,
          5,
        );

        expect(turns(1), greaterThan(turns(0)));
      });

      test('never lets letters pass by fast enough to flash', () {
        const strongest = TextLayerEffect.custom(
          'divine.slotMachine',
          intensity: 1,
        );
        for (final count in [1, 2, 7, 40]) {
          for (var i = 0; i < count; i++) {
            final seconds =
                SlotMachineTextLook.stopsAt(i, count) / look.frameRate;

            expect(
              SlotMachineTextLook.turnsFor(strongest, i, count) / seconds,
              lessThanOrEqualTo(2.1),
              reason: '$i of $count',
            );
          }
        }
      });
    });

    group('paintContent', () {
      /// Paints [content] at [frame].
      void paint(LetterContent content, int frame) => look.paintContent(
        effect,
        Canvas(PictureRecorder()),
        content.bounds.size,
        fontSize: 30,
        frame: frame,
        content: content,
      );

      test('shows the right letters before and after the reels turn', () {
        for (final frame in [0, look.stillFrame]) {
          final content = LetterContent('Hey');
          paint(content, frame);

          expect(content.shown, [null, null, null], reason: '$frame');
        }
      });

      test('shows two other letters on a reel that turns', () {
        final content = LetterContent('Hey');
        paint(content, 20);

        expect(content.shown, hasLength(6));
        expect(content.shown.nonNulls.length, greaterThan(3));
      });

      test('puts a text it cannot take apart on one reel', () {
        final content = LetterContent('');
        paint(content, 3);

        expect(content.drawnWhole, 1);
      });
    });
  });
}
