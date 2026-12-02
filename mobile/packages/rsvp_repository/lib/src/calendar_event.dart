// ABOUTME: The NIP-52 time-based calendar event an RSVP sticker publishes with
// ABOUTME: its video, and the address viewers answer it at.

import 'package:equatable/equatable.dart';

/// A NIP-52 time-based calendar event (`kind:31923`): a title and the moment
/// it starts, which viewers say they come to.
///
/// It is addressable, so publishing it again with the same [id] replaces it,
/// and the RSVPs pointing to its [addressOf] stay with it.
class CalendarEvent extends Equatable {
  /// Creates the event [id] names, titled [title] and starting at [start].
  CalendarEvent({
    required this.id,
    required this.title,
    required DateTime start,
  }) : start = start.toUtc();

  /// The kind of a time-based calendar event.
  static const int eventKind = 31923;

  /// The seconds in a day, which the `D` tag counts the start's day in.
  static const int _secondsPerDay = 86400;

  /// The `d` tag, chosen once by the creator's device and kept when the
  /// event is published again.
  final String id;

  /// What the event is called.
  final String title;

  /// When the event starts, in UTC.
  final DateTime start;

  /// [start] in Unix seconds.
  int get startSeconds =>
      start.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond;

  /// The address of this event published by [pubkey]:
  /// `31923:<pubkey>:<d>`.
  String addressOf(String pubkey) => '$eventKind:$pubkey:$id';

  /// The tags the event is published with.
  List<List<String>> toTags() => [
    ['d', id],
    ['title', title],
    ['start', '$startSeconds'],
    ['D', '${startSeconds ~/ _secondsPerDay}'],
  ];

  /// The `d` tag of [address] when it is the address of a time-based
  /// calendar event, `31923:<pubkey>:<d>`, or `null` when it is not.
  static String? idOfAddress(String address) {
    final parts = address.split(':');
    if (parts.length < 3 || parts.first != '$eventKind') return null;
    final id = parts.skip(2).join(':');
    return id.isEmpty ? null : id;
  }

  /// The pubkey that published the calendar event at [address], or `null`
  /// when it is no address of one.
  static String? pubkeyOfAddress(String address) {
    if (idOfAddress(address) == null) return null;
    final pubkey = address.split(':')[1];
    return pubkey.isEmpty ? null : pubkey;
  }

  @override
  List<Object?> get props => [id, title, start];
}
