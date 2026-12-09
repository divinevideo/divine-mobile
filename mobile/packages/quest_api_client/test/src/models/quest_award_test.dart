import 'package:quest_api_client/quest_api_client.dart';
import 'package:test/test.dart';

import '../../helpers/fixtures.dart';

List<Map<String, Object?>> _awards(Map<String, Object?> json) =>
    (json['awards']! as List<Object?>).cast<Map<String, Object?>>();

void main() {
  group(QuestAward, () {
    group('fromJson', () {
      test('parses every award in the completed fixture', () {
        final awards = _awards(
          loadFixtureMap('progress_completed.json'),
        ).map(QuestAward.fromJson).toList();

        expect(awards, everyElement(isNotNull));
        expect(
          awards.map((a) => a!.kind),
          equals([
            QuestAwardKind.week1,
            QuestAwardKind.week2,
            QuestAwardKind.week3,
            QuestAwardKind.ultimate,
          ]),
        );
        expect(awards.last!.badgeCoordinate, startsWith('30009:'));
        expect(
          awards.last!.awardedAt,
          equals(DateTime.utc(2026, 12, 19, 18, 35)),
        );
      });

      test('parses the on-time ultimate kind', () {
        final json = Map.of(
          _awards(loadFixtureMap('progress_completed.json')).last,
        )..['kind'] = 'ultimate_on_time';

        expect(
          QuestAward.fromJson(json)!.kind,
          equals(QuestAwardKind.ultimateOnTime),
        );
      });

      test('returns null for an unknown kind', () {
        final json = Map.of(
          _awards(loadFixtureMap('progress_completed.json')).first,
        )..['kind'] = 'week_9';

        expect(QuestAward.fromJson(json), isNull);
      });

      test('returns null when awardEventId is not 64 hex characters', () {
        final award = _awards(loadFixtureMap('progress_completed.json')).first;
        final json = Map.of(award)
          ..['awardEventId'] = (award['awardEventId']! as String).substring(1);

        expect(QuestAward.fromJson(json), isNull);
      });

      test('returns null when badgeCoordinate is not kind 30009', () {
        final award = _awards(loadFixtureMap('progress_completed.json')).first;
        final json = Map.of(award)
          ..['badgeCoordinate'] = (award['badgeCoordinate']! as String)
              .replaceFirst('30009:', '30008:');

        expect(QuestAward.fromJson(json), isNull);
      });

      test('compares awards by value', () {
        final award = _awards(loadFixtureMap('progress_completed.json')).first;

        expect(
          QuestAward.fromJson(Map.of(award)),
          equals(QuestAward.fromJson(award)),
        );
        expect(
          QuestAward.fromJson(Map.of(award)..['kind'] = 'week_2'),
          isNot(equals(QuestAward.fromJson(award))),
        );
      });

      test('returns null when awardedAt is missing', () {
        final json = Map.of(
          _awards(loadFixtureMap('progress_completed.json')).first,
        )..remove('awardedAt');

        expect(QuestAward.fromJson(json), isNull);
      });

      test(
        'rejects out-of-range dates and times instead of rolling them over',
        () {
          final award = _awards(
            loadFixtureMap('progress_completed.json'),
          ).first;
          for (final timestamp in [
            '2026-02-30T12:00:00Z',
            '2026-02-29T12:00:00+01:00',
            '2024-02-29T24:30:00Z',
            '2024-13-01T12:00:00Z',
          ]) {
            expect(
              QuestAward.fromJson({...award, 'awardedAt': timestamp}),
              isNull,
              reason: timestamp,
            );
          }
        },
      );

      test('normalizes a valid leap-day timestamp with an offset', () {
        final award = _awards(loadFixtureMap('progress_completed.json')).first;
        final parsed = QuestAward.fromJson({
          ...award,
          'awardedAt': '2024-02-29T23:30:00-01:00',
        });

        expect(parsed?.awardedAt, equals(DateTime.utc(2024, 3, 1, 0, 30)));
      });
    });
  });

  group(QuestProgress, () {
    group('awards', () {
      test('parses the completed fixture with its four awards', () {
        final progress = QuestProgress.fromJson(
          loadFixture('progress_completed.json'),
        );

        expect(progress!.status, equals(QuestStatus.completed));
        expect(progress.completedCount, equals(30));
        expect(progress.awards, hasLength(4));
      });

      test('drops an invalid award and keeps the rest', () {
        final json = loadFixtureMap('progress_completed.json');
        final awards = _awards(json);
        awards[0] = Map.of(awards[0])..['kind'] = 'week_9';
        json['awards'] = awards;

        final progress = QuestProgress.fromJson(json);

        expect(progress!.awards, hasLength(3));
        expect(
          progress.awards.map((a) => a.kind),
          isNot(contains(QuestAwardKind.week1)),
        );
      });

      test('treats missing awards as none', () {
        final json = loadFixtureMap('progress_active.json')..remove('awards');

        expect(QuestProgress.fromJson(json)!.awards, isEmpty);
      });
    });
  });
}
