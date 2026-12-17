// ABOUTME: Messages/Notifications segmented toggle for the inbox screen.
// ABOUTME: Labels the shared SegmentedToggle and adds unread counts per tab.

import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/segmented_toggle.dart';

/// The two tabs available in the inbox segmented toggle.
enum InboxTab { messages, notifications }

/// Duration of the shared-axis transition between the inbox panes, in
/// `inbox_view.dart`. The toggle's pill starts with it and settles a little
/// later, over [SegmentedToggle.transitionDuration].
const Duration kInboxTabTransitionDuration = Duration(milliseconds: 200);

/// A segmented toggle that switches between Messages and Notifications.
class InboxSegmentedToggle extends StatelessWidget {
  const InboxSegmentedToggle({
    required this.selected,
    required this.onChanged,
    this.notificationCount = 0,
    this.messageCount = 0,
    super.key,
  });

  final InboxTab selected;
  final ValueChanged<InboxTab> onChanged;
  final int notificationCount;
  final int messageCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SegmentedToggle<InboxTab>(
        segments: [
          ToggleSegment(
            value: InboxTab.notifications,
            label: context.l10n.settingsNotifications,
            badgeCount: notificationCount,
          ),
          ToggleSegment(
            value: InboxTab.messages,
            label: context.l10n.inboxMessagesTab,
            badgeCount: messageCount,
          ),
        ],
        selected: selected,
        onChanged: onChanged,
      ),
    );
  }
}
