import 'package:divine_text_looks/src/look_painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/letter_content.dart';

void main() {
  group('LookContent', () {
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
