import 'dart:math';

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show SoundKind, audioEventKind;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:sounds_repository/sounds_repository.dart';
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

const _pubkey =
    'c3d4e5f6789012345678901234567890abcdef1234567890123456789012ab12';

/// A distinct event id for sound [n].
String _id(int n) => n.toRadixString(16).padLeft(64, '0');

/// A hit Funnelcake found, carrying its signed sound event.
SoundStats _hit(int n, {int usageCount = 0}) => SoundStats(
  id: _id(n),
  pubkey: _pubkey,
  title: 'Sound $n',
  createdAt: DateTime.utc(2026),
  usageCount: usageCount,
  event: Event.fromJson({
    'id': _id(n),
    'pubkey': _pubkey,
    'kind': audioEventKind,
    'tags': [
      ['url', 'https://media.divine.video/$n'],
      ['m', 'audio/mp4'],
      ['title', 'Sound $n'],
    ],
    'content': '',
    'created_at': 1795588632,
    'sig': '',
  }),
);

void main() {
  group('SoundsRepository', () {
    late _MockFunnelcakeApiClient funnelcake;
    late SoundsRepository repository;

    setUpAll(() => registerFallbackValue(SoundKind.music));

    setUp(() {
      funnelcake = _MockFunnelcakeApiClient();
      when(() => funnelcake.isAvailable).thenReturn(true);
      repository = SoundsRepository(
        nostrClient: _MockNostrClient(),
        funnelcakeApiClient: funnelcake,
        random: Random(1),
      );
      addTearDown(repository.dispose);
    });

    /// Answers a search for [query] with [hits].
    void answer(String query, List<SoundStats> hits) {
      when(
        () => funnelcake.searchSounds(
          query: query,
          kind: any(named: 'kind'),
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
        ),
      ).thenAnswer((_) async => SoundSearchResponse(sounds: hits));
    }

    List<String> idsOf(VideoSoundMatches matches) => [
      for (final sound in matches.sounds) sound.id,
    ];

    group('fetchSoundsForVideo', () {
      // Every search finds nothing unless a test answers it.
      setUp(() {
        when(
          () => funnelcake.searchSounds(
            query: any(named: 'query'),
            kind: any(named: 'kind'),
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer((_) async => const SoundSearchResponse(sounds: []));
      });

      test('mixes sounds named after the subject in as every third', () async {
        answer('bouncy humorous uplifting', [
          for (var n = 1; n <= 8; n++) _hit(n, usageCount: n),
        ]);
        // The first is also music, so it is listed once, as music.
        answer('dog', [_hit(1), _hit(20, usageCount: 7), _hit(21), _hit(22)]);

        final matches = await repository.fetchSoundsForVideo(
          const VideoSoundQuery(
            moods: ['bouncy', 'humorous', 'uplifting'],
            subject: 'dog',
          ),
        );

        final ids = idsOf(matches);
        expect(ids, hasLength(11));
        expect([ids[2], ids[5], ids[8]], [_id(20), _id(21), _id(22)]);
        expect(
          [...ids]..removeWhere([_id(20), _id(21), _id(22)].contains),
          unorderedEquals([for (var n = 1; n <= 8; n++) _id(n)]),
        );
        expect(matches.usageCounts[_id(3)], 3);
        expect(matches.usageCounts[_id(20)], 7);
        verify(
          () => funnelcake.searchSounds(
            query: 'bouncy humorous uplifting',
            kind: SoundKind.music,
            limit: SoundsRepository.videoSoundPoolSize,
          ),
        ).called(1);
        verify(
          () => funnelcake.searchSounds(
            query: 'dog',
            limit: SoundsRepository.maxSubjectMatches * 2,
          ),
        ).called(1);
      });

      test('fills the pool with music of the first two moods', () async {
        answer('epic uplifting driving', [_hit(1), _hit(2)]);
        answer('epic uplifting', [_hit(2), _hit(3), _hit(4)]);

        final matches = await repository.fetchSoundsForVideo(
          const VideoSoundQuery(moods: ['epic', 'uplifting', 'driving']),
        );

        expect(
          idsOf(matches),
          unorderedEquals([_id(1), _id(2), _id(3), _id(4)]),
        );
        verify(
          () => funnelcake.searchSounds(
            query: 'epic uplifting',
            kind: SoundKind.music,
            limit: SoundsRepository.videoSoundPoolSize,
          ),
        ).called(1);
      });

      test('picks only music with all moods when it fills the pool', () async {
        answer('bright bouncy grooving', [
          for (var n = 1; n <= 40; n++) _hit(n),
        ]);

        final matches = await repository.fetchSoundsForVideo(
          const VideoSoundQuery(moods: ['bright', 'bouncy', 'grooving']),
        );

        expect(
          idsOf(matches),
          everyElement(
            isIn([
              for (var n = 1; n <= SoundsRepository.videoSoundPoolSize; n++)
                _id(n),
            ]),
          ),
        );
        verifyNever(
          () => funnelcake.searchSounds(
            query: 'bright bouncy',
            kind: any(named: 'kind'),
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        );
      });

      test('suggests other music from the same pool another time', () async {
        answer('bright grooving uplifting', [
          for (var n = 1; n <= 12; n++) _hit(n),
        ]);
        answer('bright grooving', [for (var n = 101; n <= 130; n++) _hit(n)]);
        final other = SoundsRepository(
          nostrClient: _MockNostrClient(),
          funnelcakeApiClient: funnelcake,
          random: Random(2),
        );
        addTearDown(other.dispose);
        const query = VideoSoundQuery(
          moods: ['bright', 'grooving', 'uplifting'],
        );

        final first = idsOf(await repository.fetchSoundsForVideo(query));
        final second = idsOf(await other.fetchSoundsForVideo(query));

        expect(first, hasLength(SoundsRepository.maxVideoSoundMatches));
        expect(second, hasLength(SoundsRepository.maxVideoSoundMatches));
        expect(second, isNot(first));
      });

      test('picks music more videos use more often', () async {
        // Twenty tracks, the first used in 200 videos and the rest in none.
        answer('calming relaxed', [
          _hit(1, usageCount: 200),
          for (var n = 2; n <= 20; n++) _hit(n),
        ]);
        const query = VideoSoundQuery(moods: ['calming', 'relaxed']);
        var popular = 0;
        var unused = 0;
        for (var seed = 1; seed <= 100; seed++) {
          final seeded = SoundsRepository(
            nostrClient: _MockNostrClient(),
            funnelcakeApiClient: funnelcake,
            random: Random(seed),
          );
          addTearDown(seeded.dispose);
          final ids = idsOf(await seeded.fetchSoundsForVideo(query));
          if (ids.contains(_id(1))) popular++;
          if (ids.contains(_id(2))) unused++;
        }

        // An unused track makes twelve of twenty about 60 times in 100.
        expect(popular, greaterThan(95));
        expect(unused, lessThan(75));
      });

      test('keeps what two moods find, however few', () async {
        answer('calming relaxed', [_hit(1)]);

        final matches = await repository.fetchSoundsForVideo(
          const VideoSoundQuery(moods: ['calming', 'relaxed']),
        );

        expect(idsOf(matches), [_id(1)]);
        verify(
          () => funnelcake.searchSounds(
            query: any(named: 'query'),
            kind: any(named: 'kind'),
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).called(1);
      });

      test('lists the named sounds once the music runs out', () async {
        answer('calming relaxed', [_hit(1)]);
        answer('cat', [_hit(20), _hit(21), _hit(22), _hit(23)]);

        final matches = await repository.fetchSoundsForVideo(
          const VideoSoundQuery(moods: ['calming', 'relaxed'], subject: 'cat'),
        );

        expect(idsOf(matches), [_id(1), _id(20), _id(21), _id(22)]);
      });

      test('stops at the most it suggests', () async {
        answer('bright bouncy grooving', [
          for (var n = 1; n <= 20; n++) _hit(n),
        ]);

        final matches = await repository.fetchSoundsForVideo(
          const VideoSoundQuery(moods: ['bright', 'bouncy', 'grooving']),
        );

        expect(
          matches.sounds,
          hasLength(SoundsRepository.maxVideoSoundMatches),
        );
      });
    });
  });
}
