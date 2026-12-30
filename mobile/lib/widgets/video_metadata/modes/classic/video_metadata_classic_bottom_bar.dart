import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/only_me_uploads_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/utils/gallery_save_utils.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_bottom_bar.dart';
import 'package:openvine/widgets/video_metadata/video_series_not_created_snack_bar.dart';
import 'package:openvine/widgets/video_metadata/video_series_scheduled_snack_bar.dart';

/// Bottom bar with "Save for Later" and "Post" buttons for video metadata.
///
/// Buttons are disabled with reduced opacity when metadata is invalid.
/// Handles shared gallery-save logic for both actions (DRY).
class VideoMetadataClassicBottomBar extends ConsumerWidget {
  /// Creates a video metadata bottom bar.
  const VideoMetadataClassicBottomBar({super.key});

  Future<void> _onPost(BuildContext context, WidgetRef ref) async {
    // Retry is offered by a snack bar that can outlive this screen.
    if (!context.mounted) return;
    final notifier = ref.read(videoEditorProvider.notifier);
    final editor = ref.read(videoEditorProvider);
    if (editor.isPosting || editor.isSavingDraft) return;
    if (editor.localOnly && !ref.read(onlyMeUploadsProvider)) return;
    final isCurrent = notifier.currentDraftGuard();
    notifier.setPosting(value: true);
    try {
      // A new series is created before the gallery copy, so a retry after
      // it failed does not copy the video twice.
      await notifier.createRequestedSeries();
      if (!context.mounted || !isCurrent()) return;
      if (!editor.localOnly) {
        await saveToGallery(context, ref);
        if (!context.mounted || !isCurrent()) return;
      }

      await notifier.postVideo(context);
    } on VideoSeriesPartTooShortException {
      if (!context.mounted || !isCurrent()) return;
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.videoSeriesPartTooShort,
          error: true,
        ),
      );
    } on VideoSeriesScheduledException {
      if (!context.mounted || !isCurrent()) return;
      showVideoSeriesScheduledSnackBar(context);
    } on VideoSeriesNotCreatedException catch (error) {
      if (!context.mounted || !isCurrent()) return;
      showVideoSeriesNotCreatedSnackBar(
        context,
        reason: error.reason,
        onRetry: () => _onPost(context, ref),
      );
    } finally {
      if (isCurrent()) notifier.setPosting(value: false);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(videoEditorProvider.select((s) => s.localOnly)) &&
        !ref.watch(onlyMeUploadsProvider)) {
      return const VideoMetadataCaptureBottomBar();
    }
    final textScaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.15);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: Padding(
        padding: const .fromLTRB(16, 0, 16, 4),
        child: _PostButton(onTap: () => _onPost(context, ref)),
      ),
    );
  }
}

/// Filled button to publish the video to the feed.
class _PostButton extends ConsumerWidget {
  /// Creates a post button.
  const _PostButton({required this.onTap});

  /// Called when the button is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeline = ref.watch(clipManagerProvider);
    final isValidToPost = ref.watch(
      videoEditorProvider.select((s) => s.isValidToPostFor(timeline)),
    );
    final isPosting = ref.watch(
      videoEditorProvider.select((s) => s.isPosting),
    );
    final l10n = context.l10n;
    final isPrivate = ref.watch(
      videoEditorProvider.select((s) => s.localOnly),
    );
    final String hint;
    if (isPosting) {
      hint = l10n.videoMetadataPostingVideoHint;
    } else if (!isValidToPost) {
      hint = l10n.videoMetadataFormNotReadyHint;
    } else if (isPrivate) {
      hint = l10n.videoAudiencePrivateHelp;
    } else {
      hint = l10n.videoMetadataPublishVideoHint;
    }

    // Fade buttons when form is invalid
    final enabled = isValidToPost && !isPosting;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isValidToPost ? 1 : 0.32,
      child: Semantics(
        identifier: 'post_button',
        label: l10n.videoMetadataPostSemanticLabel,
        hint: hint,
        button: true,
        enabled: enabled,
        excludeSemantics: true,
        onTap: enabled ? onTap : null,
        child: DivineButton(
          onPressed: enabled ? onTap : null,
          expanded: true,
          isLoading: isPosting,
          label: l10n.videoMetadataClassicDoneButton,
        ),
      ),
    );
  }
}
