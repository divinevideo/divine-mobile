// ABOUTME: Events for ConversationBloc.

part of 'conversation_bloc.dart';

sealed class ConversationEvent extends Equatable {
  const ConversationEvent();

  @override
  List<Object?> get props => [];
}

/// Start watching messages in this conversation.
class ConversationStarted extends ConversationEvent {
  const ConversationStarted();
}

/// The person typed in the composer: ask for a typing signal to the other
/// participant of a 1:1 chat.
///
/// Carries [recipientPubkeys], the thread's other participants, like
/// [ConversationMessageSent]; only a chat with exactly one of them signals.
class ConversationComposerTyped extends ConversationEvent {
  const ConversationComposerTyped({required this.recipientPubkeys});

  final List<String> recipientPubkeys;

  // The crash observer may render the last event even for an unrelated error.
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [recipientPubkeys];
}

/// Send a message to the conversation recipients.
class ConversationMessageSent extends ConversationEvent {
  const ConversationMessageSent({
    required this.recipientPubkeys,
    required this.content,
    this.historyMayBeIncomplete = false,
    this.additionalTags = const [],
    this.createdAt,
  });

  final List<String> recipientPubkeys;
  final String content;

  /// Whether the thread may still be missing older messages at dispatch.
  final bool historyMayBeIncomplete;

  /// Tags the message carries besides its content, such as the NIP-30
  /// `emoji` tag of a sticker.
  final List<List<String>> additionalTags;

  /// When the message is dated, in Unix seconds; now when null.
  final int? createdAt;

  @override
  List<Object?> get props => [
    recipientPubkeys,
    content,
    additionalTags,
    historyMayBeIncomplete,
    createdAt,
  ];
}

/// Delete a sent message for everyone via NIP-09 kind 5.
class ConversationMessageDeleted extends ConversationEvent {
  const ConversationMessageDeleted({required this.rumorId});

  final String rumorId;

  @override
  List<Object?> get props => [rumorId];
}

/// Retry delivery of the stored delete-for-everyone rumor.
class ConversationMessageDeletionRetryRequested extends ConversationEvent {
  const ConversationMessageDeletionRetryRequested({required this.rumorId});

  final String rumorId;

  @override
  List<Object?> get props => [rumorId];
}

/// Re-publish only the sender self-addressed gift wraps for rumors
/// whose recipient publish landed but whose self-wrap did not.
///
/// Dispatched by the retry action on the `sentPartial` SnackBar. The
/// repository's [recoverSelfWrap] never republishes the recipient
/// wrap, so recipients are not re-delivered to. Carries the affected
/// [rumorIds] explicitly rather than reading them from state — the
/// handler stays decoupled from state shape and tests can act on the
/// event payload alone.
class ConversationSelfWrapRecoveryRequested extends ConversationEvent {
  const ConversationSelfWrapRecoveryRequested({required this.rumorIds});

  /// Rumor ids to re-publish self-wraps for. Sourced from
  /// [PartialSend.rumorIds] in the originating sentPartial state.
  final List<String> rumorIds;

  @override
  List<Object?> get props => [rumorIds];
}

/// Re-drive a previously-failed full send for the existing queue rows with
/// the given [rumorIds] via `DmRepository.recoverFullSend`.
///
/// This is the queue-aware manual retry: it replays the SAME rumor from the
/// durable `outgoing_dms` row (preserving `rumor.id` so NIP-17 receiver
/// dedup collapses any redundant copy). It must be used instead of
/// re-dispatching [ConversationMessageSent], which would build a fresh rumor
/// with a new id — leaving the old failed row still sweep-retryable and
/// risking a duplicate at the recipient.
///
/// Ids are sourced from the conversation's failed outgoing rows (a failed
/// bubble's id is its rumor id) either at SnackBar-Retry tap time or from a
/// per-bubble retry affordance.
class ConversationFullSendRecoveryRequested extends ConversationEvent {
  const ConversationFullSendRecoveryRequested({required this.rumorIds});

  /// Rumor ids of failed queue rows to replay in full.
  final List<String> rumorIds;

  @override
  List<Object?> get props => [rumorIds];
}

/// Stop a queued outgoing DM so the retry sweep no longer re-drives it.
/// Dispatched once per undelivered row by the failed bubble's "Stop trying"
/// action.
///
/// The row is dropped and the bubble disappears with it, unless the bubble is
/// a stored group message some members already have: then the row is kept as
/// the record that this member was not reached (#8180).
class ConversationOutgoingSendCancelled extends ConversationEvent {
  const ConversationOutgoingSendCancelled({required this.rumorId});

  /// Rumor id (== the failed bubble's id) of the queue row to drop.
  final String rumorId;

  @override
  List<Object?> get props => [rumorId];
}

/// Send [file] to [recipientPubkeys] as a video DM in this conversation,
/// through the account's video outbox.
class ConversationVideoSendRequested extends ConversationEvent {
  const ConversationVideoSendRequested({
    required this.recipientPubkeys,
    required this.file,
    this.createdAt,
  });

  /// Hex public keys of the peer of a one-to-one chat, or of every other
  /// member of a group.
  final List<String> recipientPubkeys;

  /// The picked video file.
  final File file;

  /// The message's `created_at` in Unix seconds, so it keeps its place among
  /// what was sent with it; null to date it when it is published.
  final int? createdAt;

  @override
  List<Object?> get props => [recipientPubkeys, file, createdAt];
}

/// Send library [clips] to [recipientPubkeys] in this conversation, through
/// the account's video outbox.
class ConversationClipsSendRequested extends ConversationEvent {
  const ConversationClipsSendRequested({
    required this.recipientPubkeys,
    required this.clips,
    this.createdAt,
  });

  /// Hex public keys of the peer of a one-to-one chat, or of every other
  /// member of a group.
  final List<String> recipientPubkeys;

  /// The picked library clips, in send order.
  final List<DivineVideoClip> clips;

  /// The first clip's `created_at` in Unix seconds, each later clip's a
  /// second after; null to date each when it is published.
  final int? createdAt;

  @override
  List<Object?> get props => [recipientPubkeys, clips, createdAt];
}

/// Retry the failed outgoing video DM [id].
class ConversationVideoSendRetried extends ConversationEvent {
  const ConversationVideoSendRetried(this.id);

  /// The outbox entry id.
  final String id;

  @override
  List<Object?> get props => [id];
}

/// Discard the failed outgoing video DM [id].
class ConversationVideoSendRemoved extends ConversationEvent {
  const ConversationVideoSendRemoved(this.id);

  /// The outbox entry id.
  final String id;

  @override
  List<Object?> get props => [id];
}

/// Send the outgoing clip [id] that failed its check as a plain video, which
/// the recipient can watch but not add to their clips.
class ConversationClipSentAnyway extends ConversationEvent {
  const ConversationClipSentAnyway(this.id);

  /// The outbox entry id.
  final String id;

  @override
  List<Object?> get props => [id];
}
