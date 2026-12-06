// ABOUTME: Issues, stores, revokes and registers the private DM push tickets
// ABOUTME: an account exchanges with its contacts inside encrypted 1:1 rumors.

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:db_client/db_client.dart';
import 'package:dm_repository/src/dm_repository.dart' show DmRepository;
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:rxdart/rxdart.dart';

/// The ticket state an account registers: the hashes of its active issued
/// tickets and the hashes of every ticket it revoked, each newest first.
typedef DmTicketState = ({Set<String> active, Set<String> revoked});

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
/// account sends that contact, as `["dm_push_ticket", <64 hex>]`. The recipient
/// stores it as `received`; the sender's other devices read it back from the
/// self-copy and store it as `issued`. The account registers the [hashOf] of
/// every active issued ticket with the push service, which only delivers an
/// alert whose request presents a registered ticket.
///
/// **Who may hold a ticket** ([qualifies]): a contact the account has sent a
/// 1:1 message to, whose 1:1 conversation it accepted, or whom it follows. In
/// this app an accepted conversation is one the account has sent in or whose
/// peer it follows, so those collapse into "has sent in the 1:1 conversation, a
/// send to them is still queued, or follows". The account itself, a blocked or
/// muted peer and a stranger never qualify. A 1:1 send qualifies its own
/// recipient, so [ticketFor] issues to any 1:1 recipient that is not hidden:
/// that is what lets the first reply to a stranger alert them.
///
/// **Revocation.** Blocking or muting a peer always revokes their tickets
/// ([revokeHidden]); unfollowing them or removing the conversation revokes only
/// when they no longer qualify ([revokeUnlessQualified]), and an absence from
/// the follow list counts only once two settled lists in a row agree
/// ([sweepUnfollowedHandoffs]). Revoking deletes the
/// issued row and keeps its hash as a tombstone, which the account publishes as
/// `dmTicketRevokedHashes`. A tombstoned ticket is never issued, stored or
/// registered again, so a contact who qualifies again gets a newly minted
/// ticket. Revocation runs on those transitions only, never as a sweep over
/// every issued ticket: a ticket is minted before its send marks the
/// conversation as sent, so a sweep would revoke it mid-send.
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
  /// issue tickets now: DM alerts on, and not a protected minor.
  /// [followedPeers] lists the accounts an owner follows, newest follow
  /// first, or `null` while that is not known; handoffs to follows wait for
  /// it, those to conversation peers do not. [settledFollows] answers like
  /// [follows], but only from a list a relay settled with no edit in flight,
  /// and `null` otherwise: an absence from it may revoke a ticket, which
  /// cannot be undone. It defaults to [follows].
  DmPushTickets({
    required DmPushTicketsDao dao,
    required ConversationsDao conversationsDao,
    required OutgoingDmsDao outgoingDmsDao,
    required Set<String>? Function(String owner) hiddenPeers,
    required Future<bool> Function(String owner) mayIssue,
    bool? Function(String owner, String peer)? follows,
    List<DmFollowedPeer>? Function(String owner)? followedPeers,
    bool? Function(String owner, String peer)? settledFollows,
    Stream<void>? hiddenChanges,
    Random? random,
    int Function()? nowSeconds,
  }) : _dao = dao,
       _conversationsDao = conversationsDao,
       _outgoingDmsDao = outgoingDmsDao,
       _hiddenPeers = hiddenPeers,
       _mayIssue = mayIssue,
       _follows = follows ?? ((_, _) => null),
       _followedPeers = followedPeers ?? ((_) => null),
       _settledFollows = settledFollows ?? follows ?? ((_, _) => null),
       _hiddenChanges = hiddenChanges ?? const Stream<void>.empty(),
       _random = random ?? Random.secure(),
       _nowSeconds =
           nowSeconds ?? (() => DateTime.now().millisecondsSinceEpoch ~/ 1000);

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

  /// The tags of a handoff rumor, after the `p` tag naming its recipient.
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
  final bool? Function(String owner, String peer) _follows;
  final List<DmFollowedPeer>? Function(String owner) _followedPeers;
  final bool? Function(String owner, String peer) _settledFollows;
  final Stream<void> _hiddenChanges;
  final Random _random;
  final int Function() _nowSeconds;
  final _minting = <String, Future<String?>>{};

  /// Whether [value] is a well-formed ticket: 64 lowercase hex characters.
  static bool isValidTicket(String? value) =>
      value != null && _ticketPattern.hasMatch(value);

  /// The hash the push service registers for [ticket]: the unpadded base64url
  /// encoding of the first 16 bytes of SHA-256 over the ticket's 32 bytes.
  static String hashOf(String ticket) {
    final bytes = Uint8List(32);
    for (var i = 0; i < 32; i++) {
      bytes[i] = int.parse(ticket.substring(i * 2, i * 2 + 2), radix: 16);
    }
    final digest = sha256.convert(bytes).bytes.sublist(0, 16);
    return base64Url.encode(digest).replaceAll('=', '');
  }

  /// The first well-formed ticket tag of [rumor], or `null`.
  static String? ticketIn(Event rumor) {
    for (final t in rumor.tags) {
      if (t.length >= 2 && t[0] == tag && isValidTicket(t[1])) return t[1];
    }
    return null;
  }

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
    if (owner == peer) return null;
    final hidden = _hidden(owner);
    if (hidden == null || hidden.contains(peer)) return null;
    if (!await _mayIssue(owner)) return null;
    final key = '$owner:$peer';
    final pending = _minting[key];
    if (pending != null) return pending;
    final minted = () async {
      final stored = await _dao.newestTicket(
        ownerPubkey: owner,
        peerPubkey: peer,
        direction: DmPushTicketDirection.issued,
      );
      if (stored != null) return stored;
      String ticket;
      do {
        ticket = _mint();
      } while (await _dao.isRevoked(owner, hashOf(ticket)));
      await _dao.store(
        ownerPubkey: owner,
        peerPubkey: peer,
        direction: DmPushTicketDirection.issued,
        ticket: ticket,
        updatedAt: _nowSeconds(),
        hashPruned: hashOf,
      );
      return ticket;
    }();
    _minting[key] = minted;
    try {
      return await minted;
    } finally {
      if (identical(_minting[key], minted)) unawaited(_minting.remove(key));
    }
  }

  /// The newest ticket [peer] gave [owner], or `null`.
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
  }) async {
    if (!_ticketKinds.contains(rumor.kind)) return false;
    final ticket = ticketIn(rumor);
    if (ticket == null) return false;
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
      if (await _dao.isRevoked(owner, hashOf(ticket))) return false;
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
    final stored = await _dao.store(
      ownerPubkey: owner,
      peerPubkey: peer,
      direction: direction,
      ticket: ticket,
      updatedAt: min(rumor.createdAt, _nowSeconds()),
      // An issued ticket pruned for being old must stay revocable: tombstone
      // it, or it would stay registered with no row left for a block to find.
      hashPruned: direction == DmPushTicketDirection.issued ? hashOf : null,
    );
    if (outgoing &&
        _isHandoff(rumor) &&
        await _dao.newestTicket(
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
    final standing = await _standing(
      ownerPubkey.toLowerCase(),
      peerPubkey.toLowerCase(),
      followed: followed,
      forRevocation: forRevocation,
    );
    return switch (standing) {
      _Standing.qualified => true,
      _Standing.unknown => null,
      _Standing.disqualified || _Standing.absentFromFollows => false,
    };
  }

  /// [qualifies], telling a peer who fails only by being absent from the
  /// follow list read apart from one who fails whatever that list says.
  Future<_Standing> _standing(
    String owner,
    String peer, {
    bool? followed,
    bool forRevocation = false,
  }) async {
    if (owner == peer) return _Standing.disqualified;
    final hidden = _hidden(owner);
    if (hidden == null) return _Standing.unknown;
    if (hidden.contains(peer)) return _Standing.disqualified;
    final conversationId = DmRepository.computeConversationId([owner, peer]);
    final conversation = await _conversationsDao.getConversation(
      conversationId,
      ownerPubkey: owner,
    );
    if (conversation != null && conversation.currentUserHasSent) {
      return _Standing.qualified;
    }
    // A send still in the queue counts, as it does for the inbox: the
    // conversation is marked sent only once a relay confirms it.
    final queued = await _outgoingDmsDao.getForConversation(
      conversationId: conversationId,
      ownerPubkey: owner,
    );
    if (queued.isNotEmpty) return _Standing.qualified;
    if (followed != null) {
      return followed ? _Standing.qualified : _Standing.disqualified;
    }
    final listed = forRevocation
        ? _settledFollows(owner, peer)
        : _follows(owner, peer);
    if (listed == null) return _Standing.unknown;
    return listed ? _Standing.qualified : _Standing.absentFromFollows;
  }

  /// The handoffs [ownerPubkey] should queue now, in order, leaving out the
  /// contacts in [inFlight], whose handoff is still queued.
  ///
  /// Empty while DM alerts are off, for a protected minor, and while the block
  /// list or the follow list is unknown. Mints nothing: [ticketFor] mints for
  /// the targets that are actually queued.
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
    final issued = <String, DmPushTicketRow>{};
    for (final row in await _dao.ticketsFor(
      ownerPubkey: owner,
      direction: DmPushTicketDirection.issued,
    )) {
      issued.putIfAbsent(row.peerPubkey, () => row);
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

  /// Whether a queued handoff of [ticket] to [peerPubkey] may still go out:
  /// tickets may be issued, the contact still qualifies, and [ticket] is the
  /// newest active one issued to them. A blocked, muted or unfollowed contact
  /// or a revoked or replaced ticket says no. `null` while the block list or
  /// the follow list is not known, when the handoff should wait.
  Future<bool?> handoffStillDue(
    String ownerPubkey,
    String peerPubkey,
    String ticket,
  ) async {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    final qualified = await qualifies(owner, peer);
    if (qualified != true) return qualified;
    if (!await _mayIssue(owner)) return false;
    if (await _dao.isRevoked(owner, hashOf(ticket))) return false;
    final newest = await _dao.newestTicket(
      ownerPubkey: owner,
      peerPubkey: peer,
      direction: DmPushTicketDirection.issued,
    );
    return newest == ticket;
  }

  /// Revokes the ticket of every contact [ownerPubkey] handed a ticket to,
  /// or whose revocation check is waiting, who is missing from this follow
  /// list and from the one swept before it, unless they still qualify
  /// another way: a message sent to them, or one still queued.
  ///
  /// Each call is one settled judgement, and an absence revokes only when two
  /// in a row agree. So [confirmedFollowing] must be a follow list a relay
  /// settled, with no follow or unfollow of the account's own in flight, and
  /// a different list from the one swept last: an absence from a truncated
  /// or optimistic list is no evidence, the same list judged twice is one
  /// judgement, and a revocation is published to every device and never
  /// undone. Runs one at a time per account, in turn with
  /// [recheckDeferredRevocations] and [revokeUnlessQualified]. A committed
  /// unfollow does not wait for this: it revokes at once through
  /// [revokeUnlessQualified].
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
        final deferred = row.revocationCheckSince != null;
        if (row.ticketHash == null && !deferred) continue;
        final peer = row.peerPubkey;
        if (kept.contains(peer) || keptBefore.contains(peer)) continue;
        await _settleRevocation(
          owner,
          peer,
          deferred: deferred,
          absenceProven: true,
        );
      }
    });
  }

  /// Runs [upkeep] after whatever revocation upkeep [owner] already has
  /// running or waiting, whether or not that failed.
  Future<void> _inTurn(String owner, Future<void> Function() upkeep) {
    final previous = _revocationUpkeep[owner] ?? Future<void>.value();
    final next = previous.catchError((Object _) {}).then((_) => upkeep());
    _revocationUpkeep[owner] = next;
    return next;
  }

  final _revocationUpkeep = <String, Future<void>>{};
  final _lastSweptFollowing = <String, Set<String>>{};

  // Peers whose absence from the follow list needs no second list to confirm
  // it: their follow was rolled back, or their unfollow was committed.
  final _absenceProven = <String, Set<String>>{};

  /// Forgets every account's sweep count and absence evidence, so a session
  /// never completes a count an earlier one started. Run when the signed-in
  /// account changes.
  void resetUnfollowSweeps() {
    _lastSweptFollowing.clear();
    _absenceProven.clear();
  }

  /// Fires when the block or mute lists may have changed.
  Stream<void> get hiddenChanges => _hiddenChanges;

  /// The current time in Unix seconds, on this store's clock.
  int nowSeconds() => _nowSeconds();

  /// Revokes every ticket [ownerPubkey] issued to [peerPubkey], returning how
  /// many.
  Future<int> revokePeer(String ownerPubkey, String peerPubkey) async {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    final rows = await _dao.issuedTo(ownerPubkey: owner, peerPubkey: peer);
    if (rows.isEmpty) return 0;
    await _dao.revoke(
      ownerPubkey: owner,
      tickets: {for (final row in rows) row.ticket: hashOf(row.ticket)},
      revokedAt: _nowSeconds(),
    );
    return rows.length;
  }

  /// Revokes [peerPubkey]'s tickets once they no longer qualify, after an
  /// unfollow or a removed conversation.
  ///
  /// A peer who fails whatever the follow list says, hidden or with
  /// [followed] `false` after a committed unfollow, is revoked at once. One
  /// who fails only by being absent from the settled follow list is not:
  /// one judgement of absence never revokes, since a revocation reaches every
  /// device and cannot be undone. That check is recorded, as is one that
  /// cannot be told yet, and [sweepUnfollowedHandoffs] revokes once two
  /// settled lists in a row agree.
  Future<void> revokeUnlessQualified(
    String ownerPubkey,
    String peerPubkey, {
    bool? followed,
  }) {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    // A committed unfollow stays proof while the block list is unknown.
    if (followed == false) (_absenceProven[owner] ??= {}).add(peer);
    return _inTurn(owner, () async {
      final row = await _dao.handoffFor(ownerPubkey: owner, peerPubkey: peer);
      await _settleRevocation(
        owner,
        peer,
        followed: followed,
        deferred: row?.revocationCheckSince != null,
      );
    });
  }

  /// Revokes [peerPubkey]'s tickets after a follow of them failed to publish
  /// and was rolled back, unless they still qualify: a ticket handed over on
  /// the strength of that follow must not stay with a stranger.
  ///
  /// The rollback is itself the second piece of evidence, so the first
  /// settled judgement that the peer is absent from the follow list revokes.
  /// Until the list is settled the check waits, as in
  /// [revokeUnlessQualified].
  Future<void> revokeAfterFollowRollback(
    String ownerPubkey,
    String peerPubkey,
  ) {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    (_absenceProven[owner] ??= {}).add(peer);
    return _inTurn(owner, () async {
      final row = await _dao.handoffFor(ownerPubkey: owner, peerPubkey: peer);
      await _settleRevocation(
        owner,
        peer,
        deferred: row?.revocationCheckSince != null,
      );
    });
  }

  /// Makes again every revocation check [ownerPubkey] has waiting: revokes
  /// the peers who fail whatever the follow list says, or whose absence from
  /// it is already proven, keeps those who qualify, and leaves the rest
  /// waiting, for [sweepUnfollowedHandoffs] or for a list not known yet. Run
  /// when the follow list settles or the block list changes.
  Future<void> recheckDeferredRevocations(String ownerPubkey) {
    final owner = ownerPubkey.toLowerCase();
    return _inTurn(owner, () async {
      for (final peer in await _dao.deferredRevocationChecks(owner)) {
        await _settleRevocation(owner, peer, deferred: true);
      }
    });
  }

  /// Judges whether [peer] keeps their tickets and acts on it. [deferred] is
  /// whether a check for them is already waiting. [absenceProven] says an
  /// absence from the settled follow list may revoke now: two lists in a row
  /// agreed. See [revokeUnlessQualified].
  Future<void> _settleRevocation(
    String owner,
    String peer, {
    required bool deferred,
    bool? followed,
    bool absenceProven = false,
  }) async {
    final standing = await _standing(
      owner,
      peer,
      followed: followed,
      forRevocation: true,
    );
    final proven = _absenceProven[owner];
    final revoke = switch (standing) {
      _Standing.qualified => false,
      _Standing.disqualified => true,
      _Standing.absentFromFollows =>
        absenceProven || (proven?.contains(peer) ?? false),
      _Standing.unknown => null,
    };
    final waits =
        revoke == null || (!revoke && standing == _Standing.absentFromFollows);
    if (waits) {
      if (!deferred) {
        await _dao.deferRevocationCheck(
          ownerPubkey: owner,
          peerPubkey: peer,
          since: _nowSeconds(),
        );
      }
      return;
    }
    proven?.remove(peer);
    if (revoke) await revokePeer(owner, peer);
    if (deferred) {
      await _dao.clearRevocationCheck(ownerPubkey: owner, peerPubkey: peer);
    }
  }

  /// Revokes the tickets of every peer [ownerPubkey] blocks or mutes. Does
  /// nothing while the block list is not known.
  Future<void> revokeHidden(String ownerPubkey) async {
    final owner = ownerPubkey.toLowerCase();
    final hidden = _hidden(owner);
    if (hidden == null || hidden.isEmpty) return;
    final rows = await _dao.ticketsFor(
      ownerPubkey: owner,
      direction: DmPushTicketDirection.issued,
    );
    final revoked = {
      for (final row in rows)
        if (hidden.contains(row.peerPubkey)) row.ticket: hashOf(row.ticket),
    };
    if (revoked.isEmpty) return;
    await _dao.revoke(
      ownerPubkey: owner,
      tickets: revoked,
      revokedAt: _nowSeconds(),
    );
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
    final rows = await _dao.ticketsFor(
      ownerPubkey: owner,
      direction: DmPushTicketDirection.issued,
    );
    await _dao.absorbRevocations(
      ownerPubkey: owner,
      revokedAt: revokedAt,
      revokedTickets: [
        for (final row in rows)
          if (revokedAt.containsKey(hashOf(row.ticket))) row.ticket,
      ],
    );
  }

  /// The state [ownerPubkey] registers, after revoking the tickets of hidden
  /// peers. `null` while the block list is not known.
  Future<DmTicketState?> state(String ownerPubkey) async {
    final owner = ownerPubkey.toLowerCase();
    await revokeHidden(owner);
    final hidden = _hidden(owner);
    if (hidden == null) return null;
    return _stateOf(
      hidden,
      await _dao.ticketsFor(
        ownerPubkey: owner,
        direction: DmPushTicketDirection.issued,
      ),
      await _dao.revokedHashes(owner),
    );
  }

  /// Emits the state [ownerPubkey] registers whenever it changes. Emits nothing
  /// while the block list is not known.
  Stream<DmTicketState> watchState(String ownerPubkey) {
    final owner = ownerPubkey.toLowerCase();
    return Rx.combineLatest3(
      _dao.watchTickets(
        ownerPubkey: owner,
        direction: DmPushTicketDirection.issued,
      ),
      _dao.watchRevokedHashes(owner),
      _hiddenChanges.startWith(null),
      (rows, revoked, _) {
        final hidden = _hidden(owner);
        return hidden == null ? null : _stateOf(hidden, rows, revoked);
      },
    ).whereNotNull().distinct(_sameState);
  }

  static DmTicketState _stateOf(
    Set<String> hidden,
    List<DmPushTicketRow> issued,
    Set<String> revoked,
  ) => (
    active: {
      for (final row in issued)
        if (!hidden.contains(row.peerPubkey)) hashOf(row.ticket),
    }..removeAll(revoked),
    revoked: revoked,
  );

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  static bool _sameState(DmTicketState a, DmTicketState b) =>
      _sameSet(a.active, b.active) && _sameSet(a.revoked, b.revoked);

  String _mint() {
    final buffer = StringBuffer();
    for (var i = 0; i < 32; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

/// Where a peer stands on holding a ticket. See [DmPushTickets.qualifies].
enum _Standing {
  /// May hold one.
  qualified,

  /// Cannot be told: the block list or the follow list is not known.
  unknown,

  /// May not, whatever the follow list says.
  disqualified,

  /// May not, only because the follow list read does not have them.
  absentFromFollows,
}
