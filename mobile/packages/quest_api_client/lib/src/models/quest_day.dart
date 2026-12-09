import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:quest_api_client/src/wire.dart';

/// The number of days in the quest calendar.
const int questDayCount = 30;

/// Where a day stands for the account.
enum QuestDayState {
  /// Not unlocked yet.
  locked,

  /// Unlocked and not done.
  open,

  /// Completed.
  done,
}

/// How the quest service confirms a day's quest.
enum QuestConfirmation {
  /// Checked by the server against public Nostr events.
  public,

  /// Reported by the app.
  app,

  /// Confirmed when an invited friend joins and finishes their day 1.
  referral,

  /// A confirmation method this app version does not know. The quest is still
  /// shown. The service decides whether it accepts an app report.
  unknown,
}

/// One day of the 30 Days of Divine calendar.
@immutable
class QuestDay extends Equatable {
  /// Creates a day.
  ///
  /// [params] is deep-copied into unmodifiable maps and lists, so changing the
  /// caller's map later does not change this day. Throws an [ArgumentError]
  /// when [params] holds anything that is not JSON.
  QuestDay({
    required int day,
    required String questId,
    required QuestConfirmation confirmation,
    required QuestDayState state,
    bool onTime = false,
    DateTime? completedAt,
    int? current,
    int? target,
    Map<String, Object?> params = const {},
  }) : this._(
         day: day,
         questId: questId,
         confirmation: confirmation,
         state: state,
         onTime: onTime,
         completedAt: completedAt,
         current: current,
         target: target,
         params: freezeJsonObject(params),
       );

  const QuestDay._({
    required this.day,
    required this.questId,
    required this.confirmation,
    required this.state,
    required this.onTime,
    required this.completedAt,
    required this.current,
    required this.target,
    required this.params,
  });

  /// Day number, 1 to 30.
  final int day;

  /// Server-assigned quest id. The app maps it to localized copy.
  final String questId;

  /// How completion is confirmed.
  final QuestConfirmation confirmation;

  /// Where the day stands.
  final QuestDayState state;

  /// Whether the quest was completed on its own day.
  final bool onTime;

  /// When the quest was completed, in UTC.
  final DateTime? completedAt;

  /// Progress toward [target], for counted quests.
  final int? current;

  /// The count that completes a counted quest.
  final int? target;

  /// Quest-specific parameters, such as a prompt or challenge id.
  /// Unmodifiable, including nested maps and lists.
  final Map<String, Object?> params;

  /// Parses one entry of the progress response's `days`.
  ///
  /// Returns `null` when [json] is not a valid day. `params` that are not a
  /// JSON object read as empty.
  static QuestDay? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final day = json['day'];
    final questId = json['questId'];
    final confirmation = _confirmationFromWire(json['confirmation']);
    final state = _stateFromWire(json['state']);
    if (day is! int || day < 1 || day > questDayCount) return null;
    if (questId is! String || questId.isEmpty) return null;
    final params = json['params'];
    return QuestDay._(
      day: day,
      questId: questId,
      confirmation: confirmation,
      state: state,
      onTime: json['onTime'] == true,
      completedAt: parseUtc(json['completedAt']),
      current: _intOrNull(json['current']),
      target: _intOrNull(json['target']),
      params: params is Map<Object?, Object?>
          ? tryFreezeJsonObject(params) ?? const {}
          : const {},
    );
  }

  @override
  List<Object?> get props => [
    day,
    questId,
    confirmation,
    state,
    onTime,
    completedAt,
    current,
    target,
    params,
  ];
}

int? _intOrNull(Object? value) => value is int ? value : null;

QuestConfirmation _confirmationFromWire(Object? value) => switch (value) {
  'public' => QuestConfirmation.public,
  'app' => QuestConfirmation.app,
  'referral' => QuestConfirmation.referral,
  _ => QuestConfirmation.unknown,
};

/// An unknown state reads as locked, so a newer server never shows a quest
/// as done or open that this app cannot interpret.
QuestDayState _stateFromWire(Object? value) => switch (value) {
  'open' => QuestDayState.open,
  'done' => QuestDayState.done,
  _ => QuestDayState.locked,
};
