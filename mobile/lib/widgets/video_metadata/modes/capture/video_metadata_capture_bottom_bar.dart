import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/only_me_uploads_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/router/routes/library_routes.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/utils/gallery_save_utils.dart';
import 'package:openvine/widgets/video_metadata/scheduled_time_format.dart';
import 'package:openvine/widgets/video_metadata/video_series_not_created_snack_bar.dart';
import 'package:openvine/widgets/video_metadata/video_series_scheduled_snack_bar.dart';

/// Bottom bar with "Save for Later" and "Post" buttons for video metadata.
///
/// Buttons are disabled with reduced opacity when metadata is invalid.
/// Handles shared gallery-save logic for both actions (DRY).
class VideoMetadataCaptureBottomBar extends ConsumerWidget {
  /// Creates a video metadata bottom bar.
  const VideoMetadataCaptureBottomBar({
    this.retrySeriesMembership = false,
    super.key,
  });

  /// The video is already posted. Only adding the episode to its list failed.
  final bool retrySeriesMembership;

  void _showStatusSnackBar(
    BuildContext context, {
    required String label,
    required bool error,
    String? actionLabel,
    VoidCallback? onActionPressed,
  }) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    scaffoldMessenger.showSnackBar(
      SnackBar(
        padding: EdgeInsets.zero,
        backgroundColor: VineTheme.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        content: DivineSnackbarContainer(
          label: label,
          error: error,
          actionLabel: actionLabel,
          onActionPressed: onActionPressed != null
              ? () {
                  onActionPressed();
                  scaffoldMessenger.hideCurrentSnackBar();
                }
              : null,
        ),
      ),
    );
  }

  Future<void> _onSaveForLater(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(videoEditorProvider.notifier);
    final outcome = await notifier.saveDraftForLater(() async {
      // A gallery can sync to another device. Keep Only me in the app.
      if (!ref.read(videoEditorProvider).localOnly) {
        await saveToGallery(context, ref);
      }
      return context.mounted;
    });

    // Another save or a post was running (the button is normally disabled
    // meanwhile), or the screen or the session ended before the save began.
    // There's nothing to report or navigate.
    if (outcome == DraftSaveOutcome.alreadyInProgress) return;
    if (!context.mounted) return;

    final draftSaved = outcome == DraftSaveOutcome.saved;
    final router = GoRouter.of(context);

    _showStatusSnackBar(
      context,
      label: draftSaved
          ? context.l10n.videoMetadataSavedToLibrarySnackbar
          : context.l10n.videoMetadataFailedToSaveSnackbar,
      error: !draftSaved,
      // A failed save leaves this session live. Do not stack the standalone
      // library above it, where a reaction can replace the active session.
      actionLabel: draftSaved
          ? context.l10n.videoMetadataGoToLibraryButton
          : null,
      onActionPressed: draftSaved
          ? () => router.push(const LibraryDraftsRouteData().location)
          : null,
    );

    if (draftSaved) {
      // The draft is written, so a render still in flight has nothing left to
      // contribute — the reopened draft renders again. Dropping it here rather
      // than before the save keeps a failed save from stranding the user on a
      // screen whose preview waits forever on a render that no longer exists.
      // Cancelling bumps the render generation synchronously, and that is what
      // makes the late completion discard itself instead of running
      // autosaveChanges() and rewriting the autosave row saveAsDraft just
      // removed; awaiting it would mean waiting for the very render the user is
      // walking away from.
      unawaited(notifier.cancelRenderVideo());
      // The save already handled its own autosave. A different recording
      // may own the slot, or the entire editor, by the end of navigation.
      final current = notifier.currentDraftGuard();
      final publish = ref.read(videoPublishProvider.notifier);
      router.go(VideoFeedPage.pathForIndex(0));
      Future.delayed(const Duration(milliseconds: 600), () async {
        if (current()) await publish.clearAll(keepAutosavedDraft: true);
      });
    }
  }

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
      if (!retrySeriesMembership && !editor.localOnly) {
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
    final savesLocally =
        ref.watch(videoEditorProvider.select((s) => s.localOnly)) &&
        !ref.watch(onlyMeUploadsProvider);
    final textScaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.15);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: Padding(
        padding: const .fromLTRB(16, 0, 16, 4),
        child: Row(
          crossAxisAlignment: .end,
          spacing: 10,
          children: [
            if (savesLocally)
              Expanded(
                child: _SaveLocalButton(
                  onTap: () => _onSaveForLater(context, ref),
                ),
              )
            else ...[
              if (!retrySeriesMembership)
                Expanded(
                  child: _SaveForLaterButton(
                    onTap: () => _onSaveForLater(context, ref),
                  ),
                ),
              Expanded(
                child: _PostButton(
                  onTap: () => _onPost(context, ref),
                  retrySeriesMembership: retrySeriesMembership,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SaveLocalButton extends ConsumerWidget {
  const _SaveLocalButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(
      videoEditorProvider.select((s) => s.isPosting || s.isSavingDraft),
    );
    return DivineButton(
      expanded: true,
      label: context.l10n.uploadFailureSheetSaveToDraftsButton,
      isLoading: busy,
      onPressed: busy ? null : onTap,
    );
  }
}

/// Outlined button to save the video to drafts and gallery without publishing.
class _SaveForLaterButton extends ConsumerWidget {
  /// Creates a save for later button.
  const _SaveForLaterButton({required this.onTap});

  /// Called when the button is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Deliberately not gated on isProcessing: saving a draft needs no rendered
    // file, and the render can take minutes when its C2PA signing step has no
    // network to reach. A post or save in flight owns the draft.
    final state = ref.watch(
      videoEditorProvider.select(
        (s) => (
          isSavingDraft: s.isSavingDraft || s.isPosting,
          hasRenderedClip: s.finalRenderedClip != null,
        ),
      ),
    );
    final isSaving = state.isSavingDraft;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: !isSaving ? 1 : 0.32,
      child: Semantics(
        identifier: 'save_for_later_button',
        label: context.l10n.videoMetadataSaveForLaterSemanticLabel,
        hint: isSaving
            ? context.l10n.videoMetadataSavingVideoHint
            : !state.hasRenderedClip
            // The gallery copy is made from the rendered file, so it is skipped
            // exactly when that file is missing — mid-render, and after a
            // render that failed. isProcessing is the wrong signal for it: a
            // C2PA re-sign sets it over an already-rendered clip, and there the
            // copy does happen.
            ? context.l10n.videoMetadataSaveToDraftsWithoutGalleryHint(
                GallerySaveService.destinationName,
              )
            : context.l10n.videoMetadataSaveToDraftsHint(
                GallerySaveService.destinationName,
              ),
        button: true,
        excludeSemantics: true,
        enabled: !isSaving,
        onTap: isSaving ? null : onTap,
        child: DivineButton(
          onPressed: isSaving ? null : onTap,
          type: .secondary,
          label: context.l10n.videoMetadataSaveForLaterButton,
        ),
      ),
    );
  }
}

/// Filled button to publish the video to the feed.
class _PostButton extends ConsumerWidget {
  /// Creates a post button.
  const _PostButton({required this.onTap, required this.retrySeriesMembership});

  final bool retrySeriesMembership;

  /// Called when the button is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeline = ref.watch(clipManagerProvider);
    final isValidToPost = ref.watch(
      videoEditorProvider.select((s) => s.isValidToPostFor(timeline)),
    );
    // A post time turns "Post" into "Schedule" (#3538).
    final scheduledAt = ref.watch(
      videoEditorProvider.select((s) => s.scheduledAt),
    );
    final isPosting = ref.watch(
      videoEditorProvider.select((s) => s.isPosting),
    );
    final l10n = context.l10n;
    final actionLabel = switch ((retrySeriesMembership, scheduledAt)) {
      (true, _) => l10n.commonRetry,
      (false, null) => null,
      _ => l10n.videoMetadataScheduleButton,
    };
    final isPrivate = ref.watch(
      videoEditorProvider.select((s) => s.localOnly),
    );
    final String hint;
    if (isPosting) {
      hint = l10n.videoMetadataPostingVideoHint;
    } else if (!isValidToPost) {
      hint = l10n.videoMetadataFormNotReadyHint;
    } else if (retrySeriesMembership) {
      hint = l10n.publishErrorSeriesEpisodeNotAdded;
    } else if (scheduledAt != null) {
      hint = l10n.videoMetadataScheduleVideoHint(
        formatScheduledDateTime(context, scheduledAt),
      );
    } else if (isPrivate) {
      hint = l10n.videoAudiencePrivateHelp;
    } else {
      hint = l10n.videoMetadataPublishVideoHint;
    }

    // Fade buttons when form is invalid
    final isSaving = ref.watch(
      videoEditorProvider.select((s) => s.isSavingDraft),
    );
    final enabled = isValidToPost && !isPosting && !isSaving;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isValidToPost ? 1 : 0.32,
      child: Semantics(
        identifier: 'post_button',
        // The child's text is excluded below, so the name has to follow it.
        label: actionLabel ?? l10n.videoMetadataPostSemanticLabel,
        hint: hint,
        button: true,
        enabled: enabled,
        excludeSemantics: true,
        onTap: enabled ? onTap : null,
        child: DivineButton(
          onPressed: enabled ? onTap : null,
          expanded: true,
          isLoading: isPosting,
          label: actionLabel ?? l10n.videoMetadataPostButton,
        ),
      ),
    );
  }
}
