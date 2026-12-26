// ABOUTME: Segmented tabs at the top of a text editor panel, such as Solid |
// ABOUTME: Gradient in the color panel and Format | Effect | Outline | Shadow
// ABOUTME: in the style panel; a dot marks a tab whose setting is in use.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One tab of a [VideoEditorTextPanelTabs].
@immutable
class VideoEditorTextPanelTab<T> {
  /// Creates a tab that stands for [value] and shows [label].
  const VideoEditorTextPanelTab({
    required this.value,
    required this.label,
    this.marked = false,
    this.semanticValue,
  });

  /// The value the tabs report when this one is picked.
  final T value;

  /// The text shown on the tab.
  final String label;

  /// Whether a dot after the label marks the tab, such as one whose setting
  /// the text uses. Pair it with a [semanticValue] that says so.
  final bool marked;

  /// What screen readers announce as the tab's state.
  final String? semanticValue;
}

/// A row of tabs sharing the full width, the picked one tinted and outlined.
///
/// Every tab is at least 48 dp tall, and grows with a label that wraps at a
/// large text size.
class VideoEditorTextPanelTabs<T> extends StatelessWidget {
  /// Creates the tabs, with [selected] picked.
  const VideoEditorTextPanelTabs({
    required this.tabs,
    required this.selected,
    required this.onSelected,
    this.semanticLabel,
    super.key,
  }) : assert(tabs.length >= 2, 'Tabs need at least two to pick from');

  /// The tabs, in the order they are shown.
  final List<VideoEditorTextPanelTab<T>> tabs;

  /// The value of the picked tab.
  final T selected;

  /// Called with the value of a tab picked while another one is.
  final ValueChanged<T> onSelected;

  /// What screen readers announce for the tabs as a whole.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.controlFill,
          borderRadius: BorderRadius.circular(_Tab.radius),
          border: Border.all(color: colors.controlOutline),
        ),
        // Every tab as tall as the tallest, so a picked tab's outline still
        // fills the row when another tab's label wraps.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              for (final tab in tabs)
                _Tab(
                  tab: tab,
                  selected: tab.value == selected,
                  onTap: () => onSelected(tab.value),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab<T> extends StatelessWidget {
  const _Tab({required this.tab, required this.selected, required this.onTap});

  /// The accessibility floor for a tap target.
  static const double _minTapTarget = 48;

  /// The corner radius of the tabs and of the row around them.
  static const double radius = 10;

  final VideoEditorTextPanelTab<T> tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    // Picking the tab in use changes nothing.
    final onTap = selected ? null : this.onTap;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: tab.label,
        value: tab.semanticValue,
        onTap: onTap,
        child: GestureDetector(
          excludeFromSemantics: true,
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            constraints: const BoxConstraints(minHeight: _minTapTarget),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? colors.controlSelectedFill : null,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: selected ? colors.accentBrand : VineTheme.transparent,
              ),
            ),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Flexible(
                    child: Text(
                      tab.label,
                      textAlign: TextAlign.center,
                      style: VineTheme.labelMediumFont(
                        color: selected ? colors.accentBrand : colors.mutedText,
                      ),
                    ),
                  ),
                  if (tab.marked) const _Mark(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The dot after the label of a [VideoEditorTextPanelTab.marked] tab.
class _Mark extends StatelessWidget {
  const _Mark();

  static const double _size = 6;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.vineColors.accentBrand,
        shape: BoxShape.circle,
      ),
      child: const SizedBox.square(dimension: _size),
    );
  }
}
