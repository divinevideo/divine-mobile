import 'package:divine_ui/src/theme/vine_theme.dart';
import 'package:material_ui/material_ui.dart';

/// How the Divine list rows below a [DivineListStyle] lay out their content.
enum DivineListLayout {
  /// Material's `ListTile`: leading and trailing centred on the row.
  ///
  /// The default, and what the editor and recorder sheets use.
  compact,

  /// The design system's list item, as on the settings screens: generous
  /// padding, the leading icon level with the title, the trailing control at
  /// the bottom, and a divider under every row.
  spacious,
}

/// Sets the [DivineListLayout] for the `DivineListTile`s, `DivineSwitchTile`s,
/// `DivineSelectableRow`s and `DivineSectionHeader`s below it.
class DivineListStyle extends InheritedWidget {
  /// Applies [layout] to the Divine list rows in [child].
  const DivineListStyle({
    required this.layout,
    required super.child,
    super.key,
  });

  /// The layout the rows below use.
  final DivineListLayout layout;

  /// The layout set by the nearest [DivineListStyle], or
  /// [DivineListLayout.compact] when there is none.
  static DivineListLayout layoutOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DivineListStyle>()?.layout ??
      DivineListLayout.compact;

  @override
  bool updateShouldNotify(DivineListStyle oldWidget) =>
      layout != oldWidget.layout;
}

/// A row in the [DivineListLayout.spacious] layout.
///
/// The leading widget sits level with the title rather than centred on the
/// row, so a two-line subtitle does not pull the icon away from the label it
/// belongs to. The trailing control sits at the bottom of the row.
class DivineListItem extends StatelessWidget {
  /// Creates a spacious list row.
  const DivineListItem({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.titleColor,
    this.enabled = true,
    this.showDivider = true,
    super.key,
  });

  /// Space around the row's content.
  static const padding = EdgeInsets.symmetric(horizontal: 16, vertical: 20);

  /// Space between the leading widget, the copy and the trailing control.
  static const gap = 20.0;

  /// Height of the title's line, which the leading widget is centred on.
  static const titleLineHeight = 24.0;

  /// Primary label for the row.
  final String title;

  /// Optional supporting copy shown beneath [title].
  final String? subtitle;

  /// Shown at the start of the row, level with the title.
  final Widget? leading;

  /// Shown at the end of the row, at its bottom.
  final Widget? trailing;

  /// Called when the row is tapped. A null callback leaves it inert.
  final VoidCallback? onTap;

  /// Overrides the title colour — for destructive or warning rows.
  final Color? titleColor;

  /// Whether the row can be used. A disabled row is dimmed, ignores taps and
  /// is announced as unavailable.
  final bool enabled;

  /// Opacity of a row that is not [enabled].
  static const disabledOpacity = 0.5;

  /// Whether to draw the divider under the row. Turn it off when the row is
  /// the head of a larger block that draws its own divider at its foot.
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final leading = this.leading;
    final trailing = this.trailing;
    final subtitle = this.subtitle;
    final onTap = enabled ? this.onTap : null;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: showDivider
            ? Border(
                // A hairline in the page colour, as the design system's
                // divider.
                bottom: BorderSide(color: colors.surface),
              )
            : null,
      ),
      child: InkWell(
        onTap: onTap,
        child: Semantics(
          button: onTap != null,
          enabled: enabled,
          child: Opacity(
            opacity: enabled ? 1 : disabledOpacity,
            child: Padding(
              padding: padding,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    if (leading != null)
                      Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: titleLineHeight,
                          ),
                          child: Center(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: leading,
                          ),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          Text(
                            title,
                            style: VineTheme.titleMediumFont(
                              color: titleColor ?? colors.primaryText,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle,
                              style: VineTheme.bodyMediumFont(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (trailing != null)
                      Align(alignment: Alignment.bottomRight, child: trailing),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
