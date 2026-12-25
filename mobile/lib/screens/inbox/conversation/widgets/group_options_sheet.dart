// ABOUTME: The "…" sheet of an open group conversation: Group members, Rename
// ABOUTME: group, and Leave group, which asks for confirmation in the sheet.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/widgets/conversation_action_tile.dart';

/// What the user chose on [GroupOptionsSheet].
enum GroupOptionsResult {
  /// Open the list of the group's members.
  members,

  /// Open the screen that renames the group.
  rename,

  /// Leave the group; the user has already confirmed.
  leaveConfirmed,
}

/// Options for an open group conversation.
///
/// Matches the Figma "Direct Messages, Multiuser, extended info" sheet (node
/// 10183:133462), minus Mute and Remove. Mute has nothing to silence: direct
/// messages get no push, and the toggle was withdrawn for that reason (#7379).
/// Remove is Leave for a group, so one row covers both. Rename group is not in
/// that design: any member can rename a group (NIP-17), and this is where the
/// group's own actions live.
///
/// Per-member actions are not here. A group has no single account for them
/// to act on, so they live on each member's row in the member list.
class GroupOptionsSheet extends StatefulWidget {
  @visibleForTesting
  const GroupOptionsSheet({required this.canRename, super.key});

  /// Shows the sheet; returns `null` when it is dismissed.
  static Future<GroupOptionsResult?> show(
    BuildContext context, {
    required bool canRename,
  }) => VineBottomSheet.show<GroupOptionsResult>(
    context: context,
    expanded: false,
    scrollable: false,
    isScrollControlled: true,
    body: GroupOptionsSheet(canRename: canRename),
    children: const [],
  );

  /// Whether Rename group is offered. A rename is a message to every member,
  /// so a group the viewer cannot write to, such as one with every member
  /// blocked, offers none.
  final bool canRename;

  @override
  State<GroupOptionsSheet> createState() => _GroupOptionsSheetState();
}

class _GroupOptionsSheetState extends State<GroupOptionsSheet> {
  bool _confirmingLeave = false;

  @override
  Widget build(BuildContext context) {
    if (_confirmingLeave) {
      return _LeaveConfirmation(
        onCancel: () => Navigator.of(context).pop(),
      );
    }
    return Semantics(
      label: context.l10n.inboxConversationActionsSheetLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConversationActionTile<GroupOptionsResult>(
            icon: DivineIconName.users,
            label: context.l10n.inboxGroupMembers,
            result: GroupOptionsResult.members,
          ),
          if (widget.canRename)
            ConversationActionTile<GroupOptionsResult>(
              icon: DivineIconName.pencilSimple,
              label: context.l10n.inboxRenameGroup,
              result: GroupOptionsResult.rename,
            ),
          // Does not close the sheet: the confirmation replaces the menu in
          // place, as Block does on a profile's sheet.
          ConversationActionTile<GroupOptionsResult>(
            icon: DivineIconName.signOut,
            label: context.l10n.inboxActionLeaveGroup,
            isDestructive: true,
            showDivider: false,
            onTap: () => setState(() => _confirmingLeave = true),
          ),
        ],
      ),
    );
  }
}

class _LeaveConfirmation extends StatelessWidget {
  const _LeaveConfirmation({required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.inboxLeaveGroupConfirmTitle,
            style: VineTheme.titleLargeFont(
              color: context.vineColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.inboxLeaveGroupConfirmBody,
            style: VineTheme.bodyLargeFont(
              color: context.vineColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          Column(
            spacing: 16,
            children: [
              DivineButton(
                label: context.l10n.inboxLeaveGroupConfirmConfirm,
                type: DivineButtonType.error,
                expanded: true,
                onPressed: () => Navigator.of(
                  context,
                ).pop(GroupOptionsResult.leaveConfirmed),
              ),
              DivineButton(
                label: context.l10n.commonCancel,
                type: DivineButtonType.secondary,
                expanded: true,
                onPressed: onCancel,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
