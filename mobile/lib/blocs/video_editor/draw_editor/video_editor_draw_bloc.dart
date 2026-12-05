import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/utils/editor_draw_brushes.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:unified_logger/unified_logger.dart';

part 'video_editor_draw_event.dart';
part 'video_editor_draw_state.dart';

/// BLoC for managing the video editor draw/paint state.
///
/// This BLoC only manages state. Editor interactions (undo, redo, close,
/// done, applying tool settings) should be done through [VideoEditorScope]
/// in the UI.
///
/// Handles:
/// - Tool selection state (the [DrawToolType.drawingTools], and blur and
///   pixelate, which hide an area instead)
/// - Color selection state
/// - Brush size state, per drawing tool
/// - Undo/redo availability state
class VideoEditorDrawBloc
    extends Bloc<VideoEditorDrawEvent, VideoEditorDrawState> {
  /// Creates a [VideoEditorDrawBloc].
  VideoEditorDrawBloc() : super(const VideoEditorDrawState()) {
    on<VideoEditorDrawCapabilitiesChanged>(_onCapabilitiesChanged);
    on<VideoEditorDrawToolSelected>(_onToolSelected);
    on<VideoEditorDrawColorSelected>(_onColorSelected);
    on<VideoEditorDrawReset>(_onReset);
    on<VideoEditorDrawOpened>(_onOpened);
    on<VideoEditorDrawCensorIntensityChanged>(_onCensorIntensityChanged);
    on<VideoEditorDrawBrushSizeChanged>(_onBrushSizeChanged);
    on<VideoEditorDrawFrameSettingsChanged>(_onFrameSettingsChanged);
    on<VideoEditorDrawFrameStepped>(_onFrameStepped);
  }

  /// Applies the animation settings; turning frame-by-frame drawing on starts
  /// on the frame at the playhead.
  void _onFrameSettingsChanged(
    VideoEditorDrawFrameSettingsChanged event,
    Emitter<VideoEditorDrawState> emit,
  ) {
    final settings = event.settings;
    // Intentional no-op: the sheet offers only these values.
    if (!VideoEditorConstants.drawOnionSkinFrameOptions.contains(
      settings.onionSkinFrames,
    )) {
      return;
    }
    final startsDrawing = settings.enabled && !state.frameMode;
    emit(
      state.copyWith(
        frameMode: settings.enabled,
        frameLength: settings.frameLength,
        onionSkinFrames: settings.onionSkinFrames,
        frameIndex: startsDrawing
            ? event.timeline.frameIndexAt(event.playhead)
            : null,
      ),
    );
  }

  /// Moves on or back by one frame.
  void _onFrameStepped(
    VideoEditorDrawFrameStepped event,
    Emitter<VideoEditorDrawState> emit,
  ) {
    if (!state.frameMode) return;
    final index = event.timeline.step(
      state.frameIndex,
      forward: event.forward,
    );
    if (index == null) return;
    emit(state.copyWith(frameIndex: index));
  }

  /// Stores how thick the selected drawing tool draws its next strokes.
  void _onBrushSizeChanged(
    VideoEditorDrawBrushSizeChanged event,
    Emitter<VideoEditorDrawState> emit,
  ) {
    final tool = state.selectedTool;
    // Intentional no-op: a censor area is a rectangle and has no stroke.
    if (tool.isCensor) return;
    emit(
      state.copyWith(
        strokeWidths: {
          ...state.strokeWidths,
          tool: drawStrokeWidthOf(event.brushSize),
        },
      ),
    );
  }

  /// Stores how strongly the selected censor tool hides an area.
  void _onCensorIntensityChanged(
    VideoEditorDrawCensorIntensityChanged event,
    Emitter<VideoEditorDrawState> emit,
  ) {
    final intensity = event.intensity.clamp(0.0, 1.0);
    switch (state.selectedTool) {
      case .blur:
        emit(state.copyWith(blurIntensity: intensity));
      case .pixelate:
        emit(state.copyWith(pixelateIntensity: intensity));
      case .pencil || .marker || .neon || .calligraphy || .rainbow || .eraser:
        // Intentional no-op: only the censor tools have an intensity.
        break;
    }
  }

  /// Picks a tool of the kind the editor opens for, keeping the last one.
  void _onOpened(
    VideoEditorDrawOpened event,
    Emitter<VideoEditorDrawState> emit,
  ) {
    if (state.selectedTool.isCensor == event.censor) return;
    final tool = event.censor ? DrawToolType.blur : DrawToolType.pencil;
    final config = tool.config;
    emit(
      state.copyWith(
        selectedTool: tool,
        mode: config.mode,
        opacity: config.opacity,
      ),
    );
  }

  /// Resets undo/redo capabilities when the draw editor opens; frame-by-frame
  /// drawing goes on from the frame at the playhead.
  void _onReset(
    VideoEditorDrawReset event,
    Emitter<VideoEditorDrawState> emit,
  ) {
    Log.debug(
      '✏️ Draw editor reset',
      name: 'VideoEditorDrawBloc',
      category: LogCategory.video,
    );
    emit(
      state.copyWith(
        canUndo: false,
        canRedo: false,
        frameIndex: event.timeline?.frameIndexAt(event.playhead) ?? 0,
        openCount: state.openCount + 1,
      ),
    );
  }

  /// Updates undo/redo availability state.
  void _onCapabilitiesChanged(
    VideoEditorDrawCapabilitiesChanged event,
    Emitter<VideoEditorDrawState> emit,
  ) {
    emit(state.copyWith(canUndo: event.canUndo, canRedo: event.canRedo));
  }

  /// Updates the drawing color state.
  void _onColorSelected(
    VideoEditorDrawColorSelected event,
    Emitter<VideoEditorDrawState> emit,
  ) {
    Log.debug(
      '🎨 Draw color selected: #${event.color.toARGB32().toRadixString(16).padLeft(8, '0')}',
      name: 'VideoEditorDrawBloc',
      category: LogCategory.video,
    );
    emit(state.copyWith(selectedColor: event.color));
  }

  /// Updates the selected tool and its configuration in state.
  void _onToolSelected(
    VideoEditorDrawToolSelected event,
    Emitter<VideoEditorDrawState> emit,
  ) {
    final tool = event.tool;
    final config = tool.config;

    Log.debug(
      '✏️ Draw tool selected: ${tool.name}',
      name: 'VideoEditorDrawBloc',
      category: LogCategory.video,
    );

    emit(
      state.copyWith(
        selectedTool: tool,
        mode: config.mode,
        opacity: config.opacity,
      ),
    );
  }
}
