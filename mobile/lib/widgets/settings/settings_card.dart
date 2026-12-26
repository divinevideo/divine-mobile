// ABOUTME: The rounded card the inner settings screens group their controls in,
// ABOUTME: with its inset divider and the icon tile that leads its rows.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A rounded card on the settings panel.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    required this.child,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  static const double radius = 24;

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    // A Material so ink from rows inside paints on the card, not behind it.
    return Material(
      color: context.vineColors.groupedCard,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// The hairline between two rows of a [SettingsCard].
class SettingsCardDivider extends StatelessWidget {
  const SettingsCardDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 16,
      endIndent: 16,
      color: context.vineColors.outlineMuted,
    );
  }
}

/// A section title above a [SettingsCard].
class SettingsCardHeader extends StatelessWidget {
  const SettingsCardHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return DivineSectionHeader(
      title,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      showDivider: false,
    );
  }
}

/// What a card is about: an icon tile beside a title and a few lines.
class SettingsCardIntro extends StatelessWidget {
  const SettingsCardIntro({
    required this.icon,
    required this.title,
    required this.body,
    super.key,
  });

  final DivineIconName icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        SettingsIconTile(icon: icon, color: colors.accentPositive, size: 48),
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  title,
                  style: VineTheme.titleMediumFont(color: colors.primaryText),
                ),
                Text(
                  body,
                  style: VineTheme.bodyMediumFont(color: colors.secondaryText),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A rounded tile holding the icon or logo that leads a card row.
class SettingsIconTile extends StatelessWidget {
  const SettingsIconTile({
    required this.icon,
    this.color,
    this.size = defaultSize,
    super.key,
  }) : letter = null;

  /// A tile showing a service's initial, for one whose logo we do not have.
  const SettingsIconTile.letter(
    String this.letter, {
    this.color,
    this.size = defaultSize,
    super.key,
  }) : icon = null;

  /// The side of the tile when no [size] is given.
  static const double defaultSize = 44;

  final DivineIconName? icon;
  final String? letter;

  /// Color of the icon or letter. Defaults to the primary text color.
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? context.vineColors.primaryText;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.vineColors.containerLow,
          borderRadius: BorderRadius.circular(size * 0.36),
        ),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: switch (icon) {
              final icon? => DivineIcon(
                icon: icon,
                size: size * 0.54,
                color: foreground,
              ),
              null => MediaQuery.withNoTextScaling(
                child: Text(
                  letter!,
                  style: VineTheme.titleLargeFont(color: foreground),
                ),
              ),
            },
          ),
        ),
      ),
    );
  }
}
