// ABOUTME: A row of the list info sheet that names a choice and opens the
// ABOUTME: picker that changes it.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart'
    show InkWell, Material, MaterialType;

/// A [label] over the current [value], opening a picker when tapped.
class ListInfoPickerRow extends StatelessWidget {
  /// Creates the row.
  const ListInfoPickerRow({
    required this.label,
    required this.value,
    required this.isEnabled,
    required this.onTap,
    this.preview,
    super.key,
  });

  /// What the row chooses.
  final String label;

  /// What is chosen now.
  final String value;

  /// Whether the choice can change. A disabled row is dimmed and inert.
  final bool isEnabled;

  /// Opens the picker.
  final VoidCallback onTap;

  /// A picture of the choice, before the text. Decorative.
  final Widget? preview;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final preview = this.preview;
    return Opacity(
      opacity: isEnabled ? 1 : DivineSwitchTile.disabledOpacity,
      child: Semantics(
        button: true,
        enabled: isEnabled,
        label: label,
        value: value,
        // excludeSemantics drops the child subtree, the InkWell's tap action
        // with it, so the action is declared again here.
        onTap: isEnabled ? onTap : null,
        excludeSemantics: true,
        // An InkWell takes keyboard focus and activation, which a bare tap
        // detector cannot. The sheet paints its surface with a ColoredBox,
        // which would hide the ink; its own Material puts the ink back on top.
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: isEnabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                spacing: 12,
                children: [
                  ?preview,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Text(
                          label,
                          style: VineTheme.labelSmallFont(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Row(
                          spacing: 16,
                          children: [
                            Expanded(
                              child: Text(
                                value,
                                style: VineTheme.titleMediumFont(
                                  color: colors.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DivineIcon(
                              icon: DivineIconName.caretRight,
                              color: colors.accentPositive,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
