// ABOUTME: Icon, labels and action of each tool of the video editor, shared by
// ABOUTME: the Add sheet and the dock over the timeline.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/tune_editor/video_editor_tune_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/video_editor_tool.dart';
import 'package:openvine/widgets/video_editor/filter_editor/open_filter_editor.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/tune_editor/open_tune_editor.dart';

/// How a [VideoEditorTool] looks and what it opens.
extension VideoEditorToolActions on VideoEditorTool {
  DivineIconName get icon => switch (this) {
    .camera => .camera,
    .library => .images,
    .layout => .squaresFour,
    .audio => .waveform,
    .voiceOver => .microphone,
    .text => .textAa,
    .filter => .circlesThree,
    .effects => .television,
    .alignLoop => .repeat,
    .tune => .slidersHorizontal,
    .draw => .scribble,
    .censor => .eyeSlash,
    .stickers => .sticker,
    .audioVisualizer => .equalizer,
    .captions => .closedCaptioning,
  };

  String label(AppLocalizations l10n) => switch (this) {
    .camera => l10n.videoEditorCameraLabel,
    .library => l10n.videoEditorLibraryLabel,
    .layout => l10n.videoEditorLayoutLabel,
    .audio => l10n.videoEditorAudioLabel,
    .voiceOver => l10n.videoEditorVoiceOverLabel,
    .text => l10n.videoEditorTextLabel,
    .filter => l10n.videoEditorFilterLabel,
    .effects => l10n.videoEditorEffectsLabel,
    .alignLoop => l10n.videoEditorLoopLabel,
    .tune => l10n.videoEditorTuneLabel,
    .draw => l10n.videoEditorDrawLabel,
    .censor => l10n.videoEditorCensorLabel,
    .stickers => l10n.videoEditorStickers,
    .audioVisualizer => l10n.videoEditorAudioVisualizerLabel,
    .captions => l10n.videoEditorCaptionsLabel,
  };

  String semanticLabel(AppLocalizations l10n) => switch (this) {
    .camera => l10n.videoEditorOpenCameraSemanticLabel,
    .library => l10n.videoEditorOpenLibrarySemanticLabel,
    .layout => l10n.videoEditorOpenLayoutSemanticLabel,
    .audio => l10n.videoEditorOpenAudioSemanticLabel,
    .voiceOver => l10n.videoEditorOpenVoiceOverSemanticLabel,
    .text => l10n.videoEditorOpenTextSemanticLabel,
    .filter => l10n.videoEditorOpenFilterSemanticLabel,
    .effects => l10n.videoEditorOpenEffectsSemanticLabel,
    .alignLoop => l10n.videoEditorLoopSemanticLabel,
    .tune => l10n.videoEditorOpenTuneSemanticLabel,
    .draw => l10n.videoEditorOpenDrawSemanticLabel,
    .censor => l10n.videoEditorOpenBlurSemanticLabel,
    .stickers => l10n.videoEditorOpenStickerSemanticLabel,
    .audioVisualizer => l10n.videoEditorOpenAudioVisualizerSemanticLabel,
    .captions => l10n.videoEditorOpenCaptionsSemanticLabel,
  };

  /// Whether the editor behind [scope] offers the tool.
  ///
  /// A layout joins the timeline as one rendered video clip, and a
  /// frames-first stop-motion composition holds stills, never a video, so it
  /// is not offered there.
  bool isOffered(VideoEditorScope scope, {required bool isStopMotion}) =>
      switch (this) {
        .layout => scope.onOpenLayout != null && !isStopMotion,
        .audioVisualizer => scope.onAddAudioVisualizer != null,
        _ => true,
      };

  /// What opens the tool.
  ///
  /// It reads what it needs from [context] now, so it can run once the sheet
  /// that [context] belongs to is closed. [onAlignLoop] aligns the loop in the
  /// editor, which owns its history.
  VoidCallback opener(
    BuildContext context, {
    required VideoEditorScope scope,
    required VoidCallback onAlignLoop,
  }) {
    switch (this) {
      case .camera:
        return scope.onOpenCamera;
      case .library:
        return scope.onOpenClipsEditor;
      case .layout:
        return () => scope.onOpenLayout?.call();
      case .audio:
        return scope.onOpenMusicLibrary;
      case .voiceOver:
        return scope.onOpenVoiceOver;
      case .text:
        return () => scope.editor?.openTextEditor();
      case .filter:
        final filterBloc = context.read<VideoEditorFilterBloc>();
        return () => openFilterEditor(filterBloc, scope);
      case .effects:
        return scope.onOpenEffects;
      case .alignLoop:
        return onAlignLoop;
      case .tune:
        final tuneBloc = context.read<VideoEditorTuneBloc>();
        return () => openTuneEditor(tuneBloc, scope);
      case .draw || .censor:
        final drawBloc = context.read<VideoEditorDrawBloc>();
        return () {
          drawBloc.add(VideoEditorDrawOpened(censor: this == .censor));
          scope.editor?.openPaintEditor();
        };
      case .stickers:
        return scope.onAddStickers;
      case .audioVisualizer:
        return () => scope.onAddAudioVisualizer?.call();
      case .captions:
        return scope.onOpenCaptions;
    }
  }
}
