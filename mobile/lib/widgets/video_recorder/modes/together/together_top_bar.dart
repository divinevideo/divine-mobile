// ABOUTME: Top bar of the camera's Together tab: close the recorder and open
// ABOUTME: the tips, where the filming modes have them

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_sheet.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_navigation.dart';
import 'package:unified_logger/unified_logger.dart';

/// The Together tab's close and tips buttons.
class TogetherTopBar extends ConsumerWidget {
  /// Creates the bar.
  const TogetherTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const .fromLTRB(12, 12, 12, 0),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          DivineIconButton(
            icon: .x,
            semanticLabel: context.l10n.videoRecorderCloseLabel,
            semanticIdentifier: SemanticIds.cameraCloseButton,
            size: .small,
            type: .ghostSecondary,
            onPressed: () => closeVideoRecorder(context, ref),
          ),
          DivineIconButton(
            icon: .question,
            semanticLabel: context.l10n.cameraTipsOpenLabel,
            semanticIdentifier: SemanticIds.cameraTipsButton,
            size: .small,
            type: .ghostSecondary,
            onPressed: () => runDetached(
              showCameraTipsSheet(
                context,
                videosRepository: ref.read(videosRepositoryProvider),
                tipsContext: .recorderTogether,
                recorderBloc: context.read<VideoRecorderBloc>(),
              ),
              'open camera tips',
              logName: 'TogetherTopBar',
              category: LogCategory.video,
            ),
          ),
        ],
      ),
    );
  }
}
