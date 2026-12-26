// ABOUTME: Tests which group members the viewer's own lists hide: whose
// ABOUTME: messages and inbox previews collapse, and who is left for a chat
// ABOUTME: without them.

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/dm/dm_hidden_members.dart';

class _MockDmRepository extends Mock implements DmRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

void main() {
  const viewer =
      'aabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccdd';
  const hiddenMember =
      '3333333333333333333333333333333333333333333333333333333333333333';
  const visibleMember =
      '4444444444444444444444444444444444444444444444444444444444444444';

  bool hiddenByDefault({
    required String senderPubkey,
    bool isGroup = true,
    bool everyMemberBlocked = false,
    Set<String> hidden = const {hiddenMember},
  }) => dmMessageHiddenByDefault(
    isGroup: isGroup,
    everyMemberBlocked: everyMemberBlocked,
    senderPubkey: senderPubkey,
    currentUserPubkey: viewer,
    isHidden: hidden.contains,
  );

  group('dmMessageHiddenByDefault', () {
    test("hides a hidden sender's message in a group", () {
      expect(hiddenByDefault(senderPubkey: hiddenMember), isTrue);
    });

    test('never hides a message in a one-to-one', () {
      expect(
        hiddenByDefault(senderPubkey: hiddenMember, isGroup: false),
        isFalse,
      );
    });

    test('never hides a message once every member is blocked', () {
      expect(
        hiddenByDefault(senderPubkey: hiddenMember, everyMemberBlocked: true),
        isFalse,
      );
    });

    test("never hides the viewer's own message", () {
      expect(
        hiddenByDefault(senderPubkey: viewer, hidden: const {viewer}),
        isFalse,
      );
    });

    test("never hides the viewer's own message when the key differs in "
        'case', () {
      final upperViewer = viewer.toUpperCase();

      expect(
        hiddenByDefault(senderPubkey: upperViewer, hidden: {upperViewer}),
        isFalse,
      );
    });

    test('does not hide a sender who is not hidden', () {
      expect(hiddenByDefault(senderPubkey: visibleMember), isFalse);
    });

    test('does not hide a message with no sender', () {
      expect(
        hiddenByDefault(senderPubkey: '', hidden: const {''}),
        isFalse,
      );
    });
  });

  group('dmPreviewHidden', () {
    bool previewHidden({
      required String? lastSender,
      bool isGroup = true,
      Set<String> hidden = const {hiddenMember},
      Set<String> blocked = const {hiddenMember},
    }) => dmPreviewHidden(
      conversation: DmConversation(
        id: 'e' * 64,
        participantPubkeys: const [viewer, hiddenMember, visibleMember],
        isGroup: isGroup,
        createdAt: 1700000000,
        lastMessageContent: 'see you at 8',
        lastMessageSenderPubkey: lastSender,
      ),
      currentUserPubkey: viewer,
      isHidden: hidden.contains,
      isBlockedByUs: blocked.contains,
    );

    test("hides a hidden member's last message in a group", () {
      expect(previewHidden(lastSender: hiddenMember), isTrue);
    });

    test('hides the last message of a member who is muted, not blocked', () {
      expect(
        previewHidden(lastSender: hiddenMember, blocked: const {}),
        isTrue,
      );
    });

    test('never hides a one-to-one preview', () {
      expect(
        previewHidden(lastSender: hiddenMember, isGroup: false),
        isFalse,
      );
    });

    test('never hides the preview once every member is blocked', () {
      expect(
        previewHidden(
          lastSender: hiddenMember,
          hidden: const {hiddenMember, visibleMember},
          blocked: const {hiddenMember, visibleMember},
        ),
        isFalse,
      );
    });

    test("never hides the viewer's own last message", () {
      expect(
        previewHidden(lastSender: viewer, hidden: const {viewer}),
        isFalse,
      );
    });

    test("never hides the viewer's own last message when the key differs in "
        'case', () {
      final upperViewer = viewer.toUpperCase();

      expect(
        previewHidden(lastSender: upperViewer, hidden: {upperViewer}),
        isFalse,
      );
    });

    test('does not hide a member who is not hidden', () {
      expect(previewHidden(lastSender: visibleMember), isFalse);
    });

    test('does not hide a preview whose sender was never recorded', () {
      expect(previewHidden(lastSender: null), isFalse);
    });

    test('does not hide a preview with an empty sender', () {
      expect(previewHidden(lastSender: '', hidden: const {''}), isFalse);
    });
  });

  group('dmConversationsAsSeen', () {
    const roomId =
        '1111111111111111111111111111111111111111111111111111111111111111';
    const directId =
        '2222222222222222222222222222222222222222222222222222222222222222';
    late _MockDmRepository dmRepository;

    setUpAll(() {
      registerFallbackValue(<String, Set<String>>{});
    });

    setUp(() {
      dmRepository = _MockDmRepository();
    });

    DmConversation room({
      String lastSender = hiddenMember,
      int timestamp = 1700000300,
      bool isRead = false,
    }) => DmConversation(
      id: roomId,
      participantPubkeys: const [viewer, hiddenMember, visibleMember],
      isGroup: true,
      createdAt: 1700000000,
      lastMessageContent: 'from $lastSender',
      lastMessageTimestamp: timestamp,
      lastMessageSenderPubkey: lastSender,
      isRead: isRead,
    );

    DmConversation direct({int timestamp = 1700000200}) => DmConversation(
      id: directId,
      participantPubkeys: const [viewer, hiddenMember],
      isGroup: false,
      createdAt: 1700000000,
      lastMessageContent: 'from the hidden peer',
      lastMessageTimestamp: timestamp,
      lastMessageSenderPubkey: hiddenMember,
      isRead: false,
    );

    void answer(DmVisibleActivity activity) {
      when(
        () => dmRepository.visibleActivityExcluding(any()),
      ).thenAnswer((_) async => {roomId: activity});
    }

    Future<List<DmConversation>> asSeen(
      List<DmConversation> conversations, {
      Set<String> hidden = const {hiddenMember},
      Set<String> blocked = const {hiddenMember},
    }) => dmConversationsAsSeen(
      conversations: conversations,
      currentUserPubkey: viewer,
      isHidden: hidden.contains,
      isBlockedByUs: blocked.contains,
      dmRepository: dmRepository,
    );

    test('returns the list as stored, asking nothing, when no row hides its '
        'last message', () async {
      final conversations = [
        direct(),
        room(lastSender: visibleMember),
        room(lastSender: viewer),
      ];

      final seen = await asSeen(conversations);

      expect(seen, same(conversations));
      verifyNever(() => dmRepository.visibleActivityExcluding(any()));
    });

    test('leaves a group where every member is blocked as stored', () async {
      final conversations = [room()];

      final seen = await asSeen(
        conversations,
        hidden: const {hiddenMember, visibleMember},
        blocked: const {hiddenMember, visibleMember},
      );

      expect(seen, same(conversations));
      verifyNever(() => dmRepository.visibleActivityExcluding(any()));
    });

    test(
      "reads a hidden member's group from its newest visible message",
      () async {
        answer((
          lastMessageContent: 'from the visible member',
          lastMessageTimestamp: 1700000100,
          lastMessageSenderPubkey: visibleMember,
          lastMessageIsVideoShare: false,
          lastMessageSubject: null,
          hasUnread: false,
        ));

        final seen = await asSeen([room()]);

        expect(
          seen.single,
          equals(
            room().copyWith(
              lastMessageContent: 'from the visible member',
              lastMessageTimestamp: 1700000100,
              lastMessageSenderPubkey: visibleMember,
              isRead: true,
            ),
          ),
        );
      },
    );

    test(
      "sets aside only that group's hidden members, never the viewer",
      () async {
        answer((
          lastMessageContent: null,
          lastMessageTimestamp: null,
          lastMessageSenderPubkey: null,
          lastMessageIsVideoShare: false,
          lastMessageSubject: null,
          hasUnread: false,
        ));

        await asSeen([room()], hidden: const {hiddenMember, viewer});

        final asked = verify(
          () => dmRepository.visibleActivityExcluding(captureAny()),
        ).captured.single;
        expect(
          asked,
          equals({
            roomId: {hiddenMember},
          }),
        );
      },
    );

    test('keeps a group unread when a visible member wrote after the read '
        'cursor', () async {
      answer((
        lastMessageContent: 'from the visible member',
        lastMessageTimestamp: 1700000100,
        lastMessageSenderPubkey: visibleMember,
        lastMessageIsVideoShare: false,
        lastMessageSubject: null,
        hasUnread: true,
      ));

      final seen = await asSeen([room()]);

      expect(seen.single.isRead, isFalse);
    });

    test('never turns a read group unread', () async {
      answer((
        lastMessageContent: 'from the visible member',
        lastMessageTimestamp: 1700000100,
        lastMessageSenderPubkey: visibleMember,
        lastMessageIsVideoShare: false,
        lastMessageSubject: null,
        hasUnread: true,
      ));

      final seen = await asSeen([room(isRead: true)]);

      expect(seen.single.isRead, isTrue);
    });

    test('keeps the stored, hidden preview of a group nobody visible wrote '
        'in, and reads it as read', () async {
      answer((
        lastMessageContent: null,
        lastMessageTimestamp: null,
        lastMessageSenderPubkey: null,
        lastMessageIsVideoShare: false,
        lastMessageSubject: null,
        hasUnread: false,
      ));

      final seen = await asSeen([room()]);

      expect(
        seen.single,
        equals(
          room().copyWith(lastMessageTimestamp: room().createdAt, isRead: true),
        ),
      );
    });

    test('sorts a read group by its newest visible message', () async {
      answer((
        lastMessageContent: 'from the visible member',
        lastMessageTimestamp: 1700000100,
        lastMessageSenderPubkey: visibleMember,
        lastMessageIsVideoShare: false,
        lastMessageSubject: null,
        hasUnread: false,
      ));

      final seen = await asSeen([room(), direct()]);

      expect(seen.map((c) => c.id), equals([directId, roomId]));
    });

    test(
      'uses creation time when an accepted group has no visible activity',
      () async {
        answer((
          lastMessageContent: null,
          lastMessageTimestamp: null,
          lastMessageSenderPubkey: null,
          lastMessageIsVideoShare: false,
          lastMessageSubject: null,
          hasUnread: false,
        ));
        final stored = room().copyWith(currentUserHasSent: true);

        final seen = await asSeen([stored, direct()]);

        expect(seen.map((c) => c.id), equals([directId, roomId]));
        final projected = seen.last;
        expect(projected.effectiveTimestamp, stored.createdAt);
        expect(projected.lastMessageContent, stored.lastMessageContent);
        expect(projected.lastMessageSenderPubkey, hiddenMember);
        expect(projected.currentUserHasSent, isTrue);
        expect(projected.isRead, isTrue);
      },
    );

    test('orders an accepted group with a retracted own message from real '
        'stored visible activity', () async {
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      final repository = DmRepository(
        nostrClient: _MockNostrClient(),
        conversationsDao: db.conversationsDao,
        directMessagesDao: db.directMessagesDao,
        userPubkey: viewer,
      );
      await db.conversationsDao.upsertConversation(
        id: roomId,
        participantPubkeys: '["$viewer","$hiddenMember","$visibleMember"]',
        isGroup: true,
        createdAt: 1700000000,
        lastMessageContent: 'hidden member activity',
        lastMessageTimestamp: 1700000300,
        lastMessageSenderPubkey: hiddenMember,
        currentUserHasSent: true,
        isRead: false,
        ownerPubkey: viewer,
      );
      final ownId = '5' * 64;
      await db.directMessagesDao.insertMessage(
        id: ownId,
        conversationId: roomId,
        senderPubkey: viewer,
        content: 'the viewer sent this before retracting it',
        createdAt: 1700000100,
        giftWrapId: '6' * 64,
        ownerPubkey: viewer,
      );
      await db.directMessagesDao.markMessageDeleted(ownId, ownerPubkey: viewer);
      await db.directMessagesDao.insertMessage(
        id: '7' * 64,
        conversationId: roomId,
        senderPubkey: hiddenMember,
        content: 'hidden member activity',
        createdAt: 1700000300,
        giftWrapId: '8' * 64,
        ownerPubkey: viewer,
      );
      await db.conversationsDao.upsertConversation(
        id: directId,
        participantPubkeys: '["$viewer","$visibleMember"]',
        isGroup: false,
        createdAt: 1700000000,
        lastMessageTimestamp: 1700000200,
        ownerPubkey: viewer,
      );
      final stored = await repository.getConversations();
      final accepted = stored.singleWhere((row) => row.id == roomId);
      expect(accepted.currentUserHasSent, isTrue);
      expect(accepted.lastMessageTimestamp, 1700000300);
      final activity = await repository.visibleActivityExcluding({
        roomId: {hiddenMember},
      });
      expect(activity[roomId]!.lastMessageTimestamp, isNull);

      final seen = await dmConversationsAsSeen(
        conversations: stored,
        currentUserPubkey: viewer,
        isHidden: (pubkey) => pubkey == hiddenMember,
        isBlockedByUs: (pubkey) => pubkey == hiddenMember,
        dmRepository: repository,
      );

      expect(seen.map((row) => row.id), [directId, roomId]);
      expect(seen.last.effectiveTimestamp, accepted.createdAt);
      expect(seen.last.lastMessageContent, 'hidden member activity');
      expect(
        (await repository.getConversation(roomId))!.lastMessageTimestamp,
        1700000300,
      );
    });

    test('keeps the stored order between rows that tie', () async {
      answer((
        lastMessageContent: 'from the visible member',
        lastMessageTimestamp: 1700000100,
        lastMessageSenderPubkey: visibleMember,
        lastMessageIsVideoShare: false,
        lastMessageSubject: null,
        hasUnread: false,
      ));
      // Long enough that an unstable sort reorders equal rows.
      final tied = [
        for (var i = 0; i < 40; i++)
          direct().copyWith(id: i.toRadixString(16).padLeft(64, '0')),
      ];

      final seen = await asSeen([room(), ...tied]);

      expect(
        seen.map((c) => c.id),
        equals([...tied.map((c) => c.id), roomId]),
      );
    });

    // A rename has no text: the row says what the message it shows named the
    // group, so a hidden member's rename must not lend that message its name.
    group('after a hidden member renamed the group', () {
      DmConversation renamedByHiddenMember() => room().copyWith(
        lastMessageContent: '',
        lastMessageSubject: 'Night owls',
      );

      test('names what the visible member named it', () async {
        answer((
          lastMessageContent: '',
          lastMessageTimestamp: 1700000100,
          lastMessageSenderPubkey: visibleMember,
          lastMessageIsVideoShare: false,
          lastMessageSubject: 'Pier crew',
          hasUnread: false,
        ));

        final seen = await asSeen([renamedByHiddenMember()]);

        expect(seen.single.lastMessageSenderPubkey, equals(visibleMember));
        expect(seen.single.lastMessageSubject, equals('Pier crew'));
      });

      test('names nothing when the visible message named nothing', () async {
        answer((
          lastMessageContent: '',
          lastMessageTimestamp: 1700000100,
          lastMessageSenderPubkey: visibleMember,
          lastMessageIsVideoShare: false,
          lastMessageSubject: null,
          hasUnread: false,
        ));

        final seen = await asSeen([renamedByHiddenMember()]);

        expect(seen.single.lastMessageSenderPubkey, equals(visibleMember));
        expect(seen.single.lastMessageSubject, isNull);
      });
    });
  });

  group('dmPeersWithoutBlocked', () {
    const firstMember =
        '1111111111111111111111111111111111111111111111111111111111111111';
    const lastMember =
        '5555555555555555555555555555555555555555555555555555555555555555';

    test('drops blocked members and sorts the rest', () {
      expect(
        dmPeersWithoutBlocked(
          participantPubkeys: const [
            lastMember,
            hiddenMember,
            visibleMember,
            firstMember,
          ],
          isBlockedByUs: const {hiddenMember}.contains,
        ),
        equals(const [firstMember, visibleMember, lastMember]),
      );
    });

    test('returns one member when one is left', () {
      expect(
        dmPeersWithoutBlocked(
          participantPubkeys: const [visibleMember, hiddenMember],
          isBlockedByUs: const {hiddenMember}.contains,
        ),
        equals(const [visibleMember]),
      );
    });
  });

  group('dmEveryPeerBlocked', () {
    bool everyPeerBlocked(
      List<String> participants, {
      required bool Function(String pubkey) isBlockedByUs,
    }) => dmEveryPeerBlocked(
      participantPubkeys: participants,
      currentUserPubkey: viewer,
      isBlockedByUs: isBlockedByUs,
    );

    // A predicate that blocks everyone: only the missing peers can keep these
    // false, which is the vacuous `every` the helper guards against.
    test('is false for an empty participant list', () {
      expect(everyPeerBlocked(const [], isBlockedByUs: (_) => true), isFalse);
    });

    test('is false when the viewer is the only participant', () {
      expect(
        everyPeerBlocked(const [viewer], isBlockedByUs: (_) => true),
        isFalse,
      );
    });

    test('does not count the viewer in another letter case as a peer', () {
      expect(
        everyPeerBlocked(
          [viewer.toUpperCase(), hiddenMember],
          isBlockedByUs: const {hiddenMember}.contains,
        ),
        isTrue,
      );
    });

    test('is false when only some peers are blocked', () {
      expect(
        everyPeerBlocked(
          const [viewer, hiddenMember, visibleMember],
          isBlockedByUs: const {hiddenMember}.contains,
        ),
        isFalse,
      );
    });

    test('is true when every peer is blocked', () {
      expect(
        everyPeerBlocked(
          const [viewer, hiddenMember, visibleMember],
          isBlockedByUs: const {hiddenMember, visibleMember}.contains,
        ),
        isTrue,
      );
    });
  });
}
