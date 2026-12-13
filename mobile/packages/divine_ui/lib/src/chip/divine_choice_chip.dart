import 'package:divine_ui/src/theme/vine_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A pill that picks one option out of a group, laid out in a [Wrap] where
/// the options do not fit one row of a segmented control.
///
/// The pill is 40px tall and its tap target reaches 4px above and below it,
/// so a [Wrap] with a `runSpacing` of 0 shows an 8px gap between rows while
/// every chip keeps a 48px tall tap target.
///
/// Example usage:
/// ```dart
/// Wrap(
///   spacing: 8,
///   children: [
///     for (final mode in modes)
///       DivineChoiceChip(
///         label: mode.name,
///         isSelected: mode == current,
///         onSelected: () => choose(mode),
///       ),
///   ],
/// )
/// ```
class DivineChoiceChip extends StatelessWidget {
  /// Creates a Divine design system choice chip.
  const DivineChoiceChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
    super.key,
  });

  /// The option's name.
  final String label;

  /// Whether this option is the chosen one.
  final bool isSelected;

  /// Called when the chip is tapped, or null to disable it.
  final VoidCallback? onSelected;

  /// Height of the visible pill.
  static const pillHeight = 40.0;

  /// How far the tap target reaches above and below the pill.
  static const tapReach = 4.0;

  /// Opacity applied to the chip when [onSelected] is null.
  static const disabledOpacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Opacity(
      opacity: onSelected == null ? disabledOpacity : 1,
      child: Semantics(
        button: true,
        selected: isSelected,
        enabled: onSelected != null,
        label: label,
        onTap: onSelected,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelected,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: tapReach),
            child: Container(
              constraints: const BoxConstraints(minHeight: pillHeight),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.controlSelectedFill
                    : colors.controlFill,
                border: Border.all(
                  color: isSelected
                      ? colors.accentBrand
                      : colors.controlOutline,
                ),
                borderRadius: BorderRadius.circular(pillHeight / 2),
              ),
              // Sized to its label, wherever the chip is placed.
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: VineTheme.labelLargeFont(
                    color: isSelected ? colors.accentBrand : colors.primaryText,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
