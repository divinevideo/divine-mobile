// ABOUTME: Overlay controls for the draw editor screen: close, undo, redo and
// ABOUTME: done on top, a slider for the brush size, the animation settings and
// ABOUTME: frame bar for frame-by-frame drawing, and a hint for hiding areas.

import 'dart:math';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/draw_editor/paint_editor_stroke_width.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_brush_preview.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_frame_bar.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_frame_settings_sheet.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_frame_sync.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_hint_pill.dart';
import 'package:openvine/widgets/video_editor/video_editor_tips_button.dart';
import 'package:openvine/widgets/video_editor/video_editor_toolbar.dart';
import 'package:openvine/widgets/video_editor/video_editor_vertical_slider.dart';

/// Overlay controls for the draw editor screen.
///
/// Displays close, undo, redo, and done buttons with proper accessibility.
/// While drawing, a slider sets how thick the selected tool draws, the
/// [VideoEditorDrawFrameSettingsButton] at the bottom right turns
/// frame-by-frame drawing on, and the [VideoEditorDrawFrameBar] beside it
/// steps through the frames of the video. While the editor hides areas, a
/// hint says how until there is one, and nothing else covers the picture.
///
/// Reaches down to the preview's edge, so the frame controls and the hint sit
/// just above the bottom bar.
class VideoEditorDrawOverlayControls extends StatelessWidget {
  const VideoEditorDrawOverlayControls({super.key});

  /// The gap between the frame controls or the hint and the bottom bar below
  /// them.
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final isCensorMode = context.select(
      (VideoEditorDrawBloc b) => b.state.isCensorMode,
    );
    return Stack(
      fit: .expand,
      children: [
        if (isCensorMode)
          const Align(
            alignment: .bottomCenter,
            child: Padding(
              padding: .only(left: 24, right: 24, bottom: _gap),
              child: _CensorHint(),
            ),
          )
        else ...[
          // The slider keeps clear of the bottom bar's height, where it sits
          // in the other editors too.
          const Padding(
            padding: .only(bottom: VideoEditorConstants.bottomBarHeight),
            child: _BrushSizeControls(),
          ),
          const VideoEditorDrawFrameSync(),
          const Align(
            alignment: .bottomCenter,
            child: Padding(
              padding: .only(left: 16, right: 16, bottom: _gap),
              child: _FrameControlsRow(),
            ),
          ),
        ],
        _TopBar(isCensorMode: isCensorMode),
      ],
    );
  }
}

/// The frame bar, centered, with the animation settings button at its right.
///
/// A preview too narrow for the bar between two gear-wide slots puts the gear
/// on its own line above, so the gear never covers the next arrow and the
/// arrows keep their full tap targets; only the bar's counter shrinks. That
/// line keeps the gear at the left, clear of the brush size slider on the
/// right, which a short preview stretches down to it.
class _FrameControlsRow extends StatelessWidget {
  const _FrameControlsRow();

  /// The width of the small [VideoEditorDrawFrameSettingsButton].
  static const double _settingsButtonWidth = 48;
  static const double _spacing = 8;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fitsInOneRow =
            constraints.maxWidth - 2 * (_settingsButtonWidth + _spacing) >=
            VideoEditorDrawFrameBar.preferredMinWidth;
        if (!fitsInOneRow) {
          return const Column(
            mainAxisSize: .min,
            spacing: _spacing,
            children: [
              // Left, not start: the slider sits at the right in right-to-left
              // layouts too.
              Align(
                alignment: Alignment.centerLeft,
                child: VideoEditorDrawFrameSettingsButton(),
              ),
              Center(heightFactor: 1, child: VideoEditorDrawFrameBar()),
            ],
          );
        }
        return const Row(
          spacing: _spacing,
          crossAxisAlignment: .end,
          children: [
            SizedBox(width: _settingsButtonWidth),
            Expanded(
              child: Center(heightFactor: 1, child: VideoEditorDrawFrameBar()),
            ),
            VideoEditorDrawFrameSettingsButton(),
          ],
        );
      },
    );
  }
}

/// The brush size slider and, while it is dragged, a preview of the brush in
/// the middle of the canvas.
class _BrushSizeControls extends StatefulWidget {
  const _BrushSizeControls();

  @override
  State<_BrushSizeControls> createState() => _BrushSizeControlsState();
}

class _BrushSizeControlsState extends State<_BrushSizeControls> {
  /// Whether the slider is being dragged.
  bool _isAdjusting = false;

  /// Where the preview is centered; it keeps its place while it fades out.
  Offset? _previewCenter;

  /// The middle of the canvas, which is laid out apart from these controls.
  Offset _canvasCenter() {
    final box = context.findRenderObject()! as RenderBox;
    final canvasRect = VideoEditorScope.of(context).canvasBodyRect;
    return canvasRect == null
        ? box.size.center(Offset.zero)
        : box.globalToLocal(canvasRect.center);
  }

  void _onChanged(double value) {
    // The slider reports no drag start, so its first change is one.
    if (!_isAdjusting) {
      setState(() {
        _isAdjusting = true;
        _previewCenter = _canvasCenter();
      });
    }
    final bloc = context.read<VideoEditorDrawBloc>()
      ..add(VideoEditorDrawBrushSizeChanged(value));
    final scope = VideoEditorScope.of(context);
    scope.paintEditor?.setToolStrokeWidth(
      bloc.state.selectedTool,
      drawStrokeWidthOf(value),
      fittedBoxScale: scope.fittedBoxScale,
    );
  }

  void _onChangeEnd(double _) => setState(() => _isAdjusting = false);

  @override
  Widget build(BuildContext context) {
    final brushSize = context.select(
      (VideoEditorDrawBloc b) => b.state.brushSize,
    );
    final previewCenter = _previewCenter;
    return Stack(
      fit: .expand,
      children: [
        if (previewCenter != null)
          Positioned(
            left: previewCenter.dx,
            top: previewCenter.dy,
            child: FractionalTranslation(
              translation: const Offset(-0.5, -0.5),
              // The slider already announces the size.
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: AnimatedSwitcher(
                    duration: Duration.zero,
                    reverseDuration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : VideoEditorConstants.drawBrushPreviewFadeDuration,
                    // No child rather than an empty one: the default
                    // transition keys both alike and drops the fading dot.
                    child: _isAdjusting
                        ? const VideoEditorDrawBrushPreview()
                        : null,
                  ),
                ),
              ),
            ),
          ),
        Align(
          alignment: .centerRight,
          child: _SideSlider(
            value: brushSize,
            semanticLabel: context.l10n.videoEditorBrushSizeSemanticLabel,
            onChanged: _onChanged,
            onChangeEnd: _onChangeEnd,
          ),
        ),
      ],
    );
  }
}

/// Says how to hide an area, until the first one is drawn.
class _CensorHint extends StatelessWidget {
  const _CensorHint();

  @override
  Widget build(BuildContext context) {
    final hasArea = context.select((VideoEditorDrawBloc b) => b.state.canUndo);
    // An area may start under the hint.
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: VideoEditorConstants.censorHintFadeDuration.autoReduceMotion(
          context,
        ),
        // No child rather than an empty one: the default transition keys both
        // alike and drops the fading hint.
        child: hasArea
            ? null
            : VideoEditorHintPill(text: context.l10n.videoEditorCensorHint),
      ),
    );
  }
}

/// The vertical slider at the right edge of the draw editor.
class _SideSlider extends StatelessWidget {
  const _SideSlider({
    required this.value,
    required this.onChanged,
    required this.onChangeEnd,
    required this.semanticLabel,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .only(right: 16),
      child: LayoutBuilder(
        builder: (_, constraints) => VideoEditorVerticalSlider(
          height: min(300, constraints.maxHeight * 0.8),
          value: value,
          semanticLabel: semanticLabel,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.isCensorMode});

  final bool isCensorMode;

  @override
  Widget build(BuildContext context) {
    final scope = VideoEditorScope.of(context);
    final toolName = isCensorMode
        ? context.l10n.videoEditorCensorLabel
        : context.l10n.videoEditorDrawLabel;

    return Align(
      alignment: Alignment.topCenter,
      child:
          BlocSelector<
            VideoEditorDrawBloc,
            VideoEditorDrawState,
            ({bool canUndo, bool canRedo})
          >(
            selector: (state) =>
                (canUndo: state.canUndo, canRedo: state.canRedo),
            builder: (context, state) {
              return VideoEditorToolbar(
                secondaryTrailing: const VideoEditorTipsButton(
                  tipsContext: CameraTipsContext.editorDraw,
                ),
                closeSemanticLabel: context.l10n
                    .videoEditorDiscardToolChangesSemanticLabel(toolName),
                doneSemanticLabel: context.l10n
                    .videoEditorApplyToolChangesSemanticLabel(toolName),
                onClose: () => scope.editor?.closeSubEditor(),
                onDone: () => scope.paintEditor?.done(),
                center: Row(
                  spacing: 8,
                  children: [
                    DivineIconButton(
                      icon: .arrowArcLeft,
                      semanticLabel: context.l10n.videoEditorUndoSemanticLabel,
                      size: .small,
                      type: .ghostSecondary,
                      onPressed: state.canUndo
                          ? () => scope.paintEditor?.undoAction()
                          : null,
                    ),
                    DivineIconButton(
                      icon: .arrowArcRight,
                      semanticLabel: context.l10n.videoEditorRedoSemanticLabel,
                      size: .small,
                      type: .ghostSecondary,
                      onPressed: state.canRedo
                          ? () => scope.paintEditor?.redoAction()
                          : null,
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }
}
