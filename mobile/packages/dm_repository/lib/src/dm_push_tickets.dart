// ABOUTME: Issues, stores and registers the private DM push tickets an account
// ABOUTME: exchanges with its contacts inside encrypted 1:1 rumors.

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:db_client/db_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:rxdart/rxdart.dart';

/// Private DM push tickets.
///
/// Each account gives a random 32-byte ticket to each contact allowed to wake
/// its phone. The ticket rides inside the encrypted rumor of every 1:1 DM the
/// account sends that contact, as `["dm_push_ticket", <64 hex>]`. The
/// recipient stores it as `received`; the sender's other devices read it back
/// from the self-copy and store it as `issued`. The account registers the
/// [hashOf] of every issued ticket with the push service, minus the peers it
/// blocks or mutes, and the service only delivers an alert whose request
/// presents a registered ticket.
///
/// Ticket values are secrets: never pass one to a log, analytics or a crash
/// report, and never put one in an exception message.
class DmPushTickets {
  /// Creates the ticket store over [dao].
  ///
  /// [hiddenPeers] returns the peers an account blocks or mutes, or `null`
  /// while that is not known yet; [hiddenChanges] fires when it may have
  /// changed.
  DmPushTickets({
    required DmPushTicketsDao dao,
    required Set<String>? Function(String owner) hiddenPeers,
    Stream<void>? hiddenChanges,
    Random? random,
    int Function()? nowSeconds,
  }) : _dao = dao,
       _hiddenPeers = hiddenPeers,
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
  final Set<String>? Function(String owner) _hiddenPeers;
  final Stream<void> _hiddenChanges;
  final Random _random;
  final int Function() _nowSeconds;
  final _minting = <String, Future<String>>{};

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

  /// The ticket [owner] gives [peer]: the newest one stored, or a new one
  /// minted with a secure random source. `null` for the owner itself.
  Future<String?> ticketFor(String owner, String peer) async {
    if (owner == peer) return null;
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
      final ticket = _mint();
      await _dao.store(
        ownerPubkey: owner,
        peerPubkey: peer,
        direction: DmPushTicketDirection.issued,
        ticket: ticket,
        updatedAt: _nowSeconds(),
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
    ownerPubkey: owner,
    peerPubkey: peer,
    direction: DmPushTicketDirection.received,
  );

  /// Stores the ticket a decrypted 1:1 [rumor] carries.
  ///
  /// An [outgoing] rumor is the owner's own self-copy, so its ticket is the
  /// one the owner `issued` to its single recipient. Any other is `received`
  /// from its author, which the gift-wrap seal authenticates. A rumor whose
  /// author does not match its direction, a group rumor and a malformed ticket
  /// are ignored.
  Future<void> ingestRumor(
    String owner,
    Event rumor, {
    required bool outgoing,
  }) async {
    if (!_ticketKinds.contains(rumor.kind)) return;
    final ticket = ticketIn(rumor);
    if (ticket == null) return;
    final author = rumor.pubkey;
    final recipients = {
      for (final t in rumor.tags)
        if (t.length >= 2 && t[0] == 'p') t[1],
    }..remove(author);
    final String peer;
    final DmPushTicketDirection direction;
    if (outgoing) {
      if (author != owner || recipients.length != 1) return;
      peer = recipients.single;
      direction = DmPushTicketDirection.issued;
    } else {
      if (author == owner ||
          recipients.length != 1 ||
          recipients.single != owner) {
        return;
      }
      peer = author;
      direction = DmPushTicketDirection.received;
    }
    if (peer == owner) return;
    await _dao.store(
      ownerPubkey: owner,
      peerPubkey: peer,
      direction: direction,
      ticket: ticket,
      updatedAt: min(rumor.createdAt, _nowSeconds()),
    );
  }

  /// Emits the hash of every ticket [owner] issued, minus the peers it blocks
  /// or mutes, whenever that set changes. Emits nothing while the block list
  /// is not known.
  Stream<Set<String>> watchRegisteredHashes(String owner) => Rx.combineLatest2(
    _dao.watchTickets(
      ownerPubkey: owner,
      direction: DmPushTicketDirection.issued,
    ),
    _hiddenChanges.startWith(null),
    (rows, _) {
      final hidden = _hiddenPeers(owner);
      if (hidden == null) return null;
      return {
        for (final row in rows)
          if (!hidden.contains(row.peerPubkey)) hashOf(row.ticket),
      };
    },
  ).whereNotNull().distinct(_sameSet);

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  /// The hashes of tickets [owner] issued to peers it blocks or mutes, which a
  /// republish must remove even when another device registered them. `null`
  /// while the block list is not known.
  Future<Set<String>?> hiddenHashes(String owner) async {
    final hidden = _hiddenPeers(owner);
    if (hidden == null) return null;
    final rows = await _dao.ticketsFor(
      ownerPubkey: owner,
      direction: DmPushTicketDirection.issued,
    );
    return {
      for (final row in rows)
        if (hidden.contains(row.peerPubkey)) hashOf(row.ticket),
    };
  }

  String _mint() {
    final buffer = StringBuffer();
    for (var i = 0; i < 32; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
