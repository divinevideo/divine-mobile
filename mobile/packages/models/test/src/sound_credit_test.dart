// ABOUTME: Pins the sound credit line a video's content carries to its parser,
// ABOUTME: so the publisher, the display and the edit flow cannot drift.

import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';

const _ccBy = 'https://creativecommons.org/licenses/by/4.0/';

AudioEvent _sound({
  String? title = 'Monkeys Spinning Monkeys',
  String? creatorName = 'Kevin MacLeod (incompetech.com)',
  String? licenseName = 'CC BY 4.0',
  String? licenseUrl = _ccBy,
}) => AudioEvent(
  id: 'a' * 64,
  pubkey: 'b' * 64,
  createdAt: 1,
  title: title,
  creatorName: creatorName,
  licenseName: licenseName,
  licenseUrl: licenseUrl,
);

VideoEvent _video(String content) => VideoEvent(
  id: 'c' * 64,
  pubkey: 'd' * 64,
  createdAt: 1,
  content: content,
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000, isUtc: true),
);

void main() {
  const line =
      '♪ Monkeys Spinning Monkeys – Kevin MacLeod (incompetech.com), '
      'CC BY 4.0 $_ccBy (edited)';

  group('soundCreditLine', () {
    test('credits title, creator and licence, and says it was edited', () {
      expect(soundCreditLine(_sound()), equals(line));
    });

    test('is null for a licence that asks no credit', () {
      expect(
        soundCreditLine(
          _sound(
            licenseName: 'CC0 1.0',
            licenseUrl: 'https://creativecommons.org/publicdomain/zero/1.0/',
          ),
        ),
        isNull,
      );
    });

    test(
      'can credit a known creator without inventing missing licence data',
      () {
        final creatorOnly = _sound(
          title: null,
          creatorName: 'Known Creator',
          licenseName: null,
          licenseUrl: null,
        );
        expect(soundCreditLine(creatorOnly), isNull);
        expect(
          soundCreditLine(creatorOnly, includeOptionalAttribution: true),
          '♫ “Known Creator” (edited)',
        );
      },
    );

    test(
      'optional attribution uses the same link and whitespace sanitization',
      () {
        final sound = _sound(
          title: 'Known\nSound https://untrusted.example/title',
          creatorName: 'Known Creator https://untrusted.example/creator',
          licenseName: 'Free\nlicense https://untrusted.example/license',
        );
        expect(
          soundCreditLine(sound, includeOptionalAttribution: true),
          '♫ “Known Sound – Known Creator” — '
          '“Free license $_ccBy” (edited)',
        );
        expect(
          soundCreditLine(
            _sound(
              title: null,
              creatorName: null,
              licenseName: null,
              licenseUrl: null,
            ),
            includeOptionalAttribution: true,
          ),
          isNull,
        );
      },
    );

    test('credits a shipped sound by its source, linking where it lives', () {
      final shipped = AudioEvent.fromBundledSound(
        VineSound(
          id: 'freesound_yay',
          title: 'YAY!',
          assetPath: 'assets/sounds/yay.mp3',
          duration: const Duration(seconds: 4),
          artist: 'IFartInUrGeneralDirection',
          license: 'CC BY 4.0',
          licenseUrl: _ccBy,
          sourceUrl: 'https://freesound.org/people/x/sounds/61691/',
        ),
      );

      expect(
        soundCreditLine(shipped),
        equals(
          '♪ YAY! – IFartInUrGeneralDirection via Freesound '
          'https://freesound.org/people/x/sounds/61691/, '
          'CC BY 4.0 $_ccBy (edited)',
        ),
      );
    });

    test("links a provider sound's page", () {
      final provided = _sound(creatorName: null).copyWith(
        externalSource: AudioExternalSource(
          provider: 'freesound',
          providerSoundId: '1',
          providerName: 'Freesound',
          creatorName: 'YellowTree',
          sourceUrl: 'https://freesound.org/s/1/',
          license: AudioLicenseMetadata(
            type: 'cc-by',
            name: 'CC BY 4.0',
            url: _ccBy,
            allowsCommercialUse: true,
            allowsDerivatives: true,
            requiresAttribution: true,
          ),
        ),
      );

      expect(
        soundCreditLine(provided),
        equals(
          '♪ Monkeys Spinning Monkeys – YellowTree https://freesound.org/s/1/, '
          'CC BY 4.0 $_ccBy (edited)',
        ),
      );
    });

    // A published sound's own `source` is written by whoever published it,
    // and the poster never sees the line before it is signed into their post.
    test("does not link a published sound's source or a non-HTTPS page", () {
      expect(
        soundCreditLine(
          AudioEvent(
            id: 'a' * 64,
            pubkey: 'b' * 64,
            createdAt: 1,
            title: 'Monkeys Spinning Monkeys',
            source: 'https://phish.example/',
            creatorName: 'Kevin MacLeod (incompetech.com)',
            licenseName: 'CC BY 4.0',
            licenseUrl: _ccBy,
          ),
        ),
        equals(line),
      );
      for (final page in ['http://freesound.org/s/1/', 'javascript:alert(1)']) {
        expect(
          soundCreditLine(_sound().copyWith(sourceUrl: page)),
          equals(line),
          reason: page,
        );
      }
    });

    test('keeps the line on one line and leaves out what is missing', () {
      expect(
        soundCreditLine(_sound(title: 'Two\nLines', creatorName: null)),
        equals('♪ Two Lines, CC BY 4.0 $_ccBy (edited)'),
      );
    });

    // The link comes from the sound's own event, and the poster never sees
    // the line before it is signed into their post.
    // A published sound's title and creator come from its event, and the
    // poster signs the line without seeing it.
    test('writes no link from the title or creator', () {
      expect(
        soundCreditLine(
          _sound(
            title: 'Chill Loop https://phish.example/a',
            creatorName: 'DJ Someone https://phish.example/login',
          ),
        ),
        equals('♪ Chill Loop – DJ Someone, CC BY 4.0 $_ccBy (edited)'),
      );
    });

    test('writes only a Creative Commons licence link', () {
      for (final link in [
        'https://phish.example/licenses/by/4.0/',
        'https://creativecommons.org.phish.example/licenses/by/4.0/',
        'javascript:alert(1)',
      ]) {
        expect(
          soundCreditLine(_sound(licenseUrl: link)),
          equals(
            '♪ Monkeys Spinning Monkeys – Kevin MacLeod (incompetech.com), '
            'CC BY 4.0 (edited)',
          ),
          reason: link,
        );
      }
      expect(
        soundCreditLine(
          _sound(
            licenseUrl: 'https://www.creativecommons.org/licenses/by/3.0/',
          ),
        ),
        endsWith(
          'CC BY 4.0 https://www.creativecommons.org/licenses/by/3.0/ '
          '(edited)',
        ),
      );
      // Older licence links use http; the credit links the same page over
      // https rather than dropping it.
      expect(
        soundCreditLine(
          _sound(licenseUrl: 'http://creativecommons.org/licenses/by/3.0/'),
        ),
        endsWith(
          'CC BY 4.0 https://creativecommons.org/licenses/by/3.0/ (edited)',
        ),
      );
    });
  });

  group('optional sound credit round trips', () {
    final cases =
        <
          ({
            String name,
            String? title,
            String? creator,
            String? license,
            String work,
          })
        >[
          (
            name: 'title comma',
            title: 'Part One, Part Two',
            creator: null,
            license: null,
            work: 'Part One, Part Two',
          ),
          (
            name: 'creator comma',
            title: null,
            creator: 'Doe, Jane',
            license: null,
            work: 'Doe, Jane',
          ),
          (
            name: 'both commas',
            title: 'Track, live',
            creator: 'Doe, Jane',
            license: null,
            work: 'Track, live – Doe, Jane',
          ),
          (
            name: 'custom licence comma',
            title: 'Track',
            creator: 'Jane',
            license: 'Custom terms, personal use',
            work: 'Track – Jane',
          ),
          (
            name: 'known licence',
            title: 'Track, live',
            creator: 'Doe, Jane',
            license: 'CC BY 4.0',
            work: 'Track, live – Doe, Jane',
          ),
          (
            name: 'licence only',
            title: null,
            creator: null,
            license: 'Custom terms, personal use',
            work: '',
          ),
          (
            name: 'escaped punctuation',
            title: r'Track \"quoted\"; Licence: text',
            creator: 'Doe, Jane\nAnd Others',
            license: r'Custom \"terms\", personal use',
            work: r'Track \"quoted\"; Licence: text – Doe, Jane And Others',
          ),
        ];
    for (final value in cases) {
      test('preserves ${value.name} without inventing licence metadata', () {
        final sound = _sound(
          title: value.title,
          creatorName: value.creator,
          licenseName: value.license,
          licenseUrl: null,
        );
        final produced = soundCreditLine(
          sound,
          includeOptionalAttribution: true,
        )!;
        final parsed = soundCreditsFromContent(produced).single;
        expect(parsed.line, produced);
        expect(parsed.work, value.work);
        expect(parsed.license, value.license);
        expect(parsed.credits(sound), isTrue);
        final visible = [
          value.work,
          value.license ?? '',
        ].where((part) => part.isNotEmpty).join(', ');
        expect(soundCreditDisplayLine(produced), '♪ $visible (edited)');
      });
    }

    test('keeps full source and licence URLs in the readable artwork line', () {
      final sound = _sound(
        title: 'Track, live',
        creatorName: 'Doe, Jane',
      ).copyWith(sourceUrl: 'https://sounds.example.com/track,part');
      final produced = soundCreditLine(
        sound,
        includeOptionalAttribution: true,
      )!;
      final parsed = soundCreditsFromContent(produced).single;
      expect(parsed.work, 'Track, live – Doe, Jane');
      expect(parsed.license, 'CC BY 4.0');
      expect(
        soundCreditDisplayLine(produced),
        '♪ Track, live – Doe, Jane https://sounds.example.com/track,part, CC BY 4.0 $_ccBy (edited)',
      );
    });

    test('leaves malformed legacy text readable without throwing', () {
      const malformed = r'♪ Work: "Track\q" (edited)';
      expect(
        soundCreditsFromContent(malformed).single.work,
        r'Work: "Track\q"',
      );
      expect(soundCreditDisplayLine(malformed), malformed);
    });

    test(
      'keeps mandatory producer bytes and literal legacy quotes unchanged',
      () {
        final sound = _sound(
          title: '"Track"',
          creatorName: null,
          licenseName: '"Attribution"',
          licenseUrl: null,
        );
        const legacy = '♪ "Track", "Attribution" (edited)';
        expect(soundCreditLine(sound), legacy);
        expect(soundCreditDisplayLine(legacy), legacy);
        final parsed = soundCreditsFromContent(legacy).single;
        expect(parsed.work, '"Track"');
        expect(parsed.license, '"Attribution"');
      },
    );
  });

  group('soundCreditLines', () {
    test('credits each sound once, in order, and skips the uncredited', () {
      const second = '♪ Elevator Music – YellowTree, CC BY 4.0 $_ccBy (edited)';

      expect(
        soundCreditLines([
          _sound(),
          _sound(licenseName: 'CC0 1.0', licenseUrl: null),
          _sound(title: 'Elevator Music', creatorName: 'YellowTree'),
          _sound(),
        ]),
        equals([line, second]),
      );
    });
  });

  group('withSoundCreditLines', () {
    const second = '♪ Elevator Music – YellowTree, CC BY 4.0 $_ccBy (edited)';

    test('puts the lines after the caption, separated by a blank line', () {
      expect(
        withSoundCreditLines('my caption', [line, second]),
        equals('my caption\n\n$line\n$second'),
      );
    });

    test('is the lines alone for a video without a caption', () {
      expect(withSoundCreditLines('', [line]), equals(line));
    });

    test('leaves the caption alone without lines', () {
      expect(withSoundCreditLines('my caption', []), equals('my caption'));
    });

    test('writes a repeated line once', () {
      expect(
        withSoundCreditLines('my caption', [line, line]),
        equals('my caption\n\n$line'),
      );
    });
  });

  group('soundCreditsFromContent', () {
    test('reads the work and licence back', () {
      expect(
        soundCreditsFromContent('my caption\n\n$line'),
        equals([
          const SoundCredit(
            line: line,
            work: 'Monkeys Spinning Monkeys – Kevin MacLeod (incompetech.com)',
            license: 'CC BY 4.0',
          ),
        ]),
      );
    });

    test('drops only links from the licence, not words starting with http', () {
      const credit =
          '♪ Track – Artist, Attribution http-only '
          'https://creativecommons.org/licenses/by/4.0/ (edited)';

      expect(
        soundCreditsFromContent(credit).single.license,
        'Attribution http-only',
      );
    });

    test('reads every line of the block, in order', () {
      const second = '♪ Radio Announcement – Someone, CC BY 3.0 (edited)';

      expect(
        soundCreditsFromContent('my caption\n\n$line\n$second'),
        equals([
          const SoundCredit(
            line: line,
            work: 'Monkeys Spinning Monkeys – Kevin MacLeod (incompetech.com)',
            license: 'CC BY 4.0',
          ),
          const SoundCredit(
            line: second,
            work: 'Radio Announcement – Someone',
            license: 'CC BY 3.0',
          ),
        ]),
      );
    });

    test('finds them before an Inspired By line', () {
      final npub = Nip19.encodePubKey('e' * 64);
      final content =
          'my caption\n\n$line\n\n${inspiredByAttributionLine(npub)}';

      expect(
        soundCreditsFromContent(content).map((credit) => credit.line),
        equals([line]),
      );
    });

    test('reads the work without its source link', () {
      expect(
        soundCreditsFromContent(
          '♪ YAY! – Someone via Freesound https://freesound.org/s/1/, '
          'CC BY 4.0 $_ccBy (edited)',
        ).single,
        isA<SoundCredit>()
            .having(
              (credit) => credit.work,
              'work',
              'YAY! – Someone via Freesound',
            )
            .having((credit) => credit.license, 'license', 'CC BY 4.0'),
      );
    });

    test('keeps a comma in the work', () {
      expect(
        soundCreditsFromContent(
          '♪ Hello, World – Someone, CC BY 4.0 $_ccBy (edited)',
        ).single.work,
        equals('Hello, World – Someone'),
      );
    });

    test('reads a line without terms as the work alone', () {
      expect(
        soundCreditsFromContent('♪ Hello World (edited)'),
        equals([
          const SoundCredit(
            line: '♪ Hello World (edited)',
            work: 'Hello World',
          ),
        ]),
      );
    });

    test('ignores a caption that only mentions a song', () {
      expect(
        soundCreditsFromContent('♪ singing along (edited) today'),
        isEmpty,
      );
      expect(soundCreditsFromContent('loving this ♪ x (edited)'), isEmpty);
    });

    test('ignores a credit-shaped caption line not set apart by a blank '
        'line', () {
      expect(soundCreditsFromContent('my caption\n$line'), isEmpty);
    });
  });

  group('SoundCredit licence URI identity', () {
    SoundCredit credit(String uri) => soundCreditsFromContent(
      '♪ Track – Creator https://sounds.example.com/source, Creative Commons $uri (edited)',
    ).single;

    test('retains actual licence type, version and path', () {
      final by = credit('https://creativecommons.org/licenses/by/4.0/');
      final shareAlike = credit(
        'https://creativecommons.org/licenses/by-sa/4.0/',
      );
      final older = credit('https://creativecommons.org/licenses/by/3.0/');
      expect(by.license, shareAlike.license);
      expect(by.licenseUris, {
        Uri.parse('https://creativecommons.org/licenses/by/4.0/'),
      });
      expect(by.licenseUris, isNot(shareAlike.licenseUris));
      expect(by.licenseUris, isNot(older.licenseUris));
      expect(
        by.licenseUris,
        isNot(contains(Uri.parse('https://sounds.example.com/source'))),
      );
    });

    test(
      'normalizes equivalent CC origins without erasing unusual authorities',
      () {
        final canonical = credit(
          'https://creativecommons.org/licenses/by/4.0/',
        );
        expect(
          credit('http://www.creativecommons.org/licenses/by/4.0').licenseUris,
          canonical.licenseUris,
        );
        expect(
          credit(
            'https://creativecommons.org:444/licenses/by/4.0/',
          ).licenseUris,
          isNot(canonical.licenseUris),
        );
        expect(
          credit(
            'https://creativecommons.org/licenses/by/4.0/?terms=other',
          ).licenseUris,
          isNot(canonical.licenseUris),
        );
      },
    );

    test('keeps arbitrary explicit licence links distinct and immutable', () {
      final first = credit('https://licence.example.com/one');
      final second = credit('https://licence.example.com/two');
      expect(first.licenseUris, isNot(second.licenseUris));
      expect(
        () => first.licenseUris.add(
          Uri.parse('https://licence.example.com/extra'),
        ),
        throwsUnsupportedError,
      );
      expect(
        const SoundCredit(line: 'not a credit', work: 'Track').licenseUris,
        isEmpty,
      );
    });
  });

  group('SoundCredit.credits', () {
    final credit = soundCreditsFromContent(line).single;

    // The event a video references can name the creator, licence or source
    // differently from the sound credited when it was published.
    test('matches its sound by title, however the rest is named', () {
      expect(credit.credits(_sound(creatorName: 'Kevin MacLeod')), isTrue);
      expect(credit.credits(_sound(creatorName: null)), isTrue);
    });

    test('does not match another sound', () {
      expect(credit.credits(_sound(title: 'Monkeys')), isFalse);
      expect(credit.credits(_sound(title: 'Elevator Music')), isFalse);
    });

    test('matches an untitled sound only by its whole line', () {
      final untitled = _sound(title: null);
      final untitledCredit = soundCreditsFromContent(
        soundCreditLine(untitled)!,
      ).single;

      expect(untitledCredit.credits(untitled), isTrue);
      expect(credit.credits(untitled), isFalse);
    });
  });

  group('stripSoundCredit', () {
    test('removes the line and the blank line before it', () {
      expect(stripSoundCredit('my caption\n\n$line'), equals('my caption'));
    });

    test('removes every line of the block', () {
      expect(
        stripSoundCredit('my caption\n\n$line\n$line'),
        equals('my caption'),
      );
    });

    test('leaves content without a credit alone', () {
      expect(stripSoundCredit('my caption'), equals('my caption'));
    });
  });

  group('VideoEvent', () {
    test('displays the caption without the credit or Inspired By line', () {
      final npub = Nip19.encodePubKey('e' * 64);
      final video = _video(
        'my caption\n\n$line\n\n${inspiredByAttributionLine(npub)}',
      );

      expect(video.displayContent, equals('my caption'));
      expect(
        video.soundCredits.map((credit) => credit.license),
        equals(['CC BY 4.0']),
      );
    });

    test('has no sound credits without the line', () {
      expect(_video('my caption').soundCredits, isEmpty);
    });
  });
}
