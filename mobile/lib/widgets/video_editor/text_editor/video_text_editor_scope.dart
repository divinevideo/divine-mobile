// ABOUTME: InheritedWidget providing access to the TextEditorState instance.
// ABOUTME: Allows child widgets to call text editor methods directly.

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_editor/text_editor/video_editor_text_bloc.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// Provides access to the [TextEditorState] for descendant widgets.
///
/// This allows overlay widgets to directly call text editor methods
/// (toggleTextAlign, toggleBackgroundMode, etc.) without needing callbacks.
///
/// Usage:
/// ```dart
/// VideoTextEditorScope.of(context).editor.toggleTextAlign();
/// ```
class VideoTextEditorScope extends InheritedWidget {
  /// Creates a [VideoTextEditorScope].
  const VideoTextEditorScope({
    required this.editorKey,
    required super.child,
    super.key,
  });

  /// The key for the [TextEditorState].
  ///
  /// Access the state lazily via [editor] to avoid null issues during
  /// the first build frame.
  final GlobalKey<TextEditorState> editorKey;

  /// The [TextEditorState] instance.
  TextEditorState get editor => editorKey.currentState!;

  /// Applies effects to the live text and keeps the controls in sync.
  static void applyEffects(BuildContext context, TextEffects effects) {
    final editor = of(context).editor;
    editor
      ..setOutline(width: effects.outlineWidth, color: effects.outlineColor)
      ..setTextStyle(effects.applyToStyle(editor.selectedTextStyle))
      ..setEffect(effects.look);
    context.read<VideoEditorTextBloc>().add(
      VideoEditorTextEffectsChanged(effects),
    );
  }

  /// Gets the nearest [VideoTextEditorScope] from the widget tree.
  ///
  /// Throws if no [VideoTextEditorScope] is found.
  static VideoTextEditorScope of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<VideoTextEditorScope>();
    assert(scope != null, 'No VideoTextEditorScope found in context');
    return scope!;
  }

  /// Gets the nearest [VideoTextEditorScope] from the widget tree, or null.
  static VideoTextEditorScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<VideoTextEditorScope>();
  }

  @override
  bool updateShouldNotify(VideoTextEditorScope oldWidget) =>
      editorKey != oldWidget.editorKey;
}
