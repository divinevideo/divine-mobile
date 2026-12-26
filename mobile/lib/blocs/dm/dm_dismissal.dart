// ABOUTME: Decides whether the viewer may dismiss a DM chat from the inbox.
// ABOUTME: A Divine Moderation chat goes only once read, never for a minor.

/// Whether the viewer may dismiss a chat.
///
/// An ordinary chat can always be dismissed. One with Divine Moderation, on its
/// current key or a retired one, can be dismissed only once it is read, so
/// nobody puts aside a notice they never saw. A protected minor keeps it, as
/// moderation is one of the few accounts they can write to (#12038).
bool canDismissDm({
  required bool isModerationChat,
  required bool isRead,
  required bool Function() isDmRestricted,
}) => !isModerationChat || (isRead && !isDmRestricted());
