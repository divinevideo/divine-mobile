// ABOUTME: Tests the 30 Days of Divine cubit: progress, today's quest, award
// ABOUTME: events and app-confirmed reports, against a mocked repository.

import 'dart:async';
import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/thirty_days_of_divine/thirty_days_quest_cubit.dart';
import 'package:quest_repository/quest_repository.dart';

class _MockQuestRepository extends Mock implements QuestRepository {}

class _MockQuestApiClient extends Mock implements QuestApiClient {}

final String _issuer = 'c' * 64;

String _awardJson(String kind, String eventId) => jsonEncode({
  'kind': kind,
  'awardEventId': eventId,
  'badgeCoordinate': '30009:$_issuer:30-days-$kind',
  'awardedAt': '2026-11-27T13:00:00Z',
});

QuestProgress _progress({
  String status = 'active',
  int today = 3,
  List<String> awards = const [],
  Map<int, String> questIds = const {},
}) => _document(
  status: status,
  today: today,
  awards: awards,
  questIds: questIds,
).progress;

QuestProgressDocument _document({
  String status = 'active',
  int today = 3,
  List<String> awards = const [],
  Map<int, String> questIds = const {},
}) => QuestProgressDocument.parse(
  jsonEncode({
    'version': 1,
    'status': status,
    if (status == 'active') 'today': today,
    'days': [
      for (var day = 1; day <= 30; day++)
        {
          'day': day,
          'questId': questIds[day] ?? 'quest_$day',
          'confirmation': 'public',
          'state': day < today ? 'done' : (day == today ? 'open' : 'locked'),
        },
    ],
    'awards': [for (final award in awards) jsonDecode(award)],
  }),
);

Stream<QuestProgress> _cachedThenOffline() async* {
  yield _progress();
  throw const QuestNetworkException('offline');
}

final String _week1 = _awardJson('week_1', 'a' * 64);
final String _week2 = _awardJson('week_2', 'b' * 64);

void main() {
  group(ThirtyDaysQuestCubit, () {
    late _MockQuestRepository repository;
    late StreamController<QuestProgress> changes;

    setUp(() {
      repository = _MockQuestRepository();
      changes = StreamController<QuestProgress>.broadcast();
      when(() => repository.progressChanges).thenAnswer((_) => changes.stream);
    });

    tearDown(() => changes.close());

    ThirtyDaysQuestCubit build() =>
        ThirtyDaysQuestCubit(questRepository: repository);

    test('starts with no progress and no quest to show', () {
      final cubit = build();

      expect(cubit.state.status, equals(ThirtyDaysQuestStatus.initial));
      expect(cubit.state.isVisible, isFalse);
      expect(cubit.state.todayQuest, isNull);
      addTearDown(cubit.close);
    });

    test('starts with progress the repository already has, without announcing '
        'its awards', () async {
      when(
        () => repository.currentProgress,
      ).thenReturn(_progress(awards: [_week1]));
      final cubit = build();
      addTearDown(cubit.close);

      expect(cubit.state.progress, equals(_progress(awards: [_week1])));
      expect(cubit.state.isVisible, isTrue);
      expect(cubit.state.newAwards, isEmpty);

      changes.add(_progress(today: 15, awards: [_week1, _week2]));
      await pumpEventQueue();

      expect(
        cubit.state.newAwards.map((award) => award.kind),
        equals([QuestAwardKind.week2]),
      );
    });

    test('a later cubit still shows progress when a reused repository is '
        'offline', () async {
      final client = _MockQuestApiClient();
      QuestProgressDocument? stored;
      final reused = QuestRepository(
        pubkey: 'a' * 64,
        client: client,
        cache: QuestProgressCache(
          watch: (key, ttl, fetch, toJson) async* {
            final cached = stored;
            if (cached != null) yield (data: cached, isLive: false);
            yield (data: await fetch(), isLive: true);
          },
          write: ({
            required key,
            required value,
            required toJson,
            required ttl,
          }) async => stored = value,
          invalidate: (_) async => stored = null,
        ),
        resolveTimeZone: () async => 'Europe/London',
      );
      addTearDown(reused.dispose);
      var offline = false;
      when(
        () => client.fetchProgress(
          pubkey: any(named: 'pubkey'),
          timeZone: any(named: 'timeZone'),
        ),
      ).thenAnswer((_) async {
        if (offline) throw const QuestNetworkException('offline');
        return _document();
      });
      await reused.refreshProgress();
      offline = true;

      final cubit = ThirtyDaysQuestCubit(questRepository: reused);
      addTearDown(cubit.close);
      await cubit.loadProgress();

      expect(cubit.state.status, equals(ThirtyDaysQuestStatus.failure));
      expect(cubit.state.progress, equals(_progress()));
      expect(cubit.state.isVisible, isTrue);
    });

    group('loadProgress', () {
      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'shows cached then live progress, then succeeds',
        setUp: () => when(() => repository.watchProgress()).thenAnswer(
          (_) => Stream.fromIterable([_progress(), _progress(today: 4)]),
        ),
        build: build,
        act: (cubit) => cubit.loadProgress(),
        expect: () => [
          const ThirtyDaysQuestState(status: ThirtyDaysQuestStatus.loading),
          ThirtyDaysQuestState(
            status: ThirtyDaysQuestStatus.loading,
            progress: _progress(),
          ),
          ThirtyDaysQuestState(
            status: ThirtyDaysQuestStatus.loading,
            progress: _progress(today: 4),
          ),
          ThirtyDaysQuestState(
            status: ThirtyDaysQuestStatus.success,
            progress: _progress(today: 4),
          ),
        ],
      );

      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'keeps cached progress and reports failure when the read fails',
        setUp: () => when(() => repository.watchProgress()).thenAnswer(
          (_) => _cachedThenOffline(),
        ),
        build: build,
        act: (cubit) => cubit.loadProgress(),
        skip: 2,
        expect: () => [
          ThirtyDaysQuestState(
            status: ThirtyDaysQuestStatus.failure,
            progress: _progress(),
          ),
        ],
        errors: () => [isA<QuestNetworkException>()],
      );

      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'does not emit after closing mid-read',
        setUp: () {
          final pending = StreamController<QuestProgress>();
          when(() => repository.watchProgress()).thenAnswer(
            (_) => pending.stream,
          );
          addTearDown(pending.close);
        },
        build: build,
        act: (cubit) async {
          unawaited(cubit.loadProgress());
          await pumpEventQueue();
          await cubit.close();
        },
        expect: () => [
          const ThirtyDaysQuestState(status: ThirtyDaysQuestStatus.loading),
        ],
      );
    });

    group('progressChanges', () {
      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'applies progress the repository receives elsewhere',
        build: build,
        act: (_) async {
          changes.add(_progress(today: 9));
          await pumpEventQueue();
        },
        expect: () => [ThirtyDaysQuestState(progress: _progress(today: 9))],
      );
    });

    group('awards', () {
      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'treats awards in the first progress as already known',
        build: build,
        act: (_) async {
          changes.add(_progress(awards: [_week1]));
          await pumpEventQueue();
        },
        verify: (cubit) => expect(cubit.state.newAwards, isEmpty),
      );

      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'announces an award that appears in later progress',
        build: build,
        act: (_) async {
          changes.add(_progress(awards: [_week1]));
          await pumpEventQueue();
          changes.add(_progress(today: 15, awards: [_week1, _week2]));
          await pumpEventQueue();
        },
        verify: (cubit) => expect(
          cubit.state.newAwards.map((award) => award.kind),
          equals([QuestAwardKind.week2]),
        ),
      );

      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'announces an award once when the same progress arrives twice',
        build: build,
        act: (_) async {
          changes.add(_progress());
          await pumpEventQueue();
          changes
            ..add(_progress(awards: [_week1]))
            ..add(_progress(awards: [_week1]));
          await pumpEventQueue();
        },
        verify: (cubit) => expect(cubit.state.newAwards, hasLength(1)),
      );

      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'acknowledgeAwards clears announced awards',
        build: build,
        act: (cubit) async {
          changes.add(_progress());
          await pumpEventQueue();
          changes.add(_progress(awards: [_week1]));
          await pumpEventQueue();
          cubit.acknowledgeAwards();
        },
        verify: (cubit) {
          expect(cubit.state.newAwards, isEmpty);
          expect(cubit.state.progress?.awards, hasLength(1));
        },
      );
    });

    group('todayQuest', () {
      test("is today's day while the account is active", () {
        final state = ThirtyDaysQuestState(progress: _progress(today: 5));

        expect(state.todayQuest?.day, equals(5));
        expect(state.isVisible, isTrue);
      });

      test('keeps an unknown quest id as the server sent it', () {
        final state = ThirtyDaysQuestState(
          progress: _progress(questIds: {3: 'future_quest'}),
        );

        expect(state.todayQuest?.questId, equals('future_quest'));
      });

      test('is null after day 30 of the 45-day window', () {
        final state = ThirtyDaysQuestState(progress: _progress(today: 40));

        expect(state.todayQuest, isNull);
        expect(state.isVisible, isTrue);
      });

      test('is null once the quest is completed', () {
        final state = ThirtyDaysQuestState(
          progress: _progress(status: 'completed'),
        );

        expect(state.todayQuest, isNull);
        expect(state.isVisible, isTrue);
      });

      test('is hidden for a holdout account', () {
        final state = ThirtyDaysQuestState(
          progress: QuestProgress.fromJson({
            'version': 1,
            'status': 'holdout',
          }),
        );

        expect(state.isVisible, isFalse);
        expect(state.todayQuest, isNull);
      });
    });

    group('reportAppAction', () {
      final reportedDay = _progress(today: 11).days[10];

      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'emits reported when the action completed a quest',
        setUp: () => when(
          () => repository.reportAppAction(QuestAppAction.messageSent),
        ).thenAnswer((_) async => reportedDay),
        build: build,
        act: (cubit) => cubit.reportAppAction(QuestAppAction.messageSent),
        expect: () => [
          const ThirtyDaysQuestState(
            reportStatus: QuestReportStatus.reporting,
          ),
          const ThirtyDaysQuestState(reportStatus: QuestReportStatus.reported),
        ],
      );

      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'emits notApplicable when no quest matched',
        setUp: () => when(
          () => repository.reportAppAction(QuestAppAction.listShared),
        ).thenAnswer((_) async => null),
        build: build,
        act: (cubit) => cubit.reportAppAction(QuestAppAction.listShared),
        skip: 1,
        expect: () => [
          const ThirtyDaysQuestState(
            reportStatus: QuestReportStatus.notApplicable,
          ),
        ],
      );

      blocTest<ThirtyDaysQuestCubit, ThirtyDaysQuestState>(
        'emits failure and reports the error when the report fails',
        setUp: () =>
            when(
              () => repository.reportAppAction(QuestAppAction.listShared),
            ).thenThrow(
              const QuestApiError(
                statusCode: 409,
                code: QuestApiErrorCode.questLocked,
              ),
            ),
        build: build,
        act: (cubit) => cubit.reportAppAction(QuestAppAction.listShared),
        skip: 1,
        expect: () => [
          const ThirtyDaysQuestState(reportStatus: QuestReportStatus.failure),
        ],
        errors: () => [isA<QuestApiError>()],
      );
    });
  });
}
