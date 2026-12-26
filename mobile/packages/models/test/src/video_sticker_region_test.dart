// ABOUTME: Tests the tappable sticker areas of a video: their event tag, which
// ABOUTME: targets a viewer may open, and where on the frame a tap lands.

import 'dart:math' as math;

import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';

const _pubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

const _link = VideoStickerRegion(
  kind: VideoStickerKind.link,
  target: 'https://divine.video/about',
  centerX: 0.5,
  centerY: 0.25,
  width: 0.4,
  height: 0.05,
);

void main() {
  group(VideoStickerRegion, () {
    group('toTag', () {
      test('publishes a still sticker shown the whole video', () {
        expect(
          _link.toTag(),
          equals([
            'sticker',
            'link',
            'https://divine.video/about',
            '0.5 0.25 0.4 0.05',
            '0',
          ]),
        );
      });

      test('publishes its turn in degrees and its window in ms', () {
        const region = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: 'summer',
          centerX: 0.12346,
          centerY: 0.5,
          width: 0.3,
          height: 0.1,
          rotation: -math.pi / 12,
          start: Duration(milliseconds: 1500),
          end: Duration(milliseconds: 4200),
        );

        expect(
          region.toTag(),
          equals([
            'sticker',
            'hashtag',
            'summer',
            '0.1235 0.5 0.3 0.1',
            '-15',
            '1500',
            '4200',
          ]),
        );
      });
    });

    group('fromTag', () {
      test('publishes the look and text after the window', () {
        const region = VideoStickerRegion(
          kind: VideoStickerKind.mention,
          target: _pubkey,
          centerX: 0.5,
          centerY: 0.5,
          width: 0.2,
          height: 0.1,
          style: 'dark',
          label: 'alice',
        );

        expect(
          region.toTag(),
          equals([
            'sticker',
            'mention',
            _pubkey,
            '0.5 0.5 0.2 0.1',
            '0',
            '',
            '',
            'dark',
            'alice',
          ]),
        );
        expect(VideoStickerRegion.fromTag(region.toTag()), equals(region));
      });

      test("reads a sound sticker, which opens the video's own sound", () {
        final region = VideoStickerRegion.fromTag([
          'sticker',
          'sound',
          '',
          '0.5 0.5 0.3 0.1',
          '0',
          '',
          '',
          'light',
          'Song\nArtist',
        ]);

        expect(region?.kind, equals(VideoStickerKind.sound));
        expect(region?.target, isEmpty);
        expect(region?.label, equals('Song\nArtist'));
        expect(VideoStickerRegion.fromTag(region!.toTag()), equals(region));
      });

      test("keeps a sound's own page id and drops anything else", () {
        String? target(String raw) => VideoStickerRegion.fromTag([
          'sticker',
          'sound',
          raw,
          '0.5 0.5 0.3 0.1',
          '0',
        ])?.target;

        expect(target('bundled_potato_flew'), equals('bundled_potato_flew'));
        expect(target('C' * 64), equals('c' * 64));
        expect(target('https://example.com/song'), isEmpty);
        expect(target('bundled_../../x'), isEmpty);
      });

      test('drops a text too long to show', () {
        final region = VideoStickerRegion.fromTag([
          'sticker',
          'hashtag',
          'summer',
          '0.5 0.5 0.2 0.1',
          '0',
          '',
          '',
          'light',
          'x' * (VideoStickerRegion.maxLabelLength + 1),
        ]);

        expect(region?.label, isNull);
        expect(region?.style, equals('light'));
      });

      test('mends a broken text so it can be drawn', () {
        final region = VideoStickerRegion.fromTag([
          'sticker',
          'hashtag',
          'sum\uD800mer',
          '0.5 0.5 0.2 0.1',
          '0',
          '',
          '',
          'light',
          'sum\uD800mer',
        ]);

        expect(region?.label, equals('sum\uFFFDmer'));
        expect(region?.target, equals('sum\uFFFDmer'));
      });

      test('reads back what it publishes', () {
        const region = VideoStickerRegion(
          kind: VideoStickerKind.mention,
          target: _pubkey,
          centerX: 0.25,
          centerY: 0.75,
          width: 0.5,
          height: 0.125,
          rotation: math.pi / 6,
          end: Duration(seconds: 3),
        );

        final restored = VideoStickerRegion.fromTag(region.toTag());

        expect(restored?.target, equals(_pubkey));
        expect(restored?.end, equals(const Duration(seconds: 3)));
        expect(restored?.start, isNull);
        expect(restored?.rotation, closeTo(math.pi / 6, 1e-9));
        expect(restored?.width, equals(0.5));
      });

      test('reads a hashtag and a pubkey in lower case', () {
        expect(
          VideoStickerRegion.fromTag([
            'sticker',
            'hashtag',
            '#Summer',
            '0.5 0.5 0.2 0.1',
            '0',
          ])?.target,
          equals('summer'),
        );
        expect(
          VideoStickerRegion.fromTag([
            'sticker',
            'mention',
            _pubkey.toUpperCase(),
            '0.5 0.5 0.2 0.1',
            '0',
          ])?.target,
          equals(_pubkey),
        );
      });

      test('ignores a target a viewer could not safely open', () {
        List<String> tag(String kind, String target) => [
          'sticker',
          kind,
          target,
          '0.5 0.5 0.2 0.1',
          '0',
        ];

        expect(
          [
            tag('link', 'javascript://alert'),
            tag('link', 'https://'),
            tag('mention', 'npub1notahexkey'),
            tag('hashtag', 'two words'),
            tag('poll', 'https://divine.video'),
          ].map(VideoStickerRegion.fromTag),
          everyElement(isNull),
        );
      });

      test('ignores an area or a window that is not one', () {
        List<String> tag(String area, [List<String> window = const []]) => [
          'sticker',
          'link',
          'https://divine.video',
          area,
          '0',
          ...window,
        ];

        expect(
          [
            tag('0.5 0.5 0.2'),
            tag('0.5 0.5 0 0.1'),
            tag('0.5 0.5 0.2 NaN'),
            tag('0.5 0.5 0.2 0.1', ['2000', '1000']),
            tag('0.5 0.5 0.2 0.1', ['-5']),
            tag('1e308 0.5 0.2 0.1'),
            tag('0.5 -3 0.2 0.1'),
          ].map(VideoStickerRegion.fromTag),
          everyElement(isNull),
        );
      });

      test('reads a huge angle as what it turns past whole turns', () {
        final region = VideoStickerRegion.fromTag([
          'sticker',
          'link',
          'https://divine.video',
          '0.5 0.5 0.2 0.1',
          '1e308',
        ]);

        expect(region?.rotation.isFinite, isTrue);
        expect(
          VideoStickerRegion.fromTag([
            'sticker',
            'link',
            'https://divine.video',
            '0.5 0.5 0.2 0.1',
            '-405',
          ])?.rotation,
          closeTo(-math.pi / 4, 1e-9),
        );
      });

      List<String> tagOf(String kind, String target) => [
        'sticker',
        kind,
        target,
        '0.5 0.5 0.2 0.1',
        '0',
      ];

      test('reads a place by its full name', () {
        expect(
          VideoStickerRegion.fromTag(
            tagOf('place', ' Zermatt, Wallis, Schweiz '),
          )?.target,
          equals('Zermatt, Wallis, Schweiz'),
        );
      });

      test('drops a place on more than one line', () {
        expect(
          VideoStickerRegion.fromTag(tagOf('place', 'Zermatt\nWallis')),
          isNull,
        );
      });

      test('reads the moment a countdown ends', () {
        final region = VideoStickerRegion.fromTag(
          tagOf('countdown', '1782064800'),
        );

        expect(region?.countdownEnd, equals(DateTime.utc(2026, 6, 21, 18)));
      });

      test('drops a countdown that is no Unix time in seconds', () {
        for (final target in ['soon', '0', '-5', '253402300800']) {
          expect(
            VideoStickerRegion.fromTag(tagOf('countdown', target)),
            isNull,
            reason: target,
          );
        }
      });

      test('reads a reply by its event id in lower case', () {
        expect(
          VideoStickerRegion.fromTag(
            tagOf('reply', _pubkey.toUpperCase()),
          )?.target,
          equals(_pubkey),
        );
        expect(VideoStickerRegion.fromTag(tagOf('reply', 'note1abc')), isNull);
      });

      List<String> voteTag(String kind, String target, String label) => [
        ...tagOf(kind, target),
        '',
        '',
        'light',
        label,
      ];

      test('reads a poll by its event id in lower case', () {
        final region = VideoStickerRegion.fromTag(
          voteTag('poll', _pubkey.toUpperCase(), 'Which one?\nRed\nBlue'),
        );

        expect(region?.kind, equals(VideoStickerKind.poll));
        expect(region?.target, equals(_pubkey));
        expect(region?.labelLines, equals(['Which one?', 'Red', 'Blue']));
      });

      test('takes a poll that names no event id as one with no vote', () {
        expect(
          VideoStickerRegion.fromTag(
            voteTag('quiz', 'note1abc', 'Capital?\nBern\nZurich'),
          )?.target,
          isEmpty,
        );
      });

      test('drops a poll without a question and two to four answers', () {
        for (final label in [
          '',
          'Which one?\nRed',
          'Which one?\nA\nB\nC\nD\nE',
          'Which one?\n\nBlue',
        ]) {
          expect(
            VideoStickerRegion.fromTag(voteTag('poll', _pubkey, label)),
            isNull,
            reason: label,
          );
        }
      });

      test('reads a slider with its question and emoji only', () {
        expect(
          VideoStickerRegion.fromTag(
            voteTag('slider', _pubkey, 'How hungry?\n😋'),
          )?.labelLines,
          equals(['How hungry?', '😋']),
        );
        expect(
          VideoStickerRegion.fromTag(
            voteTag('slider', _pubkey, 'How hungry?\n😋\nmore'),
          ),
          isNull,
        );
      });

      test('reads a question by its question alone', () {
        final region = VideoStickerRegion.fromTag(
          voteTag('question', _pubkey, 'Ask me anything'),
        );

        expect(region?.kind, equals(VideoStickerKind.question));
        expect(region?.target, isEmpty);
        expect(region?.label, equals('Ask me anything'));
      });

      test('drops a question that asks nothing or more than one line', () {
        for (final label in ['', 'Ask me\nanything']) {
          expect(
            VideoStickerRegion.fromTag(voteTag('question', '', label)),
            isNull,
            reason: label,
          );
        }
      });

      test('reads a prompt by its chain and the hashtag answers share', () {
        const address = '34236:$_pubkey:desk-1';
        final region = VideoStickerRegion.fromTag(
          voteTag('prompt', address, 'Show your desk\ndesksetup'),
        );

        expect(region?.kind, equals(VideoStickerKind.prompt));
        expect(region?.target, equals(address));
        expect(region?.promptHashtag, equals('desksetup'));
        expect(
          region?.promptChainRoot('34236:$_pubkey:other'),
          equals(address),
        );
      });

      test('takes a prompt naming no chain as the start of its own', () {
        final region = VideoStickerRegion.fromTag(
          voteTag('prompt', '', 'Show your desk\ndesksetup'),
        );
        const own = '34236:$_pubkey:desk-1';

        expect(region?.target, isEmpty);
        expect(region?.promptChainRoot(own), equals(own));
      });

      test('drops a prompt with no video address or no hashtag', () {
        for (final (target, label) in [
          ('note1abc', 'Show your desk\ndesksetup'),
          ('1:$_pubkey:d', 'Show your desk\ndesksetup'),
          ('34236:$_pubkey:', 'Show your desk\ndesksetup'),
          ('', 'Show your desk'),
          ('', 'Show your desk\ndesk setup'),
          ('', '\ndesksetup'),
        ]) {
          expect(
            VideoStickerRegion.fromTag(voteTag('prompt', target, label)),
            isNull,
            reason: '$target $label',
          );
        }
      });

      test('reads a replies sticker by its title, pointing at nothing', () {
        final region = VideoStickerRegion.fromTag(
          voteTag('replies', _pubkey, 'Reply with a video'),
        );

        expect(region?.kind, equals(VideoStickerKind.replies));
        expect(region?.target, isEmpty);
        expect(VideoStickerRegion.fromTag(voteTag('replies', '', '')), isNull);
      });

      test('reads a playlist by its list, the pubkey in lower case', () {
        final region = VideoStickerRegion.fromTag(
          voteTag(
            'playlist',
            '30005:${_pubkey.toUpperCase()}:All:Recipes',
            'All my recipes',
          ),
        );

        expect(region?.kind, equals(VideoStickerKind.playlist));
        expect(region?.target, equals('30005:$_pubkey:All:Recipes'));
        expect(region?.label, equals('All my recipes'));
        expect(VideoStickerRegion.fromTag(region!.toTag()), equals(region));
      });

      test('drops a playlist naming no video list or no title on a line', () {
        // One hex digit short of a pubkey.
        const shortKey =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        for (final (target, label) in [
          ('', 'All my recipes'),
          ('30000:$_pubkey:recipes', 'All my recipes'),
          ('34236:$_pubkey:recipes', 'All my recipes'),
          ('30005:$shortKey:recipes', 'All my recipes'),
          ('30005:$_pubkey:', 'All my recipes'),
          ('30005:$_pubkey:re\u0000cipes', 'All my recipes'),
          ('30005:$_pubkey:${'r' * 300}', 'All my recipes'),
          ('30005:$_pubkey:recipes', ''),
          ('30005:$_pubkey:recipes', 'All my\nrecipes'),
          ('30005:$_pubkey:recipes', 'r' * 301),
        ]) {
          expect(
            VideoStickerRegion.fromTag(voteTag('playlist', target, label)),
            isNull,
            reason: '$target $label',
          );
        }
      });

      test('reads a challenge by its address, the pubkey in lower case', () {
        final region = VideoStickerRegion.fromTag(
          voteTag(
            'challenge',
            '31923:${_pubkey.toUpperCase()}:loop:2026',
            'Loop challenge',
          ),
        );

        expect(region?.kind, equals(VideoStickerKind.challenge));
        expect(region?.target, equals('31923:$_pubkey:loop:2026'));
        expect(region?.label, equals('Loop challenge'));
        expect(VideoStickerRegion.fromTag(region!.toTag()), equals(region));
      });

      test('drops a challenge naming no definition or no title on a line', () {
        // One hex digit short of a pubkey.
        const shortKey =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        for (final (target, label) in [
          ('', 'Loop challenge'),
          ('30005:$_pubkey:loop', 'Loop challenge'),
          ('34236:$_pubkey:loop', 'Loop challenge'),
          ('31923:$shortKey:loop', 'Loop challenge'),
          ('31923:$_pubkey:', 'Loop challenge'),
          ('31923:$_pubkey:lo\u0000op', 'Loop challenge'),
          ('31923:$_pubkey:${'l' * 300}', 'Loop challenge'),
          ('31923:$_pubkey:loop', ''),
          ('31923:$_pubkey:loop', 'Loop\nchallenge'),
          ('31923:$_pubkey:loop', 'l' * 301),
        ]) {
          expect(
            VideoStickerRegion.fromTag(voteTag('challenge', target, label)),
            isNull,
            reason: '$target $label',
          );
        }
      });

      test('reads an RSVP by its event address, title and start', () {
        const address = '31923:$_pubkey:skate-1';
        final region = VideoStickerRegion.fromTag(
          voteTag('rsvp', address, 'Skate session\n1796479200'),
        );

        expect(region?.kind, equals(VideoStickerKind.rsvp));
        expect(region?.target, equals(address));
        expect(region?.labelLines.first, equals('Skate session'));
        expect(region?.rsvpStart, equals(DateTime.utc(2026, 12, 5, 14)));
      });

      test('takes an RSVP naming no event as one not published yet', () {
        expect(
          VideoStickerRegion.fromTag(
            voteTag('rsvp', '', 'Skate session\n1796479200'),
          )?.target,
          isEmpty,
        );
      });

      test('drops an RSVP with no event address, title or start', () {
        for (final (target, label) in [
          ('34236:$_pubkey:skate-1', 'Skate session\n1796479200'),
          ('31923:nope:skate-1', 'Skate session\n1796479200'),
          ('31923:$_pubkey:skate-1', 'Skate session'),
          ('31923:$_pubkey:skate-1', '\n1796479200'),
          ('31923:$_pubkey:skate-1', 'Skate session\nsoon'),
          ('31923:$_pubkey:skate-1', 'Skate\n1796479200\nPark'),
        ]) {
          expect(
            VideoStickerRegion.fromTag(voteTag('rsvp', target, label)),
            isNull,
            reason: '$target $label',
          );
        }
      });

      test('reads who may answer a prompt or replies sticker', () {
        for (final kind in ['prompt', 'replies']) {
          final label = kind == 'prompt'
              ? 'Show your desk\ndesksetup'
              : 'Reply with a video';
          final tag = voteTag(kind, '', label)..[7] = '';

          expect(
            VideoStickerRegion.fromTag([...tag, 'following'])?.audience,
            equals(VideoStickerAudience.following),
            reason: kind,
          );
          expect(
            VideoStickerRegion.fromTag([...tag, 'creator'])?.audience,
            equals(VideoStickerAudience.creator),
            reason: kind,
          );
          expect(
            VideoStickerRegion.fromTag(voteTag(kind, '', label))?.audience,
            equals(VideoStickerAudience.everyone),
            reason: kind,
          );
        }
      });

      test('drops a sticker restricted in a way it does not know', () {
        final tag = voteTag('replies', '', 'Reply with a video');

        expect(VideoStickerRegion.fromTag([...tag, 'closeFriends']), isNull);
      });

      test('ignores an audience on a sticker answered otherwise', () {
        final region = VideoStickerRegion.fromTag([
          ...voteTag('question', '', 'Ask me anything'),
          'creator',
        ]);

        expect(region?.audience, equals(VideoStickerAudience.everyone));
      });
    });

    group('audience', () {
      test('publishes who may answer after the text, without a style', () {
        const region = VideoStickerRegion(
          kind: VideoStickerKind.replies,
          target: '',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.3,
          label: 'Reply with a video',
          audience: VideoStickerAudience.following,
        );

        expect(
          region.toTag(),
          equals([
            'sticker',
            'replies',
            '',
            '0.5 0.5 0.4 0.3',
            '0',
            '',
            '',
            '',
            'Reply with a video',
            'following',
          ]),
        );
        expect(VideoStickerRegion.fromTag(region.toTag()), equals(region));
        expect(
          region.withTarget('').audience,
          equals(VideoStickerAudience.following),
        );
      });

      test('admits the owner, and for following who they follow', () {
        const owner = _pubkey;
        const friend =
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
        const stranger =
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

        bool admits(VideoStickerAudience audience, String pubkey) =>
            audience.admits(pubkey, owner: owner, ownerFollows: {friend});

        expect(admits(VideoStickerAudience.everyone, stranger), isTrue);
        expect(admits(VideoStickerAudience.following, owner), isTrue);
        expect(admits(VideoStickerAudience.following, friend), isTrue);
        expect(admits(VideoStickerAudience.following, stranger), isFalse);
        expect(admits(VideoStickerAudience.creator, owner), isTrue);
        expect(admits(VideoStickerAudience.creator, friend), isFalse);
      });
    });

    group('crew', () {
      const anna =
          'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
      const tom =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

      List<String> tag(String target, String label) => [
        'sticker',
        'crew',
        target,
        '0.5 0.5 0.4 0.1',
        '0',
        '',
        '',
        '',
        label,
      ];

      test('publishes every pubkey in full and a name for each', () {
        const region = VideoStickerRegion(
          kind: VideoStickerKind.crew,
          target: '$_pubkey $anna $tom',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.1,
          label: 'Lia\nAnna\nTom',
        );

        expect(
          region.toTag(),
          equals(tag('$_pubkey $anna $tom', 'Lia\nAnna\nTom')),
        );
        expect(VideoStickerRegion.fromTag(region.toTag()), equals(region));
        expect(region.crewPubkeys, equals([_pubkey, anna, tom]));
      });

      test('reads its pubkeys in lower case, however they are spaced', () {
        final region = VideoStickerRegion.fromTag(
          tag(' ${anna.toUpperCase()}  \t$tom ', 'Anna\nTom'),
        );

        expect(region?.target, equals('$anna $tom'));
        expect(region?.crewPubkeys, equals([anna, tom]));
      });

      test('drops a crew of too few, too many or repeated people', () {
        final eleven = [
          for (var i = 0; i <= VideoStickerRegion.maxCrewSize; i++)
            i.toRadixString(16) * 64,
        ];

        expect(VideoStickerRegion.fromTag(tag(anna, 'Anna')), isNull);
        expect(
          VideoStickerRegion.fromTag(
            tag(eleven.join(' '), List.filled(eleven.length, 'x').join('\n')),
          ),
          isNull,
        );
        expect(
          VideoStickerRegion.fromTag(tag('$anna $anna', 'Anna\nAnna')),
          isNull,
        );
      });

      test('drops a crew naming someone by anything but a hex pubkey', () {
        expect(
          [
            tag('$anna npub1notahexkey', 'Anna\nTom'),
            tag('$anna ${tom.substring(8)}', 'Anna\nTom'),
            tag('$anna,$tom', 'Anna\nTom'),
          ].map(VideoStickerRegion.fromTag),
          everyElement(isNull),
        );
      });

      test('drops a crew whose label does not name each of its people', () {
        expect(
          [
            tag('$anna $tom', ''),
            tag('$anna $tom', 'Anna'),
            tag('$anna $tom', 'Anna\nTom\nLia'),
            tag('$anna $tom', 'Anna\n '),
            tag(
              '$anna $tom',
              'Anna\n${'x' * VideoStickerRegion.maxLabelLength}',
            ),
          ].map(VideoStickerRegion.fromTag),
          everyElement(isNull),
        );
      });

      test('has no pubkeys of a crew on any other kind', () {
        expect(_link.crewPubkeys, isEmpty);
      });
    });

    group('VideoStickerKind', () {
      test('takes answers on votes, questions, prompts and RSVPs only', () {
        expect(
          VideoStickerKind.values.where((kind) => kind.takesAnswers),
          equals([
            VideoStickerKind.poll,
            VideoStickerKind.quiz,
            VideoStickerKind.slider,
            VideoStickerKind.question,
            VideoStickerKind.prompt,
            VideoStickerKind.rsvp,
          ]),
        );
      });
    });

    group('withTarget', () {
      test('points the same sticker at another target', () {
        const poll = VideoStickerRegion(
          kind: VideoStickerKind.poll,
          target: '',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.4,
          height: 0.3,
          style: 'light',
          label: 'Which one?\nRed\nBlue',
        );

        final published = poll.withTarget(_pubkey);

        expect(published.target, equals(_pubkey));
        expect(
          published.toTag()..removeAt(2),
          equals(poll.toTag()..removeAt(2)),
        );
      });
    });

    group('countdownEnd', () {
      test('is null for any other kind', () {
        expect(_link.countdownEnd, isNull);
      });
    });

    group('rsvpStart', () {
      test('is null for any other kind', () {
        expect(_link.rsvpStart, isNull);
      });
    });

    group('listCoordinate', () {
      test("is a playlist's author and list id, colons kept in the id", () {
        final playlist = VideoStickerRegion.fromTag([
          VideoStickerRegion.tagName,
          'playlist',
          '30005:$_pubkey:my:list',
          '0.5 0.5 0.4 0.05',
          '0',
          '',
          '',
          'light',
          'My list',
        ]);

        expect(playlist, isNotNull);
        expect(
          playlist!.listCoordinate,
          equals((pubkey: _pubkey, listId: 'my:list')),
        );
      });

      test('is null for any other kind', () {
        expect(_link.listCoordinate, isNull);
      });
    });

    group('challengeCoordinate', () {
      test("is a challenge's organizer and d-tag, colons kept in it", () {
        final challenge = VideoStickerRegion.fromTag([
          VideoStickerRegion.tagName,
          'challenge',
          '31923:$_pubkey:loop:2026',
          '0.5 0.5 0.4 0.05',
          '0',
          '',
          '',
          'light',
          'Loop challenge',
        ]);

        expect(challenge, isNotNull);
        expect(
          challenge!.challengeCoordinate,
          equals((pubkey: _pubkey, identifier: 'loop:2026')),
        );
      });

      test('is null for any other kind', () {
        expect(_link.challengeCoordinate, isNull);
      });
    });

    group('isOnFrame', () {
      test('holds while any of the turned sticker can reach the frame', () {
        expect(_link.isOnFrame, isTrue);
        expect(
          [
            const VideoStickerRegion(
              kind: VideoStickerKind.hashtag,
              target: 'summer',
              centerX: -0.4,
              centerY: 0.5,
              width: 0.2,
              height: 0.1,
            ),
            const VideoStickerRegion(
              kind: VideoStickerKind.hashtag,
              target: 'summer',
              centerX: 0.5,
              centerY: 1.4,
              width: 0.2,
              height: 0.1,
            ),
          ].map((region) => region.isOnFrame),
          everyElement(isFalse),
        );
      });
    });

    group('isShownAt', () {
      test('shows the sticker from its start until just before its end', () {
        const region = VideoStickerRegion(
          kind: VideoStickerKind.hashtag,
          target: 'summer',
          centerX: 0.5,
          centerY: 0.5,
          width: 0.2,
          height: 0.1,
          start: Duration(seconds: 1),
          end: Duration(seconds: 2),
        );

        expect(region.isShownAt(const Duration(milliseconds: 999)), isFalse);
        expect(region.isShownAt(const Duration(seconds: 1)), isTrue);
        expect(region.isShownAt(const Duration(seconds: 2)), isFalse);
      });
    });
  });

  group('VideoEvent.stickerRegions', () {
    VideoEvent video(List<List<String>> tags) => VideoEvent.fromNostrEvent(
      Event(
        'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        34236,
        [
          const ['d', 'video-stickers'],
          const ['url', 'https://media.divine.video/stickers.mp4'],
          ...tags,
        ],
        'Video with stickers',
        createdAt: 1778120201,
      ),
    );

    test('reads the sticker tags and skips broken ones', () {
      final regions = video([
        _link.toTag(),
        const ['sticker', 'link', 'javascript://alert', '0.5 0.5 0.2 0.1', '0'],
      ]).stickerRegions;

      expect(regions, equals([_link]));
    });

    test('keeps its stickers through a feed snapshot', () {
      final original = video([_link.toTag()]);

      final restored = VideoEvent.fromJson(original.toJson());

      expect(restored.nostrEventTags, isEmpty);
      expect(restored.stickerRegions, equals([_link]));
    });
  });
}
