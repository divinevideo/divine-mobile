// ABOUTME: Save action button for the video feed overlay.
// ABOUTME: Adds the video to the viewer's bookmarks, or removes it.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_save/video_save_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_action_button.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_content_action_feedback.dart';

/// Save action button for the video overlay action column.
///
/// Toggles [video] in the viewer's bookmarks, the same list the share sheet's
/// Save writes, and tints the icon while the video is saved.
///
/// The preview variant, for a video that is not published yet, only reports
/// the tap through [onInteracted].
class SaveActionButton extends ConsumerWidget {
  const SaveActionButton({required this.video, super.key, this.onInteracted});

  const SaveActionButton.preview({super.key, this.onInteracted}) : video = null;

  final VideoEvent? video;
  final VoidCallback? onInteracted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final video = this.video;
    if (video == null) return _SaveButton(onPressed: onInteracted);

    // Rebuilt with the Nostr client, for instance on an account switch: the
    // cubit must not toggle through a disposed repository.
    final bookmarksRepository = ref.watch(bookmarksRepositoryProvider);
    return BlocProvider<VideoSaveCubit>(
      key: ValueKey(bookmarksRepository),
      create: (_) => VideoSaveCubit(
        video: video,
        bookmarksRepository: bookmarksRepository,
      ),
      child: SaveActionView(onInteracted: onInteracted),
    );
  }
}

/// The Save button for the [VideoSaveCubit] above it, reporting each toggle's
/// outcome in a snackbar.
@visibleForTesting
class SaveActionView extends StatelessWidget {
  const SaveActionView({super.key, this.onInteracted});

  final VoidCallback? onInteracted;

  @override
  Widget build(BuildContext context) {
    return BlocListener<VideoSaveCubit, VideoSaveState>(
      listenWhen: (previous, current) =>
          current.result != null && previous.result != current.result,
      listener: (context, state) {
        final result = state.result;
        if (result == null) return;
        final (message, isError) = videoSaveFeedbackMessage(
          context.l10n,
          result,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(message, error: isError),
        );
      },
      child: BlocSelector<VideoSaveCubit, VideoSaveState, (bool, bool)>(
        selector: (state) => (state.isSaved, state.isSaving),
        builder: (context, data) {
          final (isSaved, isSaving) = data;
          return _SaveButton(
            isSaved: isSaved,
            isSaving: isSaving,
            onPressed: () {
              onInteracted?.call();
              runDetached(
                context.read<VideoSaveCubit>().setSaved(!isSaved),
                'update video bookmark',
                logName: 'SaveActionButton',
                category: LogCategory.ui,
              );
            },
          );
        },
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    this.isSaved = false,
    this.isSaving = false,
    this.onPressed,
  });

  final bool isSaved;
  final bool isSaving;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return VideoActionButton(
      icon: DivineIconName.bookmarkSimple,
      semanticIdentifier: SemanticIds.saveButton,
      semanticLabel: isSaved
          ? context.l10n.shareSheetRemoveFromSaved
          : context.l10n.videoActionSave,
      iconColor: isSaved ? VineTheme.vineGreen : VineTheme.whiteText,
      labelWhenZero: context.l10n.shareSheetSave,
      isLoading: isSaving,
      onPressed: onPressed,
    );
  }
}
