// ABOUTME: Who said they come to a calendar event, read from the RSVPs on it,
// ABOUTME: and what the viewer said themselves.

import 'package:equatable/equatable.dart';

/// What an RSVP says about coming, as NIP-52 names it in its `status` tag.
enum RsvpStatus {
  /// Coming.
  accepted,

  /// Not coming.
  declined,

  /// Maybe coming.
  tentative;

  /// The status [value] names, or `null` when it names none.
  static RsvpStatus? parse(String? value) => values.asNameMap()[value];
}

/// Who is coming to a calendar event: everyone's latest RSVP on it, one per
/// person.
class RsvpAttendance extends Equatable {
  /// Creates the attendance of [going], the newest first.
  const RsvpAttendance({
    this.going = const [],
    this.countIsAtLeast = false,
    this.ownStatus,
  });

  /// The hex public keys of those whose latest RSVP says they come, the
  /// newest first.
  final List<String> going;

  /// Whether more RSVPs may exist than were read, so [count] is a floor.
  final bool countIsAtLeast;

  /// What the viewer's latest RSVP says, or `null` when they sent none.
  final RsvpStatus? ownStatus;

  /// How many are coming.
  int get count => going.length;

  /// Whether the viewer said they come.
  bool get isGoing => ownStatus == RsvpStatus.accepted;

  @override
  List<Object?> get props => [going, countIsAtLeast, ownStatus];
}
