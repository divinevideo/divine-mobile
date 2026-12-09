// ABOUTME: The manual exposure, focus and white balance controls of the
// ABOUTME: camera settings page: a switch per section and its sliders

part of 'video_recorder_camera_settings.dart';

/// Switches exposure between the camera's metering and [_IsoSlider] with
/// [_ShutterSlider].
class _ManualExposureTile extends StatelessWidget {
  const _ManualExposureTile({required this.settings});

  final CameraPictureSettings settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DivineSwitchTile(
      title: l10n.videoRecorderCameraSettingsManualExposureLabel,
      subtitle: l10n.videoRecorderCameraSettingsManualExposureHint,
      value: settings.manualExposure != null,
      onChanged: (manual) => _apply(
        context,
        manual
            // Starts from what the camera metered; the brightness stays set
            // for when manual turns off again.
            ? settings.copyWith(
                manualExposure: const CameraManualExposure(),
                isExposureLocked: false,
              )
            : settings.copyWith(clearManualExposure: true),
      ),
    );
  }
}

class _IsoSlider extends StatelessWidget {
  const _IsoSlider({
    required this.settings,
    required this.stops,
    required this.isPreviewing,
    required this.onPreviewChanged,
  });

  final CameraPictureSettings settings;

  /// The ISO values the slider steps through, low to high.
  final List<double> stops;
  final bool isPreviewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final exposure = settings.manualExposure ?? const CameraManualExposure();
    final iso = exposure.iso;
    final index = iso == null
        ? 0
        : ManualExposureStops.nearestIndex(stops, iso);
    final number = NumberFormat(
      '0',
      Localizations.localeOf(context).toLanguageTag(),
    );
    // The camera can hold a value between two steps, such as the one it
    // metered when manual began; the label shows that value.
    String format(double position) => position.round() == index && iso != null
        ? number.format(iso)
        : number.format(stops[position.round()]);

    return _PreviewSliderRow(
      label: l10n.videoRecorderCameraSettingsIsoLabel,
      valueLabel: iso == null ? null : format(index.toDouble()),
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: SemanticIds.cameraSettingsIsoSlider,
        child: DivineSlider(
          value: index.toDouble(),
          max: (stops.length - 1).toDouble(),
          divisions: stops.length - 1,
          semanticLabel: l10n.videoRecorderCameraSettingsIsoLabel,
          semanticValue: format,
          onChanged: (position) {
            onPreviewChanged(.iso);
            final next = stops[position.round()];
            if (next == iso) return;
            _apply(
              context,
              settings.copyWith(manualExposure: exposure.copyWith(iso: next)),
            );
          },
          onChangeEnd: (_) => onPreviewChanged(null),
        ),
      ),
    );
  }
}

class _ShutterSlider extends StatelessWidget {
  const _ShutterSlider({
    required this.settings,
    required this.stops,
    required this.isPreviewing,
    required this.onPreviewChanged,
  });

  final CameraPictureSettings settings;

  /// The shutter speeds the slider steps through, fastest first, so the
  /// picture gets brighter to the right as on the ISO slider.
  final List<Duration> stops;
  final bool isPreviewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final exposure = settings.manualExposure ?? const CameraManualExposure();
    final duration = exposure.exposureDuration;
    final index = duration == null
        ? 0
        : ManualExposureStops.nearestShutterIndex(stops, duration);
    final number = NumberFormat(
      '0',
      Localizations.localeOf(context).toLanguageTag(),
    );
    Duration at(double position) =>
        position.round() == index && duration != null
        ? duration
        : stops[position.round()];
    String denominator(double position) =>
        number.format(ManualExposureStops.shutterDenominator(at(position)));

    return _PreviewSliderRow(
      label: l10n.videoRecorderCameraSettingsShutterLabel,
      // Written the way a camera's dial shows it.
      valueLabel: duration == null
          ? null
          : '1/${denominator(index.toDouble())}',
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: SemanticIds.cameraSettingsShutterSlider,
        child: DivineSlider(
          value: index.toDouble(),
          max: (stops.length - 1).toDouble(),
          divisions: stops.length - 1,
          semanticLabel: l10n.videoRecorderCameraSettingsShutterLabel,
          semanticValue: (position) =>
              l10n.videoRecorderCameraSettingsShutterSemanticValue(
                denominator(position),
              ),
          onChanged: (position) {
            onPreviewChanged(.shutter);
            final next = stops[position.round()];
            if (next == duration) return;
            _apply(
              context,
              settings.copyWith(
                manualExposure: exposure.copyWith(exposureDuration: next),
              ),
            );
          },
          onChangeEnd: (_) => onPreviewChanged(null),
        ),
      ),
    );
  }
}

/// Switches focus between autofocus and [_FocusSlider].
class _ManualFocusTile extends StatelessWidget {
  const _ManualFocusTile({required this.settings});

  final CameraPictureSettings settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DivineSwitchTile(
      title: l10n.videoRecorderCameraSettingsManualFocusLabel,
      subtitle: l10n.videoRecorderCameraSettingsManualFocusHint,
      value: settings.manualFocus != null,
      onChanged: (manual) => _apply(
        context,
        manual
            // Starts where autofocus stood.
            ? settings.copyWith(
                manualFocus: const CameraManualFocus(),
                isFocusLocked: false,
              )
            : settings.copyWith(clearManualFocus: true),
      ),
    );
  }
}

/// Moves the focus from near to far. It shows no distance: many Android
/// cameras report an uncalibrated one, so the viewfinder highlights what is
/// sharp while the slider is dragged instead.
class _FocusSlider extends StatelessWidget {
  const _FocusSlider({
    required this.settings,
    required this.isPreviewing,
    required this.onPreviewChanged,
  });

  final CameraPictureSettings settings;
  final bool isPreviewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;

  void _setPeaking(BuildContext context, {required bool isVisible}) {
    context.read<VideoRecorderBloc>().add(
      VideoRecorderFocusPeakingChanged(isVisible: isVisible),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final position = (settings.manualFocus?.position ?? 0.5).clamp(0.0, 1.0);
    final percent = NumberFormat.percentPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );

    return _PreviewSliderRow(
      label: l10n.videoRecorderCameraSettingsFocusDistanceLabel,
      scale: (
        l10n.videoRecorderCameraSettingsFocusNear,
        l10n.videoRecorderCameraSettingsFocusFar,
      ),
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: SemanticIds.cameraSettingsFocusSlider,
        child: DivineSlider(
          value: position,
          semanticLabel: l10n.videoRecorderCameraSettingsFocusDistanceLabel,
          semanticValue: percent.format,
          onChanged: (next) {
            if (!isPreviewing) {
              onPreviewChanged(.focus);
              _setPeaking(context, isVisible: true);
            }
            _apply(
              context,
              settings.copyWith(manualFocus: CameraManualFocus(position: next)),
            );
          },
          onChangeEnd: (_) {
            onPreviewChanged(null);
            _setPeaking(context, isVisible: false);
          },
        ),
      ),
    );
  }
}

/// Switches white balance between the presets and [_TemperatureSlider] with
/// [_TintSlider].
class _ManualWhiteBalanceTile extends StatelessWidget {
  const _ManualWhiteBalanceTile({required this.settings});

  final CameraPictureSettings settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DivineSwitchTile(
      title: l10n.videoRecorderCameraSettingsManualWhiteBalanceLabel,
      subtitle: l10n.videoRecorderCameraSettingsManualWhiteBalanceHint,
      value: settings.manualWhiteBalance != null,
      onChanged: (manual) => _apply(
        context,
        manual
            // Starts from the white balance the camera runs; the preset
            // stays set for when manual turns off again.
            ? settings.copyWith(
                manualWhiteBalance: const CameraManualWhiteBalance(),
                isWhiteBalanceLocked: false,
              )
            : settings.copyWith(clearManualWhiteBalance: true),
      ),
    );
  }
}

class _TemperatureSlider extends StatelessWidget {
  const _TemperatureSlider({
    required this.settings,
    required this.isPreviewing,
    required this.onPreviewChanged,
  });

  final CameraPictureSettings settings;
  final bool isPreviewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const min = CameraManualWhiteBalance.minTemperature;
    const max = CameraManualWhiteBalance.maxTemperature;
    final whiteBalance =
        settings.manualWhiteBalance ?? const CameraManualWhiteBalance();
    final temperature = whiteBalance.temperature;
    final value = (temperature ?? (min + max) / 2).clamp(min, max);
    final number = NumberFormat(
      '0',
      Localizations.localeOf(context).toLanguageTag(),
    );
    String format(double kelvin) =>
        l10n.videoRecorderCameraSettingsTemperatureValue(number.format(kelvin));

    return _PreviewSliderRow(
      label: l10n.videoEditorTuneTemperature,
      valueLabel: temperature == null ? null : format(value),
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: SemanticIds.cameraSettingsTemperatureSlider,
        child: DivineSlider(
          value: value,
          min: min,
          max: max,
          divisions: ((max - min) / _temperatureStep).round(),
          semanticLabel: l10n.videoEditorTuneTemperature,
          semanticValue: format,
          onChanged: (next) {
            onPreviewChanged(.temperature);
            if (next == temperature) return;
            _apply(
              context,
              settings.copyWith(
                manualWhiteBalance: whiteBalance.copyWith(temperature: next),
              ),
            );
          },
          onChangeEnd: (_) => onPreviewChanged(null),
        ),
      ),
    );
  }
}

class _TintSlider extends StatelessWidget {
  const _TintSlider({
    required this.settings,
    required this.isPreviewing,
    required this.onPreviewChanged,
  });

  final CameraPictureSettings settings;
  final bool isPreviewing;
  final ValueChanged<_PreviewControl?> onPreviewChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const min = CameraManualWhiteBalance.minTint;
    const max = CameraManualWhiteBalance.maxTint;
    final whiteBalance =
        settings.manualWhiteBalance ?? const CameraManualWhiteBalance();
    final tint = whiteBalance.tint;
    final value = (tint ?? 0).clamp(min, max);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String format(double tint) => _formatLookValue(tint, locale);

    return _PreviewSliderRow(
      label: l10n.videoEditorTuneTint,
      valueLabel: tint == null ? null : format(value),
      isPreviewing: isPreviewing,
      slider: Semantics(
        identifier: SemanticIds.cameraSettingsTintSlider,
        child: DivineSlider(
          value: value,
          min: min,
          max: max,
          divisions: ((max - min) / _tintStep).round(),
          semanticLabel: l10n.videoEditorTuneTint,
          semanticValue: format,
          onChanged: (next) {
            onPreviewChanged(.tint);
            if (next == tint) return;
            _apply(
              context,
              settings.copyWith(
                manualWhiteBalance: whiteBalance.copyWith(tint: next),
              ),
            );
          },
          onChangeEnd: (_) => onPreviewChanged(null),
        ),
      ),
    );
  }
}
