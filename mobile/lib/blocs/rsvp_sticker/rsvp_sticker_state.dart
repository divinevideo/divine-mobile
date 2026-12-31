part of 'rsvp_sticker_cubit.dart';

/// Whether who is coming has been read.
enum RsvpStickerStatus {
  /// Being read.
  loading,

  /// Read; [RsvpStickerState.attendance] holds it.
  ready,

  /// Could not be read; the sticker shows as the frames show it.
  unavailable,
}

/// What became of the viewer's last answer.
enum RsvpResponseStatus {
  /// None given here.
  none,

  /// On its way.
  sending,

  /// Sent: the viewer comes.
  joined,

  /// Sent: the viewer no longer comes.
  left,

  /// Could not be sent, and was taken back.
  failed,

  /// Not sent: the account may not join events. Taken back.
  refused,
}

/// What became of the reminder an answer set or removed.
enum RsvpReminderStatus {
  /// Set for when the event starts.
  set,

  /// Removed.
  removed,

  /// Not set: the app may not show notifications.
  notificationsOff,

  /// Not set: the platform could not set it, as on the web.
  failed,
}

/// Who is coming to the event an RSVP sticker points to.
class RsvpStickerState extends Equatable {
  const RsvpStickerState({
    this.status = RsvpStickerStatus.loading,
    this.everyone = const RsvpAttendance(),
    this.attendance = const RsvpAttendance(),
    this.response = RsvpResponseStatus.none,
    this.reminder,
    this.relayGap,
  });

  final RsvpStickerStatus status;

  /// Everyone read to be coming, those the viewer blocked or muted included,
  /// with the viewer's own answer: what [attendance] is worked out from
  /// again when the blocks change.
  final RsvpAttendance everyone;

  /// Who is coming as the viewer sees it, the viewer's own answer included.
  final RsvpAttendance attendance;

  /// What became of the viewer's last answer.
  final RsvpResponseStatus response;

  /// What became of the reminder the last answer set or removed, or `null`
  /// when it touched none.
  final RsvpReminderStatus? reminder;

  /// Which relays kept the last answer from being sent, when relays are why
  /// it [RsvpResponseStatus.failed].
  final RelayGap? relayGap;

  RsvpStickerState copyWith({
    RsvpStickerStatus? status,
    RsvpAttendance? everyone,
    RsvpAttendance? attendance,
    RsvpResponseStatus? response,
    RsvpReminderStatus? Function()? reminder,
    RelayGap? Function()? relayGap,
  }) => RsvpStickerState(
    status: status ?? this.status,
    everyone: everyone ?? this.everyone,
    attendance: attendance ?? this.attendance,
    response: response ?? this.response,
    reminder: reminder == null ? this.reminder : reminder(),
    relayGap: relayGap == null ? this.relayGap : relayGap(),
  );

  @override
  List<Object?> get props => [
    status,
    everyone,
    attendance,
    response,
    reminder,
    relayGap,
  ];
}
