// ABOUTME: Overlay controls for the text editor, including close, done,
// ABOUTME: and the selected text effect's strength and settings.

import 'dart:math';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/text_editor/video_editor_text_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_text_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_toolbar.dart';
import 'package:openvine/widgets/video_editor/video_editor_vertical_slider.dart';

/// Overlay controls for the text editor screen.
///
/// Displays close and done buttons at the top and, while the Effect tab shows
/// a picked effect, its strength slider and settings button on the right.
/// Text has no size control here: it is resized by pinching it on the editor
/// canvas.
///
/// Note: The style bar, font selector and color picker panels are rendered
/// outside the editor in the parent screen to maintain correct editor sizing.
class VideoEditorTextOverlayControls extends StatelessWidget {
  const VideoEditorTextOverlayControls({super.key});

  static const double _effectControlsGap = 8;

  static double _buttonHeight(BuildContext context) =>
      DivineIcon.scaleSize(context, kMinInteractiveDimension);

  static double _toolbarHeight(BuildContext context) =>
      12 + _buttonHeight(context);

  /// Room for the toolbar, the slider and the settings button on top of the
  /// bottom panel.
  static double minHeightWithLookControls(BuildContext context) =>
      MediaQuery.paddingOf(context).top +
      _toolbarHeight(context) +
      kMinInteractiveDimension +
      _buttonHeight(context) +
      2 * _effectControlsGap;

  @override
  Widget build(BuildContext context) {
    final textEditor = VideoTextEditorScope.of(context).editor;
    final isEmpty = context.select(
      (VideoEditorTextBloc bloc) => bloc.state.text.isEmpty,
    );
    final safePadding = MediaQuery.paddingOf(context);

    return Stack(
      fit: .expand,
      children: [
        if (isEmpty)
          GestureDetector(
            behavior: .opaque,
            onTap: textEditor.focusNode.requestFocus,
            child: const IgnorePointer(child: SizedBox.expand()),
          ),
        // Close/Done buttons at the top
        Align(
          alignment: .topCenter,
          child: VideoEditorToolbar(
            closeSemanticLabel: context.l10n
                .videoEditorDiscardToolChangesSemanticLabel(
                  context.l10n.videoEditorTextLabel,
                ),
            doneSemanticLabel: context.l10n
                .videoEditorApplyToolChangesSemanticLabel(
                  context.l10n.videoEditorTextLabel,
                ),
            // This screen paints a fixed 61 % black scrim over everything
            // (`VideoEditorConstants.textEditorBackground`), so the close
            // button cannot follow the palette into light mode.
            closeType: .ghostOverMedia,
            onClose: () => VideoTextEditorScope.of(context).editor.close(),
            onDone: () => VideoTextEditorScope.of(context).editor.done(),
          ),
        ),
        Positioned.fill(
          top: safePadding.top + _toolbarHeight(context),
          right: safePadding.right + 16,
          left: safePadding.left,
          bottom: _effectControlsGap,
          child: const _LookOverlayControls(),
        ),
      ],
    );
  }
}

class _LookOverlayControls extends StatelessWidget {
  const _LookOverlayControls();

  @override
  Widget build(BuildContext context) {
    final (visible, hasSettings, settingsOpen, intensity) = context.select(
      (VideoEditorTextBloc bloc) {
        final state = bloc.state;
        return (
          state.showsLookControls,
          state.effects.lookTakesColor,
          state.isLookSettingsOpen,
          state.effects.lookIntensity,
        );
      },
    );
    if (!visible) return const SizedBox.shrink();

    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final settingsSpace = hasSettings
            ? VideoEditorTextOverlayControls._buttonHeight(context) +
                  VideoEditorTextOverlayControls._effectControlsGap
            : 0.0;
        final sliderArea = max(0.0, constraints.maxHeight - settingsSpace);
        final sliderHeight = min(
          300.0,
          max(kMinInteractiveDimension, sliderArea * 0.8),
        );
        return Stack(
          children: [
            if (sliderArea >= kMinInteractiveDimension)
              Positioned(
                right: 0,
                top: (sliderArea - sliderHeight) / 2,
                child: VideoEditorVerticalSlider(
                  height: sliderHeight,
                  value: intensity,
                  semanticLabel: l10n.videoEditorTextLookStrength,
                  onChanged: (value) {
                    final current = context
                        .read<VideoEditorTextBloc>()
                        .state
                        .effects;
                    VideoTextEditorScope.applyEffects(
                      context,
                      current.withLookIntensity(value),
                    );
                  },
                ),
              ),
            if (hasSettings)
              Positioned(
                bottom: 0,
                right: 0,
                child: DivineIconButton(
                  icon: .slidersHorizontal,
                  size: .small,
                  type: settingsOpen ? .primary : .secondary,
                  tooltip: l10n.videoEditorEffectSettingsOpen,
                  semanticLabel: l10n.videoEditorEffectSettingsOpen,
                  semanticToggled: settingsOpen,
                  onPressed: () => context.read<VideoEditorTextBloc>().add(
                    const VideoEditorTextLookSettingsToggled(),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
