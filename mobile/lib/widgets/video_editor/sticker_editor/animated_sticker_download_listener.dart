// ABOUTME: Tells the creator in the editor that an animated sticker on the
// ABOUTME: canvas did not download, and offers to try again.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/animated_stickers/animated_stickers_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/animated_stickers_missing_sheet.dart';
import 'package:unified_logger/unified_logger.dart';

/// Shows a snackbar naming every animated sticker whose download failed.
class AnimatedStickerDownloadListener extends StatelessWidget {
  const AnimatedStickerDownloadListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AnimatedStickersCubit, AnimatedStickersState>(
      listenWhen: (previous, current) =>
          !previous.failed.containsAll(current.failed),
      listener: (context, state) {
        final cubit = context.read<AnimatedStickersCubit>();
        final messenger = ScaffoldMessenger.of(context);
        // One notice for all of them: offline, every sticker of a reopened
        // draft fails right after the other.
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            DivineSnackbarContainer.snackBar(
              context.l10n.videoEditorAnimatedStickerDownloadFailed(
                stickerNames(context, state.failed),
              ),
              error: true,
              actionLabel: context.l10n.commonRetry,
              onActionPressed: () {
                messenger.hideCurrentSnackBar();
                runDetached(
                  cubit.retryFailed(),
                  'download the failed animated stickers again',
                  logName: 'AnimatedStickerDownloadListener',
                  category: LogCategory.video,
                );
              },
            ),
          );
      },
      child: child,
    );
  }
}
