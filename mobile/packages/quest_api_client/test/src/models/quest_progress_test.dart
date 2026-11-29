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

      test('returns null when day is not an int', () {
        final day = Map.of(_days(loadFixtureMap('progress_active.json')).first)
          ..['day'] = '3';

        expect(QuestDay.fromJson(day), isNull);
      });
    });
  });
}
