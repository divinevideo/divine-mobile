// ABOUTME: Issues, stores, revokes and registers the private DM push tickets
// ABOUTME: an account exchanges with its contacts inside encrypted 1:1 rumors.

import 'dart:convert';
import 'dart:math';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/src/dm_repository.dart' show DmRepository;
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip59/dm_push_ticket_hash.dart';
import 'package:rxdart/rxdart.dart';

/// The ticket state an account registers: the hashes of its active issued
/// tickets and the hashes of every ticket it revoked, each newest first.
typedef DmTicketState = ({
  Set<String> active,
  Set<String> revoked,
  Set<String> withheld,
});

/// An immutable registration decision and its synchronous submission guard.
typedef DmTicketRegistrationSnapshot = ({
  Set<String> active,
  Set<String> revoked,
  Set<String> withheld,
  bool Function() isCurrent,
});

/// An account the owner follows, and whether it follows the owner back.
typedef DmFollowedPeer = ({String pubkey, bool mutual});

/// A contact to hand a ticket to, and whether it is a resend of the ticket
/// already handed over.
typedef DmTicketHandoffTarget = ({String peer, bool resend});

/// The handoffs due now, in order, and the Unix second at which another one
/// falls due, or `null` when none is waiting. `complete` is `false` when part
/// of the answer was unknown (the block list, or the follow list, which
/// leaves out every follow), so a `null` `nextDueAt` is no reason to forget
/// a rerun planned earlier.
typedef DmTicketHandoffPlan = ({
  List<DmTicketHandoffTarget> targets,
  int? nextDueAt,
  bool complete,
});

/// Private DM push tickets.
///
/// Each account gives a random 32-byte ticket to each contact allowed to wake
/// its phone. The ticket rides inside the encrypted rumor of every 1:1 DM the
/// account sends that contact, as `["dm_push_ticket", <64 hex>, <notify URL>]`.
/// The recipient
/// stores it as `received`; the sender's other devices read it back from the
/// self-copy and store it as `issued`. The account registers the [hashOf] of
/// every active issued ticket with the push service, which only delivers an
/// alert whose request presents a registered ticket.
///
/// **Who may hold a ticket** ([qualifies]): a contact the account has sent a
/// 1:1 message to, whose 1:1 conversation it accepted, or whom it follows. In
/// this app an accepted conversation is one the account has sent in or whose
/// peer it follows. A pending text send provisionally accepts a request, and
/// revocation waits for that send to finish. The account itself, a blocked or
/// muted peer and a stranger never qualify. A 1:1 send qualifies its own
/// recipient, so [ticketFor] issues to any 1:1 recipient that is not hidden:
/// that is what lets the first reply to a stranger alert them.
///
/// **Revocation.** Revoking deletes the issued row and keeps its hash as a
/// tombstone, which the account publishes as `dmTicketRevokedHashes`. A
/// tombstoned ticket is never issued, stored or registered again, so a
/// contact who qualifies again gets a newly minted ticket. A ticket is
/// revoked when:
///
/// * its peer is blocked or muted: [revokeHidden], which [state] also runs,
///   and [ticketFor] or [ingestRumor] when they write a ticket for a peer who
///   is hidden by then;
/// * its peer no longer qualifies after an unfollow, a removed conversation
///   or a follow that rolled back: [revokeUnlessQualified] and
///   [revokeAfterFollowRollback], judged on a follow list a relay settled
///   (a committed unfollow needs none), and [recheckDeferredRevocations]
///   for a check that had to wait;
/// * a contact it was handed over to is missing from two settled follow
///   lists in a row and qualifies no other way: [sweepUnfollowedHandoffs];
/// * another device published its revocation: [absorbRevoked];
/// * newer tickets for its peer push it out of the
///   [DmPushTicketsDao.maxTicketsPerPeer] kept, as the schema-42 backfill
///   also does for the tickets it rebuilds from stored messages.
///
/// Qualification is judged only for the peers these name, never for every
/// issued ticket at once: a ticket is minted before its send marks the
/// conversation as sent, so such a sweep could revoke it mid-send.
///
/// **Handoffs** ([planHandoffs]). A contact who writes first has no ticket
/// from a message, so the account also hands its ticket over in a hidden
/// gift-wrapped kind-30078 rumor, `["d", handoffDTag]`, to its 1:1
/// conversation peers outside message requests, then the accounts it follows
/// that follow it back, then its other follows, most recent first within each.
/// At most [maxHandoffsPerDay] are queued in a rolling [handoffWindow], one per
/// contact. A contact whose client never showed it keeps tickets gets the same
/// ticket again after each of [handoffResendDelays], counted from the first
/// delivery, because an older build drops the rumor for good.
///
/// Ticket values are secrets: never pass one to a log, analytics or a crash
/// report, and never put one in an exception message.
class DmPushTickets {
  /// Creates the ticket store over [dao].
  ///
  /// [hiddenPeers] returns the peers an account blocks or mutes, or `null`
  /// while that is not known yet; [hiddenChanges] fires when it may have
  /// changed. [follows] reports whether an account follows a peer, or `null`
  /// while that is not known. [mayIssue] reports whether the account may
  /// issue tickets now: DM alerts on, and not a protected minor. [notifyUrl]
  /// is the local notify endpoint. Without one, tickets cannot authorize a
  /// notify request.
  /// [followedPeers] lists the accounts an owner follows, newest follow
  /// first, or `null` while that is not known; handoffs to follows wait for
  /// it, those to conversation peers do not. [settledFollows] answers like
  /// [follows], but only from a list a relay settled with no edit in flight,
  /// and `null` otherwise: an absence from it may revoke a ticket, which
  /// cannot be undone. Without it the settled list is never known: no
  /// absence from the follow list revokes a ticket, and its check waits.
  DmPushTickets({
    required DmPushTicketsDao dao,
    required ConversationsDao conversationsDao,
    required OutgoingDmsDao outgoingDmsDao,
    required Set<String>? Function(String owner) hiddenPeers,
    required Future<bool> Function(String owner) mayIssue,
    Uri? notifyUrl,
    bool Function() Function(String owner)? captureIssuanceConsent,
    bool Function(String owner)? restricted,
    bool? Function(String owner, String peer)? follows,
    List<DmFollowedPeer>? Function(String owner)? followedPeers,
    bool? Function(String owner, String peer)? settledFollows,
    this.hiddenRevocationsManaged = false,
    int Function()? hiddenRevision,
    Stream<void>? hiddenChanges,
    Random? random,
    int Function()? nowSeconds,
  }) : _dao = dao,
       _conversationsDao = conversationsDao,
       _outgoingDmsDao = outgoingDmsDao,
       _hiddenPeers = hiddenPeers,
       _mayIssue = mayIssue,
       _captureIssuanceConsent = captureIssuanceConsent,
       _restricted = restricted,
       _notifyUrl = notifyUrl?.toString(),
       _follows = follows ?? ((_, _) => null),
       _followedPeers = followedPeers ?? ((_) => null),
       _settledFollows = settledFollows ?? ((_, _) => null),
       _hiddenRevision = hiddenRevision,
       _hiddenChanges = hiddenChanges ?? const Stream<void>.empty(),
       _random = random ?? Random.secure(),
       _nowSeconds =
           nowSeconds ?? (() => DateTime.now().millisecondsSinceEpoch ~/ 1000);

  /// The moderation repository commits each hide edge with its original
  /// evidence. Membership alone then withholds a grant until policy settles.
  final bool hiddenRevocationsManaged;

  /// The rumor tag that carries a ticket.
  static const String tag = dmPushTicketTag;

  /// The `d` tag of a hidden kind-30078 rumor that hands a ticket over
  /// outside a message.
  static const handoffDTag = 'divine-dm-push-ticket';

  /// The most handoffs an account queues in one [handoffWindow].
  static const int maxHandoffsPerDay = 100;

  /// The rolling window [maxHandoffsPerDay] counts in. Rolling rather than a
  /// calendar day: it needs no time zone and cannot burst at midnight.
  static const Duration handoffWindow = Duration(hours: 24);

  /// When a contact not yet known to keep tickets gets the same ticket
  /// again, counted from its first delivery. None after the last.
  static const List<Duration> handoffResendDelays = [
    Duration(days: 7),
    Duration(days: 30),
    Duration(days: 90),
  ];

  /// The `conversation_id` of a queued handoff to [peer] in the outgoing
  /// queue. Never a conversation's id, so no thread, preview or eligibility
  /// check ever reads the row as a message.
  static String handoffQueueConversationId(String peer) =>
      '$handoffDTag:${peer.toLowerCase()}';

  /// Whether [row] is a queued handoff rather than a message.
  static bool isHandoffQueueRow(OutgoingDm row) =>
      row.messageKind == EventKind.appSpecificData &&
      row.conversationId == handoffQueueConversationId(row.recipientPubkey);

  /// Whether the inbox treats this in-progress send as an accepted request.
  static bool isPendingTextSend(OutgoingDm row) =>
      row.messageKind == EventKind.privateDirectMessage &&
      row.recipientWrapStatus == OutgoingWrapStatus.pending;

  /// Legacy handoff tags without a notify service binding.
  static List<List<String>> handoffTags(String ticket) => [
    ['d', handoffDTag],
    [tag, ticket],
  ];

  static bool _isHandoff(Event rumor) {
    if (rumor.kind != EventKind.appSpecificData) return false;
    for (final t in rumor.tags) {
      if (t.length >= 2 && t[0] == 'd') return t[1] == handoffDTag;
    }
    return false;
  }

  static final _ticketPattern = RegExp(r'^[0-9a-f]{64}$');

  static const Set<int> _ticketKinds = {
    EventKind.privateDirectMessage,
    EventKind.fileMessage,
    EventKind.appSpecificData,
  };

  final DmPushTicketsDao _dao;
  final ConversationsDao _conversationsDao;
  final OutgoingDmsDao _outgoingDmsDao;
  final Set<String>? Function(String owner) _hiddenPeers;
  final Future<bool> Function(String owner) _mayIssue;
  final bool Function() Function(String owner)? _captureIssuanceConsent;
  final bool Function(String owner)? _restricted;
  final bool? Function(String owner, String peer) _follows;
  final List<DmFollowedPeer>? Function(String owner) _followedPeers;
  final bool? Function(String owner, String peer) _settledFollows;
  final int Function()? _hiddenRevision;
  final Stream<void> _hiddenChanges;
  final Random _random;
  final int Function() _nowSeconds;
  final String? _notifyUrl;

  /// Whether [value] is a well-formed ticket: 64 lowercase hex characters.
  static bool isValidTicket(String? value) =>
      value != null && _ticketPattern.hasMatch(value);

  /// The hash the push service registers for [ticket]: the unpadded base64url
  /// encoding of the first 16 bytes of SHA-256 over the ticket's 32 bytes.
  ///
  /// [ticket] must be valid ([isValidTicket]); this does not check it. A
  /// shorter one throws a [RangeError] and most non-hex characters a
  /// [FormatException], but some malformed tickets hash without an error.
  static String hashOf(String ticket) => dmPushTicketHash(ticket);

  /// The first well-formed ticket of [rumor], or `null`.
  static String? ticketIn(Event rumor) => _ticketTagIn(rumor)?[1];

  static List<String>? _ticketTagIn(Event rumor) {
    for (final t in rumor.tags) {
      if (t.length >= 2 && t[0] == tag && isValidTicket(t[1])) return t;
    }
    return null;
  }

  /// The issuer's exact endpoint travels with the bearer inside the seal.
  List<String> ticketTag(String ticket) => [tag, ticket, ?_notifyUrl];

  Set<String>? _hidden(String owner) =>
      _hiddenPeers(owner)?.map((key) => key.toLowerCase()).toSet();

  /// The ticket [ownerPubkey] attaches to a 1:1 message to [peerPubkey]: the
  /// newest active one stored, or a new one minted with a secure random source.
  ///
  /// `null` when nothing may be issued: for the owner itself, for a peer the
  /// owner blocks or mutes or while that is unknown, and while `mayIssue` says
  /// no (DM alerts off, or a protected minor).
  Future<String?> ticketFor(String ownerPubkey, String peerPubkey) async {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    if (!await mayIssueTo(owner, peer)) return null;
    final ticket = await _inTurn<String?>(owner, () async {
      if (!await mayIssueTo(owner, peer)) return null;
      final stored = await _dao.newestTicketForService(
        ownerPubkey: owner,
        peerPubkey: peer,
        direction: DmPushTicketDirection.issued,
        notifyUrl: _notifyUrl,
      );
      if (stored != null) return stored;
      String ticket;
      do {
        if (!await mayIssueTo(owner, peer)) return null;
        ticket = _mint();
      } while (await _dao.isRevoked(owner, hashOf(ticket)));
      if (!await mayIssueTo(owner, peer)) return null;
      try {
        final minted = await withTicketMutation(
          () => _dao.transaction(() async {
            final inserted = await _dao.store(
              ownerPubkey: owner,
              peerPubkey: peer,
              direction: DmPushTicketDirection.issued,
              ticket: ticket,
              notifyUrl: _notifyUrl,
              updatedAt: _nowSeconds(),
              hashPruned: hashOf,
              locallyMinted: true,
            );
            // A duplicate keeps its original binding, which may name another
            // service. Only an insert grants this endpoint a new bearer.
            if (!inserted) return null;
            _handoffRevision++;
            if (await mayIssueTo(owner, peer)) return ticket;
            if (_hidden(owner)?.contains(peer) ?? false) {
              if (hiddenRevocationsManaged) throw const _IssuanceWithdrawn();
              await revokePeer(owner, peer);
              return null;
            }
            // Consent closed during the write. Roll back the new row and any
            // pruning before a registration watcher can observe either change.
            throw const _IssuanceWithdrawn();
          }),
        );
        if (minted != null) _handoffRevision++;
        return minted;
      } on _IssuanceWithdrawn {
        return null;
      }
    });
    // A stored ticket or a completed transaction still crosses an await.
    return ticket != null && await mayIssueTo(owner, peer) ? ticket : null;
  }

  /// Whether a 1:1 send may attach an issued ticket to this peer right now.
  Future<bool> mayIssueTo(String ownerPubkey, String peerPubkey) async {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    if (owner == peer || (_hidden(owner)?.contains(peer) ?? true)) return false;
    return await _mayIssue(owner) && !(_hidden(owner)?.contains(peer) ?? true);
  }

  /// The hard eligibility of a committed grant. An opt-out preserves issued
  /// tickets. A restriction or a hidden peer forbids sending one.
  bool? permitsCommittedGrant(String owner, String peer) {
    if (_restricted?.call(owner) ?? false) return false;
    final hidden = _hidden(owner);
    return hidden == null ? null : !hidden.contains(peer.toLowerCase());
  }

  /// Invalidates a ticket read on a database write or block list change.
  bool Function() captureGrantValidity() {
    final current = captureTicketMutationValidity();
    final revision = _hiddenRevision?.call();
    return () => current() && _hiddenRevision?.call() == revision;
  }

  /// Captures consent and ticket state for attaching a fresh grant or
  /// requesting a new alert. The caller checks it where the grant is used.
  bool Function() captureAttachmentValidity(String owner, String peer) {
    final consent = _captureIssuanceConsent?.call(owner);
    final current = captureGrantValidity();
    return () =>
        current() &&
        permitsCommittedGrant(owner, peer) == true &&
        (consent?.call() ?? true);
  }

  /// Whether this exact rumor tag belongs to an active grant to this peer.
  /// A newer grant alone does not invalidate an older, still active one.
  Future<bool> ownsActiveGrant(
    String owner,
    String peer,
    List<String> signedTag,
  ) async {
    if (signedTag.length < 2 || signedTag.length > 3) return false;
    final binding = signedTag.length == 3 ? signedTag[2] : null;
    if (binding != _notifyUrl) return false;
    final bearer = signedTag[1];
    if (!isValidTicket(bearer) || await _dao.isRevoked(owner, hashOf(bearer))) {
      return false;
    }
    final rows = await _dao.eligibleIssuedTo(
      ownerPubkey: owner,
      peerPubkey: peer,
    );
    return rows.any((row) => row.ticket == bearer && row.notifyUrl == binding);
  }

  /// Reads only bearers whose issuer authorized the exact notify destination.
  Future<String?> receivedForNotify(String owner, String peer, Uri url) async {
    if (_notifyUrl == null || url.toString() != _notifyUrl) return null;
    return _dao.newestTicketForService(
      ownerPubkey: owner.toLowerCase(),
      peerPubkey: peer.toLowerCase(),
      direction: DmPushTicketDirection.received,
      notifyUrl: _notifyUrl,
    );
  }

  /// The newest ticket [peer] gave [owner] across services, or `null`.
  /// Notify proof construction must use [receivedForNotify].
  Future<String?> receivedFrom(String owner, String peer) => _dao.newestTicket(
    ownerPubkey: owner.toLowerCase(),
    peerPubkey: peer.toLowerCase(),
    direction: DmPushTicketDirection.received,
  );

  /// Stores the ticket a decrypted 1:1 [rumor] carries, returning whether a
  /// new row was written.
  ///
  /// An [outgoing] rumor is the owner's own self-copy, so its ticket is the
  /// one the owner `issued` to its single recipient, unless the owner revoked
  /// it. Any other is `received` from its author, which the gift-wrap seal
  /// authenticates. A rumor whose author does not match its direction, a
  /// group rumor and a malformed ticket are ignored.
  Future<bool> ingestRumor(
    String ownerPubkey,
    Event rumor, {
    required bool outgoing,
    Future<bool> Function(String peer)? reconsiderEligibility,
  }) async {
    if (!_ticketKinds.contains(rumor.kind)) return false;
    final ticketTag = _ticketTagIn(rumor);
    if (ticketTag == null) return false;
    final ticket = ticketTag[1];
    final notifyUrl = ticketTag.length == 3 ? ticketTag[2] : null;
    final owner = ownerPubkey.toLowerCase();
    final author = rumor.pubkey.toLowerCase();
    final recipients = {
      for (final t in rumor.tags)
        if (t.length >= 2 && t[0] == 'p') t[1].toLowerCase(),
    }..remove(author);
    final String peer;
    final DmPushTicketDirection direction;
    if (outgoing) {
      if (author != owner || recipients.length != 1) return false;
      peer = recipients.single;
      direction = DmPushTicketDirection.issued;
    } else {
      if (author == owner ||
          recipients.length != 1 ||
          recipients.single != owner) {
        return false;
      }
      peer = author;
      direction = DmPushTicketDirection.received;
      // Their client keeps tickets: a handoff that reaches them from now on
      // is kept, so it needs no resend. Recorded even when the ticket itself
      // is not new.
      await _dao.markHandoffCapable(
        ownerPubkey: owner,
        peerPubkey: peer,
        capableAt: min(rumor.createdAt, _nowSeconds()),
      );
    }
    if (peer == owner) return false;
    // Outgoing self-copies are issuance too: coordinate their write with a
    // hidden-peer sweep and recheck the tombstone inside that turn.
    Future<bool> storeTicket() async {
      if (outgoing && await _dao.isRevoked(owner, hashOf(ticket))) return false;
      final stored = await _dao.store(
        ownerPubkey: owner,
        peerPubkey: peer,
        direction: direction,
        ticket: ticket,
        notifyUrl: notifyUrl,
        updatedAt: min(rumor.createdAt, _nowSeconds()),
        rumorCreatedAt: rumor.createdAt,
        // An issued ticket pruned for being old must stay revocable: tombstone
        // it, or it would stay registered with no row left for a block to find.
        hashPruned: direction == DmPushTicketDirection.issued ? hashOf : null,
      );
      if (outgoing && stored) _handoffRevision++;
      // Read removal evidence in the same transaction as the issued row.
      // A removal may have settled while this self-copy awaited its turn.
      if (outgoing &&
          reconsiderEligibility != null &&
          await reconsiderEligibility(peer)) {
        await recordPendingRevocation(owner, peer, since: _nowSeconds());
        await _settleRevocation(owner, peer, deferred: true);
        if (await _dao.isRevoked(owner, hashOf(ticket))) return false;
      }
      if (outgoing && (_hidden(owner)?.contains(peer) ?? false)) {
        if (!hiddenRevocationsManaged) await revokePeer(owner, peer);
        return false;
      }
      if (outgoing &&
          _isHandoff(rumor) &&
          await _dao.newestTicketForService(
                notifyUrl: notifyUrl,
                ownerPubkey: owner,
                peerPubkey: peer,
                direction: DmPushTicketDirection.issued,
              ) ==
              ticket) {
        // The account's own handoff of its current ticket, sent by this device
        // or another: record it, so no device hands the same ticket over again
        // and every device counts the same resends. The self-copy is published
        // only after the contact's relay accepted the handoff.
        final at = min(rumor.createdAt, _nowSeconds());
        await _dao.recordHandoffDelivered(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: hashOf(ticket),
          deliveredAt: at,
          seenAt: at,
          resendDelays: [
            for (final delay in handoffResendDelays) delay.inSeconds,
          ],
        );
      }
      return stored;
    }

    if (!outgoing) return storeTicket();
    final stored = await withTicketMutation(
      () => _inTurn(owner, () => _dao.transaction(storeTicket)),
    );
    // A second service on this database must invalidate cached handoff work
    // after this transaction commits as well as while its writes are pending.
    _handoffRevision++;
    return stored;
  }

  /// Whether [peerPubkey] may hold a ticket of [ownerPubkey] now, or `null`
  /// while that cannot be told: the block list or the follow list is not known.
  /// [followed] overrides the follow list for this peer, for a caller that
  /// knows: a committed unfollow. [forRevocation] reads the follow list only
  /// once a relay settled it, as `settledFollows`: an answer that would
  /// revoke a ticket must not rest on a truncated or optimistic list.
  ///
  /// See the class documentation for the rule.
  Future<bool?> qualifies(
    String ownerPubkey,
    String peerPubkey, {
    bool? followed,
    bool forRevocation = false,
  }) async {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    if (owner == peer) return false;
    final hidden = _hidden(owner);
    if (hidden == null) return null;
    if (hidden.contains(peer) && !(forRevocation && hiddenRevocationsManaged)) {
      return false;
    }
    final conversationId = DmRepository.computeConversationId([owner, peer]);
    // Delivery commits the sent flag and removes the queued row together.
    // Read them together so that delivery cannot make both look absent.
    return _conversationsDao.runInTransaction(() async {
      final conversation = await _conversationsDao.getConversation(
        conversationId,
        ownerPubkey: owner,
      );
      if (conversation != null && conversation.currentUserHasSent) return true;
      final isFollowed =
          followed ??
          (forRevocation
              ? _settledFollows(owner, peer)
              : _follows(owner, peer));
      if (isFollowed == true) return true;
      // A pending text send counts for the inbox while it is in progress.
      // Defer an irreversible revocation until it either lands or ends.
      final queued = await _outgoingDmsDao.getForConversation(
        conversationId: conversationId,
        ownerPubkey: owner,
      );
      if (queued.any(isPendingTextSend)) return forRevocation ? null : true;
      return isFollowed;
    });
  }

  /// The handoffs [ownerPubkey] should queue now, in order, leaving out the
  /// contacts in [inFlight], whose handoff is still queued.
  ///
  /// Empty while DM alerts are off, for a protected minor, and while the block
  /// list is unknown. While the follow list is unknown it leaves out every
  /// follow, plans only the conversation peers the account has sent to, and
  /// reports itself incomplete. Mints nothing: [ticketFor] mints for the
  /// targets that are actually queued.
  ///
  /// A contact holds the current ticket, and needs no handoff, once a handoff
  /// of it reached them, or once a 1:1 message the account sent after it was
  /// issued carried it. A contact handed a ticket over and not yet known to
  /// keep tickets is due a resend after each of [handoffResendDelays].
  Future<DmTicketHandoffPlan> planHandoffs(
    String ownerPubkey, {
    Set<String> inFlight = const {},
  }) async {
    const unknown = (
      targets: <DmTicketHandoffTarget>[],
      nextDueAt: null,
      complete: false,
    );
    const nothing = (
      targets: <DmTicketHandoffTarget>[],
      nextDueAt: null,
      complete: true,
    );
    final owner = ownerPubkey.toLowerCase();
    final hidden = _hidden(owner);
    if (hidden == null) return unknown;
    if (!await _mayIssue(owner)) return nothing;
    // An unknown follow list leaves out every follow, never a conversation
    // the account has sent in: an account with no contact list on any relay
    // still hands its ticket to the people it writes to.
    final knownFollows = _followedPeers(owner);
    final follows = knownFollows ?? const <DmFollowedPeer>[];
    final now = _nowSeconds();
    final windowStart = now - handoffWindow.inSeconds + 1;
    final followed = {for (final f in follows) f.pubkey.toLowerCase()};
    final candidates = <String>{
      ...await _conversationPeers(owner, followed),
      for (final f in follows)
        if (f.mutual) f.pubkey.toLowerCase(),
      for (final f in follows)
        if (!f.mutual) f.pubkey.toLowerCase(),
    }..removeAll({owner, ...hidden, ...inFlight.map((p) => p.toLowerCase())});
    final complete = knownFollows != null;
    if (candidates.isEmpty) {
      return (
        targets: <DmTicketHandoffTarget>[],
        nextDueAt: null,
        complete: complete,
      );
    }

    final handoffs = {
      for (final row in await _dao.handoffsFor(owner)) row.peerPubkey: row,
    };
    final undated = await _dao.undatedAtCutoff(owner);
    final issued = <String, DmPushTicketRow>{};
    for (final row in await _dao.ticketsFor(
      ownerPubkey: owner,
      direction: DmPushTicketDirection.issued,
    )) {
      if (!undated.contains(row.ticket) && row.notifyUrl == _notifyUrl) {
        issued.putIfAbsent(row.peerPubkey, () => row);
      }
    }
    final lastSent = await _conversationsDao.lastSentTimestampsByConversation(
      owner,
      ownerPubkey: owner,
    );
    var budget =
        maxHandoffsPerDay - await _dao.handoffsQueuedSince(owner, windowStart);
    final windowRows = [
      for (final row in handoffs.values)
        if ((row.queuedAt ?? -1) >= windowStart) row.queuedAt!,
    ]..sort();

    final targets = <DmTicketHandoffTarget>[];
    int? nextDueAt;
    void dueLater(int at) =>
        nextDueAt = nextDueAt == null ? at : min(nextDueAt!, at);

    for (final peer in candidates) {
      final row = handoffs[peer];
      final ticket = issued[peer];
      var resend = false;
      if (ticket != null) {
        final hash = hashOf(ticket.ticket);
        final sentBefore =
            row != null &&
            row.ticketHash == hash &&
            (row.queuedAt != null || row.deliveredAt != null);
        if (sentBefore) {
          final delivered = row.deliveredAt;
          final capable = row.capableAt;
          // Their client kept tickets when this one reached them.
          if (delivered != null && capable != null && capable <= delivered) {
            continue;
          }
          // Sent once and resent on every step of the schedule, delivered or
          // not: stop.
          if (row.resends >= handoffResendDelays.length) continue;
          final anchor = delivered ?? row.firstQueuedAt ?? row.queuedAt!;
          final dueAt = anchor + handoffResendDelays[row.resends].inSeconds;
          if (now < dueAt) {
            dueLater(dueAt);
            continue;
          }
          resend = true;
        } else {
          final sentAt =
              lastSent[DmRepository.computeConversationId([owner, peer])];
          if (sentAt != null && sentAt >= ticket.updatedAt) continue;
        }
      }
      final queuedAt = row?.queuedAt;
      if (queuedAt != null && queuedAt >= windowStart) {
        dueLater(queuedAt + handoffWindow.inSeconds);
        continue;
      }
      if (budget <= 0) {
        if (windowRows.isNotEmpty) {
          dueLater(windowRows.first + handoffWindow.inSeconds);
        }
        break;
      }
      targets.add((peer: peer, resend: resend));
      budget--;
    }
    return (targets: targets, nextDueAt: nextDueAt, complete: complete);
  }

  /// The other participant of each 1:1 conversation [owner] has that is not a
  /// message request, newest first.
  Future<List<String>> _conversationPeers(
    String owner,
    Set<String> followed,
  ) async {
    final peers = <String>[];
    for (final row in await _conversationsDao.getAllConversations(
      ownerPubkey: owner,
    )) {
      final Object? decoded;
      try {
        decoded = jsonDecode(row.participantPubkeys);
      } on FormatException {
        continue;
      }
      if (decoded is! List) continue;
      final others = {
        for (final key in decoded)
          if (key is String && key.toLowerCase() != owner) key.toLowerCase(),
      };
      if (others.length != 1) continue;
      final peer = others.single;
      if (row.currentUserHasSent || followed.contains(peer)) peers.add(peer);
    }
    return peers;
  }

  /// Records that a handoff of [ticket] to [peerPubkey] was queued now: a
  /// resend when that ticket was sent before, delivered or not, and a first
  /// handoff otherwise.
  Future<void> recordHandoffQueued(
    String ownerPubkey,
    String peerPubkey,
    String ticket,
  ) => _dao.recordHandoffQueued(
    ownerPubkey: ownerPubkey.toLowerCase(),
    peerPubkey: peerPubkey.toLowerCase(),
    ticketHash: hashOf(ticket),
    queuedAt: _nowSeconds(),
  );

  /// Records that a handoff of [ticket] reached [peerPubkey] now.
  Future<void> recordHandoffDelivered(
    String ownerPubkey,
    String peerPubkey,
    String ticket,
  ) => _dao.recordHandoffDelivered(
    ownerPubkey: ownerPubkey.toLowerCase(),
    peerPubkey: peerPubkey.toLowerCase(),
    ticketHash: hashOf(ticket),
    deliveredAt: _nowSeconds(),
  );

  // Separate ticket services can use the same open database (for example
  // across repository rebuilds). Its lifetime also bounds the revision.
  static final _handoffRevisions = Expando<int>();
  int get _handoffRevision => _handoffRevisions[_dao.attachedDatabase] ?? 0;
  set _handoffRevision(int value) =>
      _handoffRevisions[_dao.attachedDatabase] = value;

  /// Changes when an issued ticket or its revocation state changes.
  int get handoffRevision => _handoffRevision;

  /// Rechecks a handoff decision synchronously at the signer or relay boundary.
  /// The database revision covers issued-ticket writes and revocations. A
  /// follow edit or a newly hidden peer can also invalidate the decision
  /// before its corresponding database update arrives.
  bool Function() captureHandoffValidity(
    String ownerPubkey,
    String peerPubkey,
  ) {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    final current = captureGrantValidity();
    final revision = handoffRevision;
    final followed = _follows(owner, peer);
    return () =>
        current() &&
        revision == handoffRevision &&
        _follows(owner, peer) == followed &&
        _hidden(owner)?.contains(peer) == false;
  }

  /// Whether a queued handoff of [ticket] to [peerPubkey] may still go out:
  /// tickets may be issued, the contact still qualifies ([qualifies]), and
  /// [ticket] is the newest active one issued to them. A blocked or muted
  /// contact, one who no longer qualifies (such as an unfollowed contact with
  /// no 1:1 message sent or pending), and a revoked or replaced ticket say
  /// no. `null` when the handoff should wait: while the block list is not
  /// known, or the follow list is not known and nothing else qualifies them.
  Future<bool?> handoffStillDue(
    String ownerPubkey,
    String peerPubkey,
    String ticket,
  ) async {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    while (true) {
      if (!captureTicketMutationValidity()()) return null;
      final valid = captureHandoffValidity(owner, peer);
      final qualified = await qualifies(owner, peer);
      if (qualified != true) return qualified;
      if (!await _mayIssue(owner)) return false;
      if (await _dao.isRevoked(owner, hashOf(ticket))) return false;
      final newest = await _dao.newestTicketForService(
        notifyUrl: _notifyUrl,
        ownerPubkey: owner,
        peerPubkey: peer,
        direction: DmPushTicketDirection.issued,
      );
      if (newest != ticket) return false;
      final mayIssue = await mayIssueTo(owner, peer);
      if (valid()) return mayIssue;
      // Qualification and the newest row were read before the last consent
      // check. A change during that await requires a fresh decision.
    }
  }

  /// Revokes the ticket of every contact [ownerPubkey] handed a ticket to
  /// who is missing from this follow list and from the one swept before it,
  /// unless they still qualify another way: a message sent to them, or one
  /// still queued.
  ///
  /// Nobody asked for this revocation, so one absence is not enough: an
  /// optimistic unfollow that slipped through and rolled back produces one.
  /// Each call is one settled judgement, and two in a row must agree. So
  /// [confirmedFollowing] must be a follow list a relay settled, with no
  /// follow or unfollow of the account's own in flight, and a different list
  /// from the one swept last. Runs one at a time per account, in turn with
  /// [recheckDeferredRevocations] and [revokeUnlessQualified], which act on
  /// what the user did and do not wait for this.
  Future<void> sweepUnfollowedHandoffs(
    String ownerPubkey,
    Iterable<String> confirmedFollowing,
  ) {
    final owner = ownerPubkey.toLowerCase();
    final kept = {for (final key in confirmedFollowing) key.toLowerCase()};
    return _inTurn(owner, () async {
      final keptBefore = _lastSweptFollowing[owner];
      _lastSweptFollowing[owner] = kept;
      if (keptBefore == null) return;
      for (final row in await _dao.handoffsFor(owner)) {
        if (row.ticketHash == null) continue;
        final peer = row.peerPubkey;
        if (kept.contains(peer) || keptBefore.contains(peer)) continue;
        await _settleRevocation(
          owner,
          peer,
          deferred: row.revocationCheckSince != null,
        );
      }
    });
  }

  /// Runs [upkeep] after whatever revocation upkeep [owner] already has
  /// running or waiting, whether or not that failed.
  Future<T> _inTurn<T>(String owner, Future<T> Function() upkeep) {
    final previous = _revocationUpkeep[owner] ?? Future<void>.value();
    final next = previous.catchError((Object _) {}).then((_) => upkeep());
    _revocationUpkeep[owner] = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  final _revocationUpkeep = <String, Future<void>>{};
  final _lastSweptFollowing = <String, Set<String>>{};

  /// Forgets every account's sweep count, so a session never completes a
  /// count an earlier one started. Run when the signed-in account changes.
  void resetUnfollowSweeps() => _lastSweptFollowing.clear();

  /// Fires when the block or mute lists may have changed.
  Stream<void> get hiddenChanges => _hiddenChanges;

  /// The current time in Unix seconds, on this store's clock.
  int nowSeconds() => _nowSeconds();

  /// Revokes every ticket [ownerPubkey] issued to [peerPubkey], returning how
  /// many.
  Future<int> revokePeer(String ownerPubkey, String peerPubkey) =>
      withTicketMutation(() async {
        final owner = ownerPubkey.toLowerCase();
        final peer = peerPubkey.toLowerCase();
        final rows = await _dao.issuedTo(ownerPubkey: owner, peerPubkey: peer);
        if (rows.isEmpty) return 0;
        _handoffRevision++;
        await _dao.revoke(
          ownerPubkey: owner,
          tickets: {for (final row in rows) row.ticket: hashOf(row.ticket)},
          revokedAt: _nowSeconds(),
        );
        _handoffRevision++;
        return rows.length;
      });

  /// Journals an eligibility check in the caller's removal transaction.
  /// No serial-queue wait can separate this write from the removal commit.
  Future<void> recordPendingRevocation(
    String owner,
    String peer, {
    required int since,
  }) {
    _handoffRevision++;
    return _dao.deferRevocationCheck(
      ownerPubkey: owner.toLowerCase(),
      peerPubkey: peer.toLowerCase(),
      since: since,
    );
  }

  /// Revokes [peerPubkey]'s tickets once they no longer qualify, after
  /// something the user did: an unfollow, or a removed conversation.
  ///
  /// The user asked for it, so one judgement revokes, but only on a follow
  /// list a relay settled with no edit in flight (`settledFollows`): a
  /// revocation reaches every device and cannot be undone. While that list,
  /// or the block list, is not known the check is recorded and made again by
  /// [recheckDeferredRevocations], never dropped. [followed] is as for
  /// [qualifies]: `false` after a committed unfollow, which needs no follow
  /// list to confirm it.
  Future<void> revokeUnlessQualified(
    String ownerPubkey,
    String peerPubkey, {
    bool? followed,
  }) {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    return withTicketMutation(
      () => _inTurn(owner, () async {
        final row = await _dao.handoffFor(ownerPubkey: owner, peerPubkey: peer);
        await _settleRevocation(
          owner,
          peer,
          followed: followed,
          deferred: row?.revocationCheckSince != null,
        );
      }),
    );
  }

  /// Revokes [peerPubkey]'s tickets after a follow of them failed to publish
  /// and was rolled back, unless they still qualify: a ticket handed over on
  /// the strength of that follow must not stay with a stranger. Judged like
  /// [revokeUnlessQualified]: on the settled follow list, waiting until there
  /// is one, and with no second list, since the rollback is known.
  Future<void> revokeAfterFollowRollback(
    String ownerPubkey,
    String peerPubkey,
  ) => revokeUnlessQualified(ownerPubkey, peerPubkey);

  /// Makes again every revocation check [ownerPubkey] has waiting: one that
  /// could not be told while the block list or the settled follow list was
  /// unknown or a text message to the peer was being sent, and one a removed
  /// conversation recorded whose own check failed or never ran. Revokes
  /// those who no longer qualify, keeps those who do, and leaves the rest
  /// waiting. Run when the follow list settles, the block list changes or a
  /// pending text send ends.
  Future<void> recheckDeferredRevocations(String ownerPubkey) {
    final owner = ownerPubkey.toLowerCase();
    return _inTurn(owner, () async {
      for (final peer in await _dao.deferredRevocationChecks(owner)) {
        await _settleRevocation(owner, peer, deferred: true);
      }
    });
  }

  /// Records that [peerPubkey]'s tickets owe a check like
  /// [revokeUnlessQualified]'s since [since], which that check clears and
  /// [recheckDeferredRevocations] makes if nothing clears it first. Keeps an
  /// earlier time already recorded.
  ///
  /// Not queued behind the other revocation upkeep: a caller records it in
  /// its own transaction, which that upkeep may be waiting to read.
  Future<void> deferRevocationCheck(
    String ownerPubkey,
    String peerPubkey, {
    required int since,
  }) => recordPendingRevocation(ownerPubkey, peerPubkey, since: since);

  /// Judges, for revocation, whether [peer] keeps their tickets and acts on
  /// it. [deferred] is whether a check for them is already waiting.
  /// A conversation removal records its own check in a transaction, so the
  /// eligibility read and clearing the previous check must commit together.
  Future<void> _settleRevocation(
    String owner,
    String peer, {
    required bool deferred,
    bool? followed,
  }) => withTicketMutation(
    () => _conversationsDao.runInTransaction(() async {
      final qualified = await qualifies(
        owner,
        peer,
        followed: followed,
        forRevocation: true,
      );
      if (qualified == null) {
        if (!deferred) {
          await _dao.deferRevocationCheck(
            ownerPubkey: owner,
            peerPubkey: peer,
            since: _nowSeconds(),
          );
        }
        return;
      }
      if (!qualified) await revokePeer(owner, peer);
      if (deferred) {
        await _dao.clearRevocationCheck(ownerPubkey: owner, peerPubkey: peer);
      }
    }),
  );

  /// Revokes the tickets of every peer [ownerPubkey] blocks or mutes. Does
  /// nothing while the block list is not known.
  Future<void> revokeHidden(String ownerPubkey) async {
    if (hiddenRevocationsManaged) return;
    final owner = ownerPubkey.toLowerCase();
    final hidden = _hidden(owner);
    if (hidden == null || hidden.isEmpty) return;
    await _inTurn(owner, () async {
      final rows = await _dao.ticketsFor(
        ownerPubkey: owner,
        direction: DmPushTicketDirection.issued,
      );
      final revoked = {
        for (final row in rows)
          if (hidden.contains(row.peerPubkey)) row.ticket: hashOf(row.ticket),
      };
      if (revoked.isEmpty) return;
      _handoffRevision++;
      await _dao.revoke(
        ownerPubkey: owner,
        tickets: revoked,
        revokedAt: _nowSeconds(),
      );
      _handoffRevision++;
    });
  }

  /// Records the revocations another device published, read from the
  /// published preferences: [revokedAt] maps each hash, newest first, to the
  /// time it was published. Drops the issued tickets they name.
  Future<void> absorbRevoked(
    String ownerPubkey,
    Map<String, int> revokedAt,
  ) async {
    if (revokedAt.isEmpty) return;
    final owner = ownerPubkey.toLowerCase();
    // Snapshot and remove issued rows in the same turn as issuance: a held
    // self-copy must land before this snapshot or see its tombstone afterward.
    await withTicketMutation(
      () => _inTurn(owner, () async {
        final rows = await _dao.ticketsFor(
          ownerPubkey: owner,
          direction: DmPushTicketDirection.issued,
        );
        _handoffRevision++;
        await _dao.absorbRevocations(
          ownerPubkey: owner,
          revokedAt: revokedAt,
          revokedTickets: [
            for (final row in rows)
              if (revokedAt.containsKey(hashOf(row.ticket))) row.ticket,
          ],
        );
        _handoffRevision++;
      }),
    );
  }

  /// Invalidates registration and send decisions until the write commits or
  /// rolls back, including when another ticket service shares the database.
  Future<T> withTicketMutation<T>(Future<T> Function() write) =>
      _dao.withTicketMutation(write);

  /// Pins the database revision. A capture during a write is never valid.
  bool Function() captureTicketMutationValidity() =>
      _dao.captureTicketMutationValidity();

  /// Captures the exact local inputs used to merge the published ticket lists.
  /// Both ends of the SQL read and every later signer/relay boundary must
  /// observe the same database and owner-specific hidden policy.
  Future<DmTicketRegistrationSnapshot?> registrationSnapshot(
    String ownerPubkey,
  ) async {
    final owner = ownerPubkey.toLowerCase();
    if (!captureTicketMutationValidity()()) return null;
    await revokeHidden(owner);
    final databaseCurrent = captureTicketMutationValidity();
    final revision = _hiddenRevision?.call();
    final hidden = _hidden(owner);
    if (hidden == null || !databaseCurrent()) return null;
    bool current() {
      if (!databaseCurrent() || _hiddenRevision?.call() != revision) {
        return false;
      }
      final live = _hidden(owner);
      return live != null && _sameSet(hidden, live);
    }

    final state = await _readStateWithHidden(owner, hidden);
    if (!current()) return null;
    return (
      active: state.active,
      revoked: state.revoked,
      withheld: state.withheld,
      isCurrent: current,
    );
  }

  /// The state [ownerPubkey] registers, after revoking the tickets of hidden
  /// peers. `null` while the block list is not known.
  Future<DmTicketState?> state(String ownerPubkey) async {
    final owner = ownerPubkey.toLowerCase();
    await revokeHidden(owner);
    return _readState(owner);
  }

  Future<DmTicketState?> _readState(String owner) async {
    final hidden = _hidden(owner);
    if (hidden == null) return null;
    return _readStateWithHidden(owner, hidden);
  }

  Future<DmTicketState> _readStateWithHidden(
    String owner,
    Set<String> hidden,
  ) => _dao.transaction(
    () async => _stateOf(
      hidden,
      await _dao.ticketsFor(
        ownerPubkey: owner,
        direction: DmPushTicketDirection.issued,
      ),
      await _dao.revokedHashes(owner),
      (await _dao.deferredRevocationChecks(owner)).toSet(),
      await _dao.undatedAtCutoff(owner),
    ),
  );

  /// Reads a consistent snapshot when ticket or eligibility inputs change.
  Stream<DmTicketState> watchState(String ownerPubkey) {
    final owner = ownerPubkey.toLowerCase();
    return Rx.combineLatest4(
      _dao.watchTickets(
        ownerPubkey: owner,
        direction: DmPushTicketDirection.issued,
      ),
      _dao.watchRevokedHashes(owner),
      _dao.watchDeferredRevocationChecks(owner),
      _hiddenChanges.startWith(null),
      (rows, revoked, waiting, _) => 0,
    ).asyncMap((_) => _readState(owner)).whereNotNull().distinct(_sameState);
  }

  DmTicketState _stateOf(
    Set<String> hidden,
    List<DmPushTicketRow> issued,
    Set<String> revoked,
    Set<String> waiting,
    Set<String> undated,
  ) {
    final active = <String>{};
    final withheld = <String>{};
    for (final row in issued) {
      if (waiting.contains(row.peerPubkey) ||
          hidden.contains(row.peerPubkey) ||
          undated.contains(row.ticket)) {
        // The remote list may still hold a known legacy or differently bound
        // hash. A pending peer must not regain it through the union.
        withheld.add(hashOf(row.ticket));
      } else if (row.notifyUrl == _notifyUrl) {
        final hash = hashOf(row.ticket);
        if (!revoked.contains(hash)) active.add(hash);
      }
    }
    return (
      active: Set.unmodifiable(active..removeAll(withheld)),
      revoked: Set.unmodifiable(revoked),
      withheld: Set.unmodifiable(withheld),
    );
  }

  static bool _sameState(DmTicketState a, DmTicketState b) =>
      _sameSet(a.active, b.active) &&
      _sameSet(a.revoked, b.revoked) &&
      _sameSet(a.withheld, b.withheld);

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  String _mint() {
    final buffer = StringBuffer();
    for (var i = 0; i < 32; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

class _IssuanceWithdrawn implements Exception {
  const _IssuanceWithdrawn();
}
