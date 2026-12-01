import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:quest_api_client/src/wire.dart';

/// Which 30 Days of Divine badge an award is for.
enum QuestAwardKind {
  /// Seven completed quests.
  week1,

  /// Fourteen completed quests.
  week2,

  /// Twenty-one completed quests.
  week3,

  /// All 30 quests within the deadline: Ultimate Diviner.
  ultimate,

  /// All 30 quests, each on its own day.
  ultimateOnTime,
}

/// A NIP-58 badge award the quest service published for the account.
@immutable
class QuestAward extends Equatable {
  /// Creates an award.
  const QuestAward({
    required this.kind,
    required this.awardEventId,
    required this.badgeCoordinate,
    required this.awardedAt,
  });

  /// Which badge was awarded.
  final QuestAwardKind kind;

  /// The kind 8 award event id, 64 lowercase hex characters.
  final String awardEventId;

  /// The badge definition coordinate, `30009:<issuer hex>:<d>`.
  final String badgeCoordinate;

  /// When the award was published, in UTC.
  final DateTime awardedAt;

  /// Parses one entry of the progress response's `awards`.
  ///
  /// Returns `null` for an unknown kind, a malformed event id or coordinate,
  /// or a missing or invalid timestamp.
  static QuestAward? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final kind = _kindFromWire(json['kind']);
    final eventId = json['awardEventId'];
    final coordinate = json['badgeCoordinate'];
    final awardedAt = parseUtc(json['awardedAt']);
    if (kind == null || awardedAt == null) return null;
    if (eventId is! String || !_hex64.hasMatch(eventId)) return null;
    if (coordinate is! String || !_badgeCoordinate.hasMatch(coordinate)) {
      return null;
    }
    return QuestAward(
      kind: kind,
      awardEventId: eventId,
      badgeCoordinate: coordinate,
      awardedAt: awardedAt,
    );
  }

  @override
  List<Object?> get props => [kind, awardEventId, badgeCoordinate, awardedAt];
}

final _hex64 = RegExp(r'^[0-9a-f]{64}$');
final _badgeCoordinate = RegExp(r'^30009:[0-9a-f]{64}:.+$');

QuestAwardKind? _kindFromWire(Object? value) => switch (value) {
  'week_1' => QuestAwardKind.week1,
  'week_2' => QuestAwardKind.week2,
  'week_3' => QuestAwardKind.week3,
  'ultimate' => QuestAwardKind.ultimate,
  'ultimate_on_time' => QuestAwardKind.ultimateOnTime,
  _ => null,
};
