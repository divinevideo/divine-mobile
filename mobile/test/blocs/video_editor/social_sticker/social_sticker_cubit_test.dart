// ABOUTME: Tests the social sticker cubit: whom a mention or crew may name,
// ABOUTME: the hashtag and its limit, the link, sound, countdown and poll.

import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show CuratedList, UserProfile, VideoStickerRegion;
import 'package:openvine/blocs/video_editor/social_sticker/social_sticker_cubit.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';

import '../../../helpers/test_pubkeys.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

const _pubkey =
    'a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2';

UserProfile _profile({String pubkey = _pubkey, String name = 'alice'}) =>
    UserProfile(
      pubkey: pubkey,
      name: name,
      rawData: const {},
      createdAt: DateTime(2026),
      eventId: 'event',
    );

void main() {
  group(SocialStickerCubit, () {
    late _MockContentBlocklistRepository blocklistRepository;

    setUp(() {
      blocklistRepository = _MockContentBlocklistRepository();
      when(() => blocklistRepository.isBlocked(any())).thenReturn(false);
      when(() => blocklistRepository.hasBlockedUs(any())).thenReturn(false);
      when(() => blocklistRepository.hasMutedUs(any())).thenReturn(false);
    });

    SocialStickerCubit build(
      SocialStickerData initial, {
      Set<String> otherHashtags = const {},
      List<SocialStickerData> soundChoices = const [],
    }) => SocialStickerCubit(
      initial: initial,
      blocklistRepository: blocklistRepository,
      otherHashtags: otherHashtags,
      soundChoices: soundChoices,
    );

    group('initial state', () {
      test('starts a mention of a blocked person without them', () {
        when(() => blocklistRepository.hasMutedUs(_pubkey)).thenReturn(true);

        final cubit = build(
          const SocialStickerData(
            kind: SocialStickerKind.mention,
            style: InfoStickerStyle.neon,
            pubkey: _pubkey,
            name: 'alice',
          ),
        );
        addTearDown(cubit.close);

        expect(cubit.state.personBlocked, isTrue);
        expect(cubit.state.data.pubkey, isNull);
        expect(cubit.state.data.style, equals(InfoStickerStyle.neon));
        expect(cubit.state.canConfirm, isFalse);
      });
    });

    group('personPicked', () {
      blocTest<SocialStickerCubit, SocialStickerState>(
        'mentions the person by their handle',
        build: () =>
            build(const SocialStickerData(kind: SocialStickerKind.mention)),
        act: (cubit) => cubit.personPicked(_profile()),
        expect: () => [
          isA<SocialStickerState>()
              .having((s) => s.data.pubkey, 'pubkey', _pubkey)
              .having((s) => s.data.name, 'name', 'alice')
              .having((s) => s.canConfirm, 'canConfirm', isTrue),
        ],
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'keeps the sticker and flags a person the creator blocked',
        setUp: () =>
            when(() => blocklistRepository.isBlocked(_pubkey)).thenReturn(true),
        build: () =>
            build(const SocialStickerData(kind: SocialStickerKind.mention)),
        act: (cubit) => cubit.personPicked(_profile()),
        expect: () => [
          const SocialStickerState(
            data: SocialStickerData(kind: SocialStickerKind.mention),
            personBlocked: true,
          ),
        ],
      );
    });

    group('crew', () {
      final anna = testPubkeyFromSeed(1);
      final tom = testPubkeyFromSeed(2);
      final lia = testPubkeyFromSeed(3);

      SocialStickerData crewOf(List<String> pubkeys) => SocialStickerData(
        kind: SocialStickerKind.crew,
        people: [
          for (final pubkey in pubkeys)
            SocialStickerPerson(pubkey: pubkey, name: 'Someone'),
        ],
      );

      List<String> pubkeysOf(SocialStickerState state) => [
        for (final person in state.data.people) person.pubkey,
      ];

      test('starts without whoever on it the creator cannot mention', () {
        when(() => blocklistRepository.hasBlockedUs(tom)).thenReturn(true);

        final cubit = build(crewOf([anna, tom, lia]));
        addTearDown(cubit.close);

        expect(pubkeysOf(cubit.state), equals([anna, lia]));
        expect(cubit.state.personBlocked, isTrue);
      });

      blocTest<SocialStickerCubit, SocialStickerState>(
        'adds people after whoever is on it, and can be placed with two',
        build: () => build(crewOf([anna])),
        act: (cubit) => cubit.crewPersonAdded(_profile(pubkey: tom)),
        expect: () => [
          isA<SocialStickerState>()
              .having(pubkeysOf, 'pubkeys', [anna, tom])
              .having((s) => s.data.people.last.name, 'name', 'alice')
              .having((s) => s.canConfirm, 'canConfirm', isTrue),
        ],
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'cannot be placed with one person',
        build: () => build(crewOf([anna, tom])),
        act: (cubit) => cubit.crewPersonRemoved(tom),
        expect: () => [
          isA<SocialStickerState>()
              .having(pubkeysOf, 'pubkeys', [anna])
              .having((s) => s.canConfirm, 'canConfirm', isFalse),
        ],
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'moves someone to another place on the crew',
        build: () => build(crewOf([anna, tom, lia])),
        act: (cubit) => cubit.crewPersonMoved(2, 0),
        expect: () => [
          isA<SocialStickerState>().having(pubkeysOf, 'pubkeys', [
            lia,
            anna,
            tom,
          ]),
        ],
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'stays as it is when someone is dropped back in their place',
        build: () => build(crewOf([anna, tom])),
        act: (cubit) => cubit.crewPersonMoved(1, 1),
        expect: () => const <SocialStickerState>[],
        verify: (cubit) => expect(pubkeysOf(cubit.state), equals([anna, tom])),
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'adds no one twice',
        build: () => build(crewOf([anna, tom])),
        act: (cubit) =>
            cubit.crewPersonAdded(_profile(pubkey: anna.toUpperCase())),
        expect: () => const <SocialStickerState>[],
        verify: (cubit) => expect(pubkeysOf(cubit.state), equals([anna, tom])),
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'keeps the crew and flags a person who muted the creator',
        setUp: () =>
            when(() => blocklistRepository.hasMutedUs(lia)).thenReturn(true),
        build: () => build(crewOf([anna, tom])),
        act: (cubit) => cubit.crewPersonAdded(_profile(pubkey: lia)),
        expect: () => [
          isA<SocialStickerState>()
              .having(pubkeysOf, 'pubkeys', [anna, tom])
              .having((s) => s.personBlocked, 'personBlocked', isTrue),
        ],
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'adds no one past the most a crew can name',
        build: () => build(
          crewOf([
            for (var seed = 1; seed <= VideoStickerRegion.maxCrewSize; seed++)
              testPubkeyFromSeed(seed),
          ]),
        ),
        act: (cubit) => cubit.crewPersonAdded(
          _profile(
            pubkey: testPubkeyFromSeed(VideoStickerRegion.maxCrewSize + 1),
          ),
        ),
        expect: () => const <SocialStickerState>[],
        verify: (cubit) {
          expect(cubit.state.isCrewFull, isTrue);
          expect(
            cubit.state.data.people,
            hasLength(VideoStickerRegion.maxCrewSize),
          );
        },
      );
    });

    group('hashtagChanged', () {
      blocTest<SocialStickerCubit, SocialStickerState>(
        'keeps the hashtag the way it would be published',
        build: () =>
            build(const SocialStickerData(kind: SocialStickerKind.hashtag)),
        act: (cubit) => cubit.hashtagChanged('SummerVibes'),
        expect: () => [
          isA<SocialStickerState>().having(
            (s) => s.data.hashtag,
            'hashtag',
            'summervibes',
          ),
        ],
      );

      final fullPost = {for (var i = 0; i < 10; i++) 'tag$i'};

      blocTest<SocialStickerCubit, SocialStickerState>(
        'cannot add an eleventh hashtag to the post',
        build: () => build(
          const SocialStickerData(kind: SocialStickerKind.hashtag),
          otherHashtags: fullPost,
        ),
        act: (cubit) => cubit.hashtagChanged('summer'),
        verify: (cubit) {
          expect(cubit.state.isOverHashtagLimit, isTrue);
          expect(cubit.state.canConfirm, isFalse);
        },
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'can show a hashtag the full post carries already',
        build: () => build(
          const SocialStickerData(kind: SocialStickerKind.hashtag),
          otherHashtags: fullPost,
        ),
        act: (cubit) => cubit.hashtagChanged('tag3'),
        verify: (cubit) => expect(cubit.state.canConfirm, isTrue),
      );
    });

    group('linkChanged', () {
      blocTest<SocialStickerCubit, SocialStickerState>(
        'points the link to the typed address',
        build: () =>
            build(const SocialStickerData(kind: SocialStickerKind.link)),
        act: (cubit) => cubit.linkChanged(url: 'divine.video', title: ''),
        verify: (cubit) {
          expect(cubit.state.data.url, equals('https://divine.video'));
          expect(cubit.state.canConfirm, isTrue);
        },
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'cannot place text that is no web address',
        build: () =>
            build(const SocialStickerData(kind: SocialStickerKind.link)),
        act: (cubit) => cubit.linkChanged(url: 'not an address', title: 'x'),
        verify: (cubit) => expect(cubit.state.canConfirm, isFalse),
      );
    });

    group('playlist', () {
      final list = CuratedList(
        id: 'recipes',
        name: 'All my recipes',
        videoEventIds: const [],
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'points the playlist to the picked list, in the look it had',
        build: () => build(
          const SocialStickerData(
            kind: SocialStickerKind.playlist,
            style: InfoStickerStyle.brand,
          ),
        ),
        act: (cubit) => cubit.playlistPicked(list, owner: _pubkey),
        verify: (cubit) {
          expect(
            cubit.state.data.playlistAddress,
            equals('30005:$_pubkey:recipes'),
          );
          expect(cubit.state.data.playlistTitle, equals('All my recipes'));
          expect(cubit.state.data.style, equals(InfoStickerStyle.brand));
          expect(cubit.state.canConfirm, isTrue);
        },
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'points the playlist to the list just made',
        build: () => build(
          const SocialStickerData(kind: SocialStickerKind.playlist),
        ),
        act: (cubit) => cubit.playlistCreated(
          before: [list],
          after: [
            list,
            list.copyWith(id: 'soups', name: 'Soups'),
          ],
          owner: _pubkey,
        ),
        verify: (cubit) {
          expect(
            cubit.state.data.playlistAddress,
            equals('30005:$_pubkey:soups'),
          );
          expect(cubit.state.data.playlistTitle, equals('Soups'));
        },
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'leaves the playlist when no single public list was made',
        build: () => build(
          const SocialStickerData(kind: SocialStickerKind.playlist),
        ),
        act: (cubit) => cubit
          ..playlistCreated(before: [list], after: [list], owner: _pubkey)
          ..playlistCreated(
            before: const [],
            after: [
              list,
              list.copyWith(id: 'soups'),
            ],
            owner: _pubkey,
          )
          ..playlistCreated(
            before: const [],
            after: [list.copyWith(isPublic: false)],
            owner: _pubkey,
          ),
        expect: () => const <SocialStickerState>[],
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'shows the typed title, and cannot place a blank one',
        build: () => build(
          SocialStickerData.playlistOf(list, owner: _pubkey),
        ),
        act: (cubit) => cubit
          ..playlistTitleChanged(' Soups ')
          ..playlistTitleChanged('  '),
        expect: () => [
          isA<SocialStickerState>()
              .having((s) => s.data.playlistTitle, 'title', 'Soups')
              .having((s) => s.canConfirm, 'canConfirm', isTrue),
          isA<SocialStickerState>()
              .having((s) => s.data.playlistTitle, 'title', isEmpty)
              .having((s) => s.canConfirm, 'canConfirm', isFalse),
        ],
      );
    });

    group('soundPicked', () {
      const song = SocialStickerData(
        kind: SocialStickerKind.soundCredit,
        soundTitle: 'Song',
        soundArtist: 'Artist',
      );
      const other = SocialStickerData(
        kind: SocialStickerKind.soundCredit,
        soundTitle: 'Other',
        soundArtist: 'Band',
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'drops the artist and page id of the sound it credited before',
        build: () => build(
          song.copyWith(),
          soundChoices: const [
            SocialStickerData(
              kind: SocialStickerKind.soundCredit,
              soundTitle: 'Song',
              soundArtist: 'Artist',
              soundId: 'bundled_song',
            ),
            SocialStickerData(
              kind: SocialStickerKind.soundCredit,
              soundTitle: 'Untitled',
            ),
          ],
        ),
        act: (cubit) => cubit.soundPicked(
          const SocialStickerData(
            kind: SocialStickerKind.soundCredit,
            soundTitle: 'Untitled',
          ),
        ),
        expect: () => [
          isA<SocialStickerState>()
              .having((s) => s.data.soundTitle, 'soundTitle', 'Untitled')
              .having((s) => s.data.soundArtist, 'soundArtist', isNull)
              .having((s) => s.data.soundId, 'soundId', isNull),
        ],
      );

      test('keeps the credited sound a choice when it left the video', () {
        final cubit = build(song, soundChoices: const [other]);
        addTearDown(cubit.close);

        expect(cubit.state.soundChoices, equals(const [song, other]));
      });

      blocTest<SocialStickerCubit, SocialStickerState>(
        'credits another sound in the same design with the same lyrics',
        build: () => build(
          song.copyWith(
            soundDesign: SocialStickerSoundDesign.vinyl,
            lyric: 'A line',
          ),
          soundChoices: const [song, other],
        ),
        act: (cubit) => cubit.soundPicked(other),
        expect: () => [
          isA<SocialStickerState>().having(
            (s) => s.data,
            'data',
            other.copyWith(
              soundDesign: SocialStickerSoundDesign.vinyl,
              lyric: 'A line',
            ),
          ),
        ],
      );
    });

    group('lyricChanged', () {
      blocTest<SocialStickerCubit, SocialStickerState>(
        'adds a line of lyrics and drops it again when cleared',
        build: () => build(
          const SocialStickerData(
            kind: SocialStickerKind.soundCredit,
            soundTitle: 'Song',
            soundArtist: 'Artist',
          ),
        ),
        act: (cubit) => cubit
          ..lyricChanged('A line ')
          ..lyricChanged(''),
        expect: () => [
          isA<SocialStickerState>().having(
            (s) => s.data.lyric,
            'lyric',
            'A line',
          ),
          isA<SocialStickerState>().having((s) => s.data.lyric, 'lyric', null),
        ],
      );
    });

    group('countdown', () {
      blocTest<SocialStickerCubit, SocialStickerState>(
        'can be placed once it has a title and a moment still to come',
        build: () => build(SocialStickerData.countdown(now: DateTime.now())),
        act: (cubit) => cubit
          ..countdownTitleChanged(' Summer ')
          ..countdownEndChanged(
            DateTime.now().subtract(const Duration(days: 1)),
          )
          ..countdownEndChanged(DateTime.now().add(const Duration(days: 30))),
        expect: () => [
          isA<SocialStickerState>()
              .having((s) => s.data.countdownTitle, 'title', 'Summer')
              .having((s) => s.canConfirm, 'canConfirm', isTrue),
          isA<SocialStickerState>()
              .having((s) => s.isCountdownOver, 'isCountdownOver', isTrue)
              .having((s) => s.canConfirm, 'canConfirm', isFalse),
          isA<SocialStickerState>()
              .having((s) => s.isCountdownOver, 'isCountdownOver', isFalse)
              .having((s) => s.canConfirm, 'canConfirm', isTrue),
        ],
      );
    });

    group('poll', () {
      blocTest<SocialStickerCubit, SocialStickerState>(
        'asks the question typed with the answers typed, up to four',
        build: () => build(SocialStickerData.poll(SocialStickerKind.poll)),
        act: (cubit) => cubit
          ..pollQuestionChanged('Which one?')
          ..pollOptionChanged(0, 'Red')
          ..pollOptionChanged(1, 'Blue')
          ..pollOptionAdded()
          ..pollOptionAdded()
          ..pollOptionAdded(),
        verify: (cubit) {
          expect(cubit.state.data.pollOptions, equals(['Red', 'Blue', '', '']));
          expect(cubit.state.canConfirm, isFalse);
        },
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        "keeps a quiz's right answer on the answer it was when another one "
        'is removed',
        build: () => build(
          const SocialStickerData(
            kind: SocialStickerKind.quiz,
            pollQuestion: 'Vine launched in…',
            pollOptions: ['2011', '2012', '2013'],
            quizAnswer: 2,
          ),
        ),
        act: (cubit) => cubit.pollOptionRemoved(0),
        verify: (cubit) {
          expect(cubit.state.data.pollOptions, equals(['2012', '2013']));
          expect(cubit.state.data.quizAnswer, equals(1));
        },
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'moves the right answer to the first when it is removed, and keeps '
        'two answers at least',
        build: () => build(
          const SocialStickerData(
            kind: SocialStickerKind.quiz,
            pollQuestion: 'Vine launched in…',
            pollOptions: ['2012', '2013', '2015'],
            quizAnswer: 1,
          ),
        ),
        act: (cubit) => cubit
          ..pollOptionRemoved(1)
          ..pollOptionRemoved(0),
        verify: (cubit) {
          expect(cubit.state.data.pollOptions, equals(['2012', '2015']));
          expect(cubit.state.data.quizAnswer, equals(0));
        },
      );
    });

    group('promptChanged', () {
      blocTest<SocialStickerCubit, SocialStickerState>(
        'asks a question in its own words',
        build: () => build(
          SocialStickerData.interactive(
            SocialStickerKind.question,
            prompt: 'Ask me anything',
          ),
        ),
        act: (cubit) => cubit.promptChanged('What should I cook?'),
        verify: (cubit) {
          expect(cubit.state.data.prompt, equals('What should I cook?'));
          expect(cubit.state.canConfirm, isTrue);
        },
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        "keeps an Add yours's hashtag following its prompt",
        build: () =>
            build(SocialStickerData.interactive(SocialStickerKind.addYours)),
        act: (cubit) => cubit
          ..promptChanged('Show your')
          ..promptChanged('Show your desk'),
        verify: (cubit) {
          expect(cubit.state.data.hashtag, equals('showyourdesk'));
          expect(cubit.state.canConfirm, isTrue);
        },
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        "keeps an answer's chain hashtag when its prompt is edited",
        build: () => build(
          const SocialStickerData(
            kind: SocialStickerKind.addYours,
            prompt: 'Show your desk setup',
            hashtag: 'showyourdesksetup',
            chainRoot: '34236:pubkey:chain',
          ),
        ),
        // The hashtag is how the chain counts this answer, so a new prompt
        // must not take the video out of the chain.
        act: (cubit) => cubit.promptChanged('Show your desk'),
        verify: (cubit) {
          expect(cubit.state.data.prompt, equals('Show your desk'));
          expect(cubit.state.data.hashtag, equals('showyourdesksetup'));
        },
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'leaves a hashtag the creator wrote alone',
        build: () =>
            build(SocialStickerData.interactive(SocialStickerKind.addYours)),
        act: (cubit) => cubit
          ..promptChanged('Show your desk')
          ..promptHashtagChanged('#Desks')
          ..promptChanged('Show your desk setup'),
        verify: (cubit) => expect(cubit.state.data.hashtag, equals('desks')),
      );

      blocTest<SocialStickerCubit, SocialStickerState>(
        'cannot place an Add yours whose hashtag takes the post past the '
        'most a video carries',
        build: () => build(
          const SocialStickerData(
            kind: SocialStickerKind.addYours,
            prompt: 'Show your desk',
            hashtag: 'desksetup',
          ),
          otherHashtags: {
            for (var i = 0; i < HashtagExtractor.maxHashtagsPerVideo; i++)
              'tag$i',
          },
        ),
        act: (cubit) => cubit.promptChanged('Show your desk'),
        verify: (cubit) {
          expect(cubit.state.isOverHashtagLimit, isTrue);
          expect(cubit.state.canConfirm, isFalse);
        },
      );
    });
  });
}
