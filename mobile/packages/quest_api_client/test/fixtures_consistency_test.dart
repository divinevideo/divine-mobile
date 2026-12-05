import 'package:quest_api_client/quest_api_client.dart';
import 'package:test/test.dart';

import 'helpers/fixtures.dart';

/// The fixtures' account lives at UTC-5, matching `joinedAt` in each one.
const _fixtureOffset = Duration(hours: -5);
const _calendarFixtures = [
  'progress_active.json',
  'progress_completed.json',
  'progress_expired.json',
  'progress_unknown_quest.json',
];

DateTime _localDate(DateTime utc) {
  final local = utc.add(_fixtureOffset);
  return DateTime.utc(local.year, local.month, local.day);
}

void main() {
  group('fixtures', () {
    const expectedAwards = {
      'progress_active.json': <QuestAwardKind>[],
      'progress_completed.json': [
        QuestAwardKind.week1,
        QuestAwardKind.week2,
        QuestAwardKind.week3,
        QuestAwardKind.ultimate,
      ],
      'progress_expired.json': [
        QuestAwardKind.week1,
        QuestAwardKind.week2,
        QuestAwardKind.week3,
      ],
    };
    for (final MapEntry(key: name, value: kinds) in expectedAwards.entries) {
      group(name, () {
        late QuestProgress progress;

        setUp(() {
          progress = QuestProgress.fromJson(loadFixture(name))!;
        });

        test('ends at the start of local calendar day 46', () {
          final joinDate = _localDate(progress.joinedAt!);
          final deadline = joinDate
              .add(const Duration(days: 45))
              .subtract(_fixtureOffset);

          expect(progress.deadline, equals(deadline));
        });

        test('marks a day on time only when completed on its own day', () {
          final joinedAt = progress.joinedAt!;
          final joinDate = _localDate(joinedAt);
          for (final day in progress.days) {
            if (day.state != QuestDayState.done) {
              expect(day.completedAt, isNull);
              expect(day.onTime, isFalse);
              continue;
            }
            final completedAt = day.completedAt!;
            final dueDate = joinDate.add(Duration(days: day.day - 1));
            final doneDate = _localDate(completedAt);
            expect(completedAt.isBefore(joinedAt), isFalse);
            expect(completedAt.isBefore(progress.deadline!), isTrue);
            expect(
              doneDate.isBefore(dueDate),
              isFalse,
              reason: 'day ${day.day} completed before it unlocked',
            );
            expect(
              day.onTime,
              equals(doneDate == dueDate),
              reason: 'day ${day.day} onTime does not match its completion',
            );
          }
        });

        test('includes each earned badge at or after its completion', () {
          final completions =
              progress.days.map((d) => d.completedAt).nonNulls.toList()..sort();
          const threshold = {
            QuestAwardKind.week1: 7,
            QuestAwardKind.week2: 14,
            QuestAwardKind.week3: 21,
            QuestAwardKind.ultimate: 30,
            QuestAwardKind.ultimateOnTime: 30,
          };
          expect(
            progress.awards.map((award) => award.kind),
            unorderedEquals(kinds),
          );
          for (final award in progress.awards) {
            final earnedAt = completions[threshold[award.kind]! - 1];
            expect(
              award.awardedAt.isBefore(earnedAt),
              isFalse,
              reason: '${award.kind} awarded before it was earned',
            );
          }
        });
      });
    }

    test('makes every invite quest reportable by the app', () {
      const questIds = {
        7: 'invite_friend',
        15: 'share_invite_link',
        22: 'share_invite_link',
      };
      for (final name in _calendarFixtures) {
        final progress = QuestProgress.fromJson(loadFixture(name))!;
        for (final MapEntry(key: day, value: questId) in questIds.entries) {
          final quest = progress.days[day - 1];
          expect(quest.questId, equals(questId), reason: '$name day $day');
          expect(
            quest.confirmation,
            equals(QuestConfirmation.app),
            reason: '$name day $day must allow sharing to complete the quest',
          );
        }
      }
    });

    test('carries progress counts on every multi-action quest', () {
      const targets = {
        'like_videos': 3,
        'follow_creators': 5,
        'comment_new_creators': 3,
        'thank_people': 3,
      };
      for (final name in _calendarFixtures) {
        final progress = QuestProgress.fromJson(loadFixture(name))!;
        for (final MapEntry(key: questId, value: target) in targets.entries) {
          final day = progress.days.singleWhere(
            (day) => day.questId == questId,
          );
          final where = '$name day ${day.day} ($questId)';
          expect(day.target, equals(target), reason: where);
          final expectedCount = switch (day.state) {
            QuestDayState.done => equals(target),
            QuestDayState.locked => equals(0),
            QuestDayState.open => inInclusiveRange(0, target - 1),
          };
          expect(day.current, expectedCount, reason: where);
        }
      }
    });
  });
}
