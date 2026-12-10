// ABOUTME: Camera settings page laid over the live recorder
// ABOUTME: Level, exposure, focus, white balance and look; fades while dragging

import 'package:divine_camera/divine_camera.dart'
    show
        CameraAudioInput,
        CameraManualExposure,
        CameraManualFocus,
        CameraManualWhiteBalance,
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
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/manual_exposure_stops.dart';

part 'video_recorder_camera_settings_manual.dart';

/// Exposure compensation the page offers in each direction, in EV. Phones
/// accept more, but past two stops a clip is washed out or black.
const double _maxExposureOffset = 2;

/// The step of the manual color temperature slider, in kelvin.
const double _temperatureStep = 50;

/// The step of the manual tint slider.
const double _tintStep = 5;

/// How long the page takes to fade out to the camera, and back.
const Duration _previewFadeDuration = Duration(milliseconds: 150);

/// The spacing of a section header below another section: more room above
/// than [DivineSectionHeader.defaultPadding], so each group of controls
/// reads as its own.
const EdgeInsets _sectionHeaderPadding = EdgeInsets.fromLTRB(16, 40, 16, 8);

/// White balance presets from warm to cold light, the order the slider runs.
const List<DivineWhiteBalanceMode> _whiteBalanceOrder = [
  DivineWhiteBalanceMode.auto,
  DivineWhiteBalanceMode.incandescent,
  DivineWhiteBalanceMode.fluorescent,
  DivineWhiteBalanceMode.daylight,
  DivineWhiteBalanceMode.cloudy,
];

/// The controls that preview their effect on the camera while held.
enum _PreviewControl {
  exposure,
  iso,
  shutter,
  focus,
  whiteBalance,
  temperature,
  tint,
  contrast,
  saturation,
}

/// The sections of the page, in the order they are listed.
enum _Section {
  slowMotion,
  viewfinder,
  exposure,
  focus,
  whiteBalance,
  look,
  microphone,
}

/// The camera settings page, shown over the recorder while
/// [VideoRecorderBlocState.isCameraSettingsOpen] is true.
///
/// The page lies over the live camera, which keeps running underneath. While
/// a slider is dragged, everything but that slider fades out, so the effect
/// shows on the real picture; the recorder hides its own controls while the
/// page is open so they do not show through.
class VideoRecorderCameraSettingsLayer extends StatelessWidget {
  const VideoRecorderCameraSettingsLayer({this.hasSound = false, super.key});

  /// Whether a sound is chosen to record against. A slowed take cannot stay
  /// in sync with it, so the page offers no slow motion meanwhile.
  final bool hasSound;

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
      child: isOpen
          ? _CameraSettingsScope(hasSound: hasSound)
          : const SizedBox.shrink(),
    );
  }
}

/// Makes the page read like a route to a screen reader: it is announced by
/// its title when it opens, and the camera preview drawn under it, whose tap
/// would release the locks, leaves the semantics tree.
class _CameraSettingsScope extends StatelessWidget {
  const _CameraSettingsScope({required this.hasSound});

  final bool hasSound;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: context.l10n.videoRecorderCameraSettingsTitle,
      child: BlockSemantics(child: _CameraSettingsPage(hasSound: hasSound)),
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
  const _CameraSettingsPage({required this.hasSound});

  final bool hasSound;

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
              hasSound: widget.hasSound,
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
    required this.hasSound,
  });

  final _PreviewControl? previewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;
  final bool hasSound;

  bool _isVisible(_PreviewControl? control) =>
      previewing == null || previewing == control;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (
      settings,
      capabilities,
      isLevelSupported,
      audioInputs,
      offersCaptureLook,
      supportsSlowMotion,
    ) = context.select(
      (VideoRecorderBloc b) => (
        b.state.pictureSettings,
        b.state.pictureCapabilities,
        b.state.isLevelSupported,
        b.state.audioInputs,
        b.state.offersCaptureLook,
        b.state.supportsSlowMotion,
      ),
    );
    final isoStops = ManualExposureStops.isoStops(
      min: capabilities.minIso,
      max: capabilities.maxIso,
    );
    final shutterStops = ManualExposureStops.shutterStops(
      min: capabilities.minExposureDuration,
      max: capabilities.maxExposureDuration,
    );
    final offersManualExposure =
        capabilities.isManualExposureSupported &&
        isoStops.length > 1 &&
        shutterStops.length > 1;
    final offersManualFocus = capabilities.isManualFocusSupported;
    final offersManualWhiteBalance = capabilities.isManualWhiteBalanceSupported;
    // A camera that cannot hold a manual value runs auto, and the page shows
    // the auto controls for it.
    final isManualExposure =
        offersManualExposure && settings.manualExposure != null;
    final isManualFocus = offersManualFocus && settings.manualFocus != null;
    final isManualWhiteBalance =
        offersManualWhiteBalance && settings.manualWhiteBalance != null;
    final showsExposure =
        offersManualExposure ||
        capabilities.isExposureOffsetSupported ||
        capabilities.isExposureLockSupported ||
        capabilities.isLowLightBoostSupported;
    final showsFocus = offersManualFocus || capabilities.isFocusLockSupported;
    final showsWhiteBalance =
        offersManualWhiteBalance ||
        capabilities.isWhiteBalancePresetSupported ||
        capabilities.isWhiteBalanceLockSupported;
    // The first section sits right under the page title and keeps the
    // header's own spacing; the others get more room above.
    final firstSection = [
      if (supportsSlowMotion) _Section.slowMotion,
      if (isLevelSupported) _Section.viewfinder,
      if (showsExposure) _Section.exposure,
      if (showsFocus) _Section.focus,
      if (showsWhiteBalance) _Section.whiteBalance,
      if (offersCaptureLook) _Section.look,
      if (audioInputs.isNotEmpty) _Section.microphone,
    ].firstOrNull;

    return ListView(
      // An explicit padding drops the list's own safe-area inset.
      padding: .only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
      children: [
        if (supportsSlowMotion) ...[
          _PreviewFade(
            visible: _isVisible(null),
            child: _SectionHeader(
              l10n.videoRecorderCameraSettingsSlowMotionSection,
              isFirst: firstSection == .slowMotion,
            ),
          ),
          _PreviewFade(
            visible: _isVisible(null),
            child: hasSound
                ? const _SlowMotionSoundHint()
                : const _SlowMotionList(),
          ),
        ],
        if (isLevelSupported) ...[
          _PreviewFade(
            visible: _isVisible(null),
            child: _SectionHeader(
              l10n.videoRecorderCameraSettingsViewfinderSection,
              isFirst: firstSection == .viewfinder,
            ),
          ),
          _PreviewFade(visible: _isVisible(null), child: const _LevelTile()),
        ],
        if (showsExposure)
          _PreviewFade(
            visible: _isVisible(null),
            child: _SectionHeader(
              l10n.videoRecorderCameraSettingsExposureSection,
              isFirst: firstSection == .exposure,
            ),
          ),
        if (offersManualExposure)
          _PreviewFade(
            visible: _isVisible(null),
            child: _ManualExposureTile(settings: settings),
          ),
        if (isManualExposure) ...[
          _PreviewFade(
            visible: _isVisible(.iso),
            child: _IsoSlider(
              settings: settings,
              stops: isoStops,
              isPreviewing: previewing == .iso,
              onPreviewChanged: onPreviewChanged,
            ),
          ),
          _PreviewFade(
            visible: _isVisible(.shutter),
            child: _ShutterSlider(
              settings: settings,
              stops: shutterStops,
              isPreviewing: previewing == .shutter,
              onPreviewChanged: onPreviewChanged,
            ),
          ),
        ] else ...[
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
        ],
        if (showsFocus)
          _PreviewFade(
            visible: _isVisible(null),
            child: _SectionHeader(
              l10n.videoRecorderCameraSettingsFocusSection,
              isFirst: firstSection == .focus,
            ),
          ),
        if (offersManualFocus)
          _PreviewFade(
            visible: _isVisible(null),
            child: _ManualFocusTile(settings: settings),
          ),
        if (isManualFocus)
          _PreviewFade(
            visible: _isVisible(.focus),
            child: _FocusSlider(
              settings: settings,
              isPreviewing: previewing == .focus,
              onPreviewChanged: onPreviewChanged,
            ),
          )
        else if (capabilities.isFocusLockSupported)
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
        if (showsWhiteBalance)
          _PreviewFade(
            visible: _isVisible(null),
            child: _SectionHeader(
              l10n.videoRecorderCameraSettingsWhiteBalanceSection,
              isFirst: firstSection == .whiteBalance,
            ),
          ),
        if (offersManualWhiteBalance)
          _PreviewFade(
            visible: _isVisible(null),
            child: _ManualWhiteBalanceTile(settings: settings),
          ),
        if (isManualWhiteBalance) ...[
          _PreviewFade(
            visible: _isVisible(.temperature),
            child: _TemperatureSlider(
              settings: settings,
              isPreviewing: previewing == .temperature,
              onPreviewChanged: onPreviewChanged,
            ),
          ),
          _PreviewFade(
            visible: _isVisible(.tint),
            child: _TintSlider(
              settings: settings,
              isPreviewing: previewing == .tint,
              onPreviewChanged: onPreviewChanged,
            ),
          ),
        ] else ...[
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
        ],
        if (offersCaptureLook) ...[
          _PreviewFade(
            visible: _isVisible(null),
            child: _SectionHeader(
              l10n.videoRecorderCameraSettingsLookSection,
              isFirst: firstSection == .look,
            ),
          ),
          _PreviewFade(
            visible: _isVisible(.contrast),
            child: _LookSlider(
              kind: CaptureLook.contrastKind,
              label: l10n.videoEditorTuneContrast,
              identifier: SemanticIds.cameraSettingsContrastSlider,
              previewControl: .contrast,
              isPreviewing: previewing == .contrast,
              onPreviewChanged: onPreviewChanged,
            ),
          ),
          _PreviewFade(
            visible: _isVisible(.saturation),
            child: _LookSlider(
              kind: CaptureLook.saturationKind,
              label: l10n.videoEditorTuneSaturation,
              identifier: SemanticIds.cameraSettingsSaturationSlider,
              previewControl: .saturation,
              isPreviewing: previewing == .saturation,
              onPreviewChanged: onPreviewChanged,
            ),
          ),
          _PreviewFade(
            visible: _isVisible(null),
            child: _LookSlider(
              kind: CaptureLook.sharpnessKind,
              label: l10n.videoEditorTuneSharpen,
              hint: l10n.videoRecorderCameraSettingsSharpenHint,
              identifier: SemanticIds.cameraSettingsSharpnessSlider,
              isPreviewing: false,
              onPreviewChanged: onPreviewChanged,
            ),
          ),
        ],
        if (audioInputs.isNotEmpty) ...[
          _PreviewFade(
            visible: _isVisible(null),
            child: _SectionHeader(
              l10n.videoRecorderCameraSettingsMicrophoneSection,
              isFirst: firstSection == .microphone,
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

/// A section's header, with more room above than the first one gets.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {required this.isFirst});

  final String title;

  /// Whether this section comes right under the page title.
  final bool isFirst;

  @override
  Widget build(BuildContext context) => DivineSectionHeader(
    title,
    padding: isFirst ? null : _sectionHeaderPadding,
  );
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
    required this.isPreviewing,
    required this.slider,
    this.valueLabel,
    this.hint,
    this.scale,
  });

  final String label;

  /// The value beside the label, or null for a slider without one.
  final String? valueLabel;
  final bool isPreviewing;
  final Widget slider;

  /// A line under the label, for what the slider does that its effect on the
  /// camera does not show.
  final String? hint;

  /// What the start and the end of the slider stand for, shown under it.
  final (String, String)? scale;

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
                if (valueLabel case final valueLabel?)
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
            if (hint case final hint?)
              Text(
                hint,
                style: VineTheme.bodySmallFont(
                  color: context.vineColors.secondaryText,
                ),
              ),
            slider,
            if (scale case (final start, final end))
              Row(
                mainAxisAlignment: .spaceBetween,
                children: [
                  Text(
                    start,
                    style: VineTheme.bodySmallFont(
                      color: context.vineColors.secondaryText,
                    ),
                  ),
                  Text(
                    end,
                    style: VineTheme.bodySmallFont(
                      color: context.vineColors.secondaryText,
                    ),
                  ),
                ],
              ),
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

/// A slider of the recorder's look, running over the range of the editor's
/// Adjust slider of the same [kind], so the value lands in the editor as set.
class _LookSlider extends StatelessWidget {
  const _LookSlider({
    required this.kind,
    required this.label,
    required this.identifier,
    required this.isPreviewing,
    required this.onPreviewChanged,
    this.previewControl,
    this.hint,
  });

  /// The Adjust kind this slider sets; see [CaptureLook.adjustValues].
  final String kind;
  final String label;
  final String identifier;
  final bool isPreviewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;

  /// The control the slider previews on the camera as, or null for one whose
  /// effect only the editor shows, which leaves the page in place.
  final _PreviewControl? previewControl;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final look = context.select((VideoRecorderBloc b) => b.state.captureLook);
    final adjustment = CaptureLook.adjustmentOf(kind);
    final value = look.valueOf(kind).clamp(adjustment.min, adjustment.max);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String format(double value) =>
        _formatLookValue(value * adjustment.labelMultiplier, locale);
    final previewControl = this.previewControl;

    return _PreviewSliderRow(
      label: label,
      valueLabel: format(value),
      hint: hint,
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: identifier,
        child: DivineSlider(
          value: value,
          min: adjustment.min,
          max: adjustment.max,
          divisions: adjustment.divisions,
          semanticLabel: label,
          semanticValue: format,
          onChanged: (next) {
            if (previewControl != null) onPreviewChanged(previewControl);
            context.read<VideoRecorderBloc>().add(
              VideoRecorderCaptureLookChanged(look.withValue(kind, next)),
            );
          },
          onChangeEnd: previewControl == null
              ? null
              : (_) => onPreviewChanged(null),
        ),
      ),
    );
  }
}

/// Formats a look value on the editor's Adjust scale (the value times its
/// label multiplier, rounded) with its sign in [locale]'s digits, e.g.
/// "+20" or "−35"; zero has no sign. The Adjust bar itself shows "20" and
/// "-35".
String _formatLookValue(double value, String locale) {
  final rounded = value.round();
  final digits = NumberFormat('0', locale).format(rounded.abs());
  if (rounded > 0) return '+$digits';
  if (rounded < 0) return '−$digits';
  return digits;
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

/// The speeds takes can be recorded at: normal, then every slow-motion rate
/// the camera offers.
class _SlowMotionList extends StatelessWidget {
  const _SlowMotionList();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (rates, chosen) = context.select(
      (VideoRecorderBloc b) => (
        b.state.slowMotionFrameRates,
        b.state.chosenSlowMotionFrameRate,
      ),
    );
    // A lens that cannot record the chosen rate records at normal speed.
    final selected = rates.contains(chosen) ? chosen : null;
    void select(int? frameRate) => context.read<VideoRecorderBloc>().add(
      VideoRecorderSlowMotionFrameRateSelected(frameRate),
    );
    return Column(
      children: [
        DivineSelectableRow(
          title: l10n.videoRecorderCameraSettingsSlowMotionNormal,
          isSelected: selected == null,
          onTap: () => select(null),
        ),
        for (final rate in rates)
          DivineSelectableRow(
            title: _slowMotionSpeedName(l10n, rate),
            subtitle: l10n.videoRecorderCameraSettingsSlowMotionRateHint(
              _slowMotionSpeed(rate),
              '$rate',
            ),
            isSelected: selected == rate,
            onTap: () => select(rate),
          ),
      ],
    );
  }
}

/// Says why the page offers no slow motion while a sound is chosen.
class _SlowMotionSoundHint extends StatelessWidget {
  const _SlowMotionSoundHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(horizontal: 16, vertical: 12),
      child: Text(
        context.l10n.videoRecorderCameraSettingsSlowMotionSoundHint,
        style: VineTheme.bodyMediumFont(
          color: context.vineColors.secondaryText,
        ),
      ),
    );
  }
}

/// How much slower a take recorded at [frameRate] plays, written like the
/// editor's speed presets: 0.5×.
String _slowMotionSpeed(int frameRate) =>
    '${VideoRecorderBlocState.recordingFrameRate / frameRate}×';

/// The name of the speed a take recorded at [frameRate] plays at. The
/// cameras record slow motion at 60, 120 or 240 fps: half, a quarter or an
/// eighth of normal speed.
String _slowMotionSpeedName(AppLocalizations l10n, int frameRate) {
  final slowdown = frameRate ~/ VideoRecorderBlocState.recordingFrameRate;
  return switch (slowdown) {
    >= 8 => l10n.videoRecorderCameraSettingsSlowMotionEighth,
    >= 4 => l10n.videoRecorderCameraSettingsSlowMotionQuarter,
    _ => l10n.videoRecorderCameraSettingsSlowMotionHalf,
  };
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
