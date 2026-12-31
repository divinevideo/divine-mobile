// ABOUTME: Loads who is coming to the event an RSVP sticker on a playing video
// ABOUTME: points to, and says the viewer comes, or no longer does.

import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_client/nostr_client.dart' show RelayGap;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/notification_helpers.dart'
    show NotificationPayloadKeys;
import 'package:openvine/services/notification_service.dart';
import 'package:rsvp_repository/rsvp_repository.dart';

part 'rsvp_sticker_state.dart';

/// The event behind one RSVP sticker on the active video, who is coming to
/// it, and the viewer's own answer.
class RsvpStickerCubit extends Cubit<RsvpStickerState>
    with CloseGuardedEmit<RsvpStickerState> {
  /// Reads the event at [address], starting at [start], through [repository],
  /// as [viewer], and sets its reminder through [notifications]; a tap on the
  /// reminder opens the video [videoId], at [videoAddress] when it has one.
  RsvpStickerCubit({
    required RsvpRepository repository,
    required NotificationService notifications,
    required this.address,
    required this.start,
    required this.viewer,
    required this.videoId,
    this.videoAddress,
  }) : _repository = repository,
       _notifications = notifications,
       super(const RsvpStickerState());

  final RsvpRepository _repository;
  final NotificationService _notifications;

  /// The address of the calendar event.
  final String address;

  /// When the event starts.
  final DateTime start;

  /// The hex public key of the viewer, or `null` when signed out.
  final String? viewer;

  /// The id of the video the sticker is on, which the reminder opens.
  final String videoId;

  /// The address of the video the sticker is on, when it has one.
  final String? videoAddress;

  /// Whether the viewer may answer now: a protected minor, kept out of
  /// events as they are out of messages, may take back an answer given
  /// before the restriction, so it leaves the card, but not give one.
  ///
  /// Asked when the viewer answers, so a verdict that comes in while the card
  /// is shown applies without replacing it.
  bool get mayAnswer => !_repository.isRestricted || state.attendance.isGoing;

  /// The id of [viewer]'s reminder for the event at [address], the same
  /// every time the app runs, so a later answer finds the reminder an earlier
  /// one set. Another account on the phone answers for itself and keeps a
  /// reminder of its own.
  static int reminderIdFor(String address, String viewer) {
    // FNV-1a: String.hashCode may differ from one run of the app to the next.
    var hash = 0x811c9dc5;
    for (final unit in 'rsvp|$viewer|$address'.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    // Notification ids are 32-bit signed integers on Android.
    return hash & 0x7fffffff;
  }

  /// Reads who is coming.
  Future<void> load() async {
    final RsvpAttendance attendance;
    try {
      attendance = await _repository.fetchAttendance(address);
    } catch (error, stackTrace) {
      // Unexpected: a read no relay answers finds no one rather than
      // throwing. The sticker stays as the frames show it.
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(status: RsvpStickerStatus.unavailable));
      return;
    }
    emitIfOpen(
      state.copyWith(
        status: RsvpStickerStatus.ready,
        everyone: attendance,
        attendance: _repository.visible(attendance),
      ),
    );
  }

  /// Shows who is coming again under the blocks and mutes in force now,
  /// from what was read, so an answer on its way is neither dropped nor
  /// read back before the relays have it.
  void blocksChanged() {
    if (state.status != RsvpStickerStatus.ready) return;
    emitIfOpen(
      state.copyWith(attendance: _repository.visible(state.everyone)),
    );
  }

  /// Says the viewer comes, or no longer does when they said so before, and
  /// sets or removes the reminder showing [reminderTitle] and [reminderBody]
  /// when the event starts, which opens the video.
  ///
  /// The answer shows at once and is taken back if it cannot be sent, or if
  /// the account turns out not to be allowed to join while it is sent. A tap
  /// while one is on its way, or one a viewer may not give, see [mayAnswer],
  /// does nothing.
  Future<void> toggled({
    required String reminderTitle,
    required String reminderBody,
  }) async {
    final viewer = this.viewer;
    if (viewer == null ||
        !mayAnswer ||
        state.status != RsvpStickerStatus.ready ||
        state.response == RsvpResponseStatus.sending) {
      return;
    }
    final before = state.everyone;
    final going = !state.attendance.isGoing;
    final answered = _withOwnAnswer(before, viewer, going: going);
    emit(
      state.copyWith(
        everyone: answered,
        attendance: _repository.visible(answered),
        response: RsvpResponseStatus.sending,
        relayGap: () => null,
      ),
    );
    try {
      await _repository.respond(
        address,
        status: going ? RsvpStatus.accepted : RsvpStatus.declined,
      );
    } on RsvpRestrictedException catch (error, stackTrace) {
      addError(error, stackTrace);
      _takeBack(before, RsvpResponseStatus.refused);
      return;
    } on RsvpException catch (error, stackTrace) {
      addError(error, stackTrace);
      _takeBack(before, RsvpResponseStatus.failed, relayGap: error.gap);
      return;
    } catch (error, stackTrace) {
      addError(Reportable(error, context: 'toggled'), stackTrace);
      _takeBack(before, RsvpResponseStatus.failed);
      return;
    }
    // Nothing to be reminded of once it started; one set before still goes.
    final reminder = going && !start.isAfter(clock.now())
        ? null
        : await _notifications.setReminder(
            id: reminderIdFor(address, viewer),
            enabled: going,
            title: reminderTitle,
            body: reminderBody,
            at: start,
            payload: jsonEncode({
              NotificationPayloadKeys.referencedEventId: videoId,
              NotificationPayloadKeys.referencedAddress: ?videoAddress,
            }),
          );
    emitIfOpen(
      state.copyWith(
        response: going ? RsvpResponseStatus.joined : RsvpResponseStatus.left,
        reminder: () => switch (reminder) {
          null => null,
          ReminderToggle.scheduled => RsvpReminderStatus.set,
          ReminderToggle.cancelled => RsvpReminderStatus.removed,
          ReminderToggle.denied => RsvpReminderStatus.notificationsOff,
          ReminderToggle.failed => RsvpReminderStatus.failed,
        },
      ),
    );
  }

  /// Shows [everyone] again as it was before an answer that did not go out,
  /// under the blocks in force now, with [response], and [relayGap] when
  /// relays are why.
  void _takeBack(
    RsvpAttendance everyone,
    RsvpResponseStatus response, {
    RelayGap? relayGap,
  }) => emitIfOpen(
    state.copyWith(
      everyone: everyone,
      attendance: _repository.visible(everyone),
      response: response,
      relayGap: () => relayGap,
    ),
  );

  /// [attendance] with [viewer] coming, the newest, or no longer coming.
  static RsvpAttendance _withOwnAnswer(
    RsvpAttendance attendance,
    String viewer, {
    required bool going,
  }) => RsvpAttendance(
    going: [
      if (going) viewer,
      for (final pubkey in attendance.going)
        if (pubkey != viewer) pubkey,
    ],
    countIsAtLeast: attendance.countIsAtLeast,
    ownStatus: going ? RsvpStatus.accepted : RsvpStatus.declined,
  );
}
