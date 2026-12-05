// ABOUTME: Bottom sheet with long-press actions for DM conversations.
// ABOUTME: Provides read, dismiss/restore, Report, Block, and Remove (Leave
// ABOUTME: for a group) actions.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

/// Actions available from the conversation long-press sheet.
enum ConversationAction {
  /// Clear unread status for this thread.
  markRead,

  /// Put the thread aside, or restore an already dismissed thread.
  dismiss,

  /// Report the other participant.
  report,

  /// Block the other participant.
  block,

  /// Remove (delete) the conversation locally. For a group this is Leave: it
  /// stays out of the inbox until the user writes in it again.
  remove,
}

/// Shows a bottom sheet with contextual actions for a DM conversation.
///
/// Matches the Figma "conversation list - long press" design (node 10183:132451),
/// minus its Mute row: muting had no effect on delivery, badges or
/// notifications, so the toggle is withheld until it does (#7379).
/// Returns the chosen [ConversationAction] or `null` if dismissed.
class ConversationActionsSheet {
  /// The actions offered for a conversation, in display order.
  ///
  /// Report and Block act on ONE account, and a group sheet has no way to say
  /// which — it would act on the arbitrary peer the row names while reading as
  /// though it dealt with the thread, so a group gets neither. An individual
  /// is still blockable from their profile in the thread. A note to yourself
  /// gets neither either: the account they would act on is the viewer's own.
  ///
  /// Remove is withheld for a removal-protected thread: removal is permanent
  /// and a Divine Moderation notice is the user's only copy of why they were
  /// actioned (#8391). The repository refuses it either way; not offering it
  /// beats a dead-end refusal.
  static List<ConversationAction> _actionsFor({
    required bool isGroup,
    required bool isNoteToSelf,
    required bool canRemove,
  }) => [
    ConversationAction.markRead,
    if (canRemove) ConversationAction.dismiss,
    if (!isGroup && !isNoteToSelf) ...[
      ConversationAction.report,
      ConversationAction.block,
    ],
    if (canRemove) ConversationAction.remove,
  ];

  static Future<ConversationAction?> show(
    BuildContext context, {
    required String displayName,
    required bool isVanished,
    required bool isBlocked,
    required bool isGroup,
    bool isNoteToSelf = false,
    bool canRemove = true,
    bool isDismissed = false,
  }) {
    final actions = _actionsFor(
      isGroup: isGroup,
      isNoteToSelf: isNoteToSelf,
      canRemove: canRemove,
    );

    // A vanished peer can publish again under the same key, and their DMs
    // remain in the recipient's history. Keep Report and Block available for
    // safety, but do not turn the deleted-state label into an identity.
    return VineBottomSheet.show<ConversationAction>(
      context: context,
      scrollable: false,
      isScrollControlled: true,
      expanded: false,
      body: Semantics(
        label: context.l10n.inboxConversationActionsSheetLabel,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in actions)
              switch (action) {
                ConversationAction.markRead => _ActionTile(
                  icon: DivineIconName.checks,
                  label: context.l10n.inboxThreadMarkRead,
                  result: action,
                ),
                ConversationAction.dismiss => _ActionTile(
                  icon: DivineIconName.eyeSlash,
                  label: isDismissed
                      ? context.l10n.inboxRequestRestore
                      : context.l10n.inboxRequestDismiss,
                  result: action,
                ),
                ConversationAction.report => _ActionTile(
                  icon: DivineIconName.flag,
                  label: isVanished
                      ? context.l10n.inboxActionReportVanishedAccount
                      : context.l10n.inboxActionReport(displayName),
                  showDivider: action != actions.last,
                  result: action,
                ),
                ConversationAction.block => _ActionTile(
                  icon: DivineIconName.eyeSlash,
                  label: switch ((isBlocked, isVanished)) {
                    (true, true) =>
                      context.l10n.inboxActionUnblockVanishedAccount,
                    (true, false) => context.l10n.inboxActionUnblock(
                      displayName,
                    ),
                    (false, true) =>
                      context.l10n.inboxActionBlockVanishedAccount,
                    (false, false) => context.l10n.inboxActionBlock(
                      displayName,
                    ),
                  },
                  isDestructive: !isBlocked,
                  showDivider: action != actions.last,
                  result: action,
                ),
                ConversationAction.remove => _ActionTile(
                  icon: isGroup ? DivineIconName.signOut : DivineIconName.trash,
                  label: isGroup
                      ? context.l10n.inboxActionLeaveGroup
                      : context.l10n.inboxActionRemove,
                  isDestructive: true,
                  showDivider: action != actions.last,
                  result: action,
                ),
              },
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.result,
    this.isDestructive = false,
    this.showDivider = true,
  });

  final DivineIconName icon;
  final String label;
  final ConversationAction result;
  final bool isDestructive;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive
        ? VineTheme.error
        : context.vineColors.onSurface;

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () => Navigator.of(context).pop(result),
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: showDivider
                ? Border(
                    bottom: BorderSide(
                      color: context.vineColors.outlineDisabled,
                    ),
                  )
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Row(
              spacing: 16,
              children: [
                DivineIcon(icon: icon, color: color),
                Expanded(
                  child: Text(
                    label,
                    style: VineTheme.titleMediumFont(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
