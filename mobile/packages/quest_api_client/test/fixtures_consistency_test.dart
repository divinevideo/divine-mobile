import 'package:quest_api_client/quest_api_client.dart';
import 'package:test/test.dart';

import 'helpers/fixtures.dart';

/// The fixtures' account lives at UTC-5, matching `joinedAt` in each one.
const _fixtureOffset = Duration(hours: -5);

DateTime _localDate(DateTime utc) {
  final local = utc.add(_fixtureOffset);
  return DateTime.utc(local.year, local.month, local.day);
}

void main() {
  group('fixtures', () {
    for (final name in [
      'progress_active.json',
      'progress_completed.json',
      'progress_expired.json',
    ]) {
      group(name, () {
        late QuestProgress progress;

        setUp(() {
          progress = QuestProgress.fromJson(loadFixture(name))!;
        });

        test('marks a day on time only when completed on its own day', () {
          final joinDate = _localDate(progress.joinedAt!);
          for (final day in progress.days.where((d) => d.completedAt != null)) {
            final dueDate = joinDate.add(Duration(days: day.day - 1));
            final doneDate = _localDate(day.completedAt!);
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

        test('awards each badge after the completion that earned it', () {
          final completions =
              progress.days.map((d) => d.completedAt).nonNulls.toList()..sort();
          const threshold = {
            QuestAwardKind.week1: 7,
            QuestAwardKind.week2: 14,
            QuestAwardKind.week3: 21,
            QuestAwardKind.ultimate: 30,
            QuestAwardKind.ultimateOnTime: 30,
          };
          for (final award in progress.awards) {
            final earnedAt = completions[threshold[award.kind]! - 1];
            expect(
              award.awardedAt.isAfter(earnedAt),
              isTrue,
              reason: '${award.kind} awarded before it was earned',
            );
          }
        });
      });
    }
  });
}
