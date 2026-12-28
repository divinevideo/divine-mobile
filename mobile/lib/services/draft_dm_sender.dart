// ABOUTME: Exports a saved draft and queues it in the DM outbox for one
// ABOUTME: recipient or a group, checking account and recipients on the way.

import 'dart:io';

import 'package:collection/collection.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/services/dm_video_encryption.dart';
import 'package:openvine/services/video_dm_outbox.dart';
import 'package:unified_logger/unified_logger.dart';

/// How sending a draft as a direct message ended.
enum DraftDmSendOutcome {
  /// The draft is in the outbox, which takes it from here.
  queued,

  /// The draft could not be read or exported.
  failed,

  /// The exported draft is larger than a direct message can carry.
  tooLarge,

  /// The send policy does not let this account message a recipient.
  blocked,

  /// The sender has blocked the recipient, or every member of a group.
  recipientBlockedByUs,

  /// A recipient is a retired account nobody reads.
  retiredRecipient,

  /// The account changed, or the caller stopped owning the send, before the
  /// draft was queued.
  accountChanged,
}

/// Prepares one of the sender's drafts as an editable project and queues it
/// for one recipient, or for every other member of a group.
///
/// Shared by the library's share sheet and the message composer, so both
/// check the same things in the same order.
class DraftDmSender {
  /// Creates a sender from [senderPubkey] to [recipientPubkeys], queueing in
  /// [conversationId] when the thread is known, or in the thread derived from
  /// them otherwise.
  DraftDmSender({
    required this.senderPubkey,
    required this.recipientPubkeys,
    required Future<DivineVideoDraft?> Function(String) loadDraft,
    required Future<void> Function(DivineVideoDraft) signDraft,
    required Future<File> Function(DivineVideoDraft) exportDraft,
    required Future<String?> Function(DivineVideoDraft) readCoverBlurhash,
    required bool Function() ownsSession,
    required DmSendPolicy sendPolicy,
    required bool Function(String) isBlocked,
    required VideoDmOutbox outbox,
    String? conversationId,
  }) : _conversationId = conversationId,
       _loadDraft = loadDraft,
       _signDraft = signDraft,
       _exportDraft = exportDraft,
       _readCoverBlurhash = readCoverBlurhash,
       _ownsSession = ownsSession,
       _sendPolicy = sendPolicy,
       _isBlocked = isBlocked,
       _outbox = outbox;

  /// The account the draft belongs to and is sent from.
  final String senderPubkey;

  /// Whom the draft is sent to: the peer of a one-to-one chat, or every other
  /// member of a group.
  final List<String> recipientPubkeys;

  final String? _conversationId;
  final Future<DivineVideoDraft?> Function(String) _loadDraft;

  /// Signs what the draft holds of the sender's own footage and edits that
  /// is still unsigned, since its recipient cannot. A failure to sign is
  /// logged, not thrown.
  final Future<void> Function(DivineVideoDraft) _signDraft;
  final Future<File> Function(DivineVideoDraft) _exportDraft;
  final Future<String?> Function(DivineVideoDraft) _readCoverBlurhash;

  /// Whether the send still belongs to its caller and account. Checked
  /// after every wait, since an export takes long enough for either to end.
  final bool Function() _ownsSession;
  final DmSendPolicy _sendPolicy;
  final bool Function(String) _isBlocked;
  final VideoDmOutbox _outbox;

  /// The conversation the draft is queued in.
  String get conversationId =>
      _conversationId ??
      DmRepository.computeConversationId([senderPubkey, ...recipientPubkeys]);

  /// Exports the draft [draftId] and queues it, or says why it did not.
  /// [createdAt] dates its message, in Unix seconds; null dates it when it is
  /// published.
  ///
  /// Never throws. An export abandoned on the way is deleted.
  Future<DraftDmSendOutcome> send(String draftId, {int? createdAt}) async {
    File? bundle;
    try {
      if (!_ownsSession()) return DraftDmSendOutcome.accountChanged;
      final refusal = await _checkRecipient();
      if (refusal != null) return refusal;
      final draft = await _loadDraft(draftId);
      if (!_ownsSession()) return DraftDmSendOutcome.accountChanged;
      if (draft == null || draft.isLocalOnly) return DraftDmSendOutcome.failed;
      await _signDraft(draft);
      if (!_ownsSession()) return DraftDmSendOutcome.accountChanged;

      // Never throws, so it cannot surface unhandled if the export fails.
      final coverBlurhash = _readCoverBlurhash(draft);
      bundle = await _exportDraft(draft);
      final blurhash = await coverBlurhash;

      if (!_ownsSession()) return DraftDmSendOutcome.accountChanged;
      final lateRefusal = await _checkRecipient();
      if (lateRefusal != null) return lateRefusal;
      _outbox.sendDraft(
        conversationId: conversationId,
        recipientPubkeys: recipientPubkeys,
        file: bundle,
        title: draft.title,
        blurhash: blurhash,
        coverPath: draft.coverThumbnailPath,
        createdAt: createdAt,
      );
      bundle = null;
      return DraftDmSendOutcome.queued;
    } on DmVideoTooLargeException {
      return _ownsSession()
          ? DraftDmSendOutcome.tooLarge
          : DraftDmSendOutcome.accountChanged;
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Could not export an editable draft for a DM',
        name: 'DraftDmSender',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return _ownsSession()
          ? DraftDmSendOutcome.failed
          : DraftDmSendOutcome.accountChanged;
    } finally {
      if (bundle != null) await _deleteAbandoned(bundle);
    }
  }

  /// Null when the recipients may be sent to, or why not.
  ///
  /// A group goes out only when the policy allows every member, as a group
  /// text does. It is refused as [DraftDmSendOutcome.recipientBlockedByUs]
  /// only when the sender blocked every member: a group with some of them
  /// blocked stays writable.
  Future<DraftDmSendOutcome?> _checkRecipient() async {
    final decisions = [
      for (final pubkey in recipientPubkeys) await _sendPolicy(pubkey),
    ];
    if (!_ownsSession()) return DraftDmSendOutcome.accountChanged;
    if (recipientPubkeys.every(_isBlocked)) {
      return DraftDmSendOutcome.recipientBlockedByUs;
    }
    final refused = decisions.firstWhereOrNull(
      (decision) => decision != DmSendPolicyDecision.allowed,
    );
    return switch (refused) {
      null || DmSendPolicyDecision.allowed => null,
      DmSendPolicyDecision.terminallyBlockedRetain =>
        DraftDmSendOutcome.retiredRecipient,
      DmSendPolicyDecision.terminallyBlockedDiscard ||
      DmSendPolicyDecision.temporarilyBlocked => DraftDmSendOutcome.blocked,
    };
  }

  Future<void> _deleteAbandoned(File bundle) async {
    try {
      if (bundle.existsSync()) await bundle.delete();
    } on FileSystemException catch (error) {
      Log.warning(
        'Could not delete an abandoned draft package',
        name: 'DraftDmSender',
        category: LogCategory.video,
        error: error,
      );
    }
  }
}
