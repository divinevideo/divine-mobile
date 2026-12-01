import 'package:quest_api_client/quest_api_client.dart';
import 'package:test/test.dart';

import '../../helpers/fixtures.dart';

List<Map<String, Object?>> _days(Map<String, Object?> json) =>
    (json['days']! as List<Object?>).cast<Map<String, Object?>>();

void main() {
  group(QuestProgress, () {
    group('fromJson', () {
      test('parses the active fixture', () {
        final progress = QuestProgress.fromJson(
          loadFixture('progress_active.json'),
        );

        expect(progress, isNotNull);
        expect(progress!.status, equals(QuestStatus.active));
        expect(progress.today, equals(3));
        expect(progress.days, hasLength(30));
        expect(progress.days.first.questId, equals('profile_basics'));
        expect(progress.completedCount, equals(2));
        expect(progress.isVisible, isTrue);
      });

      test('normalizes offsets to UTC', () {
        final progress = QuestProgress.fromJson(
          loadFixture('progress_active.json'),
        );

        expect(progress!.joinedAt, equals(DateTime.utc(2026, 11, 20, 13)));
        expect(progress.joinedAt!.isUtc, isTrue);
      });

      test('sorts days by day number', () {
        final json = loadFixtureMap('progress_active.json');
        json['days'] = _days(json).reversed.toList();

        final progress = QuestProgress.fromJson(json);

        expect(
          progress!.days.map((d) => d.day),
          equals(List.generate(30, (i) => i + 1)),
        );
      });

      test('returns null when a day is duplicated', () {
        final json = loadFixtureMap('progress_active.json');
        final days = _days(json);
        days[29] = Map.of(days[28]);
        json['days'] = days;

        expect(QuestProgress.fromJson(json), isNull);
      });

      test('returns null when days are missing', () {
        final json = loadFixtureMap('progress_active.json');
        json['days'] = _days(json).where((d) => d['day'] != 12).toList();

        expect(QuestProgress.fromJson(json), isNull);
      });

      test('returns null for non-object input', () {
        expect(QuestProgress.fromJson('x'), isNull);
        expect(QuestProgress.fromJson(null), isNull);
        expect(QuestProgress.fromJson(<Object?>[]), isNull);
      });

      test('returns null when status is active and today is missing', () {
        final json = loadFixtureMap('progress_active.json')..remove('today');

        expect(QuestProgress.fromJson(json), isNull);
      });

      test('rejects active day numbers outside the 45-day window', () {
        for (final today in [0, 46]) {
          final json = loadFixtureMap('progress_active.json')
            ..['today'] = today;

          expect(QuestProgress.fromJson(json), isNull, reason: 'day $today');
        }
      });

      test('accepts active day numbers during the catch-up window', () {
        final json = loadFixtureMap('progress_active.json')..['today'] = 45;

        expect(QuestProgress.fromJson(json)!.today, equals(45));
      });

      test('ignores today when progress is no longer active', () {
        final json = loadFixtureMap('progress_expired.json')..['today'] = 45;

        expect(QuestProgress.fromJson(json)!.today, isNull);
      });
    });

    group('equality', () {
      test('two parses of the same document are equal', () {
        expect(
          QuestProgress.fromJson(loadFixture('progress_completed.json')),
          equals(
            QuestProgress.fromJson(loadFixture('progress_completed.json')),
          ),
        );
      });

      test('differs when a day changes', () {
        final json = loadFixtureMap('progress_active.json');
        final changed = loadFixtureMap('progress_active.json');
        _days(changed)[2]['current'] = 3;

        expect(
          QuestProgress.fromJson(changed),
          isNot(equals(QuestProgress.fromJson(json))),
        );
      });
    });

    group('immutability', () {
      test('rejects changes to days and awards', () {
        final progress = QuestProgress.fromJson(
          loadFixture('progress_completed.json'),
        )!;

        expect(progress.days.clear, throwsUnsupportedError);
        expect(progress.awards.clear, throwsUnsupportedError);
        expect(progress.completedCount, equals(30));
      });

      test('does not follow later changes to the lists it was given', () {
        final day = QuestDay.fromJson(
          _days(loadFixtureMap('progress_active.json')).first,
        )!;
        final award = QuestProgress.fromJson(
          loadFixture('progress_completed.json'),
        )!.awards.first;
        final days = [day];
        final awards = [award];
        final progress = QuestProgress(
          version: 1,
          status: QuestStatus.holdout,
          days: days,
          awards: awards,
        );
        final before = progress.hashCode;

        days.clear();
        awards.clear();

        expect(progress.days, equals([day]));
        expect(progress.awards, equals([award]));
        expect(progress.hashCode, equals(before));
      });
    });

    group('forward compatibility', () {
      test('keeps an unknown quest id', () {
        final progress = QuestProgress.fromJson(
          loadFixture('progress_unknown_quest.json'),
        );

        final day4 = progress!.days[3];
        expect(day4.questId, equals('future_quest'));
        expect(day4.confirmation, equals(QuestConfirmation.unknown));
        expect(day4.state, equals(QuestDayState.locked));
      });

      test('ignores unknown top-level fields', () {
        final json = loadFixtureMap('progress_active.json')
          ..['newField'] = {'nested': true};

        expect(QuestProgress.fromJson(json), isNotNull);
      });

      test('parses holdout without days', () {
        final progress = QuestProgress.fromJson(
          loadFixture('progress_holdout.json'),
        );

        expect(progress!.status, equals(QuestStatus.holdout));
        expect(progress.days, isEmpty);
        expect(progress.isVisible, isFalse);
      });

      test('parses expired', () {
        final progress = QuestProgress.fromJson(
          loadFixture('progress_expired.json'),
        );

        expect(progress!.status, equals(QuestStatus.expired));
        expect(progress.isVisible, isFalse);
        expect(progress.completedCount, equals(22));
      });

      test('accepts an empty days list for holdout', () {
        final progress = QuestProgress.fromJson(const {
          'version': 1,
          'status': 'holdout',
          'days': <Object?>[],
        });

        expect(progress!.status, equals(QuestStatus.holdout));
        expect(progress.days, isEmpty);
      });

      test('keeps an unknown quest reportable by the app', () {
        final json = loadFixtureMap('progress_active.json');
        _days(json)[2]
          ..['questId'] = 'future_quest'
          ..['confirmation'] = 'app';

        final day3 = QuestProgress.fromJson(json)!.days[2];

        expect(day3.questId, equals('future_quest'));
        expect(day3.confirmation, equals(QuestConfirmation.app));
        expect(day3.state, equals(QuestDayState.open));
      });

      test('maps an unknown status to notEligible', () {
        final progress = QuestProgress.fromJson(const {
          'version': 1,
          'status': 'paused_for_maintenance',
        });

        expect(progress!.status, equals(QuestStatus.notEligible));
        expect(progress.isVisible, isFalse);
      });

      test('parses a higher additive version', () {
        final json = loadFixtureMap('progress_active.json')..['version'] = 2;

        final progress = QuestProgress.fromJson(json);

        expect(progress!.version, equals(2));
        expect(progress.days, hasLength(30));
      });

      test('still requires days while active', () {
        final json = loadFixtureMap('progress_active.json')..remove('days');

        expect(QuestProgress.fromJson(json), isNull);
      });
    });
  });

  group(QuestDay, () {
    group('fromJson', () {
      test('parses progress counts and completion time', () {
        final days = _days(loadFixtureMap('progress_active.json'));

        final day2 = QuestDay.fromJson(days[1]);
        final day3 = QuestDay.fromJson(days[2]);

        expect(day2!.state, equals(QuestDayState.done));
        expect(day2.onTime, isFalse);
        expect(day2.completedAt, equals(DateTime.utc(2026, 11, 22, 18, 30)));
        expect(day3!.state, equals(QuestDayState.open));
        expect(day3.current, equals(2));
        expect(day3.target, equals(5));
        expect(day3.completedAt, isNull);
      });

      test('rejects a completion time without a UTC offset', () {
        final day = Map.of(_days(loadFixtureMap('progress_active.json')).first)
          ..['completedAt'] = '2026-11-20T13:00:00';

        expect(QuestDay.fromJson(day)!.completedAt, isNull);
      });

      test('rejects a date whose suffix looks like an offset', () {
        final day = Map.of(_days(loadFixtureMap('progress_active.json')).first)
          ..['completedAt'] = '2026-1105';

        expect(QuestDay.fromJson(day)!.completedAt, isNull);
      });

      test('rejects a completion time with an out-of-range offset', () {
        final day = Map.of(_days(loadFixtureMap('progress_active.json')).first)
          ..['completedAt'] = '2026-11-20T13:00:00+05:60';

        expect(QuestDay.fromJson(day)!.completedAt, isNull);
      });

      test('returns null when day is not an int', () {
        final day = Map.of(_days(loadFixtureMap('progress_active.json')).first)
          ..['day'] = '3';

        expect(QuestDay.fromJson(day), isNull);
      });

      test('rejects day numbers outside the quest calendar', () {
        final day = _days(loadFixtureMap('progress_active.json')).first;

        for (final number in [0, 31]) {
          expect(
            QuestDay.fromJson({...day, 'day': number}),
            isNull,
            reason: 'day $number',
          );
        }
      });
    });
    group('immutability', () {
      Map<String, Object?> dayWithParams() => {
        ..._days(loadFixtureMap('progress_active.json')).first,
        'params': {
          'prompt': 'sunrise',
          'tags': ['a', 'b'],
          'nested': {'level': 1},
        },
      };

      test('does not follow later changes to the parsed JSON', () {
        final json = dayWithParams();
        final day = QuestDay.fromJson(json)!;
        final params = json['params']! as Map<String, Object?>;

        params['prompt'] = 'sunset';
        (params['tags']! as List<Object?>).add('c');
        (params['nested']! as Map<String, Object?>)['level'] = 2;

        expect(day, equals(QuestDay.fromJson(dayWithParams())));
      });

      QuestDay dayWith(Map<String, Object?> params) => QuestDay(
        day: 1,
        questId: 'profile_basics',
        confirmation: QuestConfirmation.app,
        state: QuestDayState.open,
        params: params,
      );

      test('copies a nested map of any type arguments from the caller', () {
        final nested = <Object?, Object?>{'level': 1};
        final day = dayWith({'nested': nested});
        final before = day.hashCode;

        nested['level'] = 2;

        expect(day.params['nested'], equals({'level': 1}));
        expect(day.hashCode, equals(before));
        expect(
          () => (day.params['nested']! as Map<String, Object?>)['level'] = 3,
          throwsUnsupportedError,
        );
      });

      test('gives days built from equal params equal hashes', () {
        Map<String, Object?> params() => {
          'tags': ['a', 'b'],
          'nested': {
            'list': [1, 2],
          },
        };

        expect(dayWith(params()), equals(dayWith(params())));
        expect(dayWith(params()).hashCode, equals(dayWith(params()).hashCode));
      });

      test('hashes equal params equally whatever their key order', () {
        // These two keys have the same string hash.
        final a = dayWith({'field57902': 1, 'field62394': 2});
        final b = dayWith({'field62394': 2, 'field57902': 1});

        expect(a, equals(b));
        expect(a.hashCode, equals(b.hashCode));
      });

      test('rejects params that are not JSON', () {
        expect(
          () => dayWith({
            'tags': {'a'},
          }),
          throwsArgumentError,
        );
        expect(
          () => dayWith({
            'nested': {
              ['key']: 1,
            },
          }),
          throwsArgumentError,
        );
        expect(
          () => dayWith({
            'list': [DateTime(2026)],
          }),
          throwsArgumentError,
        );
        expect(() => dayWith({'ratio': double.nan}), throwsArgumentError);
      });

      test('reads params that are not JSON as empty when parsing', () {
        final json = {
          ..._days(loadFixtureMap('progress_active.json')).first,
          'params': {
            'tags': {'a'},
          },
        };

        expect(QuestDay.fromJson(json)!.params, isEmpty);
        expect(
          QuestDay.fromJson({...json, 'params': 'prompt'})!.params,
          isEmpty,
        );
      });

      test('rejects changes to params at any depth', () {
        final params = QuestDay.fromJson(dayWithParams())!.params;

        expect(() => params['prompt'] = 'x', throwsUnsupportedError);
        expect(
          () => (params['tags']! as List<Object?>).add('c'),
          throwsUnsupportedError,
        );
        expect(
          () => (params['nested']! as Map<String, Object?>)['level'] = 2,
          throwsUnsupportedError,
        );
      });
    });

    group('equality', () {
      test('differs when the on-time mark differs', () {
        final day = _days(loadFixtureMap('progress_active.json')).first;

        expect(
          QuestDay.fromJson(Map.of(day)..['onTime'] = false),
          isNot(equals(QuestDay.fromJson(day))),
        );
        expect(QuestDay.fromJson(Map.of(day)), equals(QuestDay.fromJson(day)));
      });
    });
  });
}
