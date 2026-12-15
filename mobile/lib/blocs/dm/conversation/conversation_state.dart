// ABOUTME: State for ConversationBloc.

part of 'conversation_bloc.dart';

enum ConversationStatus { initial, loading, loaded, error }

/// Outcome of the most recent send attempt.
///
/// [sentPartial] indicates the recipient received the message but the
/// sender's self-addressed NIP-17 gift wrap did not reach relays, so the
/// sender's other devices will not see this message on relay-only restore.
/// Distinct from [sent] (accepted locally for background delivery) and
/// [failed] (the send attempt failed).
///
/// [blocked] is a policy block (protected-minor DM restriction, #176): the send
/// was refused, not a transient failure, so the UI shows distinct copy with NO
/// retry affordance (retrying only re-hits the same policy).
///
/// [failed] leans on the red "Not delivered" bubble as its affordance, so it
/// raises no toast. [blocked] and [noRecipient] never produce a queue row and
/// therefore never produce a bubble, which is why both are toasted instead.
///
/// [resendFailed] is that same failure reached from an explicit resend, and it
/// is separate precisely because the bubble affordance does NOT work twice: the
/// row was already red before the tap, so re-emitting [failed] leaves the
/// before and after states identical and the resend is indistinguishable from
/// a tap that did nothing (#8461). It is toasted for that reason.
enum SendStatus {
  idle,
  sending,
  sent,
  sentPartial,
  failed,

  /// A user-initiated resend that failed again. See the enum doc: this is
  /// [failed] with a working affordance, not a different repository outcome.
  resendFailed,
  blocked,

  /// Dispatched with an empty recipient list (#7335). Refused before the
  /// repository, so nothing is enqueued and nothing is retriable.
  noRecipient,

  /// The rumor exceeds what NIP-44 can encrypt (#7331). Refused before the
  /// enqueue, so — unlike [failed] — there is NO queue row and therefore no
  /// bubble to carry the red "Not delivered" affordance. The UI must surface
  /// this itself, and must keep the composer's text: the message is the only
  /// copy the user has.
  tooLong,
}

/// Per-bubble delivery status, derived from the durable `outgoing_dms`
/// queue row (when present) merged with the persisted `direct_messages`
/// row (when present).
///
/// Bubbles flow through this enum: [pending] → [delivered] on full
/// success, [pending] → [deliveredSelfFailed] on a partial delivery,
/// [pending] → [failed] on a retryable recipient-side publish failure, or
/// [pending] → [blocked] on a terminal refusal whose local record is retained.
/// Persisted rows with no queue row remaining are always [delivered], which is
/// why a delivery the sender stops keeps its row: a stored group bubble with a
/// stopped sibling is [notSentToEveryone] (#8180).
enum DmDeliveryStatus {
  /// Neither wrap has landed yet. Renders as a plain sent bubble — sends are
  /// optimistic, so there is no in-flight indicator (only [failed] is shown).
  pending,

  /// Both wraps landed, or the row is persisted with no queue row
  /// remaining (the repository deletes the queue row in the same
  /// transaction that inserts the persisted message).
  delivered,

  /// Recipient gift wrap landed, self-addressed gift wrap did not.
  /// The recipient sees the message; the sender's other devices will
  /// not on relay-only restore. Renders as a plain sent bubble (the
  /// self-wrap recovery runs silently); no distinct indicator.
  deliveredSelfFailed,

  /// Recipient gift wrap failed. The bubble shows the red "Not delivered" row
  /// and is tappable to resend/cancel; the retry service replays it on
  /// reconnect.
  failed,

  /// Recipient delivery is permanently blocked. The bubble stays visible as
  /// the sender's record, shows closed-thread copy, and cannot be retried.
  blocked,

  /// At least one member of a group message was not reached and the sender
  /// stopped trying (Stop trying, or a delete for everyone that has not gone
  /// through). The bubble stays for the members who have the message and says
  /// so; there is nothing to retry.
  notSentToEveryone,

  /// The sender hid the recipient of this 1:1 message from DMs before it
  /// reached them, so it never will; only the sender's own copy goes out
  /// (#8353). There is nothing to retry.
  notSent,
}

/// Snapshot of the rumor ids whose recipient publish landed but whose
/// self-addressed gift wrap did not, on the most recent send attempt.
///
/// Drives the self-wrap-only recovery path: tapping Retry on the
/// `sentPartial` SnackBar dispatches [ConversationSelfWrapRecoveryRequested]
/// with [rumorIds], so only the missing self-wraps are republished and
/// recipients are never re-delivered to.
class PartialSend extends Equatable {
  const PartialSend({required this.rumorIds});

  /// Rumor event ids whose self-wrap publish did not land. One id for a
  /// 1:1 partial; one or more ids for a group partial (only the
  /// per-recipient sends with `selfWrapPublished == false`).
  final List<String> rumorIds;

  @override
  List<Object?> get props => [rumorIds];
}

class ConversationState extends Equatable {
  const ConversationState({
    this.status = ConversationStatus.initial,
    this.messages = const [],
    this.sendStatus = SendStatus.idle,
    this.sentMessageCount = 0,
    this.createdGroupChatCount = 0,
    this.awaitingRetraction = const <String>{},
    this.lastPartialSend,
    this.pendingOutgoing = const <OutgoingDm>[],
    this.pendingVideoSends = const <OutgoingVideoDm>[],
  });

  final ConversationStatus status;

  /// Persisted messages emitted by `DmRepository.watchMessages` — the
  /// reactive projection of `direct_messages` rows for this conversation.
  /// Replaced wholesale on every watch tick.
  final List<DmMessage> messages;
  final SendStatus sendStatus;

  /// Count of new user messages accepted into the outgoing queue during this
  /// bloc's lifetime. Recovery retries do not increment it.
  final int sentMessageCount;

  /// Count of brand-new group chats initiated by sending the first message in
  /// an empty group conversation during this bloc's lifetime.
  final int createdGroupChatCount;

  /// Rumor ids this screen is actively trying to retract (#8201).
  ///
  /// An id is removed when its visible bubble transitions to failed or leaves
  /// the thread after confirmed delivery. The view checks the resulting bubble
  /// state before announcing, so confirmed retractions stay quiet while
  /// failures that predate the current screen also remain quiet.
  final Set<String> awaitingRetraction;

  /// The last send attempt that delivered to recipients but failed to
  /// publish the sender self-addressed gift wrap, paired with the rumor
  /// ids the recovery path must replay.
  ///
  /// `null` outside a [SendStatus.sentPartial] state. The retry SnackBar
  /// reads this to dispatch [ConversationSelfWrapRecoveryRequested]
  /// instead of a full [ConversationMessageSent], so recipients are
  /// never re-delivered to.
  final PartialSend? lastPartialSend;

  /// Durable in-flight queue rows for this conversation, projected from
  /// `DmRepository.watchOutgoing`. Replaces the in-memory
  /// `pendingOptimistic` slice from #4193 — the queue row IS the
  /// optimistic now, durable across app kill, and the repository
  /// enqueues it before any signer round-trip so the first watch tick
  /// fires within microseconds of dispatch.
  ///
  /// A row leaves this list when:
  /// - both wraps land → the repository deletes the queue row in the
  ///   same transaction that inserts the persisted `direct_messages`
  ///   row; the next [pendingOutgoing] tick drops it and the next
  ///   [messages] tick carries the persisted row in its place;
  /// - the retry policy gives up after exhausting retries (terminal
  ///   failure) — surfaced via [failed] status; the queue row stays
  ///   until the user explicitly cancels.
  ///
  /// One kind of row is neither in flight nor leaving: a member of a stored
  /// group message whose delivery the sender stopped. The repository keeps
  /// it, marked [OutgoingWrapStatus.cancelled], as the record behind
  /// [DmDeliveryStatus.notSentToEveryone].
  final List<OutgoingDm> pendingOutgoing;

  /// This conversation's outgoing video DMs, projected from
  /// `VideoDmOutbox.watchConversation` in request order. Render
  /// [displayedVideoSends], which hides the ones already on screen as rows.
  final List<OutgoingVideoDm> pendingVideoSends;

  /// The pending video bubbles to render, newest request first so index 0
  /// sits at the bottom of the reversed thread. The clips of one batch share
  /// a request time, so among equal times the later request sits lower: the
  /// batch reads top to bottom in the order it was picked.
  ///
  /// An entry is dropped once its row is in [messages]: from then on the row
  /// is the bubble. Until the row arrives the entry keeps the slot, so the
  /// handoff never leaves the video off screen. The row can land a moment
  /// before the outbox marks the entry sent; it takes the entry's place then
  /// too, so the video never shows twice.
  List<OutgoingVideoDm> get displayedVideoSends {
    if (pendingVideoSends.isEmpty) return const [];
    final messageIds = {for (final message in messages) message.id};
    final displayed = [
      for (final entry in pendingVideoSends.reversed)
        if (!messageIds.contains(entry.rumorEventId)) entry,
    ];
    // Stable, so equal request times keep the reversed request order.
    mergeSort(
      displayed,
      compare: (a, b) => b.requestedAt.compareTo(a.requestedAt),
    );
    return List.unmodifiable(displayed);
  }

  /// [displayedVideoSends] with their places in the thread, from its newest
  /// end.
  ///
  /// A send dated ahead, as one sent from the field is, sits where its
  /// message is dated, so the text sent after it stays below it while it
  /// uploads and its row lands in the same place.
  ///
  /// An undated send on its way sits below every message, where its row lands
  /// once it is published. One that waits on the sender, failed or held for a
  /// clip that failed its check, stays where it stopped: messages that come
  /// after it go below it.
  List<PendingVideoSlot> get displayedVideoSlots {
    final sends = displayedVideoSends;
    if (sends.isEmpty) return const [];
    final messages = displayedMessages;
    int newerThan(int seconds) {
      var count = 0;
      for (final message in messages) {
        if (message.createdAt <= seconds) break;
        count++;
      }
      return count;
    }

    final slots = [
      for (final entry in sends)
        PendingVideoSlot(
          entry,
          newerMessageCount: switch ((entry.createdAt, entry.stalledAt)) {
            (final createdAt?, _) => newerThan(createdAt),
            (null, final stalledAt?) => newerThan(
              stalledAt.millisecondsSinceEpoch ~/ 1000,
            ),
            (null, null) => 0,
          },
        ),
    ];
    // Stable: a send on its way goes below one that waits, and equal places
    // keep the order of [displayedVideoSends].
    mergeSort(
      slots,
      compare: (a, b) {
        final byPlace = a.newerMessageCount.compareTo(b.newerMessageCount);
        if (byPlace != 0) return byPlace;
        return (a.entry.stalledAt == null ? 0 : 1).compareTo(
          b.entry.stalledAt == null ? 0 : 1,
        );
      },
    );
    return List.unmodifiable(slots);
  }

  /// Lookup by either the durable queue handle or the wire rumor id.
  ///
  /// Group siblings share one wire rumor id, so the latter key resolves an
  /// arbitrary sibling; [_siblingRowsFor] then expands it by batch id.
  Map<String, OutgoingDm> get _outgoingByRumorId => {
    for (final row in pendingOutgoing) ...{row.id: row, row.rumorId: row},
  };

  /// Whether [q] belongs to a GROUP send — the repository's own
  /// discriminator (mirrors `_recoverFullSendLocked`): a group row's
  /// conversation id differs from the 1:1 pair id of (owner, recipient).
  ///
  /// This is deliberately per-row, not derived from how many siblings
  /// currently survive: a 2-recipient group whose first recipient confirmed
  /// (row deleted) leaves a single surviving sibling, which a
  /// count-your-siblings heuristic misclassifies as 1:1 — hiding the
  /// persisted bubble's failure aggregation exactly when it matters.
  bool _isGroupRow(OutgoingDm q) =>
      q.conversationId !=
      DmRepository.computeConversationId([q.ownerPubkey, q.recipientPubkey]);

  /// Durable batch key for a queue row: the stamped `sendBatchId` when
  /// present, else the legacy `(owner, createdAt, content)` tuple for rows
  /// enqueued before the column existed. New keys are 64-hex event ids and
  /// legacy keys are pipe-delimited tuples — disjoint string spaces, so a new
  /// batch never aggregates a legacy one and vice versa.
  static String _batchKeyOf(OutgoingDm q) =>
      q.sendBatchId ?? '${q.ownerPubkey}|${q.createdAt}|${q.content}';

  /// Batch key for a persisted message, mirroring [_batchKeyOf]. Received and
  /// legacy messages have a null `sendBatchId` and fall back to a tuple keyed
  /// on their OWN sender, which no owner-scoped group queue row shares. A 1:1
  /// send has a unique id, but topology checks still keep it out of group
  /// aggregation.
  static String _batchKeyOfMessage(DmMessage m) =>
      m.sendBatchId ?? '${m.senderPubkey}|${m.createdAt}|${m.content}';

  /// The fan-out batch containing [id] — a durable queue handle, wire rumor
  /// id, or persisted message id.
  ///
  /// A group send enqueues one queue row PER RECIPIENT for one logical
  /// message; every sibling carries the same durable `sendBatchId`
  /// ([_batchKeyOf]). Batch membership additionally requires a group-shaped
  /// conversation id (`_isGroupRow`), so an incoming persisted message can
  /// never aggregate someone else's bubble, and two distinct group sends of
  /// identical text — even in the same second — stay independent because
  /// their batch ids differ.
  List<OutgoingDm> _siblingRowsFor(String id) {
    if (pendingOutgoing.isEmpty) return const [];
    final row = _outgoingByRumorId[id];
    if (row != null && !_isGroupRow(row)) return [row];
    final String key;
    if (row != null) {
      key = _batchKeyOf(row);
    } else {
      DmMessage? match;
      for (final m in messages) {
        if (m.id == id) {
          match = m;
          break;
        }
      }
      if (match == null) return const [];
      key = _batchKeyOfMessage(match);
    }
    return [
      for (final q in pendingOutgoing)
        if (_isGroupRow(q) && _batchKeyOf(q) == key) q,
    ];
  }

  /// Durable handles of the hard-failed queue rows in [id]'s fan-out batch —
  /// the exact set a manual Resend must replay. For a 1:1 failed bubble
  /// this is just `[id]`.
  List<String> failedSiblingRumorIdsFor(String id) => [
    for (final q in _siblingRowsFor(id))
      if (q.recipientWrapStatus == OutgoingWrapStatus.failed) q.id,
  ];

  /// Durable handles of every sibling in [id]'s fan-out batch whose recipient
  /// has NOT received the message (pending + failed) — the set a snackbar
  /// "cancel send" must drop. Deliberately EXCLUDES delivered-awaiting-
  /// self-wrap rows: those recipients already have the message, and
  /// cancelling their rows would only break the sender's own cross-device
  /// sync for a message that is being kept. (Deleting the message for
  /// everyone goes through `DmRepository.cancelOutgoingBatch` instead,
  /// which stops the whole batch.) A sibling that was already stopped is not
  /// in the set either: there is nothing left to cancel.
  List<String> undeliveredSiblingRumorIdsFor(String id) => [
    for (final q in _siblingRowsFor(id))
      if (q.recipientWrapStatus != OutgoingWrapStatus.sent &&
          q.recipientWrapStatus != OutgoingWrapStatus.cancelled &&
          q.recipientWrapStatus != OutgoingWrapStatus.withheld)
        q.id,
  ];

  /// Delivery status for the bubble with rumor id (or persisted message
  /// id) [id]. A persisted row with no queue rows remaining is always
  /// [DmDeliveryStatus.delivered] (the repository transactionally couples
  /// queue-row deletion with persisted-row insertion).
  ///
  /// Group bubbles aggregate their whole fan-out batch, worst first:
  /// any sibling blocked → [DmDeliveryStatus.blocked]; else any sibling
  /// hard-failed → [DmDeliveryStatus.failed]; a withheld 1:1 row →
  /// [DmDeliveryStatus.notSent]; else any sibling the sender
  /// stopped → [DmDeliveryStatus.notSentToEveryone]; else any still pending →
  /// [DmDeliveryStatus.pending]; else any self-wrap failure →
  /// [DmDeliveryStatus.deliveredSelfFailed]. Failed outranks stopped because
  /// it is the one status the user can still act on, and stopped outranks
  /// pending because one member is already known not to get the message
  /// whatever the pending one does. This also lets the PERSISTED
  /// group bubble (inserted when the first recipient confirmed) surface a
  /// remaining sibling's failure as the red tap-to-resend affordance.
  DmDeliveryStatus statusFor(String id) {
    // Hot path: with no queue rows at all every bubble is delivered, so
    // short-circuit before building any lookup (statusFor is called per
    // bubble via a BlocSelector).
    if (pendingOutgoing.isEmpty) return DmDeliveryStatus.delivered;
    final rows = _siblingRowsFor(id);
    if (rows.isEmpty) return DmDeliveryStatus.delivered;
    var anyPending = false;
    var anySelfFailed = false;
    var anyStopped = false;
    for (final q in rows) {
      if (q.recipientWrapStatus == OutgoingWrapStatus.blocked) {
        return DmDeliveryStatus.blocked;
      }
      if (q.recipientWrapStatus == OutgoingWrapStatus.failed) {
        return DmDeliveryStatus.failed;
      }
      // Only a 1:1 row is ever withheld (#8353), so it is the bubble's only
      // row.
      if (q.recipientWrapStatus == OutgoingWrapStatus.withheld) {
        return DmDeliveryStatus.notSent;
      }
      if (q.recipientWrapStatus == OutgoingWrapStatus.cancelled) {
        anyStopped = true;
      } else if (q.recipientWrapStatus == OutgoingWrapStatus.pending) {
        anyPending = true;
      } else if (q.selfWrapStatus == OutgoingWrapStatus.failed) {
        // recipient sent; self-wrap drives the rest of the truth table.
        anySelfFailed = true;
      }
    }
    if (anyStopped) return DmDeliveryStatus.notSentToEveryone;
    if (anyPending) return DmDeliveryStatus.pending;
    if (anySelfFailed) return DmDeliveryStatus.deliveredSelfFailed;
    return DmDeliveryStatus.delivered;
  }

  /// Whether a bubble started reading [DmDeliveryStatus.notSentToEveryone]
  /// between [previous] and this state, which is when a screen reader has to
  /// be told: the line under the bubble changes without a toast.
  ///
  /// Only a bubble that was still being delivered in [previous] counts. A
  /// delivery stopped before the thread loaded has no such row there, so
  /// opening a thread reports nothing.
  ///
  /// A bubble being deleted for everyone is left out. Its line changes too,
  /// but spoken right after that action it would be heard as the delete not
  /// reaching everyone.
  bool stoppedDeliverySince(ConversationState previous) {
    if (identical(pendingOutgoing, previous.pendingOutgoing)) return false;
    // Stopped records stay as long as their message, so only the rows that
    // were still in flight get a status lookup.
    final liveBefore = {
      for (final q in previous.pendingOutgoing)
        if (q.recipientWrapStatus != OutgoingWrapStatus.cancelled) q.id,
    };
    return pendingOutgoing.any(
      (q) =>
          liveBefore.contains(q.id) &&
          !awaitingRetraction.contains(q.rumorId) &&
          statusFor(q.id) == DmDeliveryStatus.notSentToEveryone &&
          previous.statusFor(q.id) != DmDeliveryStatus.notSentToEveryone,
    );
  }

  /// Merged user-visible message list: in-flight queue rows projected
  /// as [DmMessage] bubbles on top of persisted ones from [messages],
  /// sorted newest first.
  ///
  /// Returns [messages] unchanged when [pendingOutgoing] holds no delivery
  /// in progress: it is empty (the hot path — every conversation that isn't
  /// actively mid-send), or holds only the records of stopped deliveries,
  /// which outlive their send and never project a bubble.
  /// Defends against the brief tick window where a queue row and its
  /// matching persisted row appear together by letting the persisted
  /// row win on rumor-id collision. A fan-out batch (group send: one row
  /// per recipient, same content + batch timestamp) projects ONE bubble,
  /// not N — and none at all once the batch's message is persisted.
  /// Because the persisted winner is keyed to a sibling whose queue row
  /// was deleted on confirm, suppression matches the durable batch id
  /// ([_batchKeyOf]) against persisted messages, not surviving queue-row
  /// ids; [statusFor] then surfaces remaining sibling failures on the
  /// persisted bubble.
  static bool _isSettledRecordOnly(OutgoingDm row) =>
      row.recipientWrapStatus == OutgoingWrapStatus.cancelled ||
      (row.recipientWrapStatus == OutgoingWrapStatus.withheld &&
          row.selfWrapStatus == OutgoingWrapStatus.sent);

  List<DmMessage> get displayedMessages {
    if (pendingOutgoing.every(_isSettledRecordOnly)) {
      return messages;
    }
    final persistedIds = messages.map((m) => m.id).toSet();
    final persistedBatchKeys = <String>{
      for (final m in messages) _batchKeyOfMessage(m),
    };

    final grouped = <String, List<OutgoingDm>>{};
    final pendingBubbles = <DmMessage>[];
    for (final q in pendingOutgoing) {
      // A stopped or settled-withheld row is a record for a stored bubble,
      // never a bubble of its own: once that bubble has left the thread (a
      // confirmed delete for everyone) projecting the row would put the
      // message back on screen.
      if (_isSettledRecordOnly(q)) continue;
      if (persistedIds.contains(q.rumorId)) continue;
      if (_isGroupRow(q)) {
        grouped.putIfAbsent(_batchKeyOf(q), () => []).add(q);
      } else {
        pendingBubbles.add(_outgoingToBubble(q));
      }
    }
    for (final batch in grouped.values) {
      if (persistedBatchKeys.contains(_batchKeyOf(batch.first))) {
        continue;
      }
      // Legacy rows have no wire rumor JSON and therefore expose their queue
      // handle as the bubble id; keep their representative deterministic.
      batch.sort((a, b) => a.id.compareTo(b.id));
      pendingBubbles.add(_outgoingToBubble(batch.first));
    }

    final merged = <DmMessage>[...pendingBubbles, ...messages]
      ..sort((a, b) {
        final byTime = b.createdAt.compareTo(a.createdAt);
        if (byTime != 0) return byTime;
        // Two rows can share a `createdAt` second on rapid sends. Break the
        // tie by id descending, as `DirectMessagesDao` orders the stored
        // thread: a sticker and the text sent with it then keep their places
        // when their pending rows give way to the stored ones, instead of
        // swapping as the last pending row lands.
        return b.id.compareTo(a.id);
      });
    return List.unmodifiable(merged);
  }

  /// The group's name: the newest name among [displayedMessages], or null
  /// when none of them carries one.
  ///
  /// NIP-17 names a room with its newest `subject`, so a rename shows in the
  /// thread's title as soon as it is sent or received. An unpersisted rename
  /// does not retitle the thread while it is [DmDeliveryStatus.failed],
  /// [DmDeliveryStatus.blocked] or [DmDeliveryStatus.notSent], even a failed
  /// one the retry service will replay. Ties on `createdAt` go to the larger
  /// id to match `DirectMessagesDao.newestSubject`.
  String? get newestSubject {
    final persistedIds = {for (final m in messages) m.id};
    DmMessage? best;
    String? bestSubject;
    for (final message in displayedMessages) {
      final subject = message.subject?.trim();
      if (subject == null || subject.isEmpty) continue;
      if (!persistedIds.contains(message.id)) {
        final delivery = statusFor(message.id);
        if (delivery == DmDeliveryStatus.failed ||
            delivery == DmDeliveryStatus.blocked ||
            delivery == DmDeliveryStatus.notSent) {
          continue;
        }
      }
      if (best == null ||
          message.createdAt > best.createdAt ||
          (message.createdAt == best.createdAt &&
              message.id.compareTo(best.id) > 0)) {
        best = message;
        bestSubject = subject;
      }
    }
    return bestSubject;
  }

  ConversationState copyWith({
    ConversationStatus? status,
    List<DmMessage>? messages,
    SendStatus? sendStatus,
    int? sentMessageCount,
    int? createdGroupChatCount,
    Set<String>? awaitingRetraction,
    PartialSend? lastPartialSend,
    List<OutgoingDm>? pendingOutgoing,
    List<OutgoingVideoDm>? pendingVideoSends,
    bool clearLastPartialSend = false,
  }) {
    return ConversationState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      sendStatus: sendStatus ?? this.sendStatus,
      sentMessageCount: sentMessageCount ?? this.sentMessageCount,
      createdGroupChatCount:
          createdGroupChatCount ?? this.createdGroupChatCount,
      awaitingRetraction: awaitingRetraction ?? this.awaitingRetraction,
      lastPartialSend: clearLastPartialSend
          ? null
          : (lastPartialSend ?? this.lastPartialSend),
      pendingOutgoing: pendingOutgoing ?? this.pendingOutgoing,
      pendingVideoSends: pendingVideoSends ?? this.pendingVideoSends,
    );
  }

  @override
  List<Object?> get props => [
    status,
    messages,
    sendStatus,
    sentMessageCount,
    createdGroupChatCount,
    awaitingRetraction,
    lastPartialSend,
    pendingOutgoing,
    pendingVideoSends,
  ];
}

DmMessage _outgoingToBubble(OutgoingDm row) {
  final tags = _rumorTags(row.rumorEventJson);
  return DmMessage(
    // Message actions (reaction, reply, delete) must address the wire rumor,
    // never the per-recipient durable queue handle used by group sends.
    id: row.rumorId,
    conversationId: row.conversationId,
    senderPubkey: row.ownerPubkey,
    content: row.content,
    createdAt: row.createdAt,
    giftWrapId: row.rumorId,
    // Carry the reply linkage so an optimistic reply bubble can resolve its
    // parent's shared video and render the quoted preview immediately, before
    // the persisted `watchMessages` tick replaces this row.
    replyToId: row.replyToId,
    // Keep the projected group bubble's own batch key well-formed.
    sendBatchId: row.sendBatchId,
    // A sticker is told apart by its `emoji` tag, so the bubble shows it as a
    // sticker from the moment it is sent.
    tags: tags,
    // A rename is a message with no text that carries the group's new name,
    // so the pending row names it too, or it would render as an empty bubble.
    subject: dmSubjectOfTags(tags),
  );
}

/// The tags of the rumor a queue row will send, or none when its JSON cannot
/// be read. Legacy rows store no rumor JSON, and carry no tags.
List<List<String>> _rumorTags(String rumorEventJson) {
  final Object? decoded;
  try {
    decoded = jsonDecode(rumorEventJson);
  } on FormatException {
    return const [];
  }
  if (decoded is! Map<String, dynamic>) return const [];
  final tags = decoded['tags'];
  if (tags is! List) return const [];
  return [
    for (final tag in tags)
      if (tag is List) tag.whereType<String>().toList(),
  ];
}

/// A pending video bubble and its place in the thread: above the
/// [newerMessageCount] newest messages.
class PendingVideoSlot extends Equatable {
  const PendingVideoSlot(this.entry, {required this.newerMessageCount});

  final OutgoingVideoDm entry;

  /// How many of [ConversationState.displayedMessages] sit below it.
  final int newerMessageCount;

  @override
  List<Object?> get props => [entry, newerMessageCount];
}
