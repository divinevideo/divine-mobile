// ABOUTME: The sheet where a creator picks how an audio visualizer looks and
// ABOUTME: moves, for a new one or to change one.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/utils/audio_band_energies.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_carousel.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_picker_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';

/// Opens the visualizer sheet and resolves with what the creator picked, or
/// `null` when they closed it.
///
/// Starts from [initial] when it changes a visualizer already on the canvas,
/// and from the default look for a new one. It shows the styles on the picture
/// at [picturePath], moving with the sound [soundLevels] reads.
Future<AudioVisualizerLayerData?> showAudioVisualizerSheet(
  BuildContext context, {
  AudioVisualizerLayerData? initial,
  String? picturePath,
  VideoEditorAudioVisualizerCubit? soundLevels,
}) {
  return VineBottomSheet.show<AudioVisualizerLayerData>(
    context: context,
    // The sheet builds its own header, whose check button returns the pick.
    showHeader: false,
    showDragHandle: false,
    expanded: false,
    scrollable: false,
    isScrollControlled: true,
    body: AudioVisualizerSheet(
      initial: initial,
      picturePath: picturePath,
      soundLevels: soundLevels,
    ),
  );
}

/// Lets the creator swipe through the styles and set how the picked one looks
/// while it plays, then pops with the result.
class AudioVisualizerSheet extends StatefulWidget {
  const AudioVisualizerSheet({
    this.initial,
    this.picturePath,
    this.soundLevels,
    super.key,
  });

  /// The visualizer being changed, or `null` for a new one.
  final AudioVisualizerLayerData? initial;

  /// The picture of the video to show the styles on, if there is one.
  final String? picturePath;

  /// Reads the sound of the edited video for the preview; `null` previews a
  /// sample beat.
  final VideoEditorAudioVisualizerCubit? soundLevels;

  @override
  State<AudioVisualizerSheet> createState() => _AudioVisualizerSheetState();
}

class _AudioVisualizerSheetState extends State<AudioVisualizerSheet> {
  /// Space between the styles, the colors and the settings.
  static const double _sectionSpacing = 28;

  late AudioVisualizerLayerData _data =
      widget.initial ?? const AudioVisualizerLayerData();

  /// The setting the slider sets, kept while a style without it is picked.
  _Setting _setting = .density;

  Future<void> _pickCustomColor() async {
    final color = await showFullColorPicker(context, initialColor: _data.color);
    if (color == null || !mounted) return;
    setState(() => _data = _data.copyWith(color: color));
  }

  void _update(AudioVisualizerLayerData data) {
    if (data == _data) return;
    setState(() => _data = data);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        VineBottomSheetHeader(
          showDivider: false,
          title: Text(l10n.videoEditorAudioVisualizerLabel),
          leadingAction: DivineIconButton(
            icon: .x,
            type: .secondary,
            size: .small,
            semanticLabel: l10n.commonClose,
            onPressed: () => Navigator.of(context).pop(),
          ),
          trailingAction: DivineIconButton(
            icon: .check,
            size: .small,
            semanticLabel: widget.initial == null
                ? l10n.videoEditorAudioVisualizerAdd
                : l10n.videoEditorDoneLabel,
            onPressed: () => Navigator.of(context).pop(_data),
          ),
        ),
        // Scrolls under the header on a short screen.
        Flexible(
          child: SingleChildScrollView(
            padding: const .only(top: 8, bottom: 24),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                AudioVisualizerCarousel(
                  data: _data,
                  onStyleSelected: (style) =>
                      _update(_data.copyWith(style: style)),
                  picturePath: widget.picturePath,
                  soundLevels: widget.soundLevels,
                ),
                const SizedBox(height: _sectionSpacing),
                VideoEditorColorRow(
                  selected: _data.color,
                  onSelected: (color) => _update(_data.copyWith(color: color)),
                  onCustom: _pickCustomColor,
                  padding: const .symmetric(horizontal: 16),
                  semanticLabel: l10n.videoEditorAudioVisualizerColorLabel,
                ),
                const SizedBox(height: _sectionSpacing),
                _Settings(
                  data: _data,
                  setting: _setting,
                  onSettingSelected: (setting) =>
                      setState(() => _setting = setting),
                  onChanged: _update,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// What the slider of the sheet can set.
enum _Setting { density, reaction, barWidth }

/// The settings of [data] to pick from, over a slider for the picked one.
class _Settings extends StatelessWidget {
  const _Settings({
    required this.data,
    required this.setting,
    required this.onSettingSelected,
    required this.onChanged,
  });

  final AudioVisualizerLayerData data;

  /// The setting picked last, which the style of [data] may not have.
  final _Setting setting;
  final ValueChanged<_Setting> onSettingSelected;
  final ValueChanged<AudioVisualizerLayerData> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasBars = data.style.hasBars;
    final shown = setting == .barWidth && !hasBars ? _Setting.density : setting;
    return Padding(
      padding: const .symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          DivineSegmentedControl<_Setting>(
            segments: [
              DivineSegment(
                value: .density,
                label: l10n.videoEditorAudioVisualizerDensityLabel,
              ),
              DivineSegment(
                value: .reaction,
                label: l10n.videoEditorAudioVisualizerReactionLabel,
              ),
              if (hasBars)
                DivineSegment(
                  value: .barWidth,
                  label: l10n.videoEditorAudioVisualizerBarWidthLabel,
                ),
            ],
            selected: shown,
            onChanged: onSettingSelected,
          ),
          switch (shown) {
            .density => _SettingSlider(
              label: l10n.videoEditorAudioVisualizerDensityLabel,
              minLabel: l10n.videoEditorAudioVisualizerDensityFewer,
              maxLabel: l10n.videoEditorAudioVisualizerDensityMore,
              value: data.bandCount.toDouble(),
              min: VideoEditorConstants.audioVisualizerMinBandCount.toDouble(),
              max: audioBandCount.toDouble(),
              // One band a step, without a tick mark for each of them.
              onChanged: (value) {
                final bands = value.round();
                if (bands == data.bandCount) return;
                onChanged(data.copyWith(bands: bands));
              },
            ),
            .reaction => _SettingSlider(
              label: l10n.videoEditorAudioVisualizerReactionLabel,
              minLabel: l10n.videoEditorAudioVisualizerReactionCalm,
              maxLabel: l10n.videoEditorAudioVisualizerReactionLively,
              value: data.reaction,
              onChanged: (value) => onChanged(data.copyWith(reaction: value)),
            ),
            .barWidth => _SettingSlider(
              label: l10n.videoEditorAudioVisualizerBarWidthLabel,
              minLabel: l10n.videoEditorAudioVisualizerBarWidthThin,
              maxLabel: l10n.videoEditorAudioVisualizerBarWidthWide,
              value: data.effectiveBarFill.clamp(
                VideoEditorConstants.audioVisualizerMinBarFill,
                VideoEditorConstants.audioVisualizerMaxBarFill,
              ),
              min: VideoEditorConstants.audioVisualizerMinBarFill,
              max: VideoEditorConstants.audioVisualizerMaxBarFill,
              onChanged: (value) => onChanged(data.copyWith(barFill: value)),
            ),
          },
        ],
      ),
    );
  }
}

/// A slider between what its two ends mean.
class _SettingSlider extends StatelessWidget {
  const _SettingSlider({
    required this.label,
    required this.minLabel,
    required this.maxLabel,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
  });

  /// The most of the row either end takes, whatever the text size.
  static const double _maxEndWidthFactor = 0.25;

  final String label;
  final String minLabel;
  final String maxLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxEndWidth = constraints.maxWidth * _maxEndWidthFactor;
        return Row(
          spacing: 12,
          children: [
            _SliderEnd(minLabel, maxWidth: maxEndWidth),
            Expanded(
              child: DivineSlider(
                value: value,
                min: min,
                max: max,
                semanticLabel: '$label: $minLabel – $maxLabel',
                onChanged: onChanged,
              ),
            ),
            _SliderEnd(maxLabel, maxWidth: maxEndWidth),
          ],
        );
      },
    );
  }
}

/// What an end of the slider means, shrunk when it is wider than [maxWidth].
class _SliderEnd extends StatelessWidget {
  const _SliderEnd(this.label, {required this.maxWidth});

  final String label;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    // The slider announces both ends itself.
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: FittedBox(
          fit: .scaleDown,
          child: Text(
            label,
            style: VineTheme.bodySmallFont(
              color: context.vineColors.onSurfaceMuted,
            ),
          ),
        ),
      ),
    );
  }
}
