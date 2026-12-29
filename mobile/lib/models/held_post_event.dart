// ABOUTME: A signed event that waits for its scheduled post to go live
// ABOUTME: (#12432): the post's sound or captions, and what became of it.

import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:nostr_sdk/event.dart';

/// Receives a scheduled video [event] once it is signed, with the sound it
/// points to when that is not public yet either.
typedef ScheduledPostSigned = void Function(
  Event event,
  HeldPostEvent? heldSound,
);

/// What the relay's hold queue is known to have of a [HeldPostEvent].
enum HeldEventHandOff {
  /// Never offered, or every offer is known to have missed the queue.
  none,

  /// Offered without a verdict: the relay may hold it.
  unconfirmed,

  /// The relay accepted it.
  held,
}

/// An event a scheduled video points to, signed for the same publish time and
/// not public before it.
class HeldPostEvent extends Equatable {
  const HeldPostEvent(
    this.event, {
    this.savesToMySounds = false,
    this.handOff = HeldEventHandOff.none,
  });

  factory HeldPostEvent._fromJson(Map<String, dynamic> json) => HeldPostEvent(
    Event.fromJson(json['event'] as Map<String, dynamic>),
    savesToMySounds: json['saves_to_my_sounds'] as bool? ?? false,
    handOff:
        HeldEventHandOff.values.asNameMap()[json['hand_off']] ??
        HeldEventHandOff.unconfirmed,
  );

  /// The events stored in [encoded], or none for null.
  static List<HeldPostEvent> decodeAll(String? encoded) => [
    if (encoded != null)
      for (final json in jsonDecode(encoded) as List<dynamic>)
        HeldPostEvent._fromJson(json as Map<String, dynamic>),
  ];

  /// The stored form of [events], or null when there are none.
  static String? encodeAll(List<HeldPostEvent> events) => events.isEmpty
      ? null
      : jsonEncode([for (final held in events) held._toJson()]);

  final Event event;

  /// Whether this is a sound the creator made, which joins My Sounds once it
  /// is public.
  final bool savesToMySounds;

  final HeldEventHandOff handOff;

  /// Whether the relay could publish this without the app.
  bool get mayBeHeldByRelay => handOff != HeldEventHandOff.none;

  /// When the relay would publish this: it goes by the event's own date.
  DateTime get publishAtUtc => DateTime.fromMillisecondsSinceEpoch(
    event.createdAt * Duration.millisecondsPerSecond,
    isUtc: true,
  );

  HeldPostEvent withHandOff(HeldEventHandOff handOff) => HeldPostEvent(
    event,
    savesToMySounds: savesToMySounds,
    handOff: handOff,
  );

  Map<String, dynamic> _toJson() => {
    'event': event.toJson(),
    'saves_to_my_sounds': savesToMySounds,
    'hand_off': handOff.name,
  };

  @override
  List<Object?> get props => [event.id, savesToMySounds, handOff];
}
