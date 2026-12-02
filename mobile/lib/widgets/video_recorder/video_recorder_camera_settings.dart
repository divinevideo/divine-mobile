// ABOUTME: Camera settings page laid over the live recorder
// ABOUTME: Level, exposure, locks and white balance; fades while dragging

import 'package:divine_camera/divine_camera.dart'
    show
        CameraAudioInput,
        CameraPictureCapabilities,
        CameraPictureSettings,
        DivineWhiteBalanceMode;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';

/// Exposure compensation the page offers in each direction, in EV. Phones
/// accept more, but past two stops a clip is washed out or black.
const double _maxExposureOffset = 2;

/// How long the page takes to fade out to the camera, and back.
const Duration _previewFadeDuration = Duration(milliseconds: 150);

/// White balance presets from warm to cold light, the order the slider runs.
const List<DivineWhiteBalanceMode> _whiteBalanceOrder = [
  DivineWhiteBalanceMode.auto,
  DivineWhiteBalanceMode.incandescent,
  DivineWhiteBalanceMode.fluorescent,
  DivineWhiteBalanceMode.daylight,
  DivineWhiteBalanceMode.cloudy,
];

/// The controls that preview their effect on the camera while held.
enum _PreviewControl { exposure, whiteBalance }

/// The camera settings page, shown over the recorder while
/// [VideoRecorderBlocState.isCameraSettingsOpen] is true.
///
/// The page lies over the live camera, which keeps running underneath. While
/// a slider is dragged, everything but that slider fades out, so the effect
/// shows on the real picture; the recorder hides its own controls while the
/// page is open so they do not show through.
class VideoRecorderCameraSettingsLayer extends StatelessWidget {
  const VideoRecorderCameraSettingsLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final isOpen = context.select(
      (VideoRecorderBloc b) => b.state.isCameraSettingsOpen,
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
      child: isOpen ? const _CameraSettingsScope() : const SizedBox.shrink(),
    );
  }
}

/// Makes the page read like a route to a screen reader: it is announced by
/// its title when it opens, and the camera preview drawn under it, whose tap
/// would release the locks, leaves the semantics tree.
class _CameraSettingsScope extends StatelessWidget {
  const _CameraSettingsScope();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: context.l10n.videoRecorderCameraSettingsTitle,
      child: const BlockSemantics(child: _CameraSettingsPage()),
    );
  }
}

/// Hides the recorder's own controls while the camera settings page is open,
/// so they neither show through it while it fades to the camera nor reach a
/// screen reader behind it.
class HiddenWhileCameraSettingsOpen extends StatelessWidget {
  const HiddenWhileCameraSettingsOpen({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isOpen = context.select(
      (VideoRecorderBloc b) => b.state.isCameraSettingsOpen,
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedOpacity(
      duration: reduceMotion ? Duration.zero : _previewFadeDuration,
      opacity: isOpen ? 0 : 1,
      child: IgnorePointer(
        ignoring: isOpen,
        child: ExcludeSemantics(excluding: isOpen, child: child),
      ),
    );
  }
}

class _CameraSettingsPage extends StatefulWidget {
  const _CameraSettingsPage();

  @override
  State<_CameraSettingsPage> createState() => _CameraSettingsPageState();
}

class _CameraSettingsPageState extends State<_CameraSettingsPage> {
  /// The slider being dragged, or null while nothing is held.
  _PreviewControl? _previewing;

  void _setPreviewing(_PreviewControl? control) {
    if (_previewing == control) return;
    setState(() => _previewing = control);
  }

  void _close() {
    context.read<VideoRecorderBloc>().add(
      const VideoRecorderCameraSettingsClosed(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPreviewing = _previewing != null;
    final appBar = DiVineAppBar(
      title: context.l10n.videoRecorderCameraSettingsTitle,
      leadingIcon: SvgIconSource(DivineIconName.x.assetPath),
      onLeadingPressed: _close,
      leadingActionSemanticLabel: context.l10n.commonClose,
    );
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Stack(
        fit: .expand,
        children: [
          _PreviewFade(
            visible: !isPreviewing,
            child: ColoredBox(
              color: context.vineColors.background.withValues(alpha: 0.92),
            ),
          ),
          Scaffold(
            backgroundColor: VineTheme.transparent,
            appBar: PreferredSize(
              preferredSize: appBar.preferredSize,
              child: _PreviewFade(visible: !isPreviewing, child: appBar),
            ),
            body: _CameraSettingsList(
              previewing: _previewing,
              onPreviewChanged: _setPreviewing,
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraSettingsList extends StatelessWidget {
  const _CameraSettingsList({
    required this.previewing,
    required this.onPreviewChanged,
  });

  final _PreviewControl? previewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;

  bool _isVisible(_PreviewControl? control) =>
      previewing == null || previewing == control;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (settings, capabilities, isLevelSupported, audioInputs) = context
        .select(
          (VideoRecorderBloc b) => (
            b.state.pictureSettings,
            b.state.pictureCapabilities,
            b.state.isLevelSupported,
            b.state.audioInputs,
          ),
        );
    final showsExposure =
        capabilities.isExposureOffsetSupported ||
        capabilities.isExposureLockSupported ||
        capabilities.isLowLightBoostSupported;
    final showsWhiteBalance =
        capabilities.isWhiteBalancePresetSupported ||
        capabilities.isWhiteBalanceLockSupported;

    return ListView(
      // An explicit padding drops the list's own safe-area inset.
      padding: .only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
      children: [
        if (isLevelSupported) ...[
          _PreviewFade(
            visible: _isVisible(null),
            child: DivineSectionHeader(
              l10n.videoRecorderCameraSettingsViewfinderSection,
            ),
          ),
          _PreviewFade(visible: _isVisible(null), child: const _LevelTile()),
        ],
        if (showsExposure)
          _PreviewFade(
            visible: _isVisible(null),
            child: DivineSectionHeader(
              l10n.videoRecorderCameraSettingsExposureSection,
            ),
          ),
        if (capabilities.isExposureOffsetSupported)
          _PreviewFade(
            visible: _isVisible(.exposure),
            child: _ExposureSlider(
              settings: settings,
              capabilities: capabilities,
              isPreviewing: previewing == .exposure,
              onPreviewChanged: onPreviewChanged,
            ),
          ),
        if (capabilities.isExposureLockSupported)
          _PreviewFade(
            visible: _isVisible(null),
            child: DivineSwitchTile(
              title: l10n.videoRecorderCameraSettingsExposureLockLabel,
              subtitle: l10n.videoRecorderCameraSettingsExposureLockHint,
              value: settings.isExposureLocked,
              onChanged: (locked) => _apply(
                context,
                settings.copyWith(isExposureLocked: locked),
              ),
            ),
          ),
        if (capabilities.isLowLightBoostSupported)
          _PreviewFade(
            visible: _isVisible(null),
            child: const _LowLightBoostTile(),
          ),
        if (capabilities.isFocusLockSupported) ...[
          _PreviewFade(
            visible: _isVisible(null),
            child: DivineSectionHeader(
              l10n.videoRecorderCameraSettingsFocusSection,
            ),
          ),
          _PreviewFade(
            visible: _isVisible(null),
            child: DivineSwitchTile(
              title: l10n.videoRecorderCameraSettingsFocusLockLabel,
              subtitle: l10n.videoRecorderCameraSettingsFocusLockHint,
              value: settings.isFocusLocked,
              onChanged: (locked) =>
                  _apply(context, settings.copyWith(isFocusLocked: locked)),
            ),
          ),
        ],
        if (showsWhiteBalance)
          _PreviewFade(
            visible: _isVisible(null),
            child: DivineSectionHeader(
              l10n.videoRecorderCameraSettingsWhiteBalanceSection,
            ),
          ),
        if (capabilities.isWhiteBalancePresetSupported)
          _PreviewFade(
            visible: _isVisible(.whiteBalance),
            child: _WhiteBalanceSlider(
              settings: settings,
              capabilities: capabilities,
              isPreviewing: previewing == .whiteBalance,
              onPreviewChanged: onPreviewChanged,
            ),
          ),
        if (capabilities.isWhiteBalanceLockSupported)
          _PreviewFade(
            visible: _isVisible(null),
            child: _WhiteBalanceLockTile(
              settings: settings,
              capabilities: capabilities,
            ),
          ),
        if (audioInputs.isNotEmpty) ...[
          _PreviewFade(
            visible: _isVisible(null),
            child: DivineSectionHeader(
              l10n.videoRecorderCameraSettingsMicrophoneSection,
            ),
          ),
          _PreviewFade(
            visible: _isVisible(null),
            child: _MicrophoneList(inputs: audioInputs),
          ),
        ],
        _PreviewFade(visible: _isVisible(null), child: const _ResetFooter()),
      ],
    );
  }
}

/// Sends [settings] to the camera.
void _apply(BuildContext context, CameraPictureSettings settings) {
  context.read<VideoRecorderBloc>().add(
    VideoRecorderPictureSettingsChanged(settings),
  );
}

/// Fades [child] out while another control previews on the camera.
class _PreviewFade extends StatelessWidget {
  const _PreviewFade({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedOpacity(
      duration: reduceMotion ? Duration.zero : _previewFadeDuration,
      opacity: visible ? 1 : 0,
      child: ExcludeSemantics(excluding: !visible, child: child),
    );
  }
}

/// A labeled slider row that previews on the camera while dragged: the row
/// keeps a backdrop of its own so it stays readable over the picture.
class _PreviewSliderRow extends StatelessWidget {
  const _PreviewSliderRow({
    required this.label,
    required this.valueLabel,
    required this.isPreviewing,
    required this.slider,
  });

  final String label;
  final String valueLabel;
  final bool isPreviewing;
  final Widget slider;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const .symmetric(horizontal: 8),
      child: AnimatedContainer(
        duration: reduceMotion ? Duration.zero : _previewFadeDuration,
        padding: const .fromLTRB(8, 12, 8, 4),
        decoration: BoxDecoration(
          color: isPreviewing
              ? context.vineColors.background.withValues(alpha: 0.85)
              : context.vineColors.background.withValues(alpha: 0),
          borderRadius: const .all(.circular(16)),
        ),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      style: VineTheme.titleMediumFont(
                        color: context.vineColors.primaryText,
                      ),
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Text(
                    valueLabel,
                    style: VineTheme.bodyMediumFont(
                      color: context.vineColors.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
            slider,
          ],
        ),
      ),
    );
  }
}

class _ExposureSlider extends StatelessWidget {
  const _ExposureSlider({
    required this.settings,
    required this.capabilities,
    required this.isPreviewing,
    required this.onPreviewChanged,
  });

  final CameraPictureSettings settings;
  final CameraPictureCapabilities capabilities;
  final bool isPreviewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;

  @override
  Widget build(BuildContext context) {
    final min = capabilities.minExposureOffset.clamp(-_maxExposureOffset, 0.0);
    final max = capabilities.maxExposureOffset.clamp(0.0, _maxExposureOffset);
    final divisions = ((max - min) / capabilities.exposureOffsetStep).round();
    final value = settings.exposureOffset.clamp(min, max);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String format(double offset) => _formatExposureOffset(offset, locale);

    return _PreviewSliderRow(
      label: context.l10n.videoRecorderCameraSettingsBrightnessLabel,
      valueLabel: format(value),
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: SemanticIds.cameraSettingsExposureSlider,
        child: DivineSlider(
          value: value,
          min: min,
          max: max,
          divisions: divisions > 0 ? divisions : null,
          semanticLabel:
              context.l10n.videoRecorderCameraSettingsBrightnessLabel,
          semanticValue: format,
          onChanged: (offset) {
            onPreviewChanged(.exposure);
            _apply(context, settings.copyWith(exposureOffset: offset));
          },
          onChangeEnd: (_) => onPreviewChanged(null),
        ),
      ),
    );
  }
}

/// Formats an exposure offset with its sign and one decimal in [locale]'s
/// digits, e.g. "+0.7" or "−1.3"; zero has no sign.
String _formatExposureOffset(double offset, String locale) {
  final rounded = (offset * 10).round() / 10;
  final digits = NumberFormat('0.0', locale).format(rounded.abs());
  if (rounded > 0) return '+$digits';
  if (rounded < 0) return '−$digits';
  return NumberFormat('0', locale).format(0);
}

class _WhiteBalanceSlider extends StatelessWidget {
  const _WhiteBalanceSlider({
    required this.settings,
    required this.capabilities,
    required this.isPreviewing,
    required this.onPreviewChanged,
  });

  final CameraPictureSettings settings;
  final CameraPictureCapabilities capabilities;
  final bool isPreviewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;

  @override
  Widget build(BuildContext context) {
    final modes = _whiteBalanceOrder
        .where(capabilities.availableWhiteBalanceModes.contains)
        .toList();
    final index = modes.indexOf(settings.whiteBalanceMode).clamp(0, 99);
    String name(double position) =>
        _whiteBalanceName(context, modes[position.round()]);

    return _PreviewSliderRow(
      label: context.l10n.videoRecorderCameraSettingsLightLabel,
      valueLabel: name(index.toDouble()),
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: SemanticIds.cameraSettingsWhiteBalanceSlider,
        child: DivineSlider(
          value: index.toDouble(),
          max: (modes.length - 1).toDouble(),
          divisions: modes.length - 1,
          semanticLabel: context.l10n.videoRecorderCameraSettingsLightLabel,
          semanticValue: name,
          onChanged: (position) {
            onPreviewChanged(.whiteBalance);
            final mode = modes[position.round()];
            if (mode == settings.whiteBalanceMode) return;
            _apply(
              context,
              settings.copyWith(
                whiteBalanceMode: mode,
                // A preset is a fixed white balance; the lock holds auto.
                isWhiteBalanceLocked:
                    mode == .auto && settings.isWhiteBalanceLocked,
              ),
            );
          },
          onChangeEnd: (_) => onPreviewChanged(null),
        ),
      ),
    );
  }
}

String _whiteBalanceName(BuildContext context, DivineWhiteBalanceMode mode) {
  final l10n = context.l10n;
  return switch (mode) {
    .auto => l10n.videoRecorderWhiteBalanceAuto,
    .incandescent => l10n.videoRecorderWhiteBalanceIncandescent,
    .fluorescent => l10n.videoRecorderWhiteBalanceFluorescent,
    .daylight => l10n.videoRecorderWhiteBalanceDaylight,
    .cloudy => l10n.videoRecorderWhiteBalanceCloudy,
  };
}

class _WhiteBalanceLockTile extends StatelessWidget {
  const _WhiteBalanceLockTile({
    required this.settings,
    required this.capabilities,
  });

  final CameraPictureSettings settings;
  final CameraPictureCapabilities capabilities;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // A preset the lens in use lacks is kept for the lens that has it, while
    // this one runs auto, as the slider shows; locking holds that auto.
    final isAuto =
        settings.whiteBalanceMode == .auto ||
        !capabilities.availableWhiteBalanceModes.contains(
          settings.whiteBalanceMode,
        );
    return DivineSwitchTile(
      title: l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel,
      subtitle: isAuto
          ? l10n.videoRecorderCameraSettingsWhiteBalanceLockHint
          : l10n.videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint,
      value: settings.isWhiteBalanceLocked,
      onChanged: isAuto
          ? (locked) => _apply(
              context,
              settings.copyWith(
                isWhiteBalanceLocked: locked,
                whiteBalanceMode: .auto,
              ),
            )
          : null,
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showLevel = context.select(
      (VideoRecorderBloc b) => b.state.showLevel,
    );
    return DivineSwitchTile(
      title: l10n.videoRecorderCameraSettingsLevelLabel,
      subtitle: l10n.videoRecorderCameraSettingsLevelHint,
      value: showLevel,
      onChanged: (enabled) => context.read<VideoRecorderBloc>().add(
        VideoRecorderLevelChanged(enabled: enabled),
      ),
    );
  }
}

class _LowLightBoostTile extends StatelessWidget {
  const _LowLightBoostTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEnabled = context.select(
      (VideoRecorderBloc b) => b.state.isLowLightBoostEnabled,
    );
    return DivineSwitchTile(
      title: l10n.videoRecorderCameraSettingsLowLightLabel,
      subtitle: l10n.videoRecorderCameraSettingsLowLightHint,
      value: isEnabled,
      onChanged: (enabled) => context.read<VideoRecorderBloc>().add(
        VideoRecorderLowLightBoostChanged(enabled: enabled),
      ),
    );
  }
}

/// The connected microphones, with the camera's own pick first.
class _MicrophoneList extends StatelessWidget {
  const _MicrophoneList({required this.inputs});

  final List<CameraAudioInput> inputs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selectedId = context.select(
      (VideoRecorderBloc b) => b.state.selectedAudioInputId,
    );
    void select(String? id) => context.read<VideoRecorderBloc>().add(
      VideoRecorderAudioInputSelected(id),
    );
    return Column(
      children: [
        DivineSelectableRow(
          title: l10n.videoRecorderCameraSettingsMicrophoneAutomatic,
          subtitle: l10n.videoRecorderCameraSettingsMicrophoneAutomaticHint,
          isSelected: selectedId == null,
          onTap: () => select(null),
        ),
        for (final input in inputs)
          DivineSelectableRow(
            title: _microphoneName(l10n, input),
            subtitle: _microphoneKind(l10n, input),
            isSelected: selectedId == input.id,
            onTap: () => select(input.id),
          ),
      ],
    );
  }
}

/// The name a microphone shows under: the system's name for it, or its kind
/// when it has none. The phone's own always shows as the phone microphone.
String _microphoneName(AppLocalizations l10n, CameraAudioInput input) {
  final kind = switch (input.type) {
    .builtIn => l10n.videoRecorderMicrophoneBuiltIn,
    .wired => l10n.videoRecorderMicrophoneWired,
    .usb => l10n.videoRecorderMicrophoneUsb,
    .bluetooth => l10n.videoRecorderMicrophoneBluetooth,
  };
  if (input.type == .builtIn || input.name.isEmpty) return kind;
  return input.name;
}

/// The line under a microphone's name: its kind, and for Bluetooth that it
/// records at lower quality. Null where the name already says it.
String? _microphoneKind(AppLocalizations l10n, CameraAudioInput input) {
  return switch (input.type) {
    .bluetooth => l10n.videoRecorderMicrophoneBluetoothHint,
    _ when input.name.isEmpty => null,
    .builtIn => null,
    .wired => l10n.videoRecorderMicrophoneWired,
    .usb => l10n.videoRecorderMicrophoneUsb,
  };
}

class _ResetFooter extends StatelessWidget {
  const _ResetFooter();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isCustomized = context.select(
      (VideoRecorderBloc b) => b.state.isCameraSettingsCustomized,
    );
    return Padding(
      padding: const .fromLTRB(16, 24, 16, 0),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          DivineButton(
            label: l10n.videoRecorderCameraSettingsResetLabel,
            type: .secondary,
            semanticIdentifier: SemanticIds.cameraSettingsResetButton,
            onPressed: isCustomized
                ? () => context.read<VideoRecorderBloc>().add(
                    const VideoRecorderCameraSettingsReset(),
                  )
                : null,
          ),
          Text(
            l10n.videoRecorderCameraSettingsPictureFootnote,
            textAlign: .center,
            style: VineTheme.bodySmallFont(
              color: context.vineColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}
