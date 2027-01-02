// ABOUTME: Camera settings page laid over the live recorder
// ABOUTME: Picture, look, microphone and recording choices; fades while a
// ABOUTME: slider is dragged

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
import 'package:openvine/utils/platform_support.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_gallery_backup_tile.dart';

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

/// The room above a section's heading, between it and the card before.
const double _sectionGap = 16;

/// The corner radius of a section's card, and of a slider row's backdrop
/// while it previews on its own.
const double _cardRadius = 20;

/// What the normal-speed segment of the slow-motion picker shows, written
/// like the slow speeds beside it.
const String _normalSpeedLabel = '1×';

/// White balance presets from warm to cold light, the order the chips run.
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
  filter,
  look,
  microphone,
  recording,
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
      // The page's own backdrop runs under the bar, so the two read as one
      // surface over the camera.
      backgroundColor: VineTheme.transparent,
      customActions: const [_ResetAction()],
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
      supportsGrid,
      isLevelSupported,
      audioInputs,
      offersCaptureLook,
      supportsSlowMotion,
      offersHoldToRecord,
      offersMusicMode,
    ) = context.select(
      (VideoRecorderBloc b) => (
        b.state.pictureSettings,
        b.state.pictureCapabilities,
        b.state.recorderMode.supportGridLines,
        b.state.isLevelSupported,
        b.state.audioInputs,
        b.state.offersCaptureLook,
        b.state.supportsSlowMotion,
        b.state.offersHoldToRecord,
        b.state.offersMusicMode,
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
    final showsViewfinder = supportsGrid || isLevelSupported;
    // Only phones process the sound in the first place.
    final showsMusicMode = isNativeMobilePlatform && offersMusicMode;
    final showsMicrophone = audioInputs.isNotEmpty || showsMusicMode;
    final showsRecording = offersHoldToRecord || isNativeMobilePlatform;
    // The first section sits right under the page title and gets less room
    // above than the others.
    final firstSection = [
      if (supportsSlowMotion) _Section.slowMotion,
      if (showsViewfinder) _Section.viewfinder,
      if (showsExposure) _Section.exposure,
      if (showsFocus) _Section.focus,
      if (showsWhiteBalance) _Section.whiteBalance,
      if (offersCaptureLook) _Section.filter,
      if (offersCaptureLook) _Section.look,
      if (showsMicrophone) _Section.microphone,
      if (showsRecording) _Section.recording,
    ].firstOrNull;
    final isPreviewing = previewing != null;

    return ListView(
      // An explicit padding drops the list's own safe-area inset.
      padding: .fromLTRB(16, 0, 16, 32 + MediaQuery.paddingOf(context).bottom),
      children: [
        if (supportsSlowMotion)
          _SettingsSection(
            title: l10n.videoRecorderCameraSettingsSlowMotionSection,
            isFirst: firstSection == .slowMotion,
            isPreviewing: isPreviewing,
            children: [
              _PreviewFade(
                visible: _isVisible(null),
                child: hasSound
                    ? const _SlowMotionSoundHint()
                    : const _SlowMotionPicker(),
              ),
            ],
          ),
        if (showsViewfinder)
          _SettingsSection(
            title: l10n.videoRecorderCameraSettingsViewfinderSection,
            isFirst: firstSection == .viewfinder,
            isPreviewing: isPreviewing,
            children: [
              if (supportsGrid)
                _PreviewFade(
                  visible: _isVisible(null),
                  child: const _GridTile(),
                ),
              if (isLevelSupported)
                _PreviewFade(
                  visible: _isVisible(null),
                  child: const _LevelTile(),
                ),
            ],
          ),
        if (showsExposure)
          _SettingsSection(
            title: l10n.videoRecorderCameraSettingsExposureSection,
            isFirst: firstSection == .exposure,
            isPreviewing: isPreviewing,
            modeSwitch: offersManualExposure
                ? _ModeSwitch(
                    label: l10n.videoRecorderCameraSettingsExposureSection,
                    manualLabel:
                        l10n.videoRecorderCameraSettingsManualExposureLabel,
                    isManual: isManualExposure,
                    onChanged: (manual) => _apply(
                      context,
                      _withManualExposure(settings, manual: manual),
                    ),
                  )
                : null,
            children: [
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
                _PreviewFade(
                  visible: _isVisible(null),
                  child: _CardNote(
                    l10n.videoRecorderCameraSettingsManualExposureHint,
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
                      subtitle:
                          l10n.videoRecorderCameraSettingsExposureLockHint,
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
            ],
          ),
        if (showsFocus)
          _SettingsSection(
            title: l10n.videoRecorderCameraSettingsFocusSection,
            isFirst: firstSection == .focus,
            isPreviewing: isPreviewing,
            modeSwitch: offersManualFocus
                ? _ModeSwitch(
                    label: l10n.videoRecorderCameraSettingsFocusSection,
                    manualLabel:
                        l10n.videoRecorderCameraSettingsManualFocusLabel,
                    isManual: isManualFocus,
                    onChanged: (manual) => _apply(
                      context,
                      _withManualFocus(settings, manual: manual),
                    ),
                  )
                : null,
            children: [
              if (isManualFocus) ...[
                _PreviewFade(
                  visible: _isVisible(.focus),
                  child: _FocusSlider(
                    settings: settings,
                    isPreviewing: previewing == .focus,
                    onPreviewChanged: onPreviewChanged,
                  ),
                ),
                _PreviewFade(
                  visible: _isVisible(null),
                  child: _CardNote(
                    l10n.videoRecorderCameraSettingsManualFocusHint,
                  ),
                ),
              ] else if (capabilities.isFocusLockSupported)
                _PreviewFade(
                  visible: _isVisible(null),
                  child: DivineSwitchTile(
                    title: l10n.videoRecorderCameraSettingsFocusLockLabel,
                    subtitle: l10n.videoRecorderCameraSettingsFocusLockHint,
                    value: settings.isFocusLocked,
                    onChanged: (locked) => _apply(
                      context,
                      settings.copyWith(isFocusLocked: locked),
                    ),
                  ),
                ),
            ],
          ),
        if (showsWhiteBalance)
          _SettingsSection(
            title: l10n.videoRecorderCameraSettingsWhiteBalanceSection,
            isFirst: firstSection == .whiteBalance,
            isPreviewing: isPreviewing,
            modeSwitch: offersManualWhiteBalance
                ? _ModeSwitch(
                    label: l10n.videoRecorderCameraSettingsWhiteBalanceSection,
                    manualLabel:
                        l10n.videoRecorderCameraSettingsManualWhiteBalanceLabel,
                    isManual: isManualWhiteBalance,
                    onChanged: (manual) => _apply(
                      context,
                      _withManualWhiteBalance(settings, manual: manual),
                    ),
                  )
                : null,
            children: [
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
                _PreviewFade(
                  visible: _isVisible(null),
                  child: _CardNote(
                    l10n.videoRecorderCameraSettingsManualWhiteBalanceHint,
                  ),
                ),
              ] else ...[
                if (capabilities.isWhiteBalancePresetSupported)
                  _PreviewFade(
                    visible: _isVisible(null),
                    child: _WhiteBalancePresets(
                      settings: settings,
                      capabilities: capabilities,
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
            ],
          ),
        if (offersCaptureLook)
          _SettingsSection(
            title: l10n.videoEditorFilterLabel,
            isFirst: firstSection == .filter,
            isPreviewing: isPreviewing,
            children: [
              _PreviewFade(
                visible: _isVisible(null),
                child: const _FiltersTile(),
              ),
            ],
          ),
        if (offersCaptureLook)
          _SettingsSection(
            title: l10n.videoRecorderCameraSettingsLookSection,
            isFirst: firstSection == .look,
            isPreviewing: isPreviewing,
            children: [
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
          ),
        if (showsMicrophone)
          _SettingsSection(
            title: l10n.videoRecorderCameraSettingsMicrophoneSection,
            isFirst: firstSection == .microphone,
            isPreviewing: isPreviewing,
            children: [
              if (audioInputs.isNotEmpty)
                _PreviewFade(
                  visible: _isVisible(null),
                  child: const _MicrophoneRow(),
                ),
              for (final input in audioInputs)
                _PreviewFade(
                  visible: _isVisible(null),
                  child: _MicrophoneRow(input: input),
                ),
              if (showsMusicMode)
                _PreviewFade(
                  visible: _isVisible(null),
                  child: const _MusicModeTile(),
                ),
            ],
          ),
        if (showsRecording)
          _SettingsSection(
            title: l10n.videoRecorderCameraSettingsRecordingSection,
            isFirst: firstSection == .recording,
            isPreviewing: isPreviewing,
            children: [
              if (offersHoldToRecord)
                _PreviewFade(
                  visible: _isVisible(null),
                  child: const _HoldToRecordTile(),
                ),
              // A Mac reports its second user-facing camera as the back
              // lens, which the camera does not mirror.
              if (isNativeMobilePlatform) ...[
                _PreviewFade(
                  visible: _isVisible(null),
                  child: const _MirrorFrontCameraTile(),
                ),
                _PreviewFade(
                  visible: _isVisible(null),
                  child: const VideoRecorderGalleryBackupTile(),
                ),
              ],
            ],
          ),
        _PreviewFade(visible: _isVisible(null), child: const _Footnote()),
      ],
    );
  }
}

/// A section of the page: its heading, with an Auto/Manual switch where the
/// camera can run the section by hand, over a card of its controls.
class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.isFirst,
    required this.isPreviewing,
    required this.children,
    this.modeSwitch,
  });

  final String title;

  /// Whether this section comes right under the page title.
  final bool isFirst;

  /// Whether a slider previews on the camera, which fades the heading and
  /// the card's backdrop.
  final bool isPreviewing;

  /// The rows of the card, each fading on its own while a slider previews.
  /// A section with none shows only its heading.
  final List<Widget> children;
  final Widget? modeSwitch;

  @override
  Widget build(BuildContext context) {
    final modeSwitch = this.modeSwitch;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _PreviewFade(
          visible: !isPreviewing,
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: 4,
              top: isFirst ? 0 : _sectionGap,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: DivineSegmentedControl.minTapHeight,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                runAlignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  DivineSectionHeader(title, padding: .zero),
                  ?modeSwitch,
                ],
              ),
            ),
          ),
        ),
        if (children.isNotEmpty)
          _SettingsCard(isPreviewing: isPreviewing, children: children),
      ],
    );
  }
}

/// A rounded card holding a section's rows, with a line between each two.
///
/// While a slider previews on the camera, the card's backdrop and lines fade
/// with everything else, so only the previewing row stays over the picture.
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.isPreviewing, required this.children});

  final bool isPreviewing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Stack(
      children: [
        Positioned.fill(
          child: _PreviewFade(
            visible: !isPreviewing,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                border: Border.all(color: colors.outlineMuted),
                borderRadius: const .all(.circular(_cardRadius)),
              ),
            ),
          ),
        ),
        // The rows' ink and selected tint paint on this material, clipped to
        // the card.
        ClipRRect(
          borderRadius: const .all(.circular(_cardRadius)),
          child: Material(
            type: .transparency,
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    _PreviewFade(
                      visible: !isPreviewing,
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        indent: 16,
                        color: colors.outlineMuted,
                      ),
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Switches a section between the camera's automatic control and the manual
/// sliders.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.label,
    required this.manualLabel,
    required this.isManual,
    required this.onChanged,
  });

  /// The section's name, announced for the switch as a whole.
  final String label;

  /// What a screen reader announces for the manual segment, which on screen
  /// reads only "Manual".
  final String manualLabel;
  final bool isManual;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DivineSegmentedControl<bool>(
      size: .small,
      semanticLabel: label,
      segments: [
        DivineSegment(
          value: false,
          label: l10n.videoRecorderCameraSettingsModeAuto,
        ),
        DivineSegment(
          value: true,
          label: l10n.videoRecorderCameraSettingsModeManual,
          semanticLabel: manualLabel,
        ),
      ],
      selected: isManual,
      onChanged: onChanged,
    );
  }
}

/// A line at the foot of a card, for what its controls do that the picture
/// does not show.
class _CardNote extends StatelessWidget {
  const _CardNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .fromLTRB(16, 12, 16, 12),
      child: Text(
        text,
        style: VineTheme.bodySmallFont(color: context.vineColors.mutedText),
      ),
    );
  }
}

/// Puts every camera setting back to auto, from the page's title bar. An
/// icon rather than a labeled button, so the title keeps its room in every
/// language.
class _ResetAction extends StatelessWidget {
  const _ResetAction();

  @override
  Widget build(BuildContext context) {
    final isCustomized = context.select(
      (VideoRecorderBloc b) => b.state.isCameraSettingsCustomized,
    );
    final label = context.l10n.videoRecorderCameraSettingsResetLabel;
    // Matches the close button the bar draws at the other end.
    final style = DiVineAppBarStyle.solid(context.vineColors);
    return DivineAppBarIconButton(
      icon: SvgIconSource(DivineIconName.arrowCounterClockwise.assetPath),
      tooltip: label,
      semanticLabel: label,
      semanticIdentifier: SemanticIds.cameraSettingsResetButton,
      backgroundColor: style.iconButtonBackgroundColor,
      borderSide: style.iconButtonBorderSide,
      iconColor: style.iconColor,
      onPressed: isCustomized
          ? () => context.read<VideoRecorderBloc>().add(
              const VideoRecorderCameraSettingsReset(),
            )
          : null,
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
    required this.isPreviewing,
    required this.slider,
    this.valueLabel,
    this.isAdjusted = false,
    this.hint,
    this.scale,
  });

  final String label;

  /// The value beside the label, or null for a slider without one.
  final String? valueLabel;

  /// Whether the value is off the slider's neutral one, which highlights
  /// [valueLabel].
  final bool isAdjusted;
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
    final colors = context.vineColors;
    return AnimatedContainer(
      duration: reduceMotion ? Duration.zero : _previewFadeDuration,
      padding: const .fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: isPreviewing
            ? colors.background.withValues(alpha: 0.85)
            : colors.background.withValues(alpha: 0),
        borderRadius: const .all(.circular(_cardRadius)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 4,
        children: [
          Row(
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    style: VineTheme.titleMediumFont(
                      color: colors.primaryText,
                    ),
                  ),
                ),
              ),
              if (valueLabel case final valueLabel?)
                ExcludeSemantics(
                  child: _ValuePill(valueLabel, isAdjusted: isAdjusted),
                ),
            ],
          ),
          if (hint case final hint?)
            Text(
              hint,
              style: VineTheme.bodySmallFont(color: colors.mutedText),
            ),
          slider,
          if (scale case (final start, final end))
            Row(
              mainAxisAlignment: .spaceBetween,
              children: [
                Text(
                  start,
                  style: VineTheme.bodySmallFont(color: colors.mutedText),
                ),
                Text(
                  end,
                  style: VineTheme.bodySmallFont(color: colors.mutedText),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A slider's value, tinted while it is off the neutral value.
class _ValuePill extends StatelessWidget {
  const _ValuePill(this.value, {required this.isAdjusted});

  final String value;
  final bool isAdjusted;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isAdjusted ? colors.controlSelectedFill : VineTheme.transparent,
        borderRadius: const .all(.circular(8)),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 8, vertical: 2),
        child: Text(
          value,
          style: VineTheme.titleSmallFont(
            color: isAdjusted ? colors.accentBrand : colors.secondaryText,
          ).copyWith(fontFeatures: const [.tabularFigures()]),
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
      isAdjusted: format(value) != format(0),
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: SemanticIds.cameraSettingsExposureSlider,
        child: DivineSlider(
          value: value,
          min: min,
          max: max,
          divisions: divisions > 0 ? divisions : null,
          origin: 0,
          showDivisionMarks: false,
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

/// The white balance presets the lens offers, warm to cold light, as chips.
class _WhiteBalancePresets extends StatelessWidget {
  const _WhiteBalancePresets({
    required this.settings,
    required this.capabilities,
  });

  final CameraPictureSettings settings;
  final CameraPictureCapabilities capabilities;

  @override
  Widget build(BuildContext context) {
    final modes = _whiteBalanceOrder
        .where(capabilities.availableWhiteBalanceModes.contains)
        .toList();
    // A preset the lens in use lacks is kept for the lens that has it, while
    // this one runs the first preset, auto.
    final current = modes.contains(settings.whiteBalanceMode)
        ? settings.whiteBalanceMode
        : modes.firstOrNull;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      identifier: SemanticIds.cameraSettingsWhiteBalancePresets,
      label: context.l10n.videoRecorderCameraSettingsLightLabel,
      child: Padding(
        padding: const .symmetric(horizontal: 12, vertical: 8),
        child: Wrap(
          spacing: 8,
          children: [
            for (final mode in modes)
              DivineChoiceChip(
                label: _whiteBalanceName(context, mode),
                isSelected: mode == current,
                onSelected: () {
                  if (mode == settings.whiteBalanceMode) return;
                  _apply(
                    context,
                    settings.copyWith(
                      whiteBalanceMode: mode,
                      // A preset is a fixed white balance; the lock holds
                      // auto.
                      isWhiteBalanceLocked:
                          mode == .auto && settings.isWhiteBalanceLocked,
                    ),
                  );
                },
              ),
          ],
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

    // A look that runs both ways, such as contrast, fills from neutral.
    final runsBothWays = adjustment.min < 0 && adjustment.max > 0;

    return _PreviewSliderRow(
      label: label,
      valueLabel: format(value),
      isAdjusted: format(value) != format(0),
      hint: hint,
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: identifier,
        child: DivineSlider(
          value: value,
          min: adjustment.min,
          max: adjustment.max,
          divisions: adjustment.divisions,
          origin: runsBothWays ? 0 : null,
          showDivisionMarks: false,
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
    // this one runs auto, as the chips show; locking holds that auto.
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

class _GridTile extends StatelessWidget {
  const _GridTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showGridLines = context.select(
      (VideoRecorderBloc b) => b.state.showGridLines,
    );
    // Merged so the identifier lands on the node that carries the switch.
    return MergeSemantics(
      child: Semantics(
        identifier: SemanticIds.cameraSettingsGridSwitch,
        child: DivineSwitchTile(
          title: l10n.videoRecorderCameraSettingsGridLabel,
          subtitle: l10n.videoRecorderCameraSettingsGridHint,
          value: showGridLines,
          onChanged: (_) => context.read<VideoRecorderBloc>().add(
            const VideoRecorderGridLinesToggled(),
          ),
        ),
      ),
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

/// Turns the filter strip over the shutter, and the filter swipe across the
/// viewfinder, on or off.
class _FiltersTile extends StatelessWidget {
  const _FiltersTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showFilters = context.select(
      (VideoRecorderBloc b) => b.state.showFilters,
    );
    return DivineSwitchTile(
      title: l10n.videoRecorderCameraSettingsFiltersLabel,
      subtitle: l10n.videoRecorderCameraSettingsFilterHint,
      value: showFilters,
      onChanged: (enabled) => context.read<VideoRecorderBloc>().add(
        VideoRecorderShowFiltersChanged(enabled: enabled),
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

class _MusicModeTile extends StatelessWidget {
  const _MusicModeTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEnabled = context.select(
      (VideoRecorderBloc b) => b.state.isMusicModeEnabled,
    );
    return DivineSwitchTile(
      title: l10n.contentPreferencesMusicMode,
      subtitle: l10n.contentPreferencesMusicModeSubtitle,
      value: isEnabled,
      onChanged: (enabled) => context.read<VideoRecorderBloc>().add(
        VideoRecorderMusicModeChanged(enabled: enabled),
      ),
    );
  }
}

class _HoldToRecordTile extends StatelessWidget {
  const _HoldToRecordTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEnabled = context.select(
      (VideoRecorderBloc b) => b.state.isHoldToRecordEnabled,
    );
    return DivineSwitchTile(
      title: l10n.generalSettingsHoldToRecord,
      subtitle: l10n.generalSettingsHoldToRecordSubtitle,
      value: isEnabled,
      onChanged: (enabled) => context.read<VideoRecorderBloc>().add(
        VideoRecorderHoldToRecordChanged(enabled: enabled),
      ),
    );
  }
}

class _MirrorFrontCameraTile extends StatelessWidget {
  const _MirrorFrontCameraTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isMirrored = context.select(
      (VideoRecorderBloc b) => b.state.isFrontCameraMirrored,
    );
    return DivineSwitchTile(
      title: l10n.settingsMirrorFrontCamera,
      subtitle: l10n.settingsMirrorFrontCameraSubtitle,
      value: isMirrored,
      onChanged: (enabled) => context.read<VideoRecorderBloc>().add(
        VideoRecorderFrontCameraMirrorChanged(enabled: enabled),
      ),
    );
  }
}

/// The speeds takes can be recorded at: normal, then every slow-motion rate
/// the camera offers, with the chosen one named under them.
class _SlowMotionPicker extends StatelessWidget {
  const _SlowMotionPicker();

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
    final description = selected == null
        ? l10n.videoRecorderCameraSettingsSlowMotionNormal
        : [
            _slowMotionSpeedName(l10n, selected),
            l10n.videoRecorderCameraSettingsSlowMotionRateHint(
              _slowMotionSpeed(selected),
              '$selected',
            ),
          ].join(' · ');

    return Padding(
      padding: const .fromLTRB(12, 4, 12, 12),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          DivineSegmentedControl<int?>(
            semanticLabel: l10n.videoRecorderCameraSettingsSlowMotionSection,
            segments: [
              DivineSegment(
                value: null,
                label: _normalSpeedLabel,
                semanticLabel: l10n.videoRecorderCameraSettingsSlowMotionNormal,
              ),
              for (final rate in rates)
                DivineSegment(
                  value: rate,
                  label: _slowMotionSpeed(rate),
                  semanticLabel: _slowMotionSpeedName(l10n, rate),
                ),
            ],
            selected: selected,
            onChanged: (frameRate) => context.read<VideoRecorderBloc>().add(
              VideoRecorderSlowMotionFrameRateSelected(frameRate),
            ),
          ),
          Padding(
            padding: const .symmetric(horizontal: 4),
            child: ExcludeSemantics(
              excluding: selected == null,
              child: Text(
                description,
                style: VineTheme.bodySmallFont(
                  color: context.vineColors.secondaryText,
                ),
              ),
            ),
          ),
        ],
      ),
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

/// A microphone the takes can record from, or with no [input] the
/// automatic choice, which lets the camera pick.
class _MicrophoneRow extends StatelessWidget {
  const _MicrophoneRow({this.input});

  final CameraAudioInput? input;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final input = this.input;
    final id = input?.id;
    final isSelected = context.select(
      (VideoRecorderBloc b) => b.state.selectedAudioInputId == id,
    );
    return DivineSelectableRow(
      title: input == null
          ? l10n.videoRecorderCameraSettingsMicrophoneAutomatic
          : _microphoneName(l10n, input),
      subtitle: input == null
          ? l10n.videoRecorderCameraSettingsMicrophoneAutomaticHint
          : _microphoneKind(l10n, input),
      isSelected: isSelected,
      onTap: () => context.read<VideoRecorderBloc>().add(
        VideoRecorderAudioInputSelected(id),
      ),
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

/// What the page keeps and what it hands back to the camera.
class _Footnote extends StatelessWidget {
  const _Footnote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .fromLTRB(8, 24, 8, 0),
      child: Text(
        context.l10n.videoRecorderCameraSettingsPictureFootnote,
        textAlign: .center,
        style: VineTheme.bodySmallFont(
          color: context.vineColors.secondaryText,
        ),
      ),
    );
  }
}
