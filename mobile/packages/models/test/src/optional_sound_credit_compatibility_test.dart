// ABOUTME: Optional credits remain readable to old apps and lossless in new
// ABOUTME: readers, without fabricating licence metadata.

import 'package:models/models.dart';
import 'package:test/test.dart';

// Frozen released-reader syntax, deliberately independent of modern constants.
final _oldLine = '${RegExp.escape('♪ ')}[^\\n]*${RegExp.escape('(edited)')}';
final _oldPattern = RegExp('(?:^|\\n\\n)((?:$_oldLine\\n)*$_oldLine)\\s*\$');

AudioEvent _sound() => AudioEvent(
  id: 'a' * 64,
  pubkey: 'b' * 64,
  createdAt: 1,
  title: r'Track, live "take" \ studio ” — “ part',
  creatorName: 'Doe, Jane',
  licenseName: 'Custom ”terms”, personal use — “only”',
);

void main() {
  group('optional credit reader compatibility', () {
    const legacy = '♪ Classic Sound – Example Creator, CC BY 4.0 (edited)';

    test(
      'old readers leave optional credits as readable plain caption text',
      () {
        final line = soundCreditLine(
          _sound(),
          includeOptionalAttribution: true,
        )!;
        expect(line, startsWith('♫ “'));
        expect(_oldPattern.hasMatch('Caption\n\n$line'), isFalse);
        expect(_oldPattern.hasMatch('Caption\n\n$legacy'), isTrue);
        expect(line, contains(r'Track, live "take" \ studio'));
        expect(line, contains('Doe, Jane'));
        expect(line, contains('Custom ””terms””, personal use'));
        expect(line, isNot(contains('Work:')));
        expect(line, isNot(contains('Licence:')));
        expect(line, isNot(contains(r'\"')));
      },
    );

    test(
      'modern readers decode doubled closing quotes and literal separators',
      () {
        final line = soundCreditLine(
          _sound(),
          includeOptionalAttribution: true,
        )!;
        final parsed = soundCreditsFromContent(line).single;
        expect(
          parsed.work,
          r'Track, live "take" \ studio ” — “ part – Doe, Jane',
        );
        expect(parsed.license, 'Custom ”terms”, personal use — “only”');
        expect(
          soundCreditDisplayLine(line),
          r'♪ Track, live "take" \ studio ” — “ part – Doe, Jane, '
          'Custom ”terms”, personal use — “only” (edited)',
        );
      },
    );

    for (final optionalFirst in [false, true]) {
      test(
        'mixed blocks remain visible to old readers and parse in new ones: '
        'optionalFirst=$optionalFirst',
        () {
          final line = soundCreditLine(
            _sound(),
            includeOptionalAttribution: true,
          )!;
          final lines = optionalFirst ? [line, legacy] : [legacy, line];
          final content = withSoundCreditLines('Caption', lines);
          expect(_oldPattern.hasMatch(content), isFalse);
          expect(
            soundCreditsFromContent(content).map((credit) => credit.line),
            lines,
          );
          expect(stripSoundCredit(content), 'Caption');
          final video = VideoEvent(
            id: 'c' * 64,
            pubkey: 'b' * 64,
            createdAt: 1,
            timestamp: DateTime.utc(2026),
            content: content,
          );
          expect(video.soundCredits, hasLength(2));
          expect(video.displayContent, 'Caption');
        },
      );
    }

    test(
      'legacy literal field-like titles keep their legacy interpretation',
      () {
        const line = '♪ Work: "Track" (edited)';
        final parsed = soundCreditsFromContent(line).single;
        expect(parsed.work, 'Work: "Track"');
        expect(parsed.license, isNull);
        expect(soundCreditDisplayLine(line), line);
      },
    );

    test('malformed optional fields never become a comma-derived licence', () {
      const line = '♫ “Track, Jane” — “Unclosed terms (edited)';
      final parsed = soundCreditsFromContent(line).single;
      expect(parsed.work, '“Track, Jane” — “Unclosed terms');
      expect(parsed.license, isNull);
      expect(soundCreditDisplayLine(line), line);
    });
  });
}
