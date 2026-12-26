import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/new_profile_videos/new_profile_videos_cubit.dart';
import 'package:openvine/repositories/profile_visits_repository.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockVisitsRepository extends Mock implements ProfileVisitsRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _ErrorCapturingObserver extends BlocObserver {
  final List<Object> errors = <Object>[];

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

final String _person = testPubkeyFromSeed(2);
final DateTime _lastVisit = DateTime(2026, 12, 7, 9);

VideoEvent _video(String name, DateTime postedAt) => VideoEvent(
  id: name,
  pubkey: _person,
  createdAt: postedAt.millisecondsSinceEpoch ~/ 1000,
  content: '',
  timestamp: postedAt,
);

void main() {
  setUpAll(() => registerFallbackValue(DateTime(2026)));

  group(NewProfileVideosState, () {
    group('calendarDaysSince', () {
      test('counts midnights, so last night is yesterday', () {
        expect(
          NewProfileVideosState.calendarDaysSince(
            DateTime(2026, 12, 9, 23, 30),
            now: DateTime(2026, 12, 10, 0, 15),
          ),
          1,
        );
      });

      test('is never negative when the device clock was set back', () {
        expect(
          NewProfileVideosState.calendarDaysSince(
            DateTime(2026, 12, 12),
            now: DateTime(2026, 12, 10),
          ),
          0,
        );
      });
    });
  });

  group(NewProfileVideosCubit, () {
    late _MockVisitsRepository visits;
    late _MockVideosRepository videos;
    late Map<String, DateTime> watched;

    final old = _video('old', _lastVisit.subtract(const Duration(days: 1)));
    final first = _video('first', _lastVisit.add(const Duration(days: 1)));
    final second = _video('second', _lastVisit.add(const Duration(days: 3)));

    setUp(() {
      visits = _MockVisitsRepository();
      videos = _MockVideosRepository();
      watched = {};
      when(
        () => visits.recordVisit(any(), at: any(named: 'at')),
      ).thenAnswer((_) async {});
    });

    void stubLastVisit(DateTime? at) =>
        when(() => visits.lastVisit(_person)).thenAnswer((_) async => at);

    void stubVideos(Stream<List<VideoEvent>> answers) => when(
      () => videos.watchVideosByAuthors(
        authorPubkeys: [_person],
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => answers);

    NewProfileVideosCubit build({String? playingVideoId}) =>
        NewProfileVideosCubit(
          visitsRepository: visits,
          videosRepository: videos,
          loadWatchHistory: () async {},
          lastSeenAt: (id) => watched[id],
          profilePubkey: _person,
          playingVideoId: playingVideoId,
        );

    group('load', () {
      blocTest<NewProfileVideosCubit, NewProfileVideosState>(
        'finds what was posted since the last visit',
        setUp: () {
          stubLastVisit(_lastVisit);
          stubVideos(Stream.value([second, first, old]));
        },
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          NewProfileVideosState(videos: [second, first], since: _lastVisit),
        ],
        verify: (_) =>
            verifyNever(() => visits.recordVisit(any(), at: any(named: 'at'))),
      );

      test('lets a later load replace an earlier one still running', () async {
        stubLastVisit(_lastVisit);
        // The first load reads before the relays connect, and answers last.
        final early = StreamController<List<VideoEvent>>();
        addTearDown(early.close);
        stubVideos(early.stream);
        final cubit = build();
        addTearDown(cubit.close);
        unawaited(cubit.load());
        await pumpEventQueue();

        stubVideos(Stream.value([second, first]));
        await cubit.load();
        early.add(const []);
        await pumpEventQueue();

        expect(cubit.state.videos, [second, first]);
      });

      blocTest<NewProfileVideosCubit, NewProfileVideosState>(
        'asks for no videos of someone never visited',
        setUp: () => stubLastVisit(null),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => isEmpty,
        verify: (_) => verifyZeroInteractions(videos),
      );

      blocTest<NewProfileVideosCubit, NewProfileVideosState>(
        'leaves out the video under the card',
        setUp: () {
          stubLastVisit(_lastVisit);
          stubVideos(Stream.value([second, first]));
        },
        build: () => build(playingVideoId: 'second'),
        act: (cubit) => cubit.load(),
        expect: () => [
          NewProfileVideosState(videos: [first], since: _lastVisit),
        ],
      );

      blocTest<NewProfileVideosCubit, NewProfileVideosState>(
        'keeps the rest new when only some were watched',
        setUp: () {
          stubLastVisit(_lastVisit);
          stubVideos(Stream.value([second, first]));
          watched['second'] = _lastVisit.add(const Duration(days: 4));
        },
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          NewProfileVideosState(videos: [first], since: _lastVisit),
        ],
        verify: (_) =>
            verifyNever(() => visits.recordVisit(any(), at: any(named: 'at'))),
      );

      blocTest<NewProfileVideosCubit, NewProfileVideosState>(
        'counts watching them all as a visit, and only later videos as new',
        setUp: () {
          stubLastVisit(_lastVisit);
          stubVideos(Stream.value([second, first]));
          watched['first'] = _lastVisit.add(const Duration(days: 2));
        },
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          NewProfileVideosState(
            videos: [second],
            since: _lastVisit.add(const Duration(days: 2)),
          ),
        ],
        verify: (_) => verify(
          () => visits.recordVisit(
            _person,
            at: _lastVisit.add(const Duration(days: 2)),
          ),
        ).called(1),
      );

      blocTest<NewProfileVideosCubit, NewProfileVideosState>(
        'adds videos that arrive later from another source',
        setUp: () {
          stubLastVisit(_lastVisit);
          stubVideos(
            Stream.fromIterable([
              [first],
              [second, first],
            ]),
          );
        },
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          NewProfileVideosState(videos: [first], since: _lastVisit),
          NewProfileVideosState(videos: [second, first], since: _lastVisit),
        ],
      );

      blocTest<NewProfileVideosCubit, NewProfileVideosState>(
        'shows nothing when the read fails',
        setUp: () {
          stubLastVisit(_lastVisit);
          stubVideos(Stream.error(Exception('offline')));
        },
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => isEmpty,
        errors: () => [isA<Exception>()],
      );

      test('stops quietly when the card closes first', () async {
        stubLastVisit(_lastVisit);
        final answers = StreamController<List<VideoEvent>>();
        addTearDown(answers.close);
        stubVideos(answers.stream);
        final cubit = build();
        final loading = cubit.load();
        await pumpEventQueue();

        await cubit.close();
        answers.add([second]);

        await expectLater(loading, completes);
        expect(cubit.state.videos, isEmpty);
      });

      test('reports a read that fails after the card closed', () async {
        final observer = _ErrorCapturingObserver();
        final previousObserver = Bloc.observer;
        Bloc.observer = observer;
        addTearDown(() => Bloc.observer = previousObserver);
        final reading = Completer<DateTime?>();
        when(() => visits.lastVisit(_person)).thenAnswer((_) => reading.future);
        final cubit = build();
        final loading = cubit.load();

        await cubit.close();
        reading.completeError(Exception('database closed'));

        await expectLater(loading, completes);
        expect(observer.errors, [isA<Exception>()]);
      });
    });
  });
}
