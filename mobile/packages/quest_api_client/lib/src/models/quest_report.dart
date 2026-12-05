import 'package:meta/meta.dart';

/// The body of a completion report for an app-reportable quest.
///
/// It carries the quest id and day only: never message content, recipients
/// or group members.
@immutable
class QuestReport {
  /// Creates a report.
  const QuestReport({required this.questId, required this.day});

  /// The quest being reported done.
  final String questId;

  /// The day the quest belongs to.
  final int day;

  /// The request body.
  Map<String, Object> toJson() => {'questId': questId, 'day': day};
}
