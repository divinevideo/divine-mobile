// ABOUTME: Tests for ProfileVideoSearchBloc: matching while the profile's
// ABOUTME: videos load, failures and retry, and videos that may no longer show.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:openvine/blocs/profile_video_search/profile_video_search_bloc.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

/// Serves [_catalog] as a creator's videos and filters them for real.
class _CatalogRepository extends VideosRepository {
  _CatalogRepository(this._catalog) : super(nostrClient: _MockNostrClient());

  final List<VideoEvent> _catalog;

  @override
  Stream<List<VideoEvent>> loadAuthorCatalog(String authorPubkey) =>
      Stream.value(_catalog);
}

const _privateKeyQuery =
    'my key nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';
const _debounce = Duration(milliseconds: 400);

VideoEvent _video(String id, String title) => VideoEvent(
  id: id * 64,
  pubkey: syntheticTestPubkey,
  createdAt: 1484265004,
  timestamp: DateTime.fromMillisecondsSinceEpoch(1484265004 * 1000),
  content: '',
  title: title,
);

final VideoEvent _chairs = _video('a', 'Leather Chairs');
final VideoEvent _pranks = _video('b', 'Disney pranks');
final VideoEvent _songs = _video('c', 'Singing Disney songs');

void main() {
  group(ProfileVideoSearchBloc, () {
    late _MockVideosRepository repository;
    late Set<VideoEvent> hidden;

    setUpAll(() => registerFallbackValue(<VideoEvent>[]));

    setUp(() {
      repository = _MockVideosRepository();
      hidden = {};
      when(
        () => repository.applyContentPreferences(
          any(),
          includeFeedShape: false,
          includeReplyOnly: true,
        ),
      ).thenAnswer(
        (invocation) => [
          for (final video
              in invocation.positionalArguments.single as List<VideoEvent>)
            if (!hidden.contains(video)) video,
        ],
      );
    });

    void stubCatalog(Stream<List<VideoEvent>> Function() load) => when(
      () => repository.loadAuthorCatalog(syntheticTestPubkey),
    ).thenAnswer((_) => load());

    ProfileVideoSearchBloc build() => ProfileVideoSearchBloc(
      videosRepository: repository,
      authorPubkey: syntheticTestPubkey,
    );

    group('ProfileVideoSearchStarted', () {
      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'searches the videos loaded so far, then all of them',
        setUp: () => stubCatalog(
          () => Stream.fromIterable([
            [_chairs, _pranks],
            [_chairs, _pranks, _songs],
          ]),
        ),
        build: build,
        seed: () => const ProfileVideoSearchState(query: 'disney'),
        act: (bloc) => bloc.add(const ProfileVideoSearchStarted()),
        expect: () => [
          isA<ProfileVideoSearchState>()
              .having(
                (s) => s.status,
                'status',
                ProfileVideoSearchStatus.loading,
              )
              .having((s) => s.results, 'results', [_pranks]),
          isA<ProfileVideoSearchState>()
              .having(
                (s) => s.status,
                'status',
                ProfileVideoSearchStatus.loading,
              )
              .having((s) => s.results, 'results', [_pranks, _songs]),
          isA<ProfileVideoSearchState>()
              .having(
                (s) => s.status,
                'status',
                ProfileVideoSearchStatus.success,
              )
              .having((s) => s.results, 'results', [_pranks, _songs]),
        ],
      );

      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'keeps the videos read until the load failed, and says it failed',
        setUp: () => stubCatalog(() async* {
          yield [_pranks];
          throw Exception('offline');
        }),
        build: build,
        seed: () => const ProfileVideoSearchState(query: 'disney'),
        act: (bloc) => bloc.add(const ProfileVideoSearchStarted()),
        verify: (bloc) {
          expect(bloc.state.status, ProfileVideoSearchStatus.failure);
          expect(bloc.state.results, equals([_pranks]));
          expect(bloc.state.hasNoMatches, isFalse);
        },
        errors: () => [isA<Exception>()],
      );

      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'loads again on a retry',
        setUp: () {
          var loads = 0;
          stubCatalog(
            () => loads++ == 0
                ? Stream.error(Exception('offline'))
                : Stream.value([_pranks]),
          );
        },
        build: build,
        seed: () => const ProfileVideoSearchState(query: 'disney'),
        act: (bloc) async {
          bloc.add(const ProfileVideoSearchStarted());
          await pumpEventQueue();
          bloc.add(const ProfileVideoSearchStarted());
        },
        verify: (bloc) {
          expect(bloc.state.status, ProfileVideoSearchStatus.success);
          expect(bloc.state.results, equals([_pranks]));
        },
        errors: () => [isA<Exception>()],
      );

      test('stops loading once it is closed', () async {
        var cancelled = false;
        final catalog = StreamController<List<VideoEvent>>(
          onCancel: () => cancelled = true,
        );
        addTearDown(catalog.close);
        stubCatalog(() => catalog.stream);
        final bloc = build()..add(const ProfileVideoSearchStarted());
        await pumpEventQueue();

        await bloc.close();

        expect(cancelled, isTrue);
      });

      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'replaces a stored copy with the same-id API copy when archive or '
        'proof verdicts arrive',
        setUp: () {
          final hydrated = _pranks.copyWith(
            isVerifiedArchive: true,
            archiveAudioReuseEnabled: true,
            proofSummary: const ProofVerificationSummary(
              status: 'verified',
              version: 1,
              level: 'verified_mobile',
            ),
          );
          stubCatalog(
            () => Stream.fromIterable([
              [_pranks],
              [hydrated],
            ]),
          );
        },
        build: build,
        seed: () => const ProfileVideoSearchState(query: 'disney'),
        act: (bloc) => bloc.add(const ProfileVideoSearchStarted()),
        verify: (bloc) {
          expect(bloc.state.status, ProfileVideoSearchStatus.success);
          expect(bloc.state.results, hasLength(1));
          final result = bloc.state.results.single;
          expect(result.isVerifiedArchive, isTrue);
          expect(result.archiveAudioReuseEnabled, isTrue);
          expect(result.proofSummary?.status, equals('verified'));
        },
      );

      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'keeps API verdicts hydrated before any query is typed',
        setUp: () {
          final hydrated = _pranks.copyWith(isVerifiedArchive: true);
          stubCatalog(
            () => Stream.fromIterable([
              [_pranks],
              [hydrated],
            ]),
          );
        },
        build: build,
        act: (bloc) async {
          bloc.add(const ProfileVideoSearchStarted());
          await pumpEventQueue();
          bloc.add(const ProfileVideoSearchQueryChanged('disney'));
        },
        wait: _debounce,
        verify: (bloc) {
          expect(bloc.state.status, ProfileVideoSearchStatus.success);
          expect(bloc.state.results, hasLength(1));
          expect(bloc.state.results.single.isVerifiedArchive, isTrue);
        },
      );
    });

    group('ProfileVideoSearchQueryChanged', () {
      ProfileVideoSearchBloc loaded() {
        stubCatalog(() => Stream.value([_chairs, _pranks, _songs]));
        return build()..add(const ProfileVideoSearchStarted());
      }

      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'finds the videos by title, best match first',
        build: loaded,
        act: (bloc) => bloc.add(
          const ProfileVideoSearchQueryChanged(' Disney songs '),
        ),
        wait: _debounce,
        verify: (bloc) {
          expect(bloc.state.query, equals('Disney songs'));
          expect(bloc.state.results, equals([_songs]));
        },
      );

      final threadOnlyReply = _songs.copyWith(
        eventKind: EventKind.videoVertical,
        videoUrl: 'https://media.divine.video/songs.mp4',
        rawTags: {'E': 'd' * 64, 'e': 'd' * 64},
      );
      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'finds a reply kept in its thread, which the profile also lists',
        build: () => ProfileVideoSearchBloc(
          videosRepository: _CatalogRepository([threadOnlyReply]),
          authorPubkey: syntheticTestPubkey,
        )..add(const ProfileVideoSearchStarted()),
        act: (bloc) => bloc.add(
          const ProfileVideoSearchQueryChanged('disney'),
        ),
        wait: _debounce,
        verify: (bloc) => expect(bloc.state.results, equals([threadOnlyReply])),
      );

      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'forgives a typo when nothing matches as typed',
        build: loaded,
        act: (bloc) => bloc.add(
          const ProfileVideoSearchQueryChanged('lether'),
        ),
        wait: _debounce,
        verify: (bloc) => expect(bloc.state.results, equals([_chairs])),
      );

      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'says there are no matches once every video was searched',
        build: loaded,
        act: (bloc) => bloc.add(
          const ProfileVideoSearchQueryChanged('zzzz'),
        ),
        wait: _debounce,
        verify: (bloc) => expect(bloc.state.hasNoMatches, isTrue),
      );

      for (final (reason, query) in [
        ('one character', 'd'),
        ('a cleared field', ''),
        ('a private key', _privateKeyQuery),
      ]) {
        blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
          'searches for nothing after $reason',
          build: loaded,
          act: (bloc) async {
            bloc.add(const ProfileVideoSearchQueryChanged('disney'));
            await bloc.stream.firstWhere((state) => state.isActive);
            bloc.add(ProfileVideoSearchQueryChanged(query));
          },
          wait: _debounce,
          verify: (bloc) {
            expect(bloc.state.isActive, isFalse);
            expect(bloc.state.query, isEmpty);
            expect(bloc.state.results, isEmpty);
          },
        );
      }
    });

    group('ProfileVideoSearchVisibilityChanged', () {
      blocTest<ProfileVideoSearchBloc, ProfileVideoSearchState>(
        'drops a video that may no longer show, and brings it back when it '
        'may again',
        setUp: () => stubCatalog(() => Stream.value([_pranks, _songs])),
        build: build,
        seed: () => const ProfileVideoSearchState(query: 'disney'),
        act: (bloc) async {
          bloc.add(const ProfileVideoSearchStarted());
          await pumpEventQueue();
          hidden.add(_pranks);
          bloc.add(const ProfileVideoSearchVisibilityChanged());
          await pumpEventQueue();
          hidden.clear();
          bloc.add(const ProfileVideoSearchVisibilityChanged());
        },
        skip: 2,
        expect: () => [
          isA<ProfileVideoSearchState>().having(
            (s) => s.results,
            'results',
            [_songs],
          ),
          isA<ProfileVideoSearchState>().having(
            (s) => s.results,
            'results',
            [_pranks, _songs],
          ),
        ],
      );
    });
  });
}
