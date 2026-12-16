import 'package:divine_ui/src/icon/divine_icon.dart';
import 'package:divine_ui/src/list_tile/divine_list_item.dart';
import 'package:divine_ui/src/theme/vine_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A navigational settings row: leading icon, label, optional supporting copy,
/// and a trailing affordance.
///
/// Every settings screen used to carry its own private copy of this tile, each
/// drifting slightly in icon colour, subtitle size, and caret colour. This is
/// the one shape they all collapse to.
///
/// Example usage:
/// ```dart
/// DivineListTile(
///   icon: DivineIconName.bellSimple,
///   title: 'Notifications',
///   subtitle: 'Choose what you get pinged about',
///   onTap: () => context.push(NotificationSettingsScreen.path),
/// )
/// ```
class DivineListTile extends StatelessWidget {
  /// Creates a Divine design system settings row.
  ///
  /// Supply exactly one of [icon] (the design-system icon set) or [leading]
  /// (an escape hatch for rows whose glyph has no design-system counterpart
  /// yet).
  const DivineListTile({
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.leading,
    this.iconColor,
    this.titleColor,
    this.trailingIcon = DivineIconName.caretRight,
    this.trailingIconSize = 24,
    this.trailingColor,
    this.semanticIdentifier,
    super.key,
  }) : assert(
         icon == null || leading == null,
         'Pass either icon or leading, not both',
       );

  /// Minimum row height, so a title-only row still reads as a tap target.
  static const minHeight = 64.0;

  /// Primary label for the row.
  final String title;

  /// Stable `Semantics(identifier:)` value used as a UI-test anchor.
  ///
  /// Settings rows are otherwise only addressable by their title and
  /// subtitle copy, which is localized and changes often. The identifier is
  /// never announced and does not replace the row's accessible name.
  final String? semanticIdentifier;

  /// Optional supporting copy shown beneath [title].
  final String? subtitle;

  /// Design-system icon shown at the start of the row.
  final DivineIconName? icon;

  /// Arbitrary leading widget, for glyphs the design-system set does not cover.
  final Widget? leading;

  /// Overrides the leading icon's colour. Ignored when [leading] is used.
  final Color? iconColor;

  /// Overrides the title colour — for destructive or warning rows.
  final Color? titleColor;

  /// Trailing affordance. Defaults to the forward caret; rows that leave the
  /// app pass [DivineIconName.arrowUpRight]. Pass `null` for rows that act in
  /// place rather than navigate — the picker sheets, where a caret would
  /// promise a screen that never opens.
  final DivineIconName? trailingIcon;

  /// Size of the trailing affordance.
  final double trailingIconSize;

  /// Overrides the trailing icon color.
  ///
  /// Defaults to [VineThemeColors.accentBrand] in the spacious layout, which
  /// sits on an adaptive app surface, and to [VineTheme.primary] otherwise.
  final Color? trailingColor;

  /// Called when the row is tapped. A null callback disables the row.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final leadingWidget =
        leading ??
        (icon == null
            ? null
            : DivineIcon(
                icon: icon!,
                color: iconColor ?? colors.onSurfaceVariant,
              ));
    final spacious = DivineListStyle.layoutOf(context) == .spacious;
    final trailingWidget = trailingIcon == null
        ? null
        : DivineIcon(
            icon: trailingIcon!,
            color:
                trailingColor ??
                (spacious ? colors.accentBrand : VineTheme.primary),
            size: trailingIconSize,
          );
    final tile = spacious
        ? DivineListItem(
            title: title,
            subtitle: subtitle,
            leading: leadingWidget,
            trailing: trailingWidget,
            titleColor: titleColor,
            onTap: onTap,
          )
        : _CompactListTile(
            title: title,
            subtitle: subtitle,
            leading: leadingWidget,
            trailing: trailingWidget,
            titleColor: titleColor,
            onTap: onTap,
          );

    final identifier = semanticIdentifier;
    if (identifier == null) return tile;

    // Wrap rather than exclude so the row keeps announcing its title and
    // subtitle and only gains the anchor.
    return Semantics(identifier: identifier, child: tile);
  }
}

class _CompactListTile extends StatelessWidget {
  const _CompactListTile({
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.trailing,
    required this.titleColor,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final Color? titleColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return ListTile(
      minTileHeight: DivineListTile.minHeight,
      leading: leading,
      title: Text(
        title,
        style: VineTheme.titleMediumFont(
          color: titleColor ?? colors.primaryText,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: VineTheme.bodySmallFont(color: colors.onSurfaceVariant),
            ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

/// A group label separating runs of [DivineListTile]s.
///
/// Uppercase and green in the [DivineListLayout.compact] layout; muted and in
/// the caller's own case in the [DivineListLayout.spacious] one.
class DivineSectionHeader extends StatelessWidget {
  /// Creates a Divine design system section header.
  const DivineSectionHeader(
    this.title, {
    this.padding,
    this.showDivider = true,
    super.key,
  });

  /// Default spacing, sized for an unpadded list.
  static const defaultPadding = EdgeInsets.fromLTRB(16, 24, 16, 8);

  /// The group label, in sentence case. The compact layout uppercases it on
  /// render; the spacious one shows it as written.
  final String title;

  /// Overrides [defaultPadding] in the compact layout. The spacious layout
  /// keeps only its horizontal part and takes the vertical spacing from
  /// [spaciousPadding].
  ///
  /// A list that already pads its own horizontal edges passes a padding with
  /// no horizontal component, so the inset is not applied twice.
  final EdgeInsetsGeometry? padding;

  /// Whether the [DivineListLayout.spacious] layout draws a line under the
  /// label. Turn it off above a card, whose own edge separates the two.
  final bool showDivider;

  /// Spacing in the [DivineListLayout.spacious] layout.
  static const spaciousPadding = EdgeInsets.fromLTRB(16, 32, 16, 12);

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    if (DivineListStyle.layoutOf(context) == .spacious) {
      return _SpaciousSectionHeader(
        title: title,
        padding: padding,
        showDivider: showDivider,
      );
    }
    return Padding(
      padding: padding ?? defaultPadding,
      child: Text(
        title.toUpperCase(),
        style: VineTheme.labelMediumFont(
          color: colors.accentBrand,
        ).copyWith(letterSpacing: 1.2),
      ),
    );
  }
}

class _SpaciousSectionHeader extends StatelessWidget {
  const _SpaciousSectionHeader({
    required this.title,
    required this.showDivider,
    this.padding,
  });

  final String title;
  final bool showDivider;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    // A list that pads its own edges passes a padding with no horizontal
    // inset; keep its horizontal component and use the spacious vertical one.
    final callerPadding = padding?.resolve(Directionality.of(context));
    const spacious = DivineSectionHeader.spaciousPadding;
    final resolved = callerPadding == null
        ? spacious
        : EdgeInsets.fromLTRB(
            callerPadding.left,
            spacious.top,
            callerPadding.right,
            spacious.bottom,
          );
    // Full width even in a start-aligned column, so the divider spans the row.
    return Semantics(
      header: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: showDivider
              ? Border(bottom: BorderSide(color: colors.surface))
              : null,
        ),
        child: Padding(
          padding: resolved,
          child: SizedBox(
            width: double.infinity,
            child: Text(
              title,
              style: VineTheme.labelLargeFont(color: colors.mutedText),
            ),
          ),
        ),
      ),
    );
  }
}
