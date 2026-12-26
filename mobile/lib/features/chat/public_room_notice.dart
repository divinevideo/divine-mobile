// ABOUTME: Public-room disclosure shown once, above the room list in Messages.
// ABOUTME: Closing it is remembered by PublicRoomNoticeCubit.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

class PublicRoomNotice extends StatelessWidget {
  const PublicRoomNotice({
    required this.onDismissed,
    this.isTest = true,
    super.key,
  });
  final bool isTest;

  /// Called when the person closes the notice.
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.all(16),
    padding: const EdgeInsetsDirectional.only(start: 12),
    decoration: BoxDecoration(
      color: context.vineColors.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: DivineIcon(
            icon: DivineIconName.globe,
            size: 20,
            color: context.vineColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              isTest
                  ? context.l10n.messagesPublicTestDisclosure
                  : context.l10n.messagesPublicRoomsDisclosure,
              style: VineTheme.bodySmallFont(
                color: context.vineColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        DivineIconButton(
          icon: DivineIconName.x,
          type: DivineIconButtonType.ghostSecondary,
          size: DivineIconButtonSize.small,
          backgroundColor: VineTheme.transparent,
          foregroundColor: context.vineColors.onSurfaceVariant,
          showShadow: false,
          semanticLabel: context.l10n.commonClose,
          onPressed: onDismissed,
        ),
      ],
    ),
  );
}
