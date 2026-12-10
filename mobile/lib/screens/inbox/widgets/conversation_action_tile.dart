// ABOUTME: One row of a conversation actions sheet: icon and label, popping
// ABOUTME: the sheet with its result. Shared by the inbox and group sheets.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A row in a conversation actions sheet that closes the sheet with [result].
///
/// With [onTap] the row runs it instead and leaves the sheet open, for an
/// action that confirms inside the same sheet.
class ConversationActionTile<T> extends StatelessWidget {
  const ConversationActionTile({
    required this.icon,
    required this.label,
    this.result,
    this.onTap,
    this.isDestructive = false,
    this.showDivider = true,
    super.key,
  }) : assert(
         (result == null) != (onTap == null),
         'Give a result to close the sheet with, or an onTap, not both.',
       );

  final DivineIconName icon;
  final String label;

  /// What the sheet returns when this row is tapped.
  final T? result;

  /// Runs instead of closing the sheet.
  final VoidCallback? onTap;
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
        onTap: onTap ?? () => Navigator.of(context).pop(result),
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
