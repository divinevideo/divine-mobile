// ABOUTME: Selection menu bottom sheet with multiple selectable options
// ABOUTME: Returns selected value when option is tapped

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Data class representing a selectable option in the menu.
class VineBottomSheetSelectionOptionData {
  /// Creates a [VineBottomSheetSelectionOptionData].
  const VineBottomSheetSelectionOptionData({
    required this.label,
    required this.value,
    this.leadingIcon,
    this.leadingIconSlashed = false,
    this.description,
    this.semanticIdentifier,
  });

  /// The display text for this option.
  final String label;

  /// Optional short text below [label] that says what the option does.
  final String? description;

  /// Optional stable identifier for UI tests to find this option by, since
  /// its spoken text is translated and includes the [description].
  final String? semanticIdentifier;

  /// The unique value identifier for this option.
  final String value;

  /// Optional icon displayed before the option label.
  final DivineIconName? leadingIcon;

  /// Whether [leadingIcon] is struck through, for an option that turns off
  /// what the icon stands for.
  final bool leadingIconSlashed;
}

/// A bottom sheet menu displaying selectable options with checkmark indicator.
///
/// Use [VineBottomSheetSelectionMenu.show] to display as a modal that returns
/// the selected value when an option is tapped.
///
/// Example:
/// ```dart
/// final selected = await VineBottomSheetSelectionMenu.show(
///   context: context,
///   selectedValue: 'new',
///   options: [
///     VineBottomSheetSelectionOptionData(label: 'New', value: 'new'),
///     VineBottomSheetSelectionOptionData(label: 'Popular', value: 'popular'),
///     VineBottomSheetSelectionOptionData(
///       label: 'Following',
///       value: 'following',
///     ),
///   ],
/// );
/// ```
class VineBottomSheetSelectionMenu {
  /// Shows the selection menu as a modal bottom sheet.
  ///
  /// Returns the selected option's value when tapped, or null if dismissed.
  static Future<String?> show({
    required BuildContext context,
    required List<VineBottomSheetSelectionOptionData> options,
    Widget? title,
    String? selectedValue,
    EdgeInsetsGeometry? headerPadding,
    DivineIconButton? headerLeadingAction,
    DivineIconButton? headerTrailingAction,
  }) {
    return VineBottomSheet.show<String>(
      context: context,
      title: title,
      expanded: false,
      scrollable: false,
      isScrollControlled: true,
      headerPadding: headerPadding,
      headerLeadingAction: headerLeadingAction,
      headerTrailingAction: headerTrailingAction,
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in options)
              _VineBottomSheetSelectionOption(
                label: option.label,
                description: option.description,
                semanticIdentifier: option.semanticIdentifier,
                leadingIcon: option.leadingIcon,
                leadingIconSlashed: option.leadingIconSlashed,
                isSelected: option.value == selectedValue,
                value: option.value,
              ),
          ],
        ),
      ),
    );
  }
}

/// Private selectable option item for use in bottom sheet selection menus.
class _VineBottomSheetSelectionOption extends StatelessWidget {
  const _VineBottomSheetSelectionOption({
    required this.label,
    required this.value,
    this.description,
    this.semanticIdentifier,
    this.leadingIcon,
    this.leadingIconSlashed = false,
    this.isSelected = false,
  });

  final String label;
  final String? description;
  final String? semanticIdentifier;
  final String value;
  final DivineIconName? leadingIcon;
  final bool leadingIconSlashed;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    // Pop from inside the sheet: the opener may be unmounted by now, and its
    // nearest navigator need not be the one the sheet opened on.
    void onTap() => Navigator.of(context).pop(value);

    return Semantics(
      identifier: semanticIdentifier,
      button: true,
      // Read the way merged semantics would join the two lines.
      label: description == null ? label : '$label\n$description',
      selected: isSelected,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: isSelected
            ? context.vineColors.surfaceContainer
            : VineTheme.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            // A description wraps onto more lines at large text sizes, so
            // the row grows with it instead of clipping.
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                if (leadingIcon case final leadingIcon?)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: _LeadingIcon(
                      icon: leadingIcon,
                      slashed: leadingIconSlashed,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        label,
                        style: VineTheme.titleMediumFont(
                          color: context.vineColors.onSurface,
                        ),
                      ),
                      if (description case final description?)
                        Text(
                          description,
                          style: VineTheme.bodyMediumFont(
                            color: context.vineColors.secondaryText,
                          ),
                        ),
                    ],
                  ),
                ),
                if (isSelected)
                  DivineIcon(
                    icon: .check,
                    color: context.vineColors.accentPositive,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The icon before an option's label, struck through when [slashed].
class _LeadingIcon extends StatelessWidget {
  const _LeadingIcon({required this.icon, required this.slashed});

  final DivineIconName icon;
  final bool slashed;

  @override
  Widget build(BuildContext context) {
    final color = context.vineColors.onSurface;
    final child = DivineIcon(icon: icon, color: color);
    if (!slashed) return child;
    return DivineIconSlash(slashed: true, color: color, child: child);
  }
}
