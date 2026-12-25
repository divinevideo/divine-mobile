/// An action taken in the app that can complete an app-confirmed quest.
///
/// Each action names the quest ids it completes. The ids follow the quest
/// service contract in `mobile/docs/THIRTY_DAYS_OF_DIVINE_API.md`.
enum QuestAppAction {
  /// A direct message was sent.
  messageSent({'send_message'}),

  /// A group conversation with at least two other people was started.
  groupChatCreated({'start_group_chat'}),

  /// A video was shared outside the app.
  videoSharedOutside({'share_external'}),

  /// A video was shared into a group conversation.
  videoSharedToGroup({'share_to_group'}),

  /// A list was shared.
  listShared({'share_list'}),

  /// An invite link was shared.
  inviteLinkShared({'invite_friend', 'share_invite_link'});

  const QuestAppAction(this.questIds);

  /// The quest ids this action completes.
  final Set<String> questIds;
}
