import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/branded_loading_scaffold.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight_host.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_flying_picture.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_landing.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_editor_layout.dart';
import 'package:openvine/widgets/video_editor/clip_editor_result_listeners.dart';
import 'package:openvine/widgets/video_editor/clip_operation_progress_overlays.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_overlay_controls.dart';
import 'package:openvine/widgets/video_editor/effects_editor/open_effects_editor.dart';
import 'package:openvine/widgets/video_editor/effects_editor/remote_look_listener.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_overlay_controls.dart';
import 'package:openvine/widgets/video_editor/filter_editor/video_editor_filter_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/filter_editor/video_editor_filter_overlay_controls.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_inset.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_caption_preview_overlay.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_dock.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_finish_listener.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_overlay_actions.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_remove_area.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/mask_editor/video_editor_mask_editor_view.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/animated_sticker_download_listener.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_loop_repair_listener.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_control_bar.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/tracking/layer_tracking_actions.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline.dart';
import 'package:openvine/widgets/video_editor/tune_editor/video_editor_tune_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/tune_editor/video_editor_tune_overlay_controls.dart';
import 'package:openvine/widgets/video_editor/video_editor_edge_slide_builder.dart';

/// Duration for the timeline ↔ bottom-actions switch animation.
const _switchDuration = Duration(milliseconds: 240);

/// How long the dock takes to leave or enter the screen.
const _dockDuration = Duration(milliseconds: 300);

/// A scaffold widget that provides the standard layout for the video editor.
///
/// This widget arranges the video editor UI into three main sections:
/// - A main editor area that displays the video with proper aspect ratio
/// - Overlay controls positioned on top of the video
/// - A bottom bar for additional controls (e.g., timeline, tools)
class VideoEditorScaffold extends StatelessWidget {
  /// Creates a [VideoEditorScaffold].
  const VideoEditorScaffold({required this.isLoading, super.key});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: VideoEditorConstants.uiOverlayStyleFor(context.vineColors),
      child: VideoEditorFinishListener(
        child: LoopRepairResultListener(
          child: EditorMetadataFlightHost(
            child: Stack(
              fit: .expand,
              children: [
                // No bottom bar: the dock overlays the timeline, so showing or
                // hiding it never resizes the canvas.
                RecorderEditorArrivalBuilder(
                  builder: (context, arrival, body) {
                    final color = context.vineColors.surfaceContainerHigh;
                    return Scaffold(
                      backgroundColor: color.withValues(
                        alpha: color.a * arrival,
                      ),
                      resizeToAvoidBottomInset: false,
                      body: body,
                    );
                  },
                  child: LayerTrackingResultListener(
                    child: ClipEditorResultListeners(
                      child: AnimatedStickerDownloadListener(
                        child: RemoteLookListener(
                          // For the dock and the buttons at the top, which
                          // share a blur.
                          child: BackdropGroup(
                            child: _ScaffoldBody(isLoading: isLoading),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const _OperationProgressOverlays(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The progress overlays of long editor operations, above the whole scaffold.
///
/// Covering the scaffold rather than one part of it keeps every editor
/// control, the dock over the timeline included, from taking taps or
/// screen-reader focus mid-operation.
class _OperationProgressOverlays extends StatelessWidget {
  const _OperationProgressOverlays();

  @override
  Widget build(BuildContext context) {
    // Outside the scaffold nothing else gives the overlays' text a style.
    return const Material(
      type: .transparency,
      child: Stack(
        fit: .expand,
        clipBehavior: .none,
        children: [
          ClipOperationProgressOverlays(),
          LayerTrackingProgressOverlay(),
          LoopRepairProgressOverlay(),
        ],
      ),
    );
  }
}

/// Lays out the preview and the timeline: stacked, the timeline below the
/// preview, or in a wide landscape window (see
/// [AdaptiveLayout.isWideLandscape]) side by side, the preview at full height
/// on the leading side and the timeline beside it. Either way it ends at a
/// status bar column.
class _ScaffoldBody extends StatefulWidget {
  const _ScaffoldBody({required this.isLoading});

  final bool isLoading;

  @override
  State<_ScaffoldBody> createState() => _ScaffoldBodyState();
}

class _ScaffoldBodyState extends State<_ScaffoldBody> {
  // Keep the preview and the timeline, the editor and the thumbnail cache
  // with them, when a rotation or a fold moves them to the other layout.
  final GlobalKey _previewKey = GlobalKey(debugLabel: 'video-editor-preview');
  final GlobalKey _timelineKey = GlobalKey(
    debugLabel: 'video-editor-timeline',
  );

  /// Where the timeline's playhead is, for the dock's cut below it.
  final _playheadPosition = ValueNotifier<Duration>(Duration.zero);

  @override
  void dispose() {
    _playheadPosition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preview = _PreviewBehindToolBarKeyboard(
      child: Stack(
        key: _previewKey,
        fit: .expand,
        clipBehavior: .none,
        children: [
          EditorMetadataFlightRegion(
            child: Stack(
              fit: .expand,
              clipBehavior: .none,
              children: [
                if (widget.isLoading)
                  const BrandedLoadingScaffold()
                else
                  const RecorderEditorVideoPart(child: VideoEditorCanvas()),

                const RecorderEditorVideoPart(
                  // The caption positions itself in a stack.
                  child: Stack(
                    fit: .expand,
                    clipBehavior: .none,
                    children: [VideoEditorCaptionPreviewOverlay()],
                  ),
                ),
              ],
            ),
          ),

          // Below the timeline and the dock, which come after the preview.
          const RecorderEditorFlyingPicture(),
          const RecorderEditorVideoPart(child: EditorMetadataFlyingPicture()),

          const _OverlayControls(),
        ],
      ),
    );
    if (!context.adaptiveLayout.isWideLandscape) {
      return StatusBarColumnSafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(child: _QuickPreviewFrame(child: preview)),
                EditorMetadataDepartureCurtain(
                  child: _TimelineSection(
                    key: _timelineKey,
                    playheadPosition: _playheadPosition,
                  ),
                ),
                const _MaskEditorPanelSpace(),
                const _CaptionsPanelSpace(),
              ],
            ),
            Positioned.fill(
              child: _Dock(playheadPosition: _playheadPosition),
            ),
          ],
        ),
      );
    }
    return StatusBarColumnSafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sideWidth = videoEditorSidePanelWidth(constraints.biggest);
          return Row(
            children: [
              // Takes the whole width while the timeline steps aside.
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: preview),
                    const _MaskEditorPanelSpace(),
                  ],
                ),
              ),
              EditorMetadataDepartureCurtain(
                child: _TimelineSection(
                  key: _timelineKey,
                  playheadPosition: _playheadPosition,
                  width: sideWidth,
                ),
              ),
              _CaptionsPanelSpace(width: sideWidth),
            ],
          );
        },
      ),
    );
  }
}

/// Keeps the video of the start view in the middle of the whole screen, as
/// wide as it is where its shape allows.
///
/// The top buttons and the dock lie at the edges of the screen, partly over
/// the video. It stays in place while a text is written, as the text flies
/// from and to its place on it.
class _QuickPreviewFrame extends StatelessWidget {
  const _QuickPreviewFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isQuickView = context.isEditorQuickView;
    final hasToolBar = context.select(
      (VideoEditorMainBloc bloc) =>
          _TimelineSectionState._shouldHide(bloc.state.openSubEditor) ||
          bloc.state.isCanvasFullscreen,
    );
    final statusBar = MediaQuery.viewPaddingOf(context).top;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isQuickView && !hasToolBar ? 1 : 0),
      duration: _switchDuration.autoReduceMotion(context),
      curve: Curves.easeInOut,
      child: child,
      builder: (context, frame, child) =>
          VideoEditorCanvasInset(top: (1 - frame) * statusBar, child: child!),
    );
  }
}

/// The dock at the foot of the screen, or in the start view the trash while a
/// text or sticker is dragged, which deletes what is dropped on it.
///
/// It stays while the timeline opens and only changes its buttons. It leaves
/// over the bottom of the screen when the controls of a selection or another
/// editor take over, and comes back the same way. It belongs to the screen
/// rather than to the preview, whose foot rises with the timeline and would
/// carry the dock up along with it.
class _Dock extends StatelessWidget {
  const _Dock({required this.playheadPosition});

  final ValueListenable<Duration> playheadPosition;

  @override
  Widget build(BuildContext context) {
    final (isCovered, isDragging) = context.select(
      (VideoEditorMainBloc bloc) => (
        bloc.state.isSubEditorOpen || bloc.state.isCanvasFullscreen,
        bloc.state.isLayerInteractionActive,
      ),
    );
    final hasClips = context.select(
      (ClipEditorBloc bloc) => bloc.state.clips.isNotEmpty,
    );
    final isTimeline = !context.isEditorQuickView;
    final hasTimelineTools = TimelineControlsBar.offersEditingTools(context);
    final isShown = hasClips && !isCovered && (!isTimeline || hasTimelineTools);
    final bottomInset = VideoEditorDock.bottomInsetOf(context);
    final slide = VideoEditorDock.extent + bottomInset;

    return IgnorePointer(
      ignoring: !isShown || isDragging,
      // Slides rather than fades with the editor: a dock that fades has
      // nothing to blur.
      child: VideoEditorEdgeSlideBuilder(
        builder: (context, away, dock) => Transform.translate(
          offset: Offset(0, away * slide),
          child: dock,
        ),
        child: Align(
          alignment: .bottomCenter,
          child: Padding(
            padding: .only(bottom: bottomInset),
            child: AnimatedSwitcher(
              duration: _dockDuration.autoReduceMotion(context),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => child is _QuickTrash
                  // In its place, not through the dock that makes way.
                  ? ScaleTransition(scale: animation, child: child)
                  : AnimatedBuilder(
                      animation: animation,
                      child: child,
                      // Past the space it keeps clear of, so nothing of it stays.
                      builder: (context, child) => Transform.translate(
                        offset: Offset(0, (1 - animation.value) * slide),
                        child: child,
                      ),
                    ),
              child: !isShown
                  ? const SizedBox.shrink()
                  : isDragging && !isTimeline
                  ? const _QuickTrash()
                  : VideoEditorMainBottomBar(
                      isTimeline: isTimeline,
                      playheadPosition: playheadPosition,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The trash, as tall as the dock it stands in for.
class _QuickTrash extends StatelessWidget {
  const _QuickTrash();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: VideoEditorDock.extent,
    child: VideoEditorRemoveArea(),
  );
}

/// Folds the timeline up to nothing in the start view, keeping it mounted so
/// its thumbnails are there when it opens.
class _QuickViewFold extends StatelessWidget {
  const _QuickViewFold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isFolded = context.isEditorQuickView;
    return ExcludeFocus(
      excluding: isFolded,
      child: ExcludeSemantics(
        excluding: isFolded,
        child: ClipRect(
          child: AnimatedAlign(
            duration: _switchDuration.autoReduceMotion(context),
            curve: Curves.easeInOut,
            alignment: .topCenter,
            heightFactor: isFolded ? 0 : 1,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Keeps the preview from making room for the keyboard while a tool bar or the
/// captions editor takes the timeline's place.
///
/// The bar already rides over the keyboard its search field raises (see
/// [_BottomActions]), which leaves the preview only what is above it. The
/// filter and tune editors of pro_image_editor are routes over the preview
/// whose scaffold would shrink them by the whole keyboard height again, so
/// the filter's preview vanished while its search was typed in.
class _PreviewBehindToolBarKeyboard extends StatelessWidget {
  const _PreviewBehindToolBarKeyboard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasToolBar = context.select(
      (VideoEditorMainBloc bloc) =>
          _TimelineSectionState._shouldHide(bloc.state.openSubEditor) ||
          bloc.state.isEditingCaptions,
    );
    return MediaQuery.removeViewInsets(
      context: context,
      removeBottom: hasToolBar,
      child: child,
    );
  }
}

/// Keeps the panel of the mask editor or a clip's motion editor clear of the
/// canvas.
///
/// The timeline steps aside while either is open, as it does for every
/// full-screen canvas tool; without this the canvas would grow under the
/// panel, and a shape dragged there could be neither seen nor grabbed again.
/// The space follows the panel as it grows and shrinks with its sliders.
class _MaskEditorPanelSpace extends StatelessWidget {
  const _MaskEditorPanelSpace();

  @override
  Widget build(BuildContext context) {
    final isEditingMask = context.select(
      (VideoEditorMainBloc bloc) =>
          bloc.state.isEditingMask || bloc.state.isEditingClipMotion,
    );
    final panelHeight = VideoEditorScope.maybeOf(
      context,
    )?.canvasToolPanelHeightNotifier;
    if (panelHeight == null) {
      return _MaskEditorPanelSpaceBox(
        height: isEditingMask
            ? videoEditorMaskPanelMaxHeight(MediaQuery.textScalerOf(context))
            : 0,
      );
    }
    return ValueListenableBuilder<double>(
      valueListenable: panelHeight,
      builder: (context, height, _) =>
          _MaskEditorPanelSpaceBox(height: isEditingMask ? height : 0),
    );
  }
}

/// The space below the canvas, [height] above the bottom safe area while it
/// is open, moving with the mask editor's panel as that changes height.
class _MaskEditorPanelSpaceBox extends StatelessWidget {
  const _MaskEditorPanelSpaceBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : videoEditorMaskPanelResizeDuration,
      curve: Curves.easeInOut,
      color: context.vineColors.surfaceContainerHigh,
      height: height > 0 ? height + MediaQuery.paddingOf(context).bottom : 0,
    );
  }
}

/// Keeps the captions editor's panel clear of the canvas, so the video stays
/// in view above the panel, or beside it in a wide landscape window.
class _CaptionsPanelSpace extends StatelessWidget {
  const _CaptionsPanelSpace({this.width});

  /// The width of the panel beside the preview, or null when it is below it.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final isEditingCaptions = context.select(
      (VideoEditorMainBloc bloc) => bloc.state.isEditingCaptions,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isEditingCaptions ? 1 : 0),
      duration: _switchDuration.autoReduceMotion(context),
      curve: Curves.easeInOut,
      builder: (context, open, _) => ColoredBox(
        color: context.vineColors.surfaceContainerHigh,
        child: width == null
            ? SizedBox(height: open * captionsEditorPanelHeight(context))
            : SizedBox(width: open * width!),
      ),
    );
  }
}

class _TimelineSection extends StatefulWidget {
  const _TimelineSection({
    required this.playheadPosition,
    this.width,
    super.key,
  });

  final ValueNotifier<Duration> playheadPosition;

  /// The width of the section beside the preview, or null below it.
  final double? width;

  @override
  State<_TimelineSection> createState() => _TimelineSectionState();
}

class _TimelineSectionState extends State<_TimelineSection>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _animation;

  /// Collapses the whole section — timeline and bottom actions alike — while
  /// the canvas has the full screen (a slide point being placed, the voice-over
  /// recorder playing the preview behind its controls) or the captions editor
  /// takes its place.
  late final AnimationController _collapseController;
  late final CurvedAnimation _collapseAnimation;

  /// Keeps the timeline, and its thumbnail cache, when a rotation moves it
  /// between the stacked and the side-by-side column.
  final GlobalKey _timelineKey = GlobalKey(
    debugLabel: 'video-editor-timeline-scaffold',
  );

  static bool _shouldHide(SubEditorType? type) =>
      type == .draw || type == .filter || type == .tune || type == .effects;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _switchDuration);
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _collapseController = AnimationController(
      vsync: this,
      duration: _switchDuration,
    );
    _collapseAnimation = CurvedAnimation(
      parent: _collapseController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _animation.dispose();
    _controller.dispose();
    _collapseAnimation.dispose();
    _collapseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    // Keep timeline always in tree to preserve thumbnail
    // cache. SizeTransition clips without unmounting.
    final timeline = SizeTransition(
      sizeFactor: ReverseAnimation(_animation),
      alignment: AlignmentDirectional.topStart,
      child: Padding(
        padding: const .only(top: 12),
        child: VideoEditorTimelineScaffold(
          key: _timelineKey,
          fillHeight: width != null,
          playheadPosition: widget.playheadPosition,
        ),
      ),
    );
    final bottomActions = SizeTransition(
      sizeFactor: _animation,
      alignment: AlignmentDirectional.topStart,
      child: const _BottomActions(),
    );
    final content = width == null
        ? Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              _QuickViewFold(child: timeline),
              bottomActions,
            ],
          )
        // Beside the preview the timeline fills the column, and the tool
        // bars that replace it sit at its bottom.
        : Column(
            mainAxisAlignment: .end,
            crossAxisAlignment: .stretch,
            children: [
              Flexible(child: timeline),
              bottomActions,
            ],
          );
    return MultiBlocListener(
      listeners: [
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (prev, curr) =>
              _shouldHide(prev.openSubEditor) !=
              _shouldHide(curr.openSubEditor),
          listener: (context, state) {
            if (_shouldHide(state.openSubEditor)) {
              _controller.forward();
            } else {
              _controller.reverse();
            }
          },
        ),
        // Done, close and the back gesture all end up here.
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (prev, curr) =>
              prev.openSubEditor == SubEditorType.effects &&
              curr.openSubEditor != SubEditorType.effects,
          listener: (context, state) => pausePlaybackStartedByEffectsEditor(
            context.read<VideoEditorMainBloc>(),
            context.read<VideoEditorEffectsCubit>(),
          ),
        ),
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (prev, curr) =>
              prev.isCanvasFullscreen != curr.isCanvasFullscreen,
          listener: (context, state) {
            if (state.isCanvasFullscreen) {
              _collapseController.forward();
            } else {
              _collapseController.reverse();
            }
          },
        ),
      ],
      child: Stack(
        fit: .passthrough,
        children: [
          RecorderEditorArrivalBuilder(
            builder: (context, arrival, section) =>
                Opacity(opacity: arrival, child: section),
            // Beside the preview the section steps aside to the trailing side,
            // filling a column of its own.
            child: SizeTransition(
              sizeFactor: ReverseAnimation(_collapseAnimation),
              axis: width == null ? Axis.vertical : Axis.horizontal,
              alignment: width == null
                  ? AlignmentDirectional.topStart
                  : AlignmentDirectional.centerEnd,
              child: ColoredBox(
                color: context.vineColors.surfaceContainerHigh,
                child: SizedBox(
                  width: width,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: width == null ? 1 : null,
                    child: content,
                  ),
                ),
              ),
            ),
          ),
          // The part of its way that leads over the timeline, which covers
          // what the preview draws beyond its bounds. Once the timeline is
          // gone that copy shows the whole way, and this one would double the
          // picture where it fades into the clip button.
          Positioned.fill(
            child: RecorderEditorArrivalBuilder(
              builder: (context, arrival, picture) =>
                  Opacity(opacity: arrival > 0 ? 1 : 0, child: picture),
              child: const ClipRect(child: RecorderEditorFlyingPicture()),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayControls extends StatelessWidget {
  const _OverlayControls();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VideoEditorMainBloc, VideoEditorMainState>(
      buildWhen: (previous, current) =>
          previous.isLayerInteractionActive !=
              current.isLayerInteractionActive ||
          previous.openSubEditor != current.openSubEditor ||
          previous.isPlacingSlidePoint != current.isPlacingSlidePoint ||
          previous.isEditingMask != current.isEditingMask ||
          previous.isEditingClipMotion != current.isEditingClipMotion ||
          previous.isMarkingTrackRegion != current.isMarkingTrackRegion,
      builder: (context, state) => switch (state) {
        // The point picker, the mask and motion editors and the tracking
        // region picker bring their own controls and own the whole screen.
        _
            when state.isPlacingSlidePoint ||
                state.isEditingMask ||
                state.isEditingClipMotion ||
                state.isMarkingTrackRegion =>
          const SizedBox.shrink(),
        _ when state.isLayerInteractionActive => const SizedBox(),
        // Text-Editor
        VideoEditorMainState(openSubEditor: .text) => const SizedBox.shrink(),
        // The voice-over recorder brings its own toolbar over the preview.
        VideoEditorMainState(openSubEditor: .voiceOver) =>
          const SizedBox.shrink(),
        // So does the captions editor.
        VideoEditorMainState(openSubEditor: .captions) =>
          const SizedBox.shrink(),
        // Draw-Editor: reaches down to the preview's edge, where its frame
        // controls sit above the bottom bar.
        VideoEditorMainState(openSubEditor: .draw) =>
          const VideoEditorDrawOverlayControls(
            key: ValueKey('Draw-Overlay-Controls'),
          ),
        // Filter-Editor: reaches down to the preview's edge, where its
        // settings button sits above the bottom bar, like the effects
        // editor's.
        VideoEditorMainState(openSubEditor: .filter) =>
          const VideoEditorFilterOverlayControls(
            key: ValueKey('Filter-Overlay-Controls'),
          ),
        // Tune-Editor
        VideoEditorMainState(openSubEditor: .tune) => const Padding(
          key: ValueKey('Tune-Overlay-Controls'),
          padding: .only(bottom: VideoEditorConstants.bottomBarHeight),
          child: VideoEditorTuneOverlayControls(),
        ),
        // Effects-Editor: reaches down to the preview's edge, where its
        // on-the-beat card sits, and centers its slider below its toolbar.
        VideoEditorMainState(openSubEditor: .effects) =>
          const VideoEditorEffectsOverlayControls(
            key: ValueKey('Effects-Overlay-Controls'),
          ),
        // Fallback
        _ => const VideoEditorMainOverlayActions(),
      },
    );
  }
}

/// Bottom section that switches between different toolbars based on context.
///
/// Only visible while the draw, filter, tune or effects editor is open. Otherwise
/// the timeline is shown instead (see [_TimelineSection]).
class _BottomActions extends StatefulWidget {
  const _BottomActions();

  @override
  State<_BottomActions> createState() => _BottomActionsState();
}

class _BottomActionsState extends State<_BottomActions> {
  /// The sub-editor last open. Closing clears the open one at once, while the
  /// bar collapses for a moment longer; keeping its height for that moment
  /// stops the taller effects and filter bars from snapping down first.
  SubEditorType? _lastOpened;

  /// The sub-editor open as of the last build, or null while none was.
  SubEditorType? _openBefore;

  /// Whether focus is in the bar, as in the search field of the effects or
  /// filter picker.
  bool _hasFocus = false;

  /// Whether the effects or filter bar rides on the keyboard: from when its
  /// search field raises the keyboard until the keyboard is all the way down
  /// again, so the bar sinks with it rather than dropping behind it. Not for
  /// a keyboard raised elsewhere, as by a sheet's field over the editor.
  bool _ridesKeyboard = false;

  @override
  Widget build(BuildContext context) {
    final systemNavigationBarHeight = MediaQuery.viewPaddingOf(context).bottom;
    final openSubEditor = context.select(
      (VideoEditorMainBloc b) => b.state.openSubEditor,
    );
    _lastOpened = openSubEditor ?? _lastOpened;
    // A bar that opens does so at its own height, not from the one before it.
    final staysOpen = openSubEditor != null && openSubEditor == _openBefore;
    _openBefore = openSubEditor;
    final barHeight = switch (_lastOpened) {
      SubEditorType.effects => VideoEditorEffectsBottomBar.heightOf(context),
      SubEditorType.filter => VideoEditorFilterBottomBar.heightOf(context),
      // The Color and Curve sections are taller than a slider.
      SubEditorType.tune => VideoEditorTuneBottomBar.heightOf(context),
      SubEditorType.draw => VideoEditorDrawBottomBar.heightOf(context),
      _ => VideoEditorConstants.bottomBarHeight,
    };
    final isPickerBar =
        _lastOpened == SubEditorType.effects ||
        _lastOpened == SubEditorType.filter;
    var bottomInset = systemNavigationBarHeight;
    // How far up from the bar's foot the navigation bar or the keyboard
    // covers it.
    var coveredBottom = systemNavigationBarHeight;
    if (isPickerBar && (_hasFocus || _ridesKeyboard)) {
      final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
      // Follows focus and the keyboard anew on every build.
      _ridesKeyboard = keyboardHeight > 0;
      coveredBottom = math.max(systemNavigationBarHeight, keyboardHeight);
      // The picker's grid scrolls on behind the keyboard, as it does behind
      // the navigation bar, but never so far up that the bar would not fit
      // the window.
      bottomInset = math.min(
        coveredBottom,
        math.max(
          systemNavigationBarHeight,
          MediaQuery.sizeOf(context).height -
              MediaQuery.viewPaddingOf(context).top -
              barHeight,
        ),
      );
    }

    final mediaQuery = MediaQuery.of(context);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (hasFocus) => setState(() => _hasFocus = hasFocus),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: barHeight),
        duration: staysOpen
            ? _switchDuration.autoReduceMotion(context)
            : Duration.zero,
        curve: Curves.easeInOut,
        // On the way to another height the bar stands at its new one, on the
        // same foot, and the section around it clips what is still too tall.
        builder: (context, height, child) => SizedBox(
          height: bottomInset + height,
          child: OverflowBox(
            alignment: .bottomCenter,
            minHeight: bottomInset + barHeight,
            maxHeight: bottomInset + barHeight,
            child: child,
          ),
        ),
        // The bars read the keyboard they ride on as more of the navigation
        // bar they reach under: all of it, also where a short window leaves
        // the bar lifted less than the keyboard is high, so the grid's last
        // row can still scroll clear of it.
        child: MediaQuery(
          data: mediaQuery.copyWith(
            viewPadding: mediaQuery.viewPadding.copyWith(bottom: coveredBottom),
            viewInsets: mediaQuery.viewInsets.copyWith(bottom: 0),
          ),
          child: switch (openSubEditor) {
            // Draw-Bar
            SubEditorType.draw => const VideoEditorDrawBottomBar(
              key: ValueKey('Draw-Editor-Bottom-Bar'),
            ),
            // Filter-Bar: reaches under the system navigation bar, where its
            // grid scrolls on.
            SubEditorType.filter => const VideoEditorFilterBottomBar(
              key: ValueKey('Filter-Editor-Bottom-Bar'),
            ),
            // Tune-Bar
            SubEditorType.tune => Padding(
              padding: .only(bottom: systemNavigationBarHeight),
              child: const VideoEditorTuneBottomBar(
                key: ValueKey('Tune-Editor-Bottom-Bar'),
              ),
            ),
            // Effects-Bar: reaches under the system navigation bar, where its
            // grid scrolls on.
            SubEditorType.effects => const VideoEditorEffectsBottomBar(
              key: ValueKey('Effects-Editor-Bottom-Bar'),
            ),
            // Nothing open: the bar is collapsed, or collapsing after its
            // sub-editor closed (see _lastOpened).
            _ => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }
}
