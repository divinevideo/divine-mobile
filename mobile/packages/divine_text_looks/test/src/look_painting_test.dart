import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/letter_content.dart';

void main() {
  group('squareSize', () {
    const area = Rect.fromLTWH(0, 0, 100, 40);

    test('keeps the size that is asked for', () {
      expect(squareSize(area, 4, most: 1000), 4);
    });

    test('grows the squares rather than draw too many', () {
      final size = squareSize(area, 1, most: 1000);

      expect(size, closeTo(2, 0.001));
      expect(area.width / size * (area.height / size), closeTo(1000, 0.1));
    });
  });

  group('LookContent', () {
    group('runsLeft', () {
      test('goes by the first letter with a direction', () {
        for (final text in ['ab', 'a', '你好', '10', 'a של']) {
          expect(LetterContent(text).runsLeft, isFalse, reason: text);
        }
        for (final text in ['של', 'م', '10 نصائح', '!של a']) {
          expect(LetterContent(text).runsLeft, isTrue, reason: text);
        }
      });
    });

    group('writtenBetween', () {
      final content = LetterContent('aaaaaaaaaa\nbbbbb');

      test('covers one line after the other', () {
        final half = content.writtenBetween(null, 0.5, room: 3);

        expect(half.getBounds(), const Rect.fromLTRB(-3, -3, 103, 40));
      });

      test('stops inside the line it has come to', () {
        final path = content.writtenBetween(null, 0.75, room: 3);

        expect(path.contains(const Offset(24, 60)), isTrue);
        expect(path.contains(const Offset(26, 60)), isFalse);
      });

      test('leaves room between the lines once all of it is written', () {
        // Below the longer line, beside the shorter one.
        const between = Offset(80, 42);
        Path until(double to) => content.writtenBetween(null, to, room: 3);

        expect(until(0.99).contains(between), isFalse);
        expect(until(1).contains(between), isTrue);
      });

      test('leaves out what comes before the start', () {
        final path = content.writtenBetween(0.25, 0.5, room: 3);

        expect(path.getBounds(), const Rect.fromLTRB(50, -3, 103, 40));
      });
    });

    group('writingAt', () {
      final content = LetterContent('aaaaaaaaaa\nbbbbb');

      test('follows the lines from left to right', () {
        expect(content.writingAt(0).dx, closeTo(0, 0.1));
        expect(
          content.writingAt(0.25),
          within(distance: 0.1, from: const Offset(50, 20)),
        );
        expect(
          content.writingAt(0.75),
          within(distance: 0.1, from: const Offset(25, 60)),
        );
      });

      test('drops below the middle of the line', () {
        expect(content.writingAt(0.25, drop: 0.25).dy, closeTo(30, 0.1));
      });
    });

    group('wanderAt', () {
      test('goes to the end of a single line and back', () {
        final content = LetterContent('abcdefghij');

        expect(content.wanderAt(0).dx, closeTo(50, 0.1));
        expect(content.wanderAt(0.25, inset: 5).dx, closeTo(95, 0.1));
        expect(content.wanderAt(0.5).dx, closeTo(50, 0.1));
        expect(content.wanderAt(0.75, inset: 5).dx, closeTo(5, 0.1));
      });

      test('passes the middle of every line', () {
        for (final text in ['aa\nbbbb', 'aa\nbbbb\ncccccc']) {
          final content = LetterContent(text);
          final path = [
            for (var i = 0; i < 400; i++) content.wanderAt(i / 400),
          ];

          for (final line in content.lines) {
            expect(
              path.any((point) => (point - line.center).distance < 1),
              isTrue,
              reason: '$line of $text',
            );
          }
        }
      });

      test('never jumps, also not where the loop starts over', () {
        final content = LetterContent('aa\nbbbb\ncccccc');
        Offset at(int step) => content.wanderAt(step % 400 / 400);

        for (var i = 0; i < 400; i++) {
          expect((at(i + 1) - at(i)).distance, lessThan(4), reason: 'step $i');
        }
      });
    });

    group('shownLetters', () {
      test('leaves out spaces', () {
        expect(
          [for (final letter in LetterContent('a b').shownLetters) letter.text],
          ['a', 'b'],
        );
      });
    });
  });
}
