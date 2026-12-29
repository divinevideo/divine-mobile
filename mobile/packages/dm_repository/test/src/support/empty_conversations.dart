// ABOUTME: Default answers for a mocked conversations table with no rows.

import 'package:db_client/db_client.dart';
import 'package:mocktail/mocktail.dart';

/// Answers [dao] as an empty table does: reads find nothing, writes succeed.
void stubEmptyConversations(ConversationsDao dao) {
  when(
    () => dao.getAllConversations(ownerPubkey: any(named: 'ownerPubkey')),
  ).thenAnswer((_) async => []);
  when(
    () => dao.getConversation(any(), ownerPubkey: any(named: 'ownerPubkey')),
  ).thenAnswer((_) async => null);
  when(
    () => dao.backfillCurrentUserHasSent(any()),
  ).thenAnswer((_) async => 0);
  when(
    () => dao.backfillLatestMessagePreviews(
      ownerPubkey: any(named: 'ownerPubkey'),
    ),
  ).thenAnswer((_) async => 0);
  when(
    () => dao.upsertConversation(
      id: any(named: 'id'),
      participantPubkeys: any(named: 'participantPubkeys'),
      isGroup: any(named: 'isGroup'),
      createdAt: any(named: 'createdAt'),
      lastMessageId: any(named: 'lastMessageId'),
      lastMessageContent: any(named: 'lastMessageContent'),
      lastMessageTimestamp: any(named: 'lastMessageTimestamp'),
      lastMessageCreatedAt: any(named: 'lastMessageCreatedAt'),
      lastMessageSenderPubkey: any(named: 'lastMessageSenderPubkey'),
      subject: any(named: 'subject'),
      isRead: any(named: 'isRead'),
      currentUserHasSent: any(named: 'currentUserHasSent'),
      ownerPubkey: any(named: 'ownerPubkey'),
      dmProtocol: any(named: 'dmProtocol'),
      forceUpdateLastMessage: any(named: 'forceUpdateLastMessage'),
      isNewMessage: any(named: 'isNewMessage'),
      ignoreOwnMessages: any(named: 'ignoreOwnMessages'),
    ),
  ).thenAnswer((_) async {});
  when(
    () => dao.markAsRead(any(), ownerPubkey: any(named: 'ownerPubkey')),
  ).thenAnswer((_) async => true);
}
