// ABOUTME: Data access for owner-scoped DM push tickets: the ones an account
// ABOUTME: issued to its contacts and the ones its contacts gave it.

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';

part 'dm_push_tickets_dao.g.dart';

/// The rumor tag that carries a DM push ticket.
const dmPushTicketTag = 'dm_push_ticket';

@DriftAccessor(tables: [DmPushTicketEntries])
class DmPushTicketsDao extends DatabaseAccessor<AppDatabase>
    with _$DmPushTicketsDaoMixin {
  DmPushTicketsDao(super.attachedDatabase);

  /// Most tickets kept per owner, peer and direction; older ones are dropped.
  static const maxTicketsPerPeer = 4;

  /// Records [ticket] for [peerPubkey], keeping the time it was first seen
  /// when it is already stored, then drops all but the
  /// [maxTicketsPerPeer] newest tickets for that peer and direction.
  Future<void> store({
    required String ownerPubkey,
    required String peerPubkey,
    required DmPushTicketDirection direction,
    required String ticket,
    required int updatedAt,
  }) => transaction(() async {
    await into(dmPushTicketEntries).insert(
      DmPushTicketEntriesCompanion.insert(
        ownerPubkey: ownerPubkey,
        peerPubkey: peerPubkey,
        direction: direction,
        ticket: ticket,
        updatedAt: updatedAt,
      ),
      mode: InsertMode.insertOrIgnore,
    );
    await customStatement(
      'DELETE FROM dm_push_tickets WHERE owner_pubkey = ?1 '
      'AND peer_pubkey = ?2 AND direction = ?3 AND ticket NOT IN '
      '(SELECT ticket FROM dm_push_tickets WHERE owner_pubkey = ?1 '
      'AND peer_pubkey = ?2 AND direction = ?3 '
      'ORDER BY updated_at DESC, ticket DESC LIMIT $maxTicketsPerPeer)',
      [ownerPubkey, peerPubkey, direction.name],
    );
  });

  /// The newest ticket stored for [peerPubkey] in [direction], or `null`.
  Future<String?> newestTicket({
    required String ownerPubkey,
    required String peerPubkey,
    required DmPushTicketDirection direction,
  }) async {
    final row =
        await (select(dmPushTicketEntries)
              ..where(
                (t) =>
                    t.ownerPubkey.equals(ownerPubkey) &
                    t.peerPubkey.equals(peerPubkey) &
                    t.direction.equalsValue(direction),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.updatedAt),
                (t) => OrderingTerm.desc(t.ticket),
              ])
              ..limit(1))
            .getSingleOrNull();
    return row?.ticket;
  }

  SimpleSelectStatement<$DmPushTicketEntriesTable, DmPushTicketRow> _owned(
    String ownerPubkey,
    DmPushTicketDirection direction,
  ) => select(dmPushTicketEntries)
    ..where(
      (t) =>
          t.ownerPubkey.equals(ownerPubkey) &
          t.direction.equalsValue(direction),
    );

  /// Every ticket [ownerPubkey] holds in [direction].
  Future<List<DmPushTicketRow>> ticketsFor({
    required String ownerPubkey,
    required DmPushTicketDirection direction,
  }) => _owned(ownerPubkey, direction).get();

  /// Emits every ticket [ownerPubkey] holds in [direction] whenever they
  /// change.
  Stream<List<DmPushTicketRow>> watchTickets({
    required String ownerPubkey,
    required DmPushTicketDirection direction,
  }) => _owned(ownerPubkey, direction).watch();

  /// Deletes every ticket of [ownerPubkey], returning how many.
  Future<int> clearAllForUser(String ownerPubkey) => (delete(
    dmPushTicketEntries,
  )..where((t) => t.ownerPubkey.equals(ownerPubkey))).go();

  /// Deletes the tickets of every owner outside [keepOwnerPubkeys], returning
  /// how many.
  Future<int> deleteForOwnersNotIn(Set<String> keepOwnerPubkeys) => (delete(
    dmPushTicketEntries,
  )..where((t) => t.ownerPubkey.isNotIn(keepOwnerPubkeys))).go();

  /// Rebuilds tickets from stored 1:1 messages that carry the ticket tag: a
  /// peer's message gives a `received` ticket from its sender, the owner's
  /// own message an `issued` one to the other participant.
  ///
  /// Each ticket keeps the `created_at` of the first message that carried it.
  /// Group conversations and malformed tickets are skipped.
  Future<void> backfillFromDirectMessages() async {
    await customStatement('''
INSERT OR IGNORE INTO dm_push_tickets
  (owner_pubkey, peer_pubkey, direction, ticket, updated_at)
SELECT owner, peer, direction, ticket, MIN(created_at) FROM (
  SELECT
    m.owner_pubkey AS owner,
    CASE WHEN m.sender_pubkey = m.owner_pubkey THEN (
      SELECT p.value FROM json_each(c.participant_pubkeys) AS p
      WHERE p.value <> m.owner_pubkey LIMIT 1
    ) ELSE m.sender_pubkey END AS peer,
    CASE WHEN m.sender_pubkey = m.owner_pubkey
      THEN 'issued' ELSE 'received' END AS direction,
    json_extract(t.value, '\$[1]') AS ticket,
    m.created_at AS created_at
  FROM direct_messages AS m
  JOIN conversations AS c
    ON c.id = m.conversation_id AND c.owner_pubkey = m.owner_pubkey
  JOIN json_each(
    CASE WHEN json_valid(m.tags_json) THEN m.tags_json ELSE '[]' END
  ) AS t
  WHERE m.owner_pubkey <> ''
    AND m.message_kind IN (14, 15)
    AND c.is_group = 0
    AND json_valid(c.participant_pubkeys)
    AND json_array_length(c.participant_pubkeys) = 2
    AND json_type(t.value) = 'array'
    AND json_extract(t.value, '\$[0]') = '$dmPushTicketTag'
)
WHERE peer IS NOT NULL
  AND peer <> owner
  AND typeof(ticket) = 'text'
  AND length(ticket) = 64
  AND ticket NOT GLOB '*[^0-9a-f]*'
GROUP BY owner, peer, direction, ticket
''');
    await customStatement('''
DELETE FROM dm_push_tickets WHERE rowid IN (
  SELECT rowid FROM (
    SELECT rowid, ROW_NUMBER() OVER (
      PARTITION BY owner_pubkey, peer_pubkey, direction
      ORDER BY updated_at DESC, ticket DESC
    ) AS position FROM dm_push_tickets
  ) WHERE position > $maxTicketsPerPeer
)
''');
  }
}
