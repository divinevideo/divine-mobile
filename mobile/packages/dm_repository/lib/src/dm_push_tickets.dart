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
/// when they no longer qualify ([revokeUnlessQualified]). Revoking deletes the
/// issued row and keeps its hash as a tombstone, which the account publishes as
/// `dmTicketRevokedHashes`. A tombstoned ticket is never issued, stored or
/// registered again, so a contact who qualifies again gets a newly minted
/// ticket. Revocation runs on those transitions only, never as a sweep over
/// every issued ticket: a ticket is minted before its send marks the
/// conversation as sent, so a sweep would revoke it mid-send.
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
  DmPushTickets({
    required DmPushTicketsDao dao,
    required ConversationsDao conversationsDao,
    required OutgoingDmsDao outgoingDmsDao,
    required Set<String>? Function(String owner) hiddenPeers,
    required Future<bool> Function(String owner) mayIssue,
    bool? Function(String owner, String peer)? follows,
    Stream<void>? hiddenChanges,
    Random? random,
    int Function()? nowSeconds,
  }) : _dao = dao,
       _conversationsDao = conversationsDao,
       _outgoingDmsDao = outgoingDmsDao,
       _hiddenPeers = hiddenPeers,
       _mayIssue = mayIssue,
       _follows = follows ?? ((_, _) => null),
       _hiddenChanges = hiddenChanges ?? const Stream<void>.empty(),
       _random = random ?? Random.secure(),
       _nowSeconds =
           nowSeconds ?? (() => DateTime.now().millisecondsSinceEpoch ~/ 1000);

  /// The rumor tag that carries a ticket.
  static const String tag = dmPushTicketTag;

  /// The `d` tag of a hidden kind-30078 rumor that hands a ticket over
  /// outside a message.
  static const handoffDTag = 'divine-dm-push-ticket';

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
    }
    if (peer == owner) return false;
    return _dao.store(
      ownerPubkey: owner,
      peerPubkey: peer,
      direction: direction,
      ticket: ticket,
      updatedAt: min(rumor.createdAt, _nowSeconds()),
      // An issued ticket pruned for being old must stay revocable: tombstone
      // it, or it would stay registered with no row left for a block to find.
      hashPruned: direction == DmPushTicketDirection.issued ? hashOf : null,
    );
  }

  /// Whether [peerPubkey] may hold a ticket of [ownerPubkey] now, or `null`
  /// while that cannot be told: the block list or the follow list is not known.
  ///
  /// See the class documentation for the rule.
  Future<bool?> qualifies(String ownerPubkey, String peerPubkey) async {
    final owner = ownerPubkey.toLowerCase();
    final peer = peerPubkey.toLowerCase();
    if (owner == peer) return false;
    final hidden = _hidden(owner);
    if (hidden == null) return null;
    if (hidden.contains(peer)) return false;
    final conversationId = DmRepository.computeConversationId([owner, peer]);
    final conversation = await _conversationsDao.getConversation(
      conversationId,
      ownerPubkey: owner,
    );
    if (conversation != null && conversation.currentUserHasSent) return true;
    // A send still in the queue counts, as it does for the inbox: the
    // conversation is marked sent only once a relay confirms it.
    final queued = await _outgoingDmsDao.getForConversation(
      conversationId: conversationId,
      ownerPubkey: owner,
    );
    if (queued.isNotEmpty) return true;
    return _follows(owner, peer);
  }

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

  /// Revokes [peer]'s tickets once they no longer qualify, after an unfollow
  /// or a removed conversation. Does nothing while that cannot be told.
  Future<void> revokeUnlessQualified(String owner, String peer) async {
    if (await qualifies(owner, peer) == false) await revokePeer(owner, peer);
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
