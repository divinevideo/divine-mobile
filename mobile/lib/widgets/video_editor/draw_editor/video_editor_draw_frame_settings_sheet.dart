// ABOUTME: Animation settings of the draw editor: the gear button above the
// ABOUTME: bottom bar and the sheet that turns frame-by-frame drawing on.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';

/// Opens the animation settings of the draw editor; green while
/// frame-by-frame drawing is on.
class VideoEditorDrawFrameSettingsButton extends StatelessWidget {
  const VideoEditorDrawFrameSettingsButton({super.key});

  Future<void> _open(BuildContext context) async {
    final drawBloc = context.read<VideoEditorDrawBloc>();
    final result = await VineBottomSheet.show<DrawFrameSettings>(
      context: context,
      expanded: false,
      scrollable: false,
      isScrollControlled: true,
      body: VideoEditorDrawFrameSettingsSheet(
        initialSettings: drawBloc.state.frameSettings,
      ),
    );
    if (result == null || !context.mounted) return;
    drawBloc.add(
      VideoEditorDrawFrameSettingsChanged(
        result,
        playhead: VideoEditorScope.of(context).playTimeNotifier.value,
        timeline: DrawFrameTimeline.fromClips(
          context.read<ClipEditorBloc>().state.clips,
          maxOutputDuration: context
              .read<ClipEditorBloc>()
              .state
              .maxOutputDuration,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final frameMode = context.select(
      (VideoEditorDrawBloc b) => b.state.frameMode,
    );
    return DivineIconButton(
      icon: .gear,
      semanticLabel: context.l10n.videoEditorDrawFrameSettingsSemanticLabel,
      size: .small,
      type: frameMode ? .primary : .secondary,
      onPressed: () => _open(context),
    );
  }
}

/// Turns frame-by-frame drawing on and sets how it draws.
///
/// Shown in a [VineBottomSheet]; pops the picked [DrawFrameSettings] on
/// confirm, or `null` on cancel.
class VideoEditorDrawFrameSettingsSheet extends StatefulWidget {
  const VideoEditorDrawFrameSettingsSheet({
    required this.initialSettings,
    super.key,
  });

  /// The settings when the sheet opens.
  final DrawFrameSettings initialSettings;

  @override
  State<VideoEditorDrawFrameSettingsSheet> createState() =>
      _VideoEditorDrawFrameSettingsSheetState();
}

class _VideoEditorDrawFrameSettingsSheetState
    extends State<VideoEditorDrawFrameSettingsSheet> {
  late DrawFrameSettings _settings = widget.initialSettings;

  /// Changes the settings as [change] makes them from the current ones,
  /// which a tap before the next build may already have changed.
  void _update(DrawFrameSettings Function(DrawFrameSettings current) change) =>
      setState(() => _settings = change(_settings));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = _settings;
    final enabled = settings.enabled;
    final numberFormat = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            children: [
              DivineIconButton(
                icon: DivineIconName.x,
                type: DivineIconButtonType.secondary,
                size: DivineIconButtonSize.small,
                semanticLabel: l10n.commonCancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
              Flexible(
                child: Text(
                  l10n.videoEditorDrawFrameSettingsTitle,
                  style: VineTheme.titleMediumFont(
                    color: context.vineColors.primaryText,
                  ),
                ),
              ),
              DivineIconButton(
                icon: DivineIconName.check,
                size: DivineIconButtonSize.small,
                semanticLabel: l10n.videoEditorDoneLabel,
                onPressed: () => Navigator.of(context).pop(settings),
              ),
            ],
          ),
        ),
        Divider(
          height: 2,
          thickness: 2,
          color: context.vineColors.surfaceContainer,
        ),
        // Scrolls under the header rather than running off a small screen at
        // a large text size.
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              top: 8,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            // The sheet body sits on a ColoredBox, which would hide the
            // tiles' ink; a transparent Material gives them a surface.
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  DivineSwitchTile(
                    title: l10n.videoEditorDrawFrameModeLabel,
                    subtitle: l10n.videoEditorDrawFrameModeDescription,
                    value: enabled,
                    onChanged: (value) => _update(
                      (current) => (
                        enabled: value,
                        frameLength: current.frameLength,
                        onionSkinFrames: current.onionSkinFrames,
                      ),
                    ),
                  ),
                  _OptionPicker<DrawFrameLength>(
                    label: l10n.videoEditorDrawFrameLengthLabel,
                    options: DrawFrameLength.values,
                    selected: settings.frameLength,
                    optionLabel: (length) => switch (length.frames) {
                      final frames? => l10n.videoEditorStopMotionFramesCount(
                        frames,
                      ),
                      null => l10n.videoEditorDrawFrameLengthToEnd,
                    },
                    onSelected: enabled
                        ? (length) => _update(
                            (current) => (
                              enabled: current.enabled,
                              frameLength: length,
                              onionSkinFrames: current.onionSkinFrames,
                            ),
                          )
                        : null,
                  ),
                  _OptionPicker<int>(
                    label: l10n.videoEditorDrawOnionSkinLabel,
                    options: VideoEditorConstants.drawOnionSkinFrameOptions,
                    selected: settings.onionSkinFrames,
                    optionLabel: (frames) => frames == 0
                        ? l10n.videoEditorDrawOnionSkinOff
                        : numberFormat.format(frames),
                    onSelected: enabled
                        ? (frames) => _update(
                            (current) => (
                              enabled: current.enabled,
                              frameLength: current.frameLength,
                              onionSkinFrames: frames,
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A labelled row of options to pick one of; dimmed and inert while
/// [onSelected] is null.
class _OptionPicker<T> extends StatelessWidget {
  const _OptionPicker({
    required this.label,
    required this.options,
    required this.selected,
    required this.optionLabel,
    required this.onSelected,
  });

  final String label;
  final List<T> options;
  final T selected;
  final String Function(T option) optionLabel;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final l10n = context.l10n;
    final onSelected = this.onSelected;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Opacity(
        opacity: onSelected == null ? DivineSwitchTile.disabledOpacity : 1,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            ExcludeSemantics(
              child: Text(
                label,
                style: VineTheme.bodyMediumFont(color: colors.primaryText),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.controlFill,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.controlOutline),
              ),
              child: Row(
                children: [
                  for (final option in options)
                    _OptionSegment(
                      label: optionLabel(option),
                      semanticLabel: l10n.videoEditorDrawOptionSemanticLabel(
                        label,
                        optionLabel(option),
                      ),
                      selected: option == selected,
                      onTap: onSelected == null
                          ? null
                          : () => onSelected(option),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionSegment extends StatelessWidget {
  const _OptionSegment({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  /// The smallest tap target of a segment.
  static const double _minTapTarget = 48;

  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Expanded(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        selected: selected,
        label: semanticLabel,
        // An InkWell rather than a bare tap handler, so a keyboard can focus
        // and pick the option too.
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: _minTapTarget),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: selected ? colors.controlSelectedFill : null,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? colors.accentBrand : VineTheme.transparent,
              ),
            ),
            child: ExcludeSemantics(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: VineTheme.labelMediumFont(
                  color: selected ? colors.accentBrand : colors.mutedText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
