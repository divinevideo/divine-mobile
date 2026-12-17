// ABOUTME: Tests for ConversationState's pure projection getters —
// ABOUTME: displayedMessages batch collapsing/suppression, reply linkage,
// ABOUTME: and the sibling helpers that drive group-bubble status + actions.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/conversation/conversation_bloc.dart';
import 'package:openvine/services/video_dm_outbox.dart';

const _owner =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _recipientB =
    '2222222222222222222222222222222222222222222222222222222222222222';
const _recipientC =
    '3333333333333333333333333333333333333333333333333333333333333333';

/// Group-shaped conversation id: deliberately NOT the 1:1 pair id of any
/// (owner, recipient) pair below, so default fixtures are group rows.
const _groupConversationId =
    'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';

/// The 1:1 pair id for (owner, recipient) — rows carrying this id are
/// classified as plain 1:1 sends, never batch members.
String _pairConversationId(String recipient) =>
    DmRepository.computeConversationId([_owner, recipient]);

/// Builds an [OutgoingDm] queue row for the [ConversationState] projection
/// tests. Mirrors the sibling builder in `conversation_bloc_test.dart` but
/// additionally exposes [replyToId], which the reply-linkage case needs.
OutgoingDm _outgoingDm({
  required String id,
  String? rumorId,
  String content = 'test',
  int createdAtSec = 1700000000,
  String? replyToId,
  String ownerPubkey = _owner,
  String recipientPubkey = _recipientB,
  String conversationId = _groupConversationId,
  OutgoingWrapStatus recipientWrap = OutgoingWrapStatus.pending,
  OutgoingWrapStatus selfWrap = OutgoingWrapStatus.pending,
  String? sendBatchId,
  String? rumorEventJson,
}) {
  return OutgoingDm(
    id: id,
    conversationId: conversationId,
    recipientPubkey: recipientPubkey,
    content: content,
    createdAt: createdAtSec,
    rumorEventJson:
        rumorEventJson ?? (rumorId == null ? '{}' : '{"id":"$rumorId"}'),
    replyToId: replyToId,
    recipientWrapStatus: recipientWrap,
    selfWrapStatus: selfWrap,
    queuedAt: DateTime.fromMillisecondsSinceEpoch(createdAtSec * 1000),
    ownerPubkey: ownerPubkey,
    sendBatchId: sendBatchId,
  );
}

/// A persisted [DmMessage] — the shape `watchMessages` delivers after the
/// repository's success transaction inserted the batch winner.
DmMessage _message({
  required String id,
  String senderPubkey = _owner,
  String content = 'test',
  int createdAtSec = 1700000000,
  String conversationId = _groupConversationId,
  String? sendBatchId,
  String? subject,
}) {
  return DmMessage(
    id: id,
    conversationId: conversationId,
    senderPubkey: senderPubkey,
    content: content,
    createdAt: createdAtSec,
    giftWrapId: 'wrap-$id',
    sendBatchId: sendBatchId,
    subject: subject,
  );
}

/// An outgoing video DM entry, as the outbox publishes it.
OutgoingVideoDm _videoSend({
  required String id,
  required DateTime requestedAt,
  OutgoingVideoDmPhase phase = OutgoingVideoDmPhase.uploading,
  String? rumorEventId,
  DateTime? stalledAt,
  int? createdAt,
}) {
  return OutgoingVideoDm(
    id: id,
    conversationId: _groupConversationId,
    recipientPubkeys: const [_recipientB],
    localPath: '/documents/$id.mp4',
    requestedAt: requestedAt,
    stalledAt: stalledAt,
    phase: phase,
    rumorEventId: rumorEventId,
    createdAt: createdAt,
  );
}

void main() {
  group(ConversationState, () {
    group('displayedVideoSends', () {
      const rowId =
          '9999999999999999999999999999999999999999999999999999999999999999';
      final sent = _videoSend(
        id: 'video-sent',
        requestedAt: DateTime.utc(2026, 11, 13, 10),
        phase: OutgoingVideoDmPhase.sent,
        rumorEventId: rowId,
      );

      test('hides a sent entry once its row is persisted, keeps it before', () {
        final before = ConversationState(pendingVideoSends: [sent]);
        final after = ConversationState(
          messages: [_message(id: rowId)],
          pendingVideoSends: [sent],
        );

        expect(before.displayedVideoSends, equals([sent]));
        expect(after.displayedVideoSends, isEmpty);
      });

      test('hides an entry still publishing once its row is persisted', () {
        final publishing = _videoSend(
          id: 'video-publishing',
          requestedAt: DateTime.utc(2026, 11, 13, 10),
          phase: OutgoingVideoDmPhase.publishing,
          rumorEventId: rowId,
        );
        final before = ConversationState(pendingVideoSends: [publishing]);
        final after = ConversationState(
          messages: [_message(id: rowId)],
          pendingVideoSends: [publishing],
        );

        expect(before.displayedVideoSends, equals([publishing]));
        expect(after.displayedVideoSends, isEmpty);
      });

      test('keeps an unsent entry whose id happens to match no row', () {
        final uploading = _videoSend(
          id: 'video-uploading',
          requestedAt: DateTime.utc(2026, 11, 13, 10),
        );
        final state = ConversationState(
          messages: [_message(id: rowId)],
          pendingVideoSends: [uploading],
        );

        expect(state.displayedVideoSends, equals([uploading]));
      });

      test('orders newest request first', () {
        final older = _videoSend(
          id: 'video-older',
          requestedAt: DateTime.utc(2026, 11, 13, 9),
        );
        final newer = _videoSend(
          id: 'video-newer',
          requestedAt: DateTime.utc(2026, 11, 13, 11),
          phase: OutgoingVideoDmPhase.failed,
        );
        final middle = _videoSend(
          id: 'video-middle',
          requestedAt: DateTime.utc(2026, 11, 13, 10),
        );
        final state = ConversationState(
          pendingVideoSends: [older, newer, middle],
        );

        expect(
          state.displayedVideoSends,
          equals([newer, middle, older]),
        );
      });

      group('a clip batch requested at one instant', () {
        final batchAt = DateTime.utc(2026, 11, 13, 10);
        final first = _videoSend(id: 'clip-first', requestedAt: batchAt);
        final second = _videoSend(id: 'clip-second', requestedAt: batchAt);
        final third = _videoSend(id: 'clip-third', requestedAt: batchAt);

        test('puts the first clip highest and the last at the bottom', () {
          final state = ConversationState(
            pendingVideoSends: [first, second, third],
          );

          // Index 0 is the bottom of the reversed thread.
          expect(
            state.displayedVideoSends,
            equals([third, second, first]),
          );
        });

        test('keeps the other clips in place when the first one lands', () {
          final landed = _videoSend(
            id: 'clip-first',
            requestedAt: batchAt,
            phase: OutgoingVideoDmPhase.sent,
            rumorEventId: rowId,
          );
          final beforeRow = ConversationState(
            pendingVideoSends: [landed, second, third],
          );
          final afterRow = ConversationState(
            messages: [_message(id: rowId)],
            pendingVideoSends: [landed, second, third],
          );

          expect(
            beforeRow.displayedVideoSends,
            equals([third, second, landed]),
          );
          expect(afterRow.displayedVideoSends, equals([third, second]));
        });
      });
    });

    group('displayedVideoSlots', () {
      final stoppedAt = DateTime.utc(2026, 11, 13, 10);
      final stoppedSec = stoppedAt.millisecondsSinceEpoch ~/ 1000;
      final messages = [
        _message(id: 'newest', createdAtSec: stoppedSec + 120),
        _message(id: 'newer', createdAtSec: stoppedSec + 60),
        _message(id: 'older', createdAtSec: stoppedSec - 60),
      ];

      test('is empty with nothing pending', () {
        expect(
          ConversationState(messages: messages).displayedVideoSlots,
          isEmpty,
        );
      });

      test('puts a send on its way below every message', () {
        final uploading = _videoSend(
          id: 'video-uploading',
          requestedAt: stoppedAt,
        );
        final state = ConversationState(
          messages: messages,
          pendingVideoSends: [uploading],
        );

        expect(
          state.displayedVideoSlots,
          equals([PendingVideoSlot(uploading, newerMessageCount: 0)]),
        );
      });

      test('keeps one that waits on the sender above what came after it '
          'stopped', () {
        final failed = _videoSend(
          id: 'video-failed',
          requestedAt: stoppedAt,
          phase: OutgoingVideoDmPhase.failed,
          stalledAt: stoppedAt,
        );
        final state = ConversationState(
          messages: messages,
          pendingVideoSends: [failed],
        );

        expect(
          state.displayedVideoSlots,
          equals([PendingVideoSlot(failed, newerMessageCount: 2)]),
        );
      });

      test('keeps a send dated from the field above what was sent after '
          'it', () {
        // Text typed with the video goes out a second after it.
        final dated = _videoSend(
          id: 'video-dated',
          requestedAt: stoppedAt,
          createdAt: stoppedSec + 59,
        );
        final state = ConversationState(
          messages: messages,
          pendingVideoSends: [dated],
        );

        expect(
          state.displayedVideoSlots,
          equals([PendingVideoSlot(dated, newerMessageCount: 2)]),
        );
      });

      test('puts a send on its way below one that waits', () {
        final uploading = _videoSend(
          id: 'video-uploading',
          requestedAt: stoppedAt.subtract(const Duration(minutes: 1)),
        );
        final failed = _videoSend(
          id: 'video-failed',
          requestedAt: stoppedAt,
          phase: OutgoingVideoDmPhase.failed,
          stalledAt: stoppedAt,
        );
        final state = ConversationState(
          pendingVideoSends: [uploading, failed],
        );

        expect(
          state.displayedVideoSlots.map((slot) => slot.entry),
          equals([uploading, failed]),
        );
      });
    });

    // NIP-17: the newest subject names the room. A rename still in the queue
    // names it too, so the thread is retitled the moment the user saves.
    group('newestSubject', () {
      test('is the newest non-blank name, trimmed', () {
        final state = ConversationState(
          messages: [
            _message(id: 'blank', createdAtSec: 1700000300, subject: '  '),
            _message(id: 'plain', createdAtSec: 1700000200),
            _message(
              id: 'named',
              createdAtSec: 1700000100,
              subject: ' Pier crew ',
            ),
            _message(id: 'older', subject: 'Old name'),
          ],
        );

        expect(state.newestSubject, equals('Pier crew'));
      });

      test('is null when no message names the group', () {
        final state = ConversationState(messages: [_message(id: 'plain')]);

        expect(state.newestSubject, isNull);
      });

      test('reads a rename still waiting in the outgoing queue', () {
        final queued = _outgoingDm(
          id: 'rename',
          content: '',
          createdAtSec: 1700000100,
          rumorEventJson: jsonEncode({
            'id': 'rename',
            'tags': [
              ['p', _recipientB],
              ['subject', 'Night swim'],
            ],
          }),
        );
        final state = ConversationState(
          messages: [
            _message(id: 'named', subject: 'Pier crew'),
          ],
          pendingOutgoing: [queued],
        );

        expect(
          state.displayedMessages
              .firstWhere((message) => message.id == 'rename')
              .subject,
          equals('Night swim'),
        );
        expect(state.newestSubject, equals('Night swim'));
      });

      test('ignores a queued row whose rumor is not readable', () {
        final queued = _outgoingDm(
          id: 'broken',
          createdAtSec: 1700000100,
          rumorEventJson: 'not json',
        );
        final state = ConversationState(
          messages: [
            _message(id: 'named', subject: 'Pier crew'),
          ],
          pendingOutgoing: [queued],
        );

        expect(state.newestSubject, equals('Pier crew'));
      });
    });

    group('displayedMessages', () {
      const parentId =
          '7777777777777777777777777777777777777777777777777777777777777777';

      test('keeps rows that share a second in the stored order while one is '
          'still sending', () {
        const sticker =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        const text =
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
        // Stored rows come newest first, a shared second broken by id
        // descending, as DirectMessagesDao orders them.
        final stored = [
          _message(id: text, conversationId: _pairConversationId(_recipientB)),
          _message(
            id: sticker,
            conversationId: _pairConversationId(_recipientB),
          ),
        ];
        final sending = ConversationState(
          messages: [stored.last],
          pendingOutgoing: [
            _outgoingDm(
              id: text,
              rumorId: text,
              conversationId: _pairConversationId(_recipientB),
            ),
          ],
        );
        final sent = ConversationState(messages: stored);

        expect(
          sending.displayedMessages.map((m) => m.id),
          equals(sent.displayedMessages.map((m) => m.id)),
        );
      });

      test(
        'optimistic outgoing bubble carries its replyToId so an in-flight '
        'reply can resolve its parent',
        () {
          final replyRow = _outgoingDm(
            id: 'rumor-reply',
            content: 'replying in-flight',
            replyToId: parentId,
          );
          final state = ConversationState(pendingOutgoing: [replyRow]);

          final bubble = state.displayedMessages.firstWhere(
            (m) => m.id == 'rumor-reply',
          );
          expect(bubble.replyToId, equals(parentId));
        },
      );

      test(
        'optimistic outgoing bubble has a null replyToId when the queued '
        'row is not a reply',
        () {
          final plainRow = _outgoingDm(id: 'rumor-plain', content: 'hi');
          final state = ConversationState(pendingOutgoing: [plainRow]);

          final bubble = state.displayedMessages.firstWhere(
            (m) => m.id == 'rumor-plain',
          );
          expect(bubble.replyToId, isNull);
        },
      );

      test('optimistic outgoing bubble carries the rumor tags, so a sticker '
          'shows as one from the moment it is sent', () {
        const emojiTag = ['emoji', 'cat', 'https://example.com/cat.webp'];
        final row = _outgoingDm(
          id: 'rumor-sticker',
          content: ':cat:',
          rumorEventJson: jsonEncode({
            'id': 'rumor-sticker',
            'tags': [emojiTag],
          }),
        );
        final state = ConversationState(pendingOutgoing: [row]);

        expect(
          state.displayedMessages.single.tags,
          equals([emojiTag]),
        );
      });

      test('optimistic outgoing bubble has no tags when the rumor cannot be '
          'read', () {
        final row = _outgoingDm(
          id: 'rumor-broken',
          rumorEventJson: 'not json',
        );
        final state = ConversationState(pendingOutgoing: [row]);

        expect(state.displayedMessages.single.tags, isEmpty);
      });

      test('a shared-rumor group batch exposes the wire id while retaining '
          'queue handles for recovery', () {
        const wireId = 'shared-wire-rumor';
        final pending = _outgoingDm(
          id: '$wireId:$_recipientB',
          rumorId: wireId,
          sendBatchId: 'batch-shared',
        );
        final failed = _outgoingDm(
          id: '$wireId:$_recipientC',
          rumorId: wireId,
          recipientPubkey: _recipientC,
          recipientWrap: OutgoingWrapStatus.failed,
          sendBatchId: 'batch-shared',
        );
        final state = ConversationState(pendingOutgoing: [pending, failed]);

        expect(state.displayedMessages.single.id, equals(wireId));
        expect(state.statusFor(wireId), equals(DmDeliveryStatus.failed));
        expect(
          state.failedSiblingRumorIdsFor(wireId),
          equals(['$wireId:$_recipientC']),
          reason: 'recovery still receives the durable queue handle',
        );
      });

      test('a retained terminal block renders as blocked, not delivered', () {
        final blocked = _outgoingDm(
          id: 'blocked-rumor',
          rumorId: 'blocked-rumor',
          recipientWrap: OutgoingWrapStatus.blocked,
        );
        final state = ConversationState(pendingOutgoing: [blocked]);

        expect(state.displayedMessages.single.id, 'blocked-rumor');
        expect(
          state.statusFor('blocked-rumor'),
          DmDeliveryStatus.blocked,
        );
        expect(state.failedSiblingRumorIdsFor('blocked-rumor'), isEmpty);
      });

      test('a stopped row whose message has left the thread builds no '
          'bubble', () {
        // The row is only a record for a stored bubble. Once that bubble is
        // gone (a confirmed delete for everyone), projecting the row would
        // put the deleted message back on screen. The send in progress next
        // to it keeps the list on the path that projects queue rows.
        final stopped = _outgoingDm(
          id: 'queue-handle-c',
          rumorId: 'rumor-gone',
          recipientPubkey: _recipientC,
          recipientWrap: OutgoingWrapStatus.cancelled,
          selfWrap: OutgoingWrapStatus.cancelled,
        );
        final sending = _outgoingDm(
          id: 'queue-handle-d',
          rumorId: 'rumor-sending',
          content: 'another message',
          createdAtSec: 1700000100,
        );
        final state = ConversationState(pendingOutgoing: [stopped, sending]);

        expect(
          state.displayedMessages.map((m) => m.id),
          equals(['rumor-sending']),
        );
      });

      test('a queue holding only stopped rows hands back the stored list '
          'itself', () {
        // The record outlives its send for as long as the bubble is shown,
        // and the thread list rebuilds whenever a different list comes back.
        final state = ConversationState(
          messages: [_message(id: 'rumor-b')],
          pendingOutgoing: [
            _outgoingDm(
              id: 'rumor-c',
              recipientPubkey: _recipientC,
              recipientWrap: OutgoingWrapStatus.cancelled,
              selfWrap: OutgoingWrapStatus.cancelled,
            ),
          ],
        );

        expect(state.displayedMessages, same(state.messages));
      });

      test(
        'partial group delivery renders exactly ONE bubble with the '
        'combined status — the persisted winner suppresses the surviving '
        'batch and aggregates its failure',
        () {
          // 2-recipient group send: recipient B confirmed (its queue row was
          // deleted in the persist transaction; the message is persisted
          // under B's rumor id), recipient C hard-failed (row survives).
          final failedSibling = _outgoingDm(
            id: 'rumor-c',
            content: 'group hello',
            recipientPubkey: _recipientC,
            recipientWrap: OutgoingWrapStatus.failed,
            selfWrap: OutgoingWrapStatus.failed,
          );
          final persistedWinner = _message(
            id: 'rumor-b',
            content: 'group hello',
          );
          final state = ConversationState(
            messages: [persistedWinner],
            pendingOutgoing: [failedSibling],
          );

          expect(
            state.displayedMessages,
            hasLength(1),
            reason:
                'the surviving sibling must be folded into the persisted '
                'bubble, not rendered as a duplicate',
          );
          expect(state.displayedMessages.single.id, equals('rumor-b'));
          expect(
            state.statusFor('rumor-b'),
            equals(DmDeliveryStatus.failed),
            reason:
                'the persisted bubble surfaces the remaining sibling '
                'failure as the red tap-to-resend affordance',
          );
        },
      );

      test(
        'a 3-recipient batch with one confirmed and two surviving siblings '
        'still renders one bubble',
        () {
          final pendingSibling = _outgoingDm(
            id: 'rumor-c',
            content: 'trio',
            recipientPubkey: _recipientC,
          );
          final failedSibling = _outgoingDm(
            id: 'rumor-d',
            content: 'trio',
            recipientPubkey: '4444444444444444444444444444444444444444444444444444444444444444',
            recipientWrap: OutgoingWrapStatus.failed,
          );
          final persistedWinner = _message(id: 'rumor-b', content: 'trio');
          final state = ConversationState(
            messages: [persistedWinner],
            pendingOutgoing: [pendingSibling, failedSibling],
          );

          expect(state.displayedMessages, hasLength(1));
          expect(state.displayedMessages.single.id, equals('rumor-b'));
          expect(state.statusFor('rumor-b'), equals(DmDeliveryStatus.failed));
        },
      );

      test(
        'a legacy in-flight batch renders one bubble keyed to the lowest '
        'queue handle',
        () {
          final rowB = _outgoingDm(id: 'rumor-b', content: 'live batch');
          final rowC = _outgoingDm(
            id: 'rumor-a-sorts-first',
            content: 'live batch',
            recipientPubkey: _recipientC,
          );
          final state = ConversationState(pendingOutgoing: [rowB, rowC]);

          expect(state.displayedMessages, hasLength(1));
          expect(
            state.displayedMessages.single.id,
            equals('rumor-a-sorts-first'),
          );
        },
      );

      test(
        'an INCOMING message coincidentally sharing (createdAt, content) '
        'never suppresses the in-flight batch',
        () {
          final batchRow = _outgoingDm(id: 'rumor-mine', content: '👍');
          final incoming = _message(
            id: 'rumor-theirs',
            senderPubkey: _recipientC,
            content: '👍',
          );
          final state = ConversationState(
            messages: [incoming],
            pendingOutgoing: [batchRow],
          );

          expect(
            state.displayedMessages,
            hasLength(2),
            reason:
                'suppression is scoped to OWN persisted messages — a peer '
                'sending the same text in the same second must not hide '
                'our in-flight bubble (and its failure affordance)',
          );
        },
      );

      test(
        'two identical 1:1 sends in the same second stay independent '
        'bubbles — pair rows never group',
        () {
          final first = _outgoingDm(
            id: 'rumor-1',
            content: 'same text',
            conversationId: _pairConversationId(_recipientB),
          );
          final second = _outgoingDm(
            id: 'rumor-2',
            content: 'same text',
            conversationId: _pairConversationId(_recipientB),
          );
          final state = ConversationState(pendingOutgoing: [first, second]);

          expect(state.displayedMessages, hasLength(2));
        },
      );

      test(
        '1:1 tick window: the persisted row wins on rumor-id collision',
        () {
          final row = _outgoingDm(
            id: 'rumor-1',
            content: 'hello',
            conversationId: _pairConversationId(_recipientB),
          );
          final persisted = _message(
            id: 'rumor-1',
            content: 'hello',
            conversationId: _pairConversationId(_recipientB),
          );
          final state = ConversationState(
            messages: [persisted],
            pendingOutgoing: [row],
          );

          expect(state.displayedMessages, hasLength(1));
        },
      );
    });

    group('statusFor group aggregation', () {
      test('any hard-failed sibling wins: failed', () {
        final state = ConversationState(
          messages: [_message(id: 'rumor-b')],
          pendingOutgoing: [
            _outgoingDm(id: 'rumor-c', recipientPubkey: _recipientC),
            _outgoingDm(
              id: 'rumor-d',
              recipientPubkey: '4444444444444444444444444444444444444444444444444444444444444444',
              recipientWrap: OutgoingWrapStatus.failed,
            ),
          ],
        );
        expect(state.statusFor('rumor-b'), equals(DmDeliveryStatus.failed));
      });

      test('no failure but a still-pending sibling: pending', () {
        final state = ConversationState(
          messages: [_message(id: 'rumor-b')],
          pendingOutgoing: [
            _outgoingDm(id: 'rumor-c', recipientPubkey: _recipientC),
          ],
        );
        expect(state.statusFor('rumor-b'), equals(DmDeliveryStatus.pending));
      });

      test('a sibling the sender stopped: notSentToEveryone', () {
        final state = ConversationState(
          messages: [_message(id: 'rumor-b')],
          pendingOutgoing: [
            _outgoingDm(
              id: 'rumor-c',
              recipientPubkey: _recipientC,
              recipientWrap: OutgoingWrapStatus.cancelled,
              selfWrap: OutgoingWrapStatus.cancelled,
            ),
          ],
        );
        expect(
          state.statusFor('rumor-b'),
          equals(DmDeliveryStatus.notSentToEveryone),
        );
      });

      test('a hard-failed sibling outranks a stopped one: failed', () {
        // Failed is the one status with something to do about it (Resend),
        // so it has to stay reachable while any sibling is still failing.
        final state = ConversationState(
          messages: [_message(id: 'rumor-b')],
          pendingOutgoing: [
            _outgoingDm(
              id: 'rumor-c',
              recipientPubkey: _recipientC,
              recipientWrap: OutgoingWrapStatus.cancelled,
              selfWrap: OutgoingWrapStatus.cancelled,
            ),
            _outgoingDm(
              id: 'rumor-d',
              recipientPubkey: '4444444444444444444444444444444444444444444444444444444444444444',
              recipientWrap: OutgoingWrapStatus.failed,
            ),
          ],
        );
        expect(state.statusFor('rumor-b'), equals(DmDeliveryStatus.failed));
      });

      test('a blocked sibling outranks a stopped one: blocked', () {
        final state = ConversationState(
          messages: [_message(id: 'rumor-b')],
          pendingOutgoing: [
            _outgoingDm(
              id: 'rumor-c',
              recipientPubkey: _recipientC,
              recipientWrap: OutgoingWrapStatus.cancelled,
              selfWrap: OutgoingWrapStatus.cancelled,
            ),
            _outgoingDm(
              id: 'rumor-d',
              recipientPubkey: '4444444444444444444444444444444444444444444444444444444444444444',
              recipientWrap: OutgoingWrapStatus.blocked,
              selfWrap: OutgoingWrapStatus.blocked,
            ),
          ],
        );
        expect(state.statusFor('rumor-b'), equals(DmDeliveryStatus.blocked));
      });

      test('a stopped sibling outranks a still-pending one', () {
        // Whatever happens to the pending member, one member is already
        // known not to get it.
        final state = ConversationState(
          messages: [_message(id: 'rumor-b')],
          pendingOutgoing: [
            _outgoingDm(
              id: 'rumor-c',
              recipientPubkey: _recipientC,
              recipientWrap: OutgoingWrapStatus.cancelled,
              selfWrap: OutgoingWrapStatus.cancelled,
            ),
            _outgoingDm(
              id: 'rumor-d',
              recipientPubkey: '4444444444444444444444444444444444444444444444444444444444444444',
            ),
          ],
        );
        expect(
          state.statusFor('rumor-b'),
          equals(DmDeliveryStatus.notSentToEveryone),
        );
      });

      test(
        'all recipients delivered but a self-wrap missing: '
        'deliveredSelfFailed',
        () {
          final state = ConversationState(
            messages: [_message(id: 'rumor-b')],
            pendingOutgoing: [
              _outgoingDm(
                id: 'rumor-c',
                recipientPubkey: _recipientC,
                recipientWrap: OutgoingWrapStatus.sent,
                selfWrap: OutgoingWrapStatus.failed,
              ),
            ],
          );
          expect(
            state.statusFor('rumor-b'),
            equals(DmDeliveryStatus.deliveredSelfFailed),
          );
        },
      );

      test(
        'an incoming persisted id sharing the batch identity resolves to '
        'delivered — the owner guard keeps foreign bubbles out of our '
        'batch',
        () {
          final state = ConversationState(
            messages: [_message(id: 'rumor-theirs', senderPubkey: _recipientC)],
            pendingOutgoing: [
              _outgoingDm(
                id: 'rumor-mine',
                recipientWrap: OutgoingWrapStatus.failed,
              ),
            ],
          );
          expect(
            state.statusFor('rumor-theirs'),
            equals(DmDeliveryStatus.delivered),
          );
        },
      );
    });

    group('a recipient hidden from DMs (#8353)', () {
      final directConversationId = DmRepository.computeConversationId(
        [_owner, _recipientB]..sort(),
      );
      OutgoingDm withheld({
        OutgoingWrapStatus selfWrap = OutgoingWrapStatus.failed,
      }) => _outgoingDm(
        id: 'rumor-w',
        conversationId: directConversationId,
        recipientWrap: OutgoingWrapStatus.withheld,
        selfWrap: selfWrap,
      );

      test('a withheld message still only in the queue reads notSent', () {
        final state = ConversationState(pendingOutgoing: [withheld()]);

        expect(state.displayedMessages.map((m) => m.id), ['rumor-w']);
        expect(state.statusFor('rumor-w'), DmDeliveryStatus.notSent);
      });

      test('a withheld message whose own copy landed still reads notSent', () {
        final state = ConversationState(
          messages: [_message(id: 'rumor-w')],
          pendingOutgoing: [withheld(selfWrap: OutgoingWrapStatus.sent)],
        );

        expect(state.displayedMessages.map((m) => m.id), ['rumor-w']);
        expect(state.statusFor('rumor-w'), DmDeliveryStatus.notSent);
      });

      test('a withheld row has nothing left to cancel', () {
        final state = ConversationState(pendingOutgoing: [withheld()]);

        expect(state.undeliveredSiblingRumorIdsFor('rumor-w'), isEmpty);
      });

      test(
        'a settled withheld row never projects a bubble after its message '
        'leaves the thread',
        () {
          final state = ConversationState(
            pendingOutgoing: [withheld(selfWrap: OutgoingWrapStatus.sent)],
          );

          expect(state.displayedMessages, isEmpty);
        },
      );
    });

    group('sibling id helpers', () {
      ConversationState mixedBatch() => ConversationState(
        messages: [_message(id: 'rumor-b')],
        pendingOutgoing: [
          _outgoingDm(id: 'rumor-c', recipientPubkey: _recipientC),
          _outgoingDm(
            id: 'rumor-d',
            recipientPubkey: '4444444444444444444444444444444444444444444444444444444444444444',
            recipientWrap: OutgoingWrapStatus.failed,
          ),
          _outgoingDm(
            id: 'rumor-e',
            recipientPubkey: '5555555555555555555555555555555555555555555555555555555555555555',
            recipientWrap: OutgoingWrapStatus.sent,
            selfWrap: OutgoingWrapStatus.failed,
          ),
        ],
      );

      test(
        'failedSiblingRumorIdsFor returns only hard-failed siblings — the '
        'manual Resend set',
        () {
          expect(
            mixedBatch().failedSiblingRumorIdsFor('rumor-b'),
            equals(['rumor-d']),
          );
        },
      );

      test(
        'undeliveredSiblingRumorIdsFor returns pending + failed but never '
        'a delivered-awaiting-self-wrap sibling — the cancel-send set',
        () {
          expect(
            mixedBatch().undeliveredSiblingRumorIdsFor('rumor-b'),
            unorderedEquals(['rumor-c', 'rumor-d']),
          );
        },
      );

      test('a 1:1 failed bubble resolves to exactly itself', () {
        final row = _outgoingDm(
          id: 'rumor-1',
          conversationId: _pairConversationId(_recipientB),
          recipientWrap: OutgoingWrapStatus.failed,
        );
        final state = ConversationState(pendingOutgoing: [row]);

        expect(state.failedSiblingRumorIdsFor('rumor-1'), equals(['rumor-1']));
        expect(
          state.undeliveredSiblingRumorIdsFor('rumor-1'),
          equals(['rumor-1']),
        );
      });

      test('a stopped sibling is in neither the Resend set nor the '
          'cancel-send set', () {
        final state = ConversationState(
          messages: [_message(id: 'rumor-b')],
          pendingOutgoing: [
            _outgoingDm(
              id: 'rumor-c',
              recipientPubkey: _recipientC,
              recipientWrap: OutgoingWrapStatus.cancelled,
              selfWrap: OutgoingWrapStatus.cancelled,
            ),
            _outgoingDm(
              id: 'rumor-d',
              recipientPubkey: '4444444444444444444444444444444444444444444444444444444444444444',
              recipientWrap: OutgoingWrapStatus.failed,
            ),
          ],
        );

        expect(state.failedSiblingRumorIdsFor('rumor-b'), equals(['rumor-d']));
        expect(
          state.undeliveredSiblingRumorIdsFor('rumor-b'),
          equals(['rumor-d']),
        );
      });
    });

    group('stoppedDeliverySince', () {
      const recipientD =
          '4444444444444444444444444444444444444444444444444444444444444444';

      /// The stored group bubble, with one queue row per listed member.
      ConversationState thread(Map<String, OutgoingWrapStatus> members) =>
          ConversationState(
            messages: [_message(id: 'rumor-b')],
            pendingOutgoing: [
              for (final MapEntry(key: recipient, value: wrap)
                  in members.entries)
                _outgoingDm(
                  id: 'row-$recipient',
                  rumorId: 'rumor-b',
                  recipientPubkey: recipient,
                  recipientWrap: wrap,
                  selfWrap: wrap,
                ),
            ],
          );

      test('reports a failing delivery the sender stopped', () {
        final before = thread({_recipientC: OutgoingWrapStatus.failed});
        final after = thread({_recipientC: OutgoingWrapStatus.cancelled});

        expect(after.stoppedDeliverySince(before), isTrue);
      });

      test('reports nothing when a thread loads with a stopped delivery', () {
        final before = ConversationState(messages: [_message(id: 'rumor-b')]);
        final after = thread({_recipientC: OutgoingWrapStatus.cancelled});

        expect(after.stoppedDeliverySince(before), isFalse);
      });

      // Stop trying cancels one member per event, so a bubble failing for two
      // members passes through "one stopped, one still failing" on the way.
      test('reports nothing while another member is still failing', () {
        final before = thread({
          _recipientC: OutgoingWrapStatus.failed,
          recipientD: OutgoingWrapStatus.failed,
        });
        final after = thread({
          _recipientC: OutgoingWrapStatus.cancelled,
          recipientD: OutgoingWrapStatus.failed,
        });

        expect(after.stoppedDeliverySince(before), isFalse);
      });

      test('reports the stop of the last failing member', () {
        final before = thread({
          _recipientC: OutgoingWrapStatus.cancelled,
          recipientD: OutgoingWrapStatus.failed,
        });
        final after = thread({
          _recipientC: OutgoingWrapStatus.cancelled,
          recipientD: OutgoingWrapStatus.cancelled,
        });

        expect(after.stoppedDeliverySince(before), isTrue);
      });

      test('reports nothing when the bubble already said so', () {
        final before = thread({
          _recipientC: OutgoingWrapStatus.cancelled,
          recipientD: OutgoingWrapStatus.pending,
        });
        final after = thread({
          _recipientC: OutgoingWrapStatus.cancelled,
          recipientD: OutgoingWrapStatus.cancelled,
        });

        expect(after.stoppedDeliverySince(before), isFalse);
      });

      // One member out of reach leaves a stopped bubble per message, so the
      // next stop happens beside ones that already say so.
      test('reports a bubble stopped beside one that was stopped before', () {
        ConversationState twoBubbles(OutgoingWrapStatus second) =>
            ConversationState(
              messages: [
                _message(id: 'rumor-a', sendBatchId: 'batch-a'),
                _message(id: 'rumor-b', sendBatchId: 'batch-b'),
              ],
              pendingOutgoing: [
                _outgoingDm(
                  id: 'row-a',
                  rumorId: 'rumor-a',
                  recipientPubkey: _recipientC,
                  recipientWrap: OutgoingWrapStatus.cancelled,
                  selfWrap: OutgoingWrapStatus.cancelled,
                  sendBatchId: 'batch-a',
                ),
                _outgoingDm(
                  id: 'row-b',
                  rumorId: 'rumor-b',
                  recipientPubkey: _recipientC,
                  recipientWrap: second,
                  selfWrap: second,
                  sendBatchId: 'batch-b',
                ),
              ],
            );
        final before = twoBubbles(OutgoingWrapStatus.failed);
        final after = twoBubbles(OutgoingWrapStatus.cancelled);

        expect(after.stoppedDeliverySince(before), isTrue);
      });

      test('reports nothing for a bubble being deleted for everyone', () {
        final before = thread({
          _recipientC: OutgoingWrapStatus.failed,
        }).copyWith(awaitingRetraction: {'rumor-b'});
        final after = thread({
          _recipientC: OutgoingWrapStatus.cancelled,
        }).copyWith(awaitingRetraction: {'rumor-b'});

        expect(after.stoppedDeliverySince(before), isFalse);
      });
    });

    group('distinct sendBatchId keeps identical group sends independent', () {
      // The exact regression the durable batch key fixes: the same group,
      // same text, same second, sent twice. Both fan-outs share
      // (owner, createdAt, content) — every row relies on the builder's
      // default createdAt, so the legacy tuple key was identical across the
      // two sends and collapsed them into one bubble with cross-contaminated
      // status. Batch A stays all-pending, batch B is all-failed, so any leak
      // between them is observable in both the bubble count and the status.
      const sharedContent = 'same group text';

      ConversationState twoBatches() => ConversationState(
        pendingOutgoing: [
          _outgoingDm(
            id: 'rumor-a1',
            content: sharedContent,
            sendBatchId: 'batch-A',
          ),
          _outgoingDm(
            id: 'rumor-a2',
            content: sharedContent,
            recipientPubkey: _recipientC,
            sendBatchId: 'batch-A',
          ),
          _outgoingDm(
            id: 'rumor-b1',
            content: sharedContent,
            recipientWrap: OutgoingWrapStatus.failed,
            selfWrap: OutgoingWrapStatus.failed,
            sendBatchId: 'batch-B',
          ),
          _outgoingDm(
            id: 'rumor-b2',
            content: sharedContent,
            recipientPubkey: _recipientC,
            recipientWrap: OutgoingWrapStatus.failed,
            selfWrap: OutgoingWrapStatus.failed,
            sendBatchId: 'batch-B',
          ),
        ],
      );

      test(
        'projects two independent bubbles, not one collapsed batch',
        () {
          final displayed = twoBatches().displayedMessages;

          expect(
            displayed,
            hasLength(2),
            reason:
                'the legacy (owner, createdAt, content) tuple key folded '
                'both sends into a single bubble; the durable sendBatchId '
                'keeps them independent',
          );
          // Legacy fixtures without rumor JSON fall back to queue handles.
          expect(
            displayed.map((m) => m.id),
            unorderedEquals(['rumor-a1', 'rumor-b1']),
          );
        },
      );

      test(
        'statusFor aggregates only the addressed batch — the pending batch '
        'stays pending despite the sibling batch being entirely failed',
        () {
          final state = twoBatches();

          expect(
            state.statusFor('rumor-a1'),
            equals(DmDeliveryStatus.pending),
            reason:
                "batch A is all pending; the legacy key folded batch B's "
                'failures in and reported failed',
          );
          expect(
            state.statusFor('rumor-b1'),
            equals(DmDeliveryStatus.failed),
          );
        },
      );

      test(
        'sibling id helpers never reach across the batch boundary',
        () {
          final state = twoBatches();

          // The cancel-send set for batch A is exactly batch A's rows.
          expect(
            state.undeliveredSiblingRumorIdsFor('rumor-a1'),
            unorderedEquals(['rumor-a1', 'rumor-a2']),
          );
          // Batch A has no failures — a leak would surface batch B's ids.
          expect(state.failedSiblingRumorIdsFor('rumor-a1'), isEmpty);
          // And batch B's undelivered set is exactly batch B's rows.
          expect(
            state.undeliveredSiblingRumorIdsFor('rumor-b1'),
            unorderedEquals(['rumor-b1', 'rumor-b2']),
          );
        },
      );

      test(
        "a persisted message carrying batch A's sendBatchId suppresses only "
        "batch A's bubble, leaving batch B visible",
        () {
          final state = twoBatches().copyWith(
            messages: [
              _message(
                id: 'persisted-a',
                content: sharedContent,
                sendBatchId: 'batch-A',
              ),
            ],
          );

          final displayed = state.displayedMessages;

          expect(displayed, hasLength(2));
          expect(
            displayed.map((m) => m.id),
            unorderedEquals(['persisted-a', 'rumor-b1']),
            reason:
                'the persisted winner suppresses its own batch A pending '
                "bubble but must not swallow batch B's independent send",
          );
        },
      );
    });

    group('newestSubject', () {
      String renameRumorJson(String id, String subject) => jsonEncode({
        'id': id,
        'tags': [
          ['subject', subject],
        ],
      });

      test('ignores an unpersisted failed rename and keeps the prior name', () {
        final state = ConversationState(
          messages: [
            _message(
              id: 'persisted-old',
              content: '',
              subject: 'Old name',
            ),
          ],
          pendingOutgoing: [
            _outgoingDm(
              id: 'q-fail',
              content: '',
              createdAtSec: 1700000060,
              recipientWrap: OutgoingWrapStatus.failed,
              sendBatchId: 'batch-fail',
              rumorEventJson: renameRumorJson('rumor-fail', 'Failed name'),
            ),
          ],
        );

        expect(state.newestSubject, equals('Old name'));
      });

      test(
        'ignores an unpersisted blocked rename and keeps the prior name',
        () {
          final state = ConversationState(
            messages: [
              _message(
                id: 'persisted-old',
                content: '',
                subject: 'Old name',
              ),
            ],
            pendingOutgoing: [
              _outgoingDm(
                id: 'q-blocked',
                content: '',
                createdAtSec: 1700000060,
                recipientWrap: OutgoingWrapStatus.blocked,
                selfWrap: OutgoingWrapStatus.blocked,
                sendBatchId: 'batch-blocked',
                rumorEventJson: renameRumorJson(
                  'rumor-blocked',
                  'Blocked name',
                ),
              ),
            ],
          );

          expect(
            state.displayedMessages.map((message) => message.subject),
            contains('Blocked name'),
          );
          expect(
            state.statusFor('rumor-blocked'),
            equals(DmDeliveryStatus.blocked),
          );
          expect(state.newestSubject, equals('Old name'));
        },
      );

      // Stored once one member got it, a rename names the group even while
      // another member's copy has failed.
      test('keeps a stored rename whose sibling failed', () {
        final state = ConversationState(
          messages: [
            _message(
              id: 'rumor-renamed',
              content: '',
              createdAtSec: 1700000060,
              sendBatchId: 'batch-renamed',
              subject: 'Pier crew',
            ),
            _message(
              id: 'persisted-old',
              content: '',
              subject: 'Old name',
            ),
          ],
          pendingOutgoing: [
            _outgoingDm(
              id: 'q-sibling',
              recipientPubkey: _recipientC,
              content: '',
              createdAtSec: 1700000060,
              recipientWrap: OutgoingWrapStatus.failed,
              selfWrap: OutgoingWrapStatus.failed,
              sendBatchId: 'batch-renamed',
              rumorEventJson: renameRumorJson('rumor-renamed', 'Pier crew'),
            ),
          ],
        );

        expect(
          state.statusFor('rumor-renamed'),
          equals(DmDeliveryStatus.failed),
        );
        expect(state.newestSubject, equals('Pier crew'));
      });

      test(
        'breaks a createdAt tie by the larger id even with pending rows',
        () {
          final state = ConversationState(
            messages: [
              _message(
                id: 'aaa',
                content: '',
                createdAtSec: 1700000060,
                subject: 'From aaa',
              ),
              _message(
                id: 'bbb',
                content: '',
                createdAtSec: 1700000060,
                subject: 'From bbb',
              ),
            ],
            pendingOutgoing: [
              _outgoingDm(
                id: 'q-other',
                content: 'in flight',
                createdAtSec: 1700000050,
                rumorId: 'rumor-other',
                sendBatchId: 'batch-other',
              ),
            ],
          );

          expect(state.newestSubject, equals('From bbb'));
        },
      );
    });
  });
}
