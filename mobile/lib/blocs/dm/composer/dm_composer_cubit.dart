// ABOUTME: Holds what waits in the DM composer's field to be sent — clips,
// ABOUTME: gallery videos, drafts and stickers — and sends them, in order.

import 'dart:io';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show StickerData;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/services/draft_dm_sender.dart';

part 'dm_composer_state.dart';

/// Keeps the picks that wait in a thread's message field, and sends them to
/// the peer, or to every other member of a group, when the person taps send.
class DmComposerCubit extends Cubit<DmComposerState>
    with CloseGuardedEmit<DmComposerState> {
  DmComposerCubit({
    required void Function(List<DivineVideoClip> clips, int createdAt)
    sendClips,
    required void Function(File video, int createdAt) sendVideo,
    required Future<DraftDmSendOutcome> Function(String draftId, int createdAt)
    sendDraft,
    required void Function(StickerData sticker, int createdAt) sendSticker,
    required Future<Uint8List?> Function(File video) readFrame,
  }) : _sendClips = sendClips,
       _sendVideo = sendVideo,
       _sendDraft = sendDraft,
       _sendSticker = sendSticker,
       _readFrame = readFrame,
       super(const DmComposerState());

  /// Queues library or camera clips, in order, as clip messages: the first
  /// dated `createdAt` in Unix seconds, each later one a second after.
  final void Function(List<DivineVideoClip> clips, int createdAt) _sendClips;

  /// Queues a gallery video, its message dated `createdAt`.
  final void Function(File video, int createdAt) _sendVideo;

  /// Exports and queues one draft, its message dated `createdAt`; see
  /// [DraftDmSender.send].
  final Future<DraftDmSendOutcome> Function(String draftId, int createdAt)
  _sendDraft;

  /// Queues a sticker message dated `createdAt`.
  final void Function(StickerData sticker, int createdAt) _sendSticker;

  /// Reads a frame of a gallery video to show in the field, or null. Never
  /// throws.
  final Future<Uint8List?> Function(File video) _readFrame;

  /// Puts [clips] in the field, after what is already there.
  void addClips(List<DivineVideoClip> clips) {
    if (clips.isEmpty || state.isSending) return;
    var nextId = state.nextId;
    emit(
      state.copyWith(
        attachments: [
          ...state.attachments,
          for (final clip in clips) DmComposerClip(id: nextId++, clip: clip),
        ],
        nextId: nextId,
        status: DmComposerStatus.idle,
      ),
    );
  }

  /// Puts [video] in the field, then reads a frame of it to show there.
  Future<void> addGalleryVideo(File video) async {
    if (state.isSending) return;
    final id = state.nextId;
    emit(
      state.copyWith(
        attachments: [
          ...state.attachments,
          DmComposerGalleryVideo(id: id, file: video),
        ],
        nextId: id + 1,
        status: DmComposerStatus.idle,
      ),
    );
    final frame = await _readFrame(video);
    if (frame == null) return;
    emitIfOpen(
      state.copyWith(
        attachments: [
          for (final attachment in state.attachments)
            if (attachment is DmComposerGalleryVideo && attachment.id == id)
              attachment.withFrame(frame)
            else
              attachment,
        ],
      ),
    );
  }

  /// Puts [draft] in the field, unless it is already there.
  void addDraft(DraftSummary draft) {
    if (state.isSending) return;
    final waiting = state.attachments.any(
      (attachment) =>
          attachment is DmComposerDraft && attachment.draft.id == draft.id,
    );
    if (waiting) return;
    emit(
      state.copyWith(
        attachments: [
          ...state.attachments,
          DmComposerDraft(id: state.nextId, draft: draft),
        ],
        nextId: state.nextId + 1,
        status: DmComposerStatus.idle,
      ),
    );
  }

  /// Puts [sticker] in the field.
  void addSticker(StickerData sticker) {
    if (state.isSending) return;
    emit(
      state.copyWith(
        attachments: [
          ...state.attachments,
          DmComposerSticker(id: state.nextId, sticker: sticker),
        ],
        nextId: state.nextId + 1,
        status: DmComposerStatus.idle,
      ),
    );
  }

  /// Takes the attachment [id] out of the field.
  void remove(int id) {
    if (state.isSending) return;
    emit(
      state.copyWith(
        attachments: [
          for (final attachment in state.attachments)
            if (attachment.id != id) attachment,
        ],
        status: DmComposerStatus.idle,
      ),
    );
  }

  /// Sends what waits in the field, in the order it was picked, and resolves
  /// to whether all of it went out.
  ///
  /// The n-th attachment's message is dated [createdAt] plus n seconds, so
  /// every phone shows them in the order they were picked, whenever each
  /// finishes uploading; text sent after them goes at [createdAt] plus the
  /// number of attachments.
  ///
  /// Clips, videos and stickers are queued at once; a draft is exported first,
  /// which takes a while. Each attachment leaves the field as it is queued.
  /// When a draft cannot be sent, it and everything after it stay, and the
  /// status says why.
  Future<bool> send({required int createdAt}) async {
    if (state.isSending) return false;
    final queue = state.attachments;
    if (queue.isEmpty) return true;
    emit(state.copyWith(status: DmComposerStatus.sending));

    var index = 0;
    while (index < queue.length) {
      final List<DmComposerAttachment> sent;
      final at = createdAt + index;
      switch (queue[index]) {
        case DmComposerClip():
          sent = queue
              .skip(index)
              .takeWhile((a) => a is DmComposerClip)
              .toList();
          _sendClips([for (final a in sent) (a as DmComposerClip).clip], at);
        case final DmComposerGalleryVideo video:
          sent = [video];
          _sendVideo(video.file, at);
        case final DmComposerDraft draft:
          final outcome = await _sendDraft(draft.draft.id, at);
          if (isClosed) return false;
          if (outcome != DraftDmSendOutcome.queued) {
            emitIfOpen(state.copyWith(status: _statusFor(outcome)));
            return false;
          }
          sent = [draft];
        case final DmComposerSticker sticker:
          sent = [sticker];
          _sendSticker(sticker.sticker, at);
      }
      index += sent.length;
      final sentIds = {for (final attachment in sent) attachment.id};
      emitIfOpen(
        state.copyWith(
          attachments: [
            for (final attachment in state.attachments)
              if (!sentIds.contains(attachment.id)) attachment,
          ],
        ),
      );
    }
    return emitIfOpen(state.copyWith(status: DmComposerStatus.idle));
  }

  static DmComposerStatus _statusFor(DraftDmSendOutcome outcome) =>
      switch (outcome) {
        DraftDmSendOutcome.tooLarge => DmComposerStatus.draftTooLarge,
        DraftDmSendOutcome.blocked => DmComposerStatus.blocked,
        DraftDmSendOutcome.recipientBlockedByUs =>
          DmComposerStatus.recipientBlockedByUs,
        DraftDmSendOutcome.retiredRecipient =>
          DmComposerStatus.retiredRecipient,
        // The composer is rebuilt for the next account, so a changed account
        // leaves the draft where it is, with nothing to report.
        DraftDmSendOutcome.accountChanged => DmComposerStatus.idle,
        DraftDmSendOutcome.queued ||
        DraftDmSendOutcome.failed => DmComposerStatus.draftFailed,
      };
}
