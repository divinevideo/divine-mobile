import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:quest_api_client/src/models/quest_award.dart';
import 'package:quest_api_client/src/models/quest_day.dart';
import 'package:quest_api_client/src/wire.dart';

/// Where an account stands in 30 Days of Divine.
enum QuestStatus {
  /// The quest is running for this account.
  active,

  /// All 30 quests are done within the deadline.
  completed,

  /// The deadline passed before all 30 were done.
  expired,

  /// The account is in the measurement holdout and gets no quest.
  holdout,

  /// The account cannot take part, for example because it is not new.
  notEligible,
}

/// The number of days in the quest calendar.
const int questDayCount = 30;

const _questWindowDays = 45;

/// An account's 30 Days of Divine progress, as the quest service reports it.
@immutable
class QuestProgress extends Equatable {
  /// Creates progress.
  ///
  /// [days] and [awards] are copied into unmodifiable lists, so changing the
  /// caller's lists later does not change this snapshot.
  QuestProgress({
    required this.version,
    required this.status,
    this.joinedAt,
    this.today,
    this.deadline,
    List<QuestDay> days = const [],
    List<QuestAward> awards = const [],
    this.featuringOptIn = false,
  }) : days = List.unmodifiable(days),
       awards = List.unmodifiable(awards);

  /// Wire format version. Additive changes keep the same major path.
  final int version;

  /// Where the account stands.
  final QuestStatus status;

  /// When the account joined, in UTC. Day 1 is this day.
  final DateTime? joinedAt;

  /// The current day number, 1 to 45. Only set while [status] is active.
  final int? today;

  /// When the 45-day window closes, in UTC.
  final DateTime? deadline;

  /// The 30 days, sorted by day number. Unmodifiable.
  final List<QuestDay> days;

  /// Badge awards already published for the account. Unmodifiable.
  final List<QuestAward> awards;

  /// Whether a finisher opted in to the New Diviners spot.
  final bool featuringOptIn;

  /// The number of completed days.
  int get completedCount =>
      days.where((d) => d.state == QuestDayState.done).length;

  /// Whether the app should show the quest at all.
  bool get isVisible =>
      status == QuestStatus.active || status == QuestStatus.completed;

  /// Parses the progress response body.
  ///
  /// Returns `null` when [json] is not a valid progress document: a non-object
  /// root, a missing status, an active status without a valid `today`, or
  /// `days` that are not exactly 1 to [questDayCount], once each. An unknown
  /// status reads as [QuestStatus.notEligible]. Only that status and
  /// [QuestStatus.holdout] may omit `days` or send it empty.
  static QuestProgress? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final version = json['version'];
    final status = _statusFromWire(json['status']);
    if (version is! int || status == null) return null;
    int? today;
    if (status == QuestStatus.active) {
      final value = json['today'];
      if (value is! int || value < 1 || value > _questWindowDays) return null;
      today = value;
    }
    final rawDays = json['days'];
    final List<QuestDay>? days;
    if (_mayOmitDays(status) && (rawDays == null || _isEmptyList(rawDays))) {
      days = const [];
    } else {
      days = _parseDays(rawDays);
    }
    if (days == null) return null;
    return QuestProgress(
      version: version,
      status: status,
      joinedAt: parseUtc(json['joinedAt']),
      today: today,
      deadline: parseUtc(json['deadline']),
      days: days,
      awards: _parseAwards(json['awards']),
      featuringOptIn: json['featuringOptIn'] == true,
    );
  }

  @override
  List<Object?> get props => [
    version,
    status,
    joinedAt,
    today,
    deadline,
    days,
    awards,
    featuringOptIn,
  ];
}

List<QuestDay>? _parseDays(Object? json) {
  if (json is! List<Object?>) return null;
  final days = <QuestDay>[];
  for (final entry in json) {
    final day = QuestDay.fromJson(entry);
    if (day == null) return null;
    days.add(day);
  }
  days.sort((a, b) => a.day.compareTo(b.day));
  for (var i = 0; i < days.length; i++) {
    if (days[i].day != i + 1) return null;
  }
  return days.length == questDayCount ? days : null;
}

/// Drops an award this app cannot read rather than rejecting the whole
/// progress document.
List<QuestAward> _parseAwards(Object? json) => json is List<Object?>
    ? json.map(QuestAward.fromJson).nonNulls.toList()
    : const [];

bool _isEmptyList(Object? value) => value is List<Object?> && value.isEmpty;

bool _mayOmitDays(QuestStatus status) =>
    status == QuestStatus.holdout || status == QuestStatus.notEligible;

QuestStatus? _statusFromWire(Object? value) => switch (value) {
  'active' => QuestStatus.active,
  'completed' => QuestStatus.completed,
  'expired' => QuestStatus.expired,
  'holdout' => QuestStatus.holdout,
  String() => QuestStatus.notEligible,
  _ => null,
};
