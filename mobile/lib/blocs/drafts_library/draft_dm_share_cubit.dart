// ABOUTME: Exports a saved draft and queues it for one recipient.

import 'dart:io';

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/services/draft_dm_sender.dart';
import 'package:openvine/services/video_dm_outbox.dart';

enum DraftDmShareState {
  idle,
  preparing,
  queued,
  failed,
  tooLarge,
  blocked,
  recipientBlockedByUs,
  retiredRecipient,
  accountChanged,
}

/// Prepares an editable project for the active account's DM outbox.
class DraftDmShareCubit extends Cubit<DraftDmShareState>
    with CloseGuardedEmit<DraftDmShareState> {
  DraftDmShareCubit({
    required String senderPubkey,
    required String recipientPubkey,
    required Future<DivineVideoDraft?> Function(String) loadDraft,
    required Future<void> Function(DivineVideoDraft) signDraft,
    required Future<File> Function(DivineVideoDraft) exportDraft,
    required Future<String?> Function(DivineVideoDraft) readCoverBlurhash,
    required bool Function() ownsSession,
    required DmSendPolicy sendPolicy,
    required bool Function(String) isBlocked,
    required VideoDmOutbox outbox,
  }) : super(DraftDmShareState.idle) {
    _sender = DraftDmSender(
      senderPubkey: senderPubkey,
      recipientPubkeys: [recipientPubkey],
      loadDraft: loadDraft,
      signDraft: signDraft,
      exportDraft: exportDraft,
      readCoverBlurhash: readCoverBlurhash,
      // A closed confirmation no longer owns the send.
      ownsSession: () => !isClosed && ownsSession(),
      sendPolicy: sendPolicy,
      isBlocked: isBlocked,
      outbox: outbox,
    );
  }

  late final DraftDmSender _sender;

  String get conversationId => _sender.conversationId;

  Future<void> send(String draftId) async {
    if (isClosed ||
        state == DraftDmShareState.preparing ||
        state == DraftDmShareState.queued) {
      return;
    }
    emitIfOpen(DraftDmShareState.preparing);
    final outcome = await _sender.send(draftId);
    emitIfOpen(switch (outcome) {
      DraftDmSendOutcome.queued => DraftDmShareState.queued,
      DraftDmSendOutcome.failed => DraftDmShareState.failed,
      DraftDmSendOutcome.tooLarge => DraftDmShareState.tooLarge,
      DraftDmSendOutcome.blocked => DraftDmShareState.blocked,
      DraftDmSendOutcome.recipientBlockedByUs =>
        DraftDmShareState.recipientBlockedByUs,
      DraftDmSendOutcome.retiredRecipient => DraftDmShareState.retiredRecipient,
      DraftDmSendOutcome.accountChanged => DraftDmShareState.accountChanged,
    });
  }
}
