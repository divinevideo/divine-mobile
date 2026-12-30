// ABOUTME: Overlay controls of the video effects editor: close/done toolbar,
// ABOUTME: intensity slider, the buttons to the effect's settings, to star it
// ABOUTME: and to the effect styles, and the play/pause tap area.

import 'dart:math';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/blocs/video_editor/effect_shortcuts/effect_shortcuts_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/constants/text_scale_limits.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/video_editor_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/effects_editor/exclusive_effect_snack_bar.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart'
    show videoEffectLabel;
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_saved_effect_styles_sheet.dart';
import 'package:openvine/widgets/video_editor/favorite_feedback.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_tips_button.dart';
import 'package:openvine/widgets/video_editor/video_editor_toolbar.dart';
import 'package:openvine/widgets/video_editor/video_editor_vertical_slider.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoEffectPreview;
import 'package:unified_logger/unified_logger.dart';

/// What the cards over the preview leave free on the right for the intensity
/// slider.
const double _sliderClearance = 72;

/// Overlay controls for the effects editor.
///
/// Shows a vertical intensity slider on the right while an effect is picked,
/// with a button below it that shows the effect's settings in the bar under
/// the preview when it has any (see [VideoEditorEffectsState.hasSettings]),
/// and a star on the left that adds it to the favourites the effects picker
/// leads with, or takes it out of them. While no effect is picked, the button
/// on the left opens the effect styles instead. Says so when this device
/// cannot preview effects at all.
class VideoEditorEffectsOverlayControls extends StatelessWidget {
  const VideoEditorEffectsOverlayControls({super.key});

  @override
  Widget build(BuildContext context) {
    final hasEffect = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectedType != null,
    );
    return BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
      listenWhen: (previous, current) =>
          current.isEditing &&
          (previous.selectedType != current.selectedType ||
              ((current.selectedType?.isIntroOutro ?? false) &&
                  previous.settingValues != current.settingValues)),
      listener: _showIntroOutro,
      child: Stack(
        fit: .expand,
        children: [
          Semantics(
            button: true,
            label: context.l10n.videoEditorPlayPauseSemanticLabel,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.read<VideoEditorMainBloc>().add(
                const VideoEditorPlaybackToggleRequested(),
              ),
            ),
          ),
          Column(
            children: [
              const _TopBarContent(),
              // Everything else sits under the toolbar: the bar under the
              // preview is tall, so nothing may reach up behind it.
              Expanded(
                child: _ControlsLayout(
                  slider: AnimatedSwitcher(
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween(
                            begin: const Offset(1, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    switchInCurve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 220),
                    child: hasEffect
                        ? const _IntensitySlider()
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Moves the playhead to where a picked intro or outro plays, which may be
  /// seconds away from it; see
  /// [VideoEditorEffectsState.introOutroPreviewPosition].
  ///
  /// It moves there when the intro or outro is picked, and again once its
  /// slider is let go or one of its settings changes, so the change shows
  /// right away rather than when the video next loops round to it. Dragging
  /// the slider leaves the playhead alone.
  static void _showIntroOutro(
    BuildContext context,
    VideoEditorEffectsState state,
  ) {
    final mainBloc = context.read<VideoEditorMainBloc>();
    final position = state.introOutroPreviewPosition(
      playing: mainBloc.state.isPlaying,
    );
    if (position != null) mainBloc.add(VideoEditorSeekRequested(position));
  }
}

/// Lays out the controls under the toolbar.
///
/// The intensity slider is centred on the right in the space above the bar
/// under the preview, and the button to the picked effect's settings sits on
/// the right just above the bottom bar, the sheet it opens them in; the star
/// sits across from it on the left, where it keeps its place whether the
/// effect has settings or not. The notice that the preview cannot show
/// effects lies over the preview at the top, which shows no effects on such a
/// device anyway.
class _ControlsLayout extends StatelessWidget {
  const _ControlsLayout({required this.slider});

  final Widget slider;

  /// The gap between the settings button and the bottom bar below it.
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = max(
          0.0,
          constraints.maxHeight - VideoEditorConstants.bottomBarHeight,
        );
        final sliderHeight = _IntensitySlider.heightIn(area);
        return Stack(
          children: [
            const Align(
              alignment: .topCenter,
              child: _PreviewUnavailableNotice(),
            ),
            Positioned(
              top: (area - sliderHeight) / 2,
              right: 0,
              height: sliderHeight,
              child: slider,
            ),
            const Positioned(
              right: 0,
              bottom: _gap,
              child: _SettingsButton(),
            ),
            const Positioned(
              left: 16,
              bottom: _gap,
              child: _LeftButton(),
            ),
          ],
        );
      },
    );
  }
}

/// Shows the picked effect's settings in place of the effects picker, or the
/// picker again; only for an effect that has settings.
class _SettingsButton extends StatelessWidget {
  const _SettingsButton();

  @override
  Widget build(BuildContext context) {
    final hasSettings = context.select(
      (VideoEditorEffectsCubit c) => c.state.hasSettings,
    );
    if (!hasSettings) return const SizedBox.shrink();
    final isOpen = context.select(
      (VideoEditorEffectsCubit c) => c.state.isSettingsOpen,
    );
    final label = context.l10n.videoEditorEffectSettingsOpen;
    return Padding(
      padding: const .only(right: 16),
      child: DivineIconButton(
        icon: .slidersHorizontal,
        type: isOpen ? .primary : .secondary,
        size: .small,
        tooltip: label,
        semanticLabel: label,
        semanticToggled: isOpen,
        onPressed: () =>
            context.read<VideoEditorEffectsCubit>().setSettingsOpen(
              open: !isOpen,
            ),
      ),
    );
  }
}

/// The button on the left above the bottom bar: the picked effect's star, or,
/// while no effect is picked, the effect styles.
class _LeftButton extends StatelessWidget {
  const _LeftButton();

  @override
  Widget build(BuildContext context) {
    final hasEffect = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectedType != null,
    );
    return hasEffect ? const _EffectFavoriteButton() : const _StylesButton();
  }
}

/// Opens the effect styles: saves the video's effects as one, or puts a saved
/// or a ready-made one on the video in place of all its effects, as one undo
/// step, and closes the editor.
class _StylesButton extends StatelessWidget {
  const _StylesButton();

  Future<void> _open(BuildContext context) async {
    final cubit = context.read<VideoEditorEffectsCubit>();
    final mainBloc = context.read<VideoEditorMainBloc>();
    final scope = VideoEditorScope.of(context);
    final style = await showEffectStylesSheet(
      context,
      currentStyle: cubit.state.appliedStyle,
      dateStamp: cubit.state.dateStamp,
    );
    // The editor can be closed, or torn down, while the sheet is open; a style
    // picked then would land on nothing.
    if (style == null || !context.mounted || !cubit.state.isEditing) return;
    final effects = cubit.applyStyle(style);
    scope.editor?.setVideoEffectEntries(effects, replacesAll: true);
    mainBloc.add(const VideoEditorMainSubEditorClosed());
  }

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.videoEditorEffectStylesTitle;
    return DivineIconButton(
      icon: .bookmarkSimple,
      type: .secondary,
      size: .small,
      tooltip: label,
      semanticLabel: label,
      onPressed: () => _open(context),
    );
  }
}

/// The [FavoriteButton] of the picked effect; only while an effect is picked.
class _EffectFavoriteButton extends StatelessWidget {
  const _EffectFavoriteButton();

  @override
  Widget build(BuildContext context) {
    final type = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectedType,
    );
    if (type == null) return const SizedBox.shrink();
    final isFavorite = context.select(
      (EffectShortcutsCubit c) => c.state.isFavorite(type),
    );
    return FavoriteButton(
      label: videoEffectLabel(context, type),
      isFavorite: isFavorite,
      toggle: () => context.read<EffectShortcutsCubit>().toggleFavorite(type),
    );
  }
}

/// The intensity slider, as tall as it is allowed to be.
class _IntensitySlider extends StatelessWidget {
  const _IntensitySlider();

  /// How tall the slider is in [area] of height.
  static double heightIn(double area) => min(300, area * 0.8);

  @override
  Widget build(BuildContext context) {
    final intensity = context.select(
      (VideoEditorEffectsCubit c) => c.state.intensity,
    );
    final type = context.select(
      (VideoEditorEffectsCubit c) => c.state.selectedType,
    );
    final l10n = context.l10n;
    return Padding(
      padding: const .only(right: 16),
      child: LayoutBuilder(
        builder: (_, constraints) => VideoEditorVerticalSlider(
          height: constraints.maxHeight,
          value: intensity,
          // An intro or outro's slider changes the structure of its look.
          semanticLabel: switch (type?.introOutroLook) {
            IntroOutroLook.fade => l10n.videoEditorEffectShapeFadeColor,
            IntroOutroLook.circle => l10n.videoEditorEffectShapeCircleSoftness,
            IntroOutroLook.cinema => l10n.videoEditorEffectShapeCinemaBars,
            IntroOutroLook.curtain => l10n.videoEditorEffectShapeCurtainFolds,
            IntroOutroLook.focus => l10n.videoEditorEffectShapeFocusBlur,
            IntroOutroLook.tv => l10n.videoEditorEffectShapeTvGlow,
            IntroOutroLook.countdown =>
              l10n.videoEditorEffectShapeCountdownWear,
            IntroOutroLook.glitch => l10n.videoEditorEffectShapeGlitchBlocks,
            IntroOutroLook.pixelate => l10n.videoEditorEffectShapePixelateSize,
            IntroOutroLook.shutter => l10n.videoEditorEffectShapeShutterBlades,
            IntroOutroLook.blinds => l10n.videoEditorEffectShapeBlindsSlats,
            IntroOutroLook.eyes => l10n.videoEditorEffectShapeFocusBlur,
            IntroOutroLook.ink => l10n.videoEditorEffectShapeInkDrops,
            IntroOutroLook.zipper => l10n.videoEditorEffectShapeZipperTeeth,
            IntroOutroLook.burn => l10n.videoEditorEffectShapeTvGlow,
            IntroOutroLook.fog => l10n.videoEditorEffectShapeFogDensity,
            // The intro wipes the snow off, the outro lets it fall.
            IntroOutroLook.wiper
                when type?.placement == EditorEffectPlacement.opening =>
              l10n.videoEditorEffectShapeWipes,
            IntroOutroLook.wiper => l10n.videoEditorEffectShapeFlakeSize,
            IntroOutroLook.scratchCard => l10n.videoEditorEffectShapeCoinSize,
            IntroOutroLook.balloons => l10n.videoEditorEffectShapeBalloonSize,
            IntroOutroLook.clouds => l10n.videoEditorEffectShapeCloudSize,
            IntroOutroLook.petals => l10n.videoEditorEffectShapePetalSize,
            null => null,
          },
          onChanged: context.read<VideoEditorEffectsCubit>().setIntensity,
          onChangeEnd: (_) => VideoEditorEffectsOverlayControls._showIntroOutro(
            context,
            context.read<VideoEditorEffectsCubit>().state,
          ),
        ),
      ),
    );
  }
}

class _TopBarContent extends StatelessWidget {
  const _TopBarContent();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<VideoEditorEffectsCubit>();
    final mainBloc = context.read<VideoEditorMainBloc>();
    final scope = VideoEditorScope.of(context);
    final toolName = context.l10n.videoEditorEffectsLabel;

    return Align(
      alignment: .topCenter,
      child: VideoEditorToolbar(
        secondaryTrailing: const VideoEditorTipsButton(
          tipsContext: CameraTipsContext.editorEffects,
        ),
        closeSemanticLabel: context.l10n
            .videoEditorDiscardToolChangesSemanticLabel(toolName),
        doneSemanticLabel: context.l10n
            .videoEditorApplyToolChangesSemanticLabel(toolName),
        onClose: () {
          cubit.cancel();
          mainBloc.add(const VideoEditorMainSubEditorClosed());
        },
        onDone: () {
          final result = cubit.confirm();
          scope.editor?.setVideoEffectEntries(result.effects);
          if (result.used case final used?) {
            runDetached(
              context.read<EffectShortcutsCubit>().recordUse(used),
              'record the effect used last',
              logName: 'VideoEditorEffectsOverlayControls',
              category: LogCategory.video,
            );
          }
          if (result.replaced case final group?) {
            showExclusiveEffectReplacedSnackBar(context, group);
          }
          mainBloc.add(const VideoEditorMainSubEditorClosed());
        },
      ),
    );
  }
}

/// Says so when this device cannot show effects in the preview.
///
/// Without it the preview would quietly show the plain video, which reads as
/// "the effect does nothing" rather than "you can't see it here".
class _PreviewUnavailableNotice extends StatefulWidget {
  const _PreviewUnavailableNotice();

  @override
  State<_PreviewUnavailableNotice> createState() =>
      _PreviewUnavailableNoticeState();
}

class _PreviewUnavailableNoticeState extends State<_PreviewUnavailableNotice> {
  late final Future<bool> _canPreview = VideoEffectPreview.precache();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _canPreview,
      builder: (context, snapshot) {
        if (snapshot.data != false) return const SizedBox.shrink();
        return Padding(
          padding: const .only(left: 16, right: _sliderClearance),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.vineColors.surfaceContainer,
              borderRadius: .circular(12),
            ),
            child: Padding(
              padding: const .symmetric(horizontal: 12, vertical: 8),
              // Covers the preview, so it stops growing before it covers
              // most of it.
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: chipLabelTextScaleLimit,
                child: Text(
                  context.l10n.videoEditorChromaKeyPreviewUnavailable,
                  textAlign: .center,
                  style: VineTheme.bodySmallFont(
                    color: context.vineColors.onSurface,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
