// ABOUTME: The bar under the split-screen layouts: how many clips they hold,
// ABOUTME: between the buttons for the border's gap and colour

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/split_screen_layout/split_screen_layout_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/widgets/color_swatch_button.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_keyboard_target.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_picker_sheet.dart';

/// What the bar shows in place of the clip counts.
enum SplitScreenBorderTool { gap, color }

/// The clip counts to pick from, between a button for the gap and one for the
/// border colour, each of which puts its control in their place and back.
class SplitScreenLayoutBar extends StatelessWidget {
  const SplitScreenLayoutBar({
    required this.openTool,
    required this.onToolChanged,
    super.key,
  });

  /// Side of a button, and height of what lies between them.
  static const double _controlHeight = 56;

  /// The tool in place of the clip counts, or `null` for the counts.
  final SplitScreenBorderTool? openTool;
  final ValueChanged<SplitScreenBorderTool?> onToolChanged;

  void _toggle(SplitScreenBorderTool tool) =>
      onToolChanged(openTool == tool ? null : tool);

  @override
  Widget build(BuildContext context) {
    final borderColor = context.select(
      (SplitScreenLayoutCubit cubit) => cubit.state.borderColor,
    );
    return Padding(
      padding: const .symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          _ToolButton(
            label: context.l10n.videoEditorLayoutGapLabel,
            isOpen: openTool == .gap,
            onTap: () => _toggle(.gap),
            iconBuilder: (color) =>
                DivineIcon(icon: .slidersHorizontal, color: color),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(
                milliseconds: 150,
              ).autoReduceMotion(context),
              layoutBuilder: (current, previous) => Stack(
                alignment: .topCenter,
                children: [...previous, ?current],
              ),
              child: switch (openTool) {
                null => const _ClipCounts(),
                .gap => const _GapSlider(),
                .color => const _BorderColors(),
              },
            ),
          ),
          _ToolButton(
            label: context.l10n.videoEditorChromaKeyBackgroundColor,
            semanticLabel: context.l10n.videoEditorLayoutBorderColorLabel,
            isOpen: openTool == .color,
            onTap: () => _toggle(.color),
            iconBuilder: (color) => Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: .circle,
                color: borderColor,
                border: .all(width: 2, color: color.withValues(alpha: 0.4)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A round button over its name, filled in while its tool is open.
class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.label,
    required this.isOpen,
    required this.onTap,
    required this.iconBuilder,
    this.semanticLabel,
  });

  final String label;

  /// What a screen reader says instead of [label].
  final String? semanticLabel;

  final bool isOpen;
  final VoidCallback onTap;

  /// Builds the icon in the color that reads on the button.
  final Widget Function(Color color) iconBuilder;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      button: true,
      toggled: isOpen,
      label: semanticLabel ?? label,
      onTap: onTap,
      child: SplitScreenKeyboardTarget(
        onActivate: onTap,
        builder: (context, {required isFocused}) => ExcludeSemantics(
          child: GestureDetector(
            behavior: .opaque,
            onTap: onTap,
            child: SizedBox(
              width: 68,
              child: Column(
                mainAxisSize: .min,
                spacing: 6,
                children: [
                  AnimatedContainer(
                    duration: const Duration(
                      milliseconds: 150,
                    ).autoReduceMotion(context),
                    width: SplitScreenLayoutBar._controlHeight,
                    height: SplitScreenLayoutBar._controlHeight,
                    alignment: .center,
                    decoration: BoxDecoration(
                      shape: .circle,
                      color: isOpen ? colors.primaryText : _track(context),
                      border: isFocused
                          ? .all(width: 2, color: colors.accentPositive)
                          : null,
                    ),
                    child: iconBuilder(
                      isOpen ? colors.surfaceContainerHigh : colors.primaryText,
                    ),
                  ),
                  _Caption(label, isHighlighted: isOpen),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small round button in the look of the bar's, for Close above the layouts.
class SplitScreenRoundButton extends StatelessWidget {
  const SplitScreenRoundButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    super.key,
  });

  final DivineIconName icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: SplitScreenKeyboardTarget(
        onActivate: onTap,
        builder: (context, {required isFocused}) => GestureDetector(
          behavior: .opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: kMinInteractiveDimension,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                alignment: .center,
                decoration: BoxDecoration(
                  shape: .circle,
                  border: isFocused
                      ? .all(width: 2, color: context.vineColors.accentPositive)
                      : null,
                  color: _track(context),
                ),
                child: DivineIcon(
                  icon: icon,
                  size: 20,
                  color: context.vineColors.primaryText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The ground of the controls, a step off the screen's in either appearance.
Color _track(BuildContext context) =>
    context.vineColors.primaryText.withValues(alpha: 0.1);

/// One line under a control, shrunk where the name is longer than the control
/// is wide.
class _Caption extends StatelessWidget {
  const _Caption(this.text, {this.isHighlighted = false});

  final String text;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: FittedBox(
        fit: .scaleDown,
        child: Text(
          text,
          style: VineTheme.labelMediumFont(
            color: isHighlighted ? colors.primaryText : colors.secondaryText,
          ),
        ),
      ),
    );
  }
}

/// Two, three or four clips, on a pill with a knob on the one in use.
class _ClipCounts extends StatelessWidget {
  const _ClipCounts();

  /// Small enough to leave each count 48 dp on a 320 dp wide screen.
  static const double _padding = 4;
  static const double _segmentWidth = 52;

  @override
  Widget build(BuildContext context) {
    const counts = SplitScreenLayoutPreset.cellCounts;
    final selected = context.select(
      (SplitScreenLayoutCubit cubit) => cubit.state.preset.cellCount,
    );
    final colors = context.vineColors;
    return Semantics(
      container: true,
      label: context.l10n.libraryTabClips,
      child: Column(
        mainAxisSize: .min,
        spacing: 6,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: counts.length * _segmentWidth + 2 * _padding,
            ),
            height: SplitScreenLayoutBar._controlHeight,
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: _track(context),
            ),
            child: Stack(
              fit: .expand,
              children: [
                Padding(
                  padding: const .all(_padding),
                  child: AnimatedAlign(
                    duration: const Duration(
                      milliseconds: 200,
                    ).autoReduceMotion(context),
                    curve: Curves.easeOutCubic,
                    alignment: AlignmentDirectional(
                      2 * counts.indexOf(selected) / (counts.length - 1) - 1,
                      0,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1 / counts.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: const StadiumBorder(),
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                  ),
                ),
                // As high as the pill, for a finger.
                Padding(
                  padding: const .symmetric(horizontal: _padding),
                  child: Row(
                    children: [
                      for (final count in counts)
                        Expanded(
                          child: _ClipCount(
                            count: count,
                            isSelected: count == selected,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ExcludeSemantics(child: _Caption(context.l10n.libraryTabClips)),
        ],
      ),
    );
  }
}

class _ClipCount extends StatelessWidget {
  const _ClipCount({required this.count, required this.isSelected});

  final int count;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    void select() =>
        context.read<SplitScreenLayoutCubit>().clipCountSelected(count);
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: SplitScreenKeyboardTarget(
        onActivate: select,
        builder: (context, {required isFocused}) => GestureDetector(
          behavior: .opaque,
          onTap: select,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: StadiumBorder(
                side: isFocused
                    ? BorderSide(width: 2, color: colors.accentPositive)
                    : BorderSide.none,
              ),
            ),
            child: Center(
              child: MediaQuery.withNoTextScaling(
                child: Text(
                  '$count',
                  style: VineTheme.titleLargeFont(
                    color: isSelected
                        ? colors.surfaceContainerHigh
                        : colors.secondaryText,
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

class _GapSlider extends StatelessWidget {
  const _GapSlider();

  @override
  Widget build(BuildContext context) {
    final gap = context.select(
      (SplitScreenLayoutCubit cubit) => cubit.state.gap,
    );
    return Container(
      height: SplitScreenLayoutBar._controlHeight,
      padding: const .symmetric(horizontal: 16),
      alignment: .center,
      child: DivineSlider(
        value: gap,
        max: SplitScreenLayoutGeometry.maxGap,
        semanticLabel: context.l10n.videoEditorLayoutGapLabel,
        onChanged: context.read<SplitScreenLayoutCubit>().gapChanged,
      ),
    );
  }
}

/// The editor's palette behind a tile for any other colour, fading out at
/// both ends rather than being cut off beside the buttons.
class _BorderColors extends StatelessWidget {
  const _BorderColors();

  static const double _swatchSize = 36;
  static const double _spacing = 14;

  /// Half of what lies between two swatches belongs to each, and all of what
  /// lies above and below them.
  static const EdgeInsets _hitPadding = .symmetric(
    horizontal: _spacing / 2,
    vertical: (SplitScreenLayoutBar._controlHeight - _swatchSize) / 2,
  );

  /// How much of either end fades, which the first and last swatch keep clear.
  static const double _fade = 16;

  @override
  Widget build(BuildContext context) {
    final borderColor = context.select(
      (SplitScreenLayoutCubit cubit) => cubit.state.borderColor,
    );
    final cubit = context.read<SplitScreenLayoutCubit>();
    final colors = context.vineColors;
    final outline = colors.primaryText.withValues(alpha: 0.4);
    final isOnPalette = VideoEditorConstants.colors.any(
      (color) => color.toARGB32() == borderColor.toARGB32(),
    );
    return Semantics(
      container: true,
      label: context.l10n.videoEditorLayoutBorderColorLabel,
      child: SizedBox(
        height: SplitScreenLayoutBar._controlHeight,
        child: ShaderMask(
          blendMode: .dstIn,
          shaderCallback: (bounds) {
            final stop = _fade / bounds.width;
            return LinearGradient(
              colors: const [
                VineTheme.transparent,
                VineTheme.whiteText,
                VineTheme.whiteText,
                VineTheme.transparent,
              ],
              stops: [0, stop, 1 - stop, 1],
            ).createShader(bounds);
          },
          child: ListView(
            scrollDirection: .horizontal,
            padding: const .symmetric(horizontal: _fade - _spacing / 2),
            itemExtent: _swatchSize + _spacing,
            children: [
              _KeyboardSwatch(
                onTap: () => _pickAnyColor(context, borderColor),
                child: ColorSwatchButton(
                  hitPadding: _hitPadding,
                  color: isOnPalette ? _track(context) : borderColor,
                  isSelected: !isOnPalette,
                  semanticLabel: context.l10n
                      .videoEditorColorPickerSwatchSemanticLabel(
                        context.l10n.videoEditorColorPickerSemanticLabel,
                        ColorSwatchButton.rgbSemanticLabel(
                          context,
                          borderColor,
                        ),
                      ),
                  onTap: () => _pickAnyColor(context, borderColor),
                  child: DivineIcon(
                    icon: .paintBrush,
                    size: 20,
                    color: isOnPalette
                        ? colors.primaryText
                        : switch (ThemeData.estimateBrightnessForColor(
                            borderColor,
                          )) {
                            .light => VineTheme.onPrimary,
                            .dark => VineTheme.whiteText,
                          },
                  ),
                ),
              ),
              for (final color in VideoEditorConstants.colors)
                _KeyboardSwatch(
                  onTap: () => cubit.borderColorChanged(color),
                  child: ColorSwatchButton(
                    hitPadding: _hitPadding,
                    color: color,
                    isSelected: color.toARGB32() == borderColor.toARGB32(),
                    borderColor: outline,
                    semanticLabel: ColorSwatchButton.rgbSemanticLabel(
                      context,
                      color,
                    ),
                    onTap: () => cubit.borderColorChanged(color),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAnyColor(BuildContext context, Color current) async {
    final cubit = context.read<SplitScreenLayoutCubit>();
    // A finger already down when Done was tapped gets here past the overlay,
    // and the finished layout would close the sheet instead of its screen.
    if (cubit.state.isApplying) return;
    final picked = await showFullColorPicker(context, initialColor: current);
    if (picked == null || cubit.isClosed) return;
    cubit.borderColorChanged(picked);
  }
}

/// Lets a keyboard press the color swatch [child], ringed while it has focus.
class _KeyboardSwatch extends StatelessWidget {
  const _KeyboardSwatch({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SplitScreenKeyboardTarget(
      onActivate: onTap,
      builder: (context, {required isFocused}) => DecoratedBox(
        position: .foreground,
        decoration: BoxDecoration(
          shape: .circle,
          border: isFocused
              ? .all(width: 2, color: context.vineColors.accentPositive)
              : null,
        ),
        child: child,
      ),
    );
  }
}
