// ABOUTME: Contextual tutorial launcher shared by the video editor toolbars.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_sheet.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_glass_icon_button.dart';
import 'package:unified_logger/unified_logger.dart';

/// Opens tool-specific help over the active editing session.
class VideoEditorTipsButton extends StatelessWidget {
  const VideoEditorTipsButton({
    required this.tipsContext,
    this.enabled = true,
    this.isOnGlass = false,
    super.key,
  });

  final CameraTipsContext tipsContext;
  final bool enabled;

  /// Whether the button lies on the main editor's glass.
  final bool isOnGlass;

  void _open(BuildContext context) => runDetached(
    showCameraTipsSheet(
      context,
      videosRepository: ProviderScope.containerOf(
        context,
        listen: false,
      ).read(videosRepositoryProvider),
      tipsContext: tipsContext,
      editorMainBloc: context.read<VideoEditorMainBloc>(),
    ),
    'open editor tips',
    logName: 'VideoEditorTipsButton',
    category: LogCategory.video,
  );

  @override
  Widget build(BuildContext context) {
    final onPressed = enabled ? () => _open(context) : null;
    return isOnGlass
        ? VideoEditorGlassIconButton(
            icon: .question,
            semanticLabel: context.l10n.cameraTipsOpenLabel,
            semanticIdentifier: SemanticIds.editorTipsButton,
            onPressed: onPressed,
          )
        : DivineIconButton(
            icon: .question,
            semanticLabel: context.l10n.cameraTipsOpenLabel,
            semanticIdentifier: SemanticIds.editorTipsButton,
            size: .small,
            type: .ghostSecondary,
            onPressed: onPressed,
          );
  }
}
