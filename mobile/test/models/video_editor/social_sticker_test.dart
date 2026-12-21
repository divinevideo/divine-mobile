// ABOUTME: Tests the social sticker model: its meta round trip, when it can be
// ABOUTME: placed, and the hashtags and mentions the stickers add to a post.

import 'package:challenge_protocol/challenge_protocol.dart'
    show ChallengeDefinition, NostrEvent, parseChallengeEvent;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart'
    show
        AudioEvent,
        CuratedList,
        UserProfile,
        VideoStickerAudience,
        VideoStickerKind,
        VideoStickerRegion;
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:poll_repository/poll_repository.dart' show Poll;
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:rsvp_repository/rsvp_repository.dart' show CalendarEvent;

import '../../../packages/challenges_repository/test/synthetic.dart';
import '../../helpers/test_pubkeys.dart';

const _pubkey =
    'a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2';

WidgetLayer _layer(Map<String, dynamic> meta) => WidgetLayer(
  widget: const SizedBox(),
  meta: meta,
  exportConfigs: WidgetLayerExportConfigs(id: '1', meta: meta),
);

void main() {
  group(SocialStickerData, () {
    group('toMeta and fromMeta', () {
      test('round-trip every kind of social sticker', () {
        final stickers = [
          const SocialStickerData(
            kind: SocialStickerKind.mention,
            style: InfoStickerStyle.neon,
            pubkey: _pubkey,
            name: 'alice',
          ),
          const SocialStickerData(
            kind: SocialStickerKind.hashtag,
            hashtag: 'summer',
          ),
          const SocialStickerData(
            kind: SocialStickerKind.link,
            url: 'https://divine.video/',
            linkTitle: 'Divine',
          ),
          const SocialStickerData(
            kind: SocialStickerKind.playlist,
            style: InfoStickerStyle.highlight,
            playlistAddress: '30005:$_pubkey:recipes',
            playlistTitle: 'All my recipes',
          ),
          const SocialStickerData(
            kind: SocialStickerKind.challenge,
            style: InfoStickerStyle.brand,
            challengeAddress: '31923:$_pubkey:loop:2026',
            challengeTitle: 'Loop challenge',
          ),
          const SocialStickerData(
            kind: SocialStickerKind.soundCredit,
            style: InfoStickerStyle.glass,
            soundTitle: 'Song',
            soundArtist: 'Artist',
            soundDesign: SocialStickerSoundDesign.cassette,
            lyric: 'A line',
          ),
          SocialStickerData(
            kind: SocialStickerKind.countdown,
            style: InfoStickerStyle.brand,
            countdownTitle: 'Summer',
            countdownEnd: DateTime.utc(2027, 6, 21, 18),
            localeName: 'de_CH',
            use24HourFormat: true,
          ),
          const SocialStickerData(
            kind: SocialStickerKind.reply,
            style: InfoStickerStyle.dark,
            pubkey: _pubkey,
            name: 'alice',
            replyEventId: _pubkey,
            replyImageUrl: 'https://divine.video/thumb.jpg',
            replyToVideo: true,
          ),
          const SocialStickerData(
            kind: SocialStickerKind.addYours,
            prompt: 'Show your desk',
            hashtag: 'desksetup',
            chainRoot: '34236:$_pubkey:desk-1',
          ),
          SocialStickerData(
            kind: SocialStickerKind.rsvp,
            countdownTitle: 'Skate session',
            countdownEnd: DateTime.utc(2026, 12, 5, 14),
            localeName: 'de_CH',
            rsvpId: 'skate-1',
          ),
          SocialStickerData(
            kind: SocialStickerKind.crew,
            style: InfoStickerStyle.brand,
            people: [
              SocialStickerPerson(
                pubkey: testPubkeyFromSeed(1),
                name: 'Anna',
                pictureUrl: 'https://divine.video/anna.jpg',
              ),
              SocialStickerPerson(pubkey: testPubkeyFromSeed(2), name: 'Tom'),
            ],
          ),
        ];

        for (final sticker in stickers) {
          expect(SocialStickerData.fromMeta(sticker.toMeta()), equals(sticker));
        }
      });

      test('reads no sticker from an info sticker or an unknown kind', () {
        const info = InfoStickerData(
          kind: InfoStickerKind.battery,
          localeName: 'en',
        );
        final unknown = const SocialStickerData(
          kind: SocialStickerKind.hashtag,
        ).toMeta()..['socialKind'] = 'scavengerHunt';

        expect(SocialStickerData.fromMeta(info.toMeta()), isNull);
        expect(SocialStickerData.fromMeta(unknown), isNull);
      });

      test('falls back to the first pill look for a look it cannot take', () {
        final meta = const SocialStickerData(
          kind: SocialStickerKind.hashtag,
          hashtag: 'summer',
        ).toMeta()..['style'] = InfoStickerStyle.analog.name;

        expect(
          SocialStickerData.fromMeta(meta)!.style,
          equals(InfoStickerStyle.light),
        );
      });
    });

    group('isComplete', () {
      test('needs a valid public key and a name for a mention', () {
        const mention = SocialStickerData(
          kind: SocialStickerKind.mention,
          pubkey: _pubkey,
          name: 'alice',
        );

        expect(mention.isComplete, isTrue);
        expect(mention.copyWith(pubkey: 'npub1alice').isComplete, isFalse);
        expect(
          const SocialStickerData(
            kind: SocialStickerKind.mention,
            pubkey: _pubkey,
          ).isComplete,
          isFalse,
        );
      });

      test('needs a hashtag that can be published', () {
        expect(
          const SocialStickerData(
            kind: SocialStickerKind.hashtag,
            hashtag: 'summer',
          ).isComplete,
          isTrue,
        );
        expect(
          const SocialStickerData(
            kind: SocialStickerKind.hashtag,
            hashtag: '!!',
          ).isComplete,
          isFalse,
        );
      });
    });

    group('normalizeLinkUrl', () {
      test('adds https to an address typed without a scheme', () {
        expect(
          SocialStickerData.normalizeLinkUrl(' divine.video/about '),
          equals('https://divine.video/about'),
        );
      });

      test('keeps an http or https address', () {
        expect(
          SocialStickerData.normalizeLinkUrl('http://example.com'),
          equals('http://example.com'),
        );
      });

      test('rejects what is not a web address of a named host', () {
        for (final raw in [
          'ftp://example.com',
          'javascript://example.com',
          'localhost',
          'two words.com',
          '',
        ]) {
          expect(SocialStickerData.normalizeLinkUrl(raw), isNull, reason: raw);
        }
      });
    });

    group('withLink', () {
      test('shows the domain until a title is given', () {
        const link = SocialStickerData(kind: SocialStickerKind.link);

        final untitled = link.withLink(url: 'www.divine.video', title: ' ');
        final titled = link.withLink(url: 'www.divine.video', title: 'Divine');

        expect(untitled.linkTitle, isNull);
        expect(untitled.linkDomain, equals('divine.video'));
        expect(titled.linkTitle, equals('Divine'));
      });
    });

    group('sound stickers', () {
      const credit = SocialStickerData(
        kind: SocialStickerKind.soundCredit,
        style: InfoStickerStyle.dark,
        soundTitle: 'Song',
        soundArtist: 'Artist',
        lyric: 'A line',
      );
      VideoStickerRegion region(String? label) => VideoStickerRegion(
        kind: VideoStickerKind.sound,
        target: '',
        centerX: 0.5,
        centerY: 0.5,
        width: 0.3,
        height: 0.1,
        style: 'dark',
        label: label,
      );

      test('come back as the still note they were published as', () {
        final rebuilt = SocialStickerData.ofRegion(region(credit.tapLabel));

        expect(credit.tapLabel, equals('Song\nArtist\nA line'));
        expect(rebuilt, equals(credit));
      });

      test('credit the sound named on their first two lines', () {
        AudioEvent sound({String? creatorName}) => AudioEvent(
          id: 'sound',
          pubkey: _pubkey,
          createdAt: 0,
          title: 'Song',
          creatorName: creatorName,
        );

        expect(
          SocialStickerData.regionCreditsSound(
            region('Song\nArtist\nA line'),
            sound(creatorName: 'Artist'),
          ),
          isTrue,
        );
        expect(
          SocialStickerData.regionCreditsSound(region('Song'), sound()),
          isTrue,
        );
        expect(
          SocialStickerData.regionCreditsSound(
            region('Song\nOther band'),
            sound(creatorName: 'Artist'),
          ),
          isFalse,
        );
      });
    });

    group('ofRegion', () {
      VideoStickerRegion region(
        VideoStickerKind kind,
        String target, {
        String? style = 'dark',
        String? label = 'label',
      }) => VideoStickerRegion(
        kind: kind,
        target: target,
        centerX: 0.5,
        centerY: 0.5,
        width: 0.2,
        height: 0.1,
        style: style,
        label: label,
      );

      test('rebuilds the sticker a published video shows', () {
        final link = SocialStickerData.ofRegion(
          region(VideoStickerKind.link, 'https://divine.video/', label: 'Us'),
        );
        final mention = SocialStickerData.ofRegion(
          region(VideoStickerKind.mention, _pubkey, label: 'alice'),
        );

        expect(link?.style, equals(InfoStickerStyle.dark));
        expect(link?.url, equals('https://divine.video/'));
        expect(link?.linkTitle, equals('Us'));
        expect(mention?.pubkey, equals(_pubkey));
        expect(mention?.name, equals('alice'));
      });

      test('rebuilds nothing without a pill look or a text', () {
        expect(
          [
            region(VideoStickerKind.hashtag, 'summer', style: 'camcorder'),
            region(VideoStickerKind.hashtag, 'summer', style: 'sparkle'),
            region(VideoStickerKind.hashtag, 'summer', style: null),
            region(VideoStickerKind.hashtag, 'summer', label: null),
          ].map(SocialStickerData.ofRegion),
          everyElement(isNull),
        );
      });

      test('rebuilds a countdown in a solid look, and no place or reply', () {
        final countdown = SocialStickerData.ofRegion(
          region(
            VideoStickerKind.countdown,
            '1813600800',
            style: 'light',
            label: 'Summer',
          ),
        );

        expect(countdown?.countdownTitle, equals('Summer'));
        expect(countdown?.countdownEnd, equals(DateTime.utc(2027, 6, 21, 18)));
        expect(
          [
            region(VideoStickerKind.countdown, '1813600800'),
            region(VideoStickerKind.place, 'Zermatt', style: 'light'),
            region(VideoStickerKind.reply, _pubkey, style: 'light'),
          ].map(SocialStickerData.ofRegion),
          everyElement(isNull),
        );
      });

      test('reads back the text the publish recorded', () {
        const sticker = SocialStickerData(
          kind: SocialStickerKind.hashtag,
          style: InfoStickerStyle.glass,
          hashtag: 'Summer',
        );

        final rebuilt = SocialStickerData.ofRegion(
          region(
            VideoStickerKind.hashtag,
            sticker.tapTarget!,
            style: sticker.style.name,
            label: sticker.tapLabel,
          ),
        );

        expect(rebuilt, equals(sticker));
      });
    });

    group('mentionOf', () {
      test('names the person by their handle without its @', () {
        final profile = UserProfile(
          pubkey: _pubkey,
          name: 'alice',
          displayName: 'Alice A.',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: 'event',
        );

        final mention = SocialStickerData.mentionOf(profile);

        expect(mention.pubkey, equals(_pubkey));
        expect(mention.name, equals('alice'));
      });
    });

    group('soundCreditFor', () {
      AudioEvent sound({String? title, String? creatorName}) => AudioEvent(
        id: 'sound',
        pubkey: _pubkey,
        createdAt: 0,
        title: title,
        creatorName: creatorName,
      );

      test('credits a sound with a title and an artist', () {
        final credit = SocialStickerData.soundCreditFor(
          sound(title: ' Song ', creatorName: 'Artist'),
        );

        expect(credit?.soundTitle, equals('Song'));
        expect(credit?.soundArtist, equals('Artist'));
      });

      test("credits the artist of a sound from Divine's library", () {
        final credit = SocialStickerData.soundCreditFor(
          AudioEvent(
            id: '${AudioEvent.bundledMarker}_song',
            pubkey: _pubkey,
            createdAt: 0,
            title: 'Song',
            source: 'Artist',
          ),
        );

        expect(credit?.soundArtist, equals('Artist'));
        expect(credit?.soundId, equals('bundled_song'));
        expect(credit?.tapTarget, equals('bundled_song'));
      });

      test('offers each sound once, in order', () {
        final credits = SocialStickerData.soundCreditsFor([
          sound(title: 'Song', creatorName: 'Artist'),
          sound(title: 'Other', creatorName: 'Band'),
          sound(title: 'Song', creatorName: 'Artist'),
          sound(creatorName: 'Nameless'),
        ]);

        expect(credits.map((c) => c.soundTitle), equals(['Song', 'Other']));
      });

      test('credits a sound without an artist by its title', () {
        final credit = SocialStickerData.soundCreditFor(sound(title: 'Song'));

        expect(credit?.soundTitle, equals('Song'));
        expect(credit?.soundArtist, isNull);
        expect(credit?.isComplete, isTrue);
      });

      test('offers no credit for a sound without a title', () {
        expect(
          SocialStickerData.soundCreditFor(sound(creatorName: 'Artist')),
          isNull,
        );
      });
    });

    group('countdown', () {
      test('starts at the full hour after a day from now', () {
        expect(
          SocialStickerData.defaultCountdownEnd(DateTime(2026, 10, 30, 14, 25)),
          equals(DateTime(2026, 10, 31, 15)),
        );
      });

      test('is tapped by its end in Unix seconds and shows its title', () {
        final countdown = SocialStickerData(
          kind: SocialStickerKind.countdown,
          countdownTitle: ' Summer ',
          countdownEnd: DateTime.utc(2027, 6, 21, 18),
        );

        expect(countdown.tapKind, equals(VideoStickerKind.countdown));
        expect(countdown.tapTarget, equals('1813600800'));
        expect(countdown.tapLabel, equals('Summer'));
      });

      test('cannot be placed without a title', () {
        final countdown = SocialStickerData.countdown(now: DateTime(2026));

        expect(countdown.isComplete, isFalse);
        expect(countdown.tapTarget, isNull);
      });
    });

    group('rsvp', () {
      final start = DateTime.utc(2026, 12, 5, 14);
      final rsvp = SocialStickerData.rsvp(
        now: DateTime(2026),
        id: 'skate-1',
      ).copyWith(countdownTitle: ' Skate session ', countdownEnd: start);

      test('starts at the full hour after a day from now, with an id of its '
          'own', () {
        final first = SocialStickerData.rsvp(now: DateTime(2026, 10, 30, 14));
        final second = SocialStickerData.rsvp(now: DateTime(2026, 10, 30, 14));

        expect(first.countdownEnd, equals(DateTime(2026, 10, 31, 15).toUtc()));
        expect(first.rsvpId, isNotEmpty);
        expect(first.rsvpId, isNot(equals(second.rsvpId)));
        expect(first.kind.isInteractiveCard, isTrue);
        expect(first.kind.styles, equals([InfoStickerStyle.light]));
      });

      test('cannot be placed without a title on one line', () {
        expect(
          SocialStickerData.rsvp(now: DateTime(2026)).isComplete,
          isFalse,
        );
        expect(
          rsvp.copyWith(countdownTitle: 'Skate\nsession').isComplete,
          isFalse,
        );
        expect(rsvp.isComplete, isTrue);
      });

      test('is published without an address, its title and start on two '
          'lines', () {
        expect(rsvp.tapKind, equals(VideoStickerKind.rsvp));
        expect(rsvp.tapTarget, isEmpty);
        expect(rsvp.tapLabel, equals('Skate session\n1796479200'));
      });

      test('is published as the calendar event it shows', () {
        expect(
          rsvp.toCalendarEvent(),
          equals(
            CalendarEvent(id: 'skate-1', title: 'Skate session', start: start),
          ),
        );
        expect(
          SocialStickerData.rsvp(now: DateTime(2026)).toCalendarEvent(),
          isNull,
        );
      });

      test('gets new ids throughout a saved state, one per old id', () {
        final hashtag = const SocialStickerData(
          kind: SocialStickerKind.hashtag,
          hashtag: 'summer',
        ).toMeta();
        final saved = <String, dynamic>{
          'references': {
            'a': {
              'exportConfigs': {'meta': rsvp.toMeta()},
            },
            'b': {
              'exportConfigs': {'meta': hashtag},
            },
          },
          'layers': [
            {
              'exportConfigs': {'meta': rsvp.toMeta()},
            },
          ],
        };

        final swapped = SocialStickerData.withNewRsvpIds(
          saved,
          (id) => 'new-$id',
        );

        Map<String, dynamic> metaOf(Object? layer) =>
            ((layer! as Map)['exportConfigs'] as Map)['meta']
                as Map<String, dynamic>;
        final references = swapped['references'] as Map<String, dynamic>;
        final layers = swapped['layers'] as List<dynamic>;
        expect(
          SocialStickerData.fromMeta(metaOf(references['a']))?.rsvpId,
          equals('new-skate-1'),
        );
        expect(
          SocialStickerData.fromMeta(metaOf(layers.single))?.rsvpId,
          equals('new-skate-1'),
        );
        expect(metaOf(references['b']), equals(hashtag));
        expect(
          SocialStickerData.fromMeta(
            metaOf((saved['layers'] as List<dynamic>).single),
          )?.rsvpId,
          equals('skate-1'),
        );
      });

      test('comes back from the tag with the id of its calendar event', () {
        final region = VideoStickerRegion.fromTag([
          'sticker',
          'rsvp',
          '31923:$_pubkey:skate-1',
          '0.5 0.5 0.6 0.3',
          '0',
          '',
          '',
          'light',
          rsvp.tapLabel!,
        ])!;

        expect(
          SocialStickerData.ofRegion(region),
          equals(
            SocialStickerData(
              kind: SocialStickerKind.rsvp,
              countdownTitle: 'Skate session',
              countdownEnd: start,
              rsvpId: 'skate-1',
            ),
          ),
        );
      });
    });

    group('replyTo', () {
      const comment = VideoReplyContext(
        rootEventId:
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
        rootEventKind: 34236,
        rootAuthorPubkey:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        parentCommentId: _pubkey,
        parentAuthorPubkey:
            'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
        replyToName: 'alice',
        replyToText: 'Which one?\n\nThe red  one',
        replyToImageUrl: 'https://divine.video/alice.jpg',
      );

      test('shows the comment it replies to on one line', () {
        final reply = SocialStickerData.replyTo(comment)!;

        expect(reply.replyEventId, equals(_pubkey));
        expect(reply.pubkey, equals(comment.parentAuthorPubkey));
        expect(reply.replyText, equals('Which one? The red one'));
        expect(reply.replyToVideo, isFalse);
        expect(reply.tapLabel, equals('alice\nWhich one? The red one'));
      });

      test('cuts a long comment short', () {
        final reply = SocialStickerData.replyTo(
          VideoReplyContext(
            rootEventId: comment.rootEventId,
            rootEventKind: comment.rootEventKind,
            rootAuthorPubkey: comment.rootAuthorPubkey,
            parentCommentId: _pubkey,
            replyToName: 'alice',
            replyToText: 'ha' * 100,
          ),
        )!;

        expect(
          reply.replyText!.length,
          equals(SocialStickerData.maxReplyTextLength),
        );
        expect(reply.replyText, endsWith('…'));
      });

      test('shows the video it replies to by its thumbnail', () {
        final reply = SocialStickerData.replyTo(
          VideoReplyContext(
            rootEventId: comment.rootEventId,
            rootEventKind: comment.rootEventKind,
            rootAuthorPubkey: comment.rootAuthorPubkey,
            replyToName: 'bob',
            replyToImageUrl: 'https://divine.video/thumb.jpg',
          ),
        )!;

        expect(reply.replyEventId, equals(comment.rootEventId));
        expect(reply.replyText, isNull);
        expect(reply.replyToVideo, isTrue);
        expect(reply.tapTarget, equals(comment.rootEventId));
      });

      test('shows nothing without a name to show', () {
        expect(
          SocialStickerData.replyTo(
            VideoReplyContext(
              rootEventId: comment.rootEventId,
              rootEventKind: comment.rootEventKind,
              rootAuthorPubkey: comment.rootAuthorPubkey,
            ),
          ),
          isNull,
        );
      });
    });

    group('polls', () {
      const quiz = SocialStickerData(
        kind: SocialStickerKind.quiz,
        pollQuestion: ' Vine launched in… ',
        pollOptions: ['2013', ' 2015 '],
        quizAnswer: 0,
      );

      test('needs a question and two to four answers, a quiz its right '
          'one and a slider its emoji', () {
        expect(quiz.isComplete, isTrue);
        expect(
          [
            SocialStickerData.poll(SocialStickerKind.poll),
            quiz.copyWith(pollOptions: ['2013', '  ']),
            quiz.copyWith(pollOptions: ['1', '2', '3', '4', '5']),
            quiz.copyWith(quizAnswer: 2),
            const SocialStickerData(
              kind: SocialStickerKind.slider,
              pollQuestion: 'Hungry?',
            ),
          ].map((sticker) => sticker.isComplete),
          everyElement(isFalse),
        );
        expect(
          SocialStickerData.poll(
            SocialStickerKind.slider,
          ).copyWith(pollQuestion: 'Hungry?').isComplete,
          isTrue,
        );
      });

      test('takes no line break inside its question or an answer, which '
          'would split the label into more answers', () {
        expect(
          [
            quiz.copyWith(pollOptions: ['Pizza\nPasta', 'Burger']),
            quiz.copyWith(pollQuestion: 'Vine\nlaunched in…'),
            SocialStickerData.poll(
              SocialStickerKind.slider,
            ).copyWith(pollQuestion: 'How\nhungry?'),
          ].map((sticker) => sticker.isComplete),
          everyElement(isFalse),
        );
        expect(
          quiz.copyWith(pollOptions: ['2013\n', '2015']).isComplete,
          isTrue,
        );
      });

      test('is published without a poll id, and its question and answers '
          'come back from the tag', () {
        final region = VideoStickerRegion.fromTag(
          VideoStickerRegion(
            kind: quiz.tapKind,
            target: quiz.tapTarget!,
            centerX: 0.5,
            centerY: 0.5,
            width: 0.6,
            height: 0.3,
            style: quiz.style.name,
            label: quiz.tapLabel,
          ).toTag(),
        )!;

        expect(region.kind, equals(VideoStickerKind.quiz));
        expect(region.target, isEmpty);
        expect(
          SocialStickerData.ofRegion(region),
          equals(
            const SocialStickerData(
              kind: SocialStickerKind.quiz,
              pollQuestion: 'Vine launched in…',
              pollOptions: ['2013', '2015'],
            ),
          ),
        );
      });

      test('keeps its question, answers and right answer in a draft', () {
        expect(SocialStickerData.fromMeta(quiz.toMeta()), equals(quiz));
      });

      test('is published as the poll it asks', () {
        expect(
          quiz.toPoll(),
          equals(
            Poll.choice(
              question: 'Vine launched in…',
              answers: const ['2013', '2015'],
              answerIndex: 0,
            ),
          ),
        );
        expect(
          const SocialStickerData(
            kind: SocialStickerKind.slider,
            pollQuestion: 'Hungry?',
            sliderEmoji: '😋',
          ).toPoll(),
          equals(Poll.slider(question: 'Hungry?', emoji: '😋')),
        );
      });
    });

    group('question, Add yours and replies', () {
      const addYours = SocialStickerData(
        kind: SocialStickerKind.addYours,
        prompt: ' Show your desk ',
        hashtag: 'DeskSetup',
      );
      const answer = SocialStickerData(
        kind: SocialStickerKind.addYours,
        prompt: 'Show your desk',
        hashtag: 'desksetup',
        chainRoot: '34236:$_pubkey:desk-1',
      );

      test('take their one white card, like a poll', () {
        for (final kind in [
          SocialStickerKind.question,
          SocialStickerKind.addYours,
          SocialStickerKind.replies,
        ]) {
          expect(kind.isInteractiveCard, isTrue);
          expect(kind.isPoll, isFalse);
          expect(kind.styles, equals([InfoStickerStyle.light]));
        }
        expect(SocialStickerKind.countdown.isInteractiveCard, isFalse);
      });

      test('need what they ask on one line, an Add yours its hashtag', () {
        expect(
          SocialStickerData.interactive(
            SocialStickerKind.question,
            prompt: 'Ask me anything',
          ).isComplete,
          isTrue,
        );
        expect(addYours.isComplete, isTrue);
        expect(
          [
            SocialStickerData.interactive(SocialStickerKind.question),
            SocialStickerData.interactive(
              SocialStickerKind.replies,
              prompt: 'Two\nlines',
            ),
            SocialStickerData.interactive(
              SocialStickerKind.replies,
              prompt: 'x' * (SocialStickerData.maxPromptLength + 1),
            ),
            addYours.copyWith(hashtag: '#'),
          ].map((sticker) => sticker.isComplete),
          everyElement(isFalse),
        );
      });

      test('start an Add yours hashtag from the prompt', () {
        expect(
          SocialStickerData.hashtagForPrompt('Show your desk setup!'),
          equals('showyourdesksetup'),
        );
        expect(SocialStickerData.hashtagForPrompt('!!!'), isNull);
      });

      test('are published by what they ask, and come back from the tag', () {
        for (final sticker in [
          SocialStickerData.interactive(
            SocialStickerKind.question,
            prompt: 'Ask me anything',
          ),
          SocialStickerData.interactive(
            SocialStickerKind.replies,
            prompt: 'Reply with a video',
          ),
          addYours,
          answer,
        ]) {
          final region = VideoStickerRegion.fromTag(
            VideoStickerRegion(
              kind: sticker.tapKind,
              target: sticker.tapTarget!,
              centerX: 0.5,
              centerY: 0.5,
              width: 0.6,
              height: 0.3,
              style: sticker.style.name,
              label: sticker.tapLabel,
            ).toTag(),
          );

          expect(
            SocialStickerData.ofRegion(region!),
            equals(
              SocialStickerData(
                kind: sticker.kind,
                prompt: sticker.prompt?.trim(),
                hashtag: sticker.kind == SocialStickerKind.addYours
                    ? 'desksetup'
                    : null,
                chainRoot: sticker.chainRoot,
              ),
            ),
            reason: sticker.kind.name,
          );
        }
      });

      test('keep who may answer an Add yours or replies sticker in a draft, '
          'and in no other kind', () {
        final restricted = addYours.copyWith(
          audience: VideoStickerAudience.following,
        );

        expect(
          SocialStickerData.fromMeta(restricted.toMeta()),
          equals(restricted),
        );
        expect(restricted.isLeftOutOfFrames, isTrue);
        expect(addYours.isLeftOutOfFrames, isFalse);
        final question = SocialStickerData.interactive(
          SocialStickerKind.question,
          prompt: 'Ask me anything',
        ).copyWith(audience: VideoStickerAudience.creator);
        expect(question.isLeftOutOfFrames, isFalse);
        expect(question.toMeta(), isNot(contains('audience')));
      });

      test('keep a draft out of the frames when it names an audience this '
          'version does not know', () {
        final draft = SocialStickerData.fromMeta({
          ...addYours.toMeta(),
          'audience': 'mutuals',
        });

        expect(draft?.audience, equals(VideoStickerAudience.creator));
        expect(draft?.isLeftOutOfFrames, isTrue);
      });

      test('come back from a tag published without a look when only some '
          'may answer', () {
        final region = VideoStickerRegion.fromTag(
          const VideoStickerRegion(
            kind: VideoStickerKind.replies,
            target: '',
            centerX: 0.5,
            centerY: 0.5,
            width: 0.6,
            height: 0.3,
            label: 'Reply with a video',
            audience: VideoStickerAudience.creator,
          ).toTag(),
        );

        expect(
          SocialStickerData.ofRegion(region!),
          equals(
            const SocialStickerData(
              kind: SocialStickerKind.replies,
              prompt: 'Reply with a video',
              audience: VideoStickerAudience.creator,
            ),
          ),
        );
      });

      test('an Add yours points at its chain, or at nothing on its first '
          'video', () {
        expect(addYours.tapKind, equals(VideoStickerKind.prompt));
        expect(addYours.tapTarget, isEmpty);
        expect(answer.tapTarget, equals('34236:$_pubkey:desk-1'));
        expect(addYours.tapLabel, equals('Show your desk\ndesksetup'));
      });
    });

    group('crew', () {
      final anna = testPubkeyFromSeed(1);
      final tom = testPubkeyFromSeed(2);
      final lia = testPubkeyFromSeed(3);

      SocialStickerPerson person(String pubkey, [String name = 'Someone']) =>
          SocialStickerPerson(pubkey: pubkey, name: name);

      SocialStickerData crew(List<SocialStickerPerson> people) =>
          SocialStickerData(kind: SocialStickerKind.crew, people: people);

      UserProfile profile(
        String pubkey, {
        String? displayName,
        String? picture,
      }) => UserProfile(
        pubkey: pubkey,
        name: 'handle',
        displayName: displayName,
        picture: picture,
        rawData: const {},
        createdAt: DateTime(2026),
        eventId: 'event',
      );

      test('names each person by their name, with their avatar', () {
        final sticker = SocialStickerData.crewOf([
          profile(anna, displayName: 'Anna', picture: ' https://a.jpg '),
          profile(tom, displayName: 'Tom'),
        ]);

        expect(sticker.kind, equals(SocialStickerKind.crew));
        expect(
          sticker.people,
          equals([
            SocialStickerPerson(
              pubkey: anna,
              name: 'Anna',
              pictureUrl: 'https://a.jpg',
            ),
            SocialStickerPerson(pubkey: tom, name: 'Tom'),
          ]),
        );
      });

      test('keeps a name on one line and cuts a long one short', () {
        final person = SocialStickerPerson.of(
          profile(anna, displayName: 'Anna\nvon  ${'Berg' * 10}'),
        );

        expect(person.name, isNot(contains('\n')));
        expect(
          person.name.length,
          equals(SocialStickerPerson.maxNameLength),
        );
        expect(person.name, startsWith('Anna von Berg'));
        expect(person.name, endsWith('…'));
      });

      test('names someone with a blank display name by their handle', () {
        final person = SocialStickerPerson.of(
          profile(anna, displayName: '   '),
        );

        expect(person.name, equals('handle'));
      });

      test('fits ten names made of emoji into the label of a tag', () {
        final people = [
          for (var seed = 1; seed <= VideoStickerRegion.maxCrewSize; seed++)
            SocialStickerPerson.of(
              profile(testPubkeyFromSeed(seed), displayName: '😀' * 24),
            ),
        ];
        final sticker = crew(people);

        expect(people.first.name, endsWith('…'));
        expect(
          people.first.name.length,
          lessThanOrEqualTo(SocialStickerPerson.maxNameUnits),
        );
        expect(sticker.isComplete, isTrue);
        expect(
          VideoStickerRegion.fromTag(
            VideoStickerRegion(
              kind: sticker.tapKind,
              target: sticker.tapTarget!,
              centerX: 0.5,
              centerY: 0.5,
              width: 0.4,
              height: 0.1,
              label: sticker.tapLabel,
            ).toTag(),
          )?.crewPubkeys,
          hasLength(VideoStickerRegion.maxCrewSize),
        );
      });

      test('needs two to ten different people to be placed', () {
        final eleven = [
          for (var seed = 1; seed <= VideoStickerRegion.maxCrewSize + 1; seed++)
            person(testPubkeyFromSeed(seed)),
        ];

        expect(crew([person(anna)]).isComplete, isFalse);
        expect(crew([person(anna), person(anna)]).isComplete, isFalse);
        expect(crew([person(anna), person('npub1nope')]).isComplete, isFalse);
        expect(crew([person(anna), person(tom, ' ')]).isComplete, isFalse);
        expect(crew([person(anna), person(tom)]).isComplete, isTrue);
        expect(crew(eleven.take(10).toList()).isComplete, isTrue);
        expect(crew(eleven).isComplete, isFalse);
      });

      test('is published with every pubkey in full and a name for each', () {
        final sticker = crew([
          person(anna.toUpperCase(), 'Anna'),
          person(tom, 'Tom'),
          person(lia, 'Lia'),
        ]);

        expect(sticker.tapKind, equals(VideoStickerKind.crew));
        expect(sticker.tapTarget, equals('$anna $tom $lia'));
        expect(sticker.tapLabel, equals('Anna\nTom\nLia'));

        final region = VideoStickerRegion.fromTag(
          VideoStickerRegion(
            kind: sticker.tapKind,
            target: sticker.tapTarget!,
            centerX: 0.5,
            centerY: 0.5,
            width: 0.4,
            height: 0.1,
            label: sticker.tapLabel,
          ).toTag(),
        );

        expect(region?.crewPubkeys, equals([anna, tom, lia]));
        expect(region?.labelLines, equals(['Anna', 'Tom', 'Lia']));
      });

      test('is never drawn again over the frames: its avatars are not in '
          'the tag', () {
        final sticker = crew([person(anna, 'Anna'), person(tom, 'Tom')]);

        expect(sticker.canBeRedrawn(emojiFontLoaded: true), isFalse);
        expect(
          SocialStickerData.ofRegion(
            VideoStickerRegion(
              kind: VideoStickerKind.crew,
              target: sticker.tapTarget!,
              centerX: 0.5,
              centerY: 0.5,
              width: 0.4,
              height: 0.1,
              style: 'light',
              label: sticker.tapLabel,
            ),
          ),
          isNull,
        );
      });

      test('takes a pill look, and is no interactive card', () {
        expect(SocialStickerKind.crew.styles, equals(InfoStickerStyle.pills));
        expect(SocialStickerKind.crew.isInteractiveCard, isFalse);
      });
    });

    group('withLyric', () {
      test('drops a blank line of lyrics', () {
        const credit = SocialStickerData(
          kind: SocialStickerKind.soundCredit,
          soundTitle: 'Song',
          soundArtist: 'Artist',
          lyric: 'A line',
        );

        expect(credit.withLyric('  ').lyric, isNull);
      });
    });

    group('playlist', () {
      CuratedList list({
        String id = 'recipes',
        String? pubkey,
        String name = 'All my recipes',
        bool isPublic = true,
        DateTime? updatedAt,
      }) => CuratedList(
        id: id,
        pubkey: pubkey,
        name: name,
        videoEventIds: const [],
        createdAt: DateTime.utc(2026),
        updatedAt: updatedAt ?? DateTime.utc(2026),
        isPublic: isPublic,
      );

      test("points to a list by its own author, or by the owner's key", () {
        final own = SocialStickerData.playlistOf(
          list(),
          owner: _pubkey.toUpperCase(),
          style: InfoStickerStyle.brand,
        );
        final authored = SocialStickerData.playlistOf(
          list(pubkey: _pubkey.toUpperCase()),
          owner: 'unused',
        );

        expect(own.playlistAddress, equals('30005:$_pubkey:recipes'));
        expect(own.style, equals(InfoStickerStyle.brand));
        expect(authored.playlistAddress, equals('30005:$_pubkey:recipes'));
      });

      test("shows the list's name on one line, cut to fit", () {
        final long = SocialStickerData.playlistOf(
          list(name: '  Every\nsingle ${'recipe ' * 10}'),
          owner: _pubkey,
        );

        expect(long.playlistTitle, startsWith('Every single recipe'));
        expect(
          long.playlistTitle!.length,
          lessThanOrEqualTo(SocialStickerData.maxPlaylistTitleLength),
        );
        expect(long.isComplete, isTrue);
      });

      test('publishes its list as the target and its title as the label', () {
        final playlist = SocialStickerData.playlistOf(list(), owner: _pubkey);

        expect(playlist.tapKind, equals(VideoStickerKind.playlist));
        expect(playlist.tapTarget, equals('30005:$_pubkey:recipes'));
        expect(playlist.tapLabel, equals('All my recipes'));
        expect(
          SocialStickerData.ofRegion(
            VideoStickerRegion(
              kind: playlist.tapKind,
              target: playlist.tapTarget!,
              centerX: 0.5,
              centerY: 0.5,
              width: 0.4,
              height: 0.05,
              style: playlist.style.name,
              label: playlist.tapLabel,
            ),
          ),
          equals(playlist),
        );
      });

      test('is not placed without a list or a title', () {
        final playlist = SocialStickerData.playlistOf(list(), owner: _pubkey);

        expect(
          const SocialStickerData(kind: SocialStickerKind.playlist).isComplete,
          isFalse,
        );
        expect(playlist.copyWith(playlistTitle: ' ').isComplete, isFalse);
        expect(playlist.copyWith(playlistTitle: ' ').tapTarget, isNull);
        expect(
          const SocialStickerData(
            kind: SocialStickerKind.playlist,
            playlistAddress: '30000:$_pubkey:recipes',
            playlistTitle: 'All my recipes',
          ).isComplete,
          isFalse,
        );
      });

      test('offers the public lists first, the most recently changed first, '
          'then the private ones', () {
        final older = list(id: 'older', updatedAt: DateTime.utc(2026));
        final newer = list(id: 'newer', updatedAt: DateTime.utc(2026, 2));
        final private = list(
          id: 'private',
          isPublic: false,
          updatedAt: DateTime.utc(2026, 3),
        );
        final olderPrivate = list(id: 'old-private', isPublic: false);

        expect(
          SocialStickerData.playlistChoices([
            older,
            olderPrivate,
            private,
            newer,
          ]),
          equals([newer, older, private, olderPrivate]),
        );
        expect(SocialStickerData.canPointTo(newer), isTrue);
        expect(SocialStickerData.canPointTo(private), isFalse);
      });
    });

    group('challenge', () {
      late SyntheticSigner organizer;

      setUp(() => organizer = SyntheticSigner());

      NostrEvent definition({
        String title = 'Loop challenge',
        String identifier = 'loop:2026',
      }) => NostrEvent.fromJson(
        organizer.definition(title: title, identifier: identifier),
      );

      test('points to the challenge its signed definition defines', () {
        final challenge = SocialStickerData.challengeOf(
          definition(),
          style: InfoStickerStyle.brand,
        );

        expect(challenge?.kind, equals(SocialStickerKind.challenge));
        expect(
          challenge?.challengeAddress,
          equals('31923:${organizer.pubkey}:loop:2026'),
        );
        expect(challenge?.challengeTitle, equals('Loop challenge'));
        expect(challenge?.style, equals(InfoStickerStyle.brand));
        expect(challenge?.isComplete, isTrue);
      });

      test("shows the challenge's title on one line, cut to fit", () {
        final challenge = SocialStickerData.challengeOf(
          definition(title: '  The\nlongest ${'loop ' * 20}'),
        );

        expect(challenge?.challengeTitle, startsWith('The longest loop'));
        expect(challenge?.challengeTitle, endsWith('…'));
        expect(
          challenge!.challengeTitle!.length,
          equals(SocialStickerData.maxChallengeTitleLength),
        );
        expect(challenge.isComplete, isTrue);
      });

      test('cuts a title of long emoji to what a sticker tag holds', () {
        // One character to a reader, eleven code units in the tag.
        const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}\u200D\u{1F466}';
        final challenge = SocialStickerData.challengeOf(
          definition(title: family * 40),
        );

        expect(challenge?.challengeTitle, startsWith(family));
        expect(challenge?.challengeTitle, endsWith('$family…'));
        expect(challenge?.isComplete, isTrue);
        expect(challenge?.tapTarget, isNotNull);
      });

      for (final (reason, identifier) in [
        ('too long for a sticker tag', 'l' * 240),
        ('too long for an naddr', 'é' * 128),
        ('on two lines', 'loop\n2026'),
        ('a reader would trim', 'loop '),
        ('of only a space', ' '),
      ]) {
        test('is no sticker for a challenge whose d-tag is $reason', () {
          final event = definition(identifier: identifier);
          expect(
            parseChallengeEvent(event).value,
            isA<ChallengeDefinition>(),
            reason: 'only the sticker cannot name this challenge',
          );

          expect(SocialStickerData.challengeOf(event), isNull);
        });
      }

      test('keeps its challenge when its look changes', () {
        final challenge = SocialStickerData.challengeOf(definition())!;

        final restyled = challenge.copyWith(style: InfoStickerStyle.brand);

        expect(restyled.style, equals(InfoStickerStyle.brand));
        expect(restyled.tapTarget, equals(challenge.tapTarget));
        expect(restyled.tapLabel, equals(challenge.tapLabel));
      });

      test('is no sticker for a calendar event that defines no challenge', () {
        // An RSVP's event has the same kind, but no challenge's rules.
        final event = NostrEvent.fromJson(
          organizer.sign(
            tags: [
              ['d', 'skate-1'],
              ['title', 'Skate session'],
              ['start', '1796479200'],
            ],
          ),
        );

        expect(SocialStickerData.challengeOf(event), isNull);
      });

      test(
        'publishes its challenge as the target and its title as the label',
        () {
          final challenge = SocialStickerData.challengeOf(definition())!;

          expect(challenge.tapKind, equals(VideoStickerKind.challenge));
          expect(
            challenge.tapTarget,
            equals('31923:${organizer.pubkey}:loop:2026'),
          );
          expect(challenge.tapLabel, equals('Loop challenge'));
          expect(
            SocialStickerData.ofRegion(
              VideoStickerRegion(
                kind: challenge.tapKind,
                target: challenge.tapTarget!,
                centerX: 0.5,
                centerY: 0.5,
                width: 0.4,
                height: 0.05,
                style: challenge.style.name,
                label: challenge.tapLabel,
              ),
            ),
            equals(challenge),
          );
        },
      );

      test('is not placed without a challenge or its title on a line', () {
        expect(
          const SocialStickerData(kind: SocialStickerKind.challenge).isComplete,
          isFalse,
        );
        for (final (address, title) in [
          ('30005:$_pubkey:loop', 'Loop challenge'),
          ('31923:$_pubkey:loop', ' '),
          ('31923:$_pubkey:loop', 'Loop\nchallenge'),
          ('31923:$_pubkey:loop', 'l' * 41),
        ]) {
          final sticker = SocialStickerData(
            kind: SocialStickerKind.challenge,
            challengeAddress: address,
            challengeTitle: title,
          );
          expect(sticker.isComplete, isFalse, reason: '$address $title');
          expect(sticker.tapTarget, isNull, reason: '$address $title');
        }
      });

      test('adds nothing to the post', () {
        final credits = SocialStickerCredits.of([
          _layer(SocialStickerData.challengeOf(definition())!.toMeta()),
        ]);

        expect(credits, equals(const SocialStickerCredits()));
      });
    });
  });

  group(SocialStickerCredits, () {
    final hashtag = _layer(
      const SocialStickerData(
        kind: SocialStickerKind.hashtag,
        hashtag: 'summer',
      ).toMeta(),
    );
    final mention = _layer(
      SocialStickerData(
        kind: SocialStickerKind.mention,
        pubkey: _pubkey.toUpperCase(),
        name: 'alice',
      ).toMeta(),
    );
    final soundCredit = _layer(
      const SocialStickerData(
        kind: SocialStickerKind.soundCredit,
        soundTitle: 'Song',
        soundArtist: 'Artist',
      ).toMeta(),
    );

    final link = _layer(
      const SocialStickerData(
        kind: SocialStickerKind.link,
        url: 'https://divine.video/',
      ).toMeta(),
    );

    group('of', () {
      test('mentions every person on a crew, once each', () {
        final anna = testPubkeyFromSeed(1);
        final credits = SocialStickerCredits.of([
          mention,
          _layer(
            SocialStickerData(
              kind: SocialStickerKind.crew,
              people: [
                SocialStickerPerson(pubkey: anna.toUpperCase(), name: 'Anna'),
                const SocialStickerPerson(pubkey: _pubkey, name: 'alice'),
              ],
            ).toMeta(),
          ),
          // One person is no crew yet, and mentions no one.
          _layer(
            SocialStickerData(
              kind: SocialStickerKind.crew,
              people: [
                SocialStickerPerson(pubkey: testPubkeyFromSeed(2), name: 'T'),
              ],
            ).toMeta(),
          ),
        ]);

        expect(credits.mentionPubkeys, equals({_pubkey, anna}));
      });

      test('collects the hashtags, mentioned public keys and links', () {
        final credits = SocialStickerCredits.of([
          hashtag,
          mention,
          link,
          soundCredit,
        ]);

        expect(credits.hashtags, equals({'summer'}));
        expect(credits.mentionPubkeys, equals({_pubkey}));
        expect(credits.links, equals({'https://divine.video/'}));
        expect(credits.poll, isNull);
      });

      test('carries the calendar event of the first RSVP sticker', () {
        SocialStickerData rsvp(String title) => SocialStickerData(
          kind: SocialStickerKind.rsvp,
          countdownTitle: title,
          countdownEnd: DateTime.utc(2026, 12, 5, 14),
          rsvpId: title,
        );

        final credits = SocialStickerCredits.of([
          _layer(rsvp('First').toMeta()),
          _layer(rsvp('Second').toMeta()),
        ]);

        expect(credits.calendarEvent?.title, equals('First'));
        expect(credits.hashtags, isEmpty);
      });

      test('carries the poll of the first poll sticker', () {
        SocialStickerData poll(String question) => SocialStickerData(
          kind: SocialStickerKind.poll,
          pollQuestion: question,
          pollOptions: const ['Red', 'Blue'],
        );

        final credits = SocialStickerCredits.of([
          _layer(poll('First?').toMeta()),
          _layer(poll('Second?').toMeta()),
        ]);

        expect(credits.poll?.question, equals('First?'));
      });

      test("adds an Add yours's hashtag, and nothing for a question or a "
          'replies sticker', () {
        final credits = SocialStickerCredits.of([
          _layer(
            const SocialStickerData(
              kind: SocialStickerKind.addYours,
              prompt: 'Show your desk',
              hashtag: 'desksetup',
            ).toMeta(),
          ),
          _layer(
            SocialStickerData.interactive(
              SocialStickerKind.question,
              prompt: 'Ask me anything',
            ).toMeta(),
          ),
          _layer(
            SocialStickerData.interactive(
              SocialStickerKind.replies,
              prompt: 'Reply with a video',
            ).toMeta(),
          ),
        ]);

        expect(credits.hashtags, equals({'desksetup'}));
        expect(credits.mentionPubkeys, isEmpty);
        expect(credits.poll, isNull);
      });

      test('adds nothing for a playlist', () {
        final credits = SocialStickerCredits.of([
          _layer(
            const SocialStickerData(
              kind: SocialStickerKind.playlist,
              playlistAddress: '30005:$_pubkey:recipes',
              playlistTitle: 'All my recipes',
            ).toMeta(),
          ),
        ]);

        expect(credits, equals(const SocialStickerCredits()));
      });
    });

    group('hashtagsWith', () {
      test("keeps the stickers' hashtags when the post has too many", () {
        final credits = SocialStickerCredits.of([hashtag]);
        final tags = [for (var i = 0; i < 10; i++) 'tag$i'];

        final published = credits.hashtagsWith(tags);

        expect(published, hasLength(10));
        expect(published.first, equals('summer'));
        expect(published, isNot(contains('tag9')));
      });
    });
  });
}
