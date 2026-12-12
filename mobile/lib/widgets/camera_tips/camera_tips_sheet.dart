// ABOUTME: Contextual 6-second How-To tips bottom sheet for the camera and
// ABOUTME: video editor, powered live by @howtodivine tutorials on Nostr.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_cubit.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_video_player.dart';
import 'package:openvine/widgets/video_recorder/remote_record_pause.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:videos_repository/videos_repository.dart';

/// Builder for the inline tutorial video player, overrideable in tests so
/// widget tests can exercise selection and mute controls without native player
/// channels.
typedef CameraTipsPlayerBuilder = Widget Function(
  BuildContext context, {
  required VideoEvent video,
  required bool isMuted,
  required VoidCallback onToggleMute,
  required VoidCallback onClose,
});

/// Opens the contextual 6-second tips sheet without discarding clips or drafts.
///
/// When opened from the camera ([recorderBloc] provided), remote record input
/// is paused and any live camera preview is paused while the sheet is open so
/// tutorial video playback does not contend with the camera session.
///
/// When opened from the editor ([editorMainBloc] provided), the preview is
/// paused while the sheet is open and resumed on close only if this call
/// paused it: it was playing and no other external pause was held.
Future<void> showCameraTipsSheet(
  BuildContext context, {
  required VideosRepository videosRepository,
  required CameraTipsContext tipsContext,
  VideoRecorderBloc? recorderBloc,
  VideoEditorMainBloc? editorMainBloc,
  CameraTipsPlayerBuilder? playerBuilder,
}) async {
  final cubit = CameraTipsCubit(
    videosRepository: videosRepository,
    tipsContext: tipsContext,
  );
  unawaited(cubit.load());

  Future<void> presentSheet() => VineBottomSheet.show<void>(
    context: context,
    initialChildSize: 0.72,
    minChildSize: 0.45,
    maxChildSize: 0.92,
    title: Text(
      context.l10n.cameraTipsSheetTitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    contentWrapper: (_, sheet) =>
        BlocProvider.value(value: cubit, child: sheet),
    buildScrollBody: (scrollController) => CameraTipsSheetBody(
      scrollController: scrollController,
      playerBuilder: playerBuilder,
    ),
  );

  try {
    if (recorderBloc != null) {
      final shouldPauseCamera =
          !recorderBloc.isClosed &&
          recorderBloc.state.recorderMode.recordsVideo &&
          recorderBloc.state.isCameraInitialized;
      if (shouldPauseCamera) {
        recorderBloc.addIfOpen(
          const VideoRecorderAppLifecycleChanged.tipsSheet(isOpen: true),
        );
      }
      try {
        await showWithRemoteRecordPaused(recorderBloc, presentSheet);
      } finally {
        if (shouldPauseCamera) {
          recorderBloc.addIfOpen(
            const VideoRecorderAppLifecycleChanged.tipsSheet(isOpen: false),
          );
        }
      }
    } else if (editorMainBloc != null &&
        editorMainBloc.state.isPlaying &&
        !editorMainBloc.state.isExternalPauseRequested) {
      editorMainBloc.addIfOpen(
        const VideoEditorExternalPauseRequested(isPaused: true),
      );
      try {
        await presentSheet();
      } finally {
        editorMainBloc.addIfOpen(
          const VideoEditorExternalPauseRequested(isPaused: false),
        );
      }
    } else {
      await presentSheet();
    }
  } finally {
    await cubit.close();
  }
}

/// Scrollable body of the contextual 6-second tips sheet.
class CameraTipsSheetBody extends StatelessWidget {
  const CameraTipsSheetBody({
    required this.scrollController,
    this.playerBuilder,
    super.key,
  });

  final ScrollController scrollController;
  final CameraTipsPlayerBuilder? playerBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;

    return BlocBuilder<CameraTipsCubit, CameraTipsState>(
      builder: (context, state) {
        final selectedVideo = state.selectedVideo;
        return ListView(
          controller: scrollController,
          padding: const .fromLTRB(16, 12, 16, 28),
          children: [
            _QuickTipBanner(tipsContext: state.tipsContext),
            const SizedBox(height: 16),

            if (selectedVideo != null) ...[
              _SelectedTutorialStage(
                video: selectedVideo,
                isMuted: state.isMuted,
                playerBuilder: playerBuilder,
                onToggleMute: () =>
                    context.read<CameraTipsCubit>().toggleMute(),
                onClose: () =>
                    context.read<CameraTipsCubit>().selectVideo(null),
              ),
              const SizedBox(height: 20),
            ],

            switch (state.status) {
              CameraTipsStatus.initial ||
              CameraTipsStatus.loading => const Padding(
                padding: .symmetric(vertical: 36),
                child: Center(child: BrandedLoadingIndicator(size: 40)),
              ),
              CameraTipsStatus.failure => _TipsErrorState(
                onRetry: () => unawaited(
                  context.read<CameraTipsCubit>().load(forceRefresh: true),
                ),
              ),
              CameraTipsStatus.loaded when state.allVideos.isEmpty => Padding(
                padding: const .symmetric(vertical: 28, horizontal: 12),
                child: Text(
                  l10n.cameraTipsEmptyMessage,
                  textAlign: .center,
                  style: VineTheme.bodyMediumFont(color: colors.secondaryText),
                ),
              ),
              CameraTipsStatus.loaded => Column(
                crossAxisAlignment: .start,
                children: [
                  if (state.hasSplitSections) ...[
                    _SectionHeading(label: l10n.cameraTipsRecommendedSection),
                    const SizedBox(height: 8),
                    for (final video in state.recommended)
                      Padding(
                        padding: const .only(bottom: 10),
                        child: _TutorialCard(
                          video: video,
                          isSelected: selectedVideo?.id == video.id,
                          onTap: () => _selectAndScrollToTop(context, video),
                        ),
                      ),
                    const SizedBox(height: 10),
                    _SectionHeading(label: l10n.cameraTipsMoreSection),
                    const SizedBox(height: 8),
                    for (final video in state.more)
                      Padding(
                        padding: const .only(bottom: 10),
                        child: _TutorialCard(
                          video: video,
                          isSelected: selectedVideo?.id == video.id,
                          onTap: () => _selectAndScrollToTop(context, video),
                        ),
                      ),
                  ] else ...[
                    _SectionHeading(label: l10n.cameraTipsAllSection),
                    const SizedBox(height: 8),
                    for (final video in state.allVideos)
                      Padding(
                        padding: const .only(bottom: 10),
                        child: _TutorialCard(
                          video: video,
                          isSelected: selectedVideo?.id == video.id,
                          onTap: () => _selectAndScrollToTop(context, video),
                        ),
                      ),
                  ],
                ],
              ),
            },

            const SizedBox(height: 12),
            Center(
              child: Text(
                l10n.cameraTipsAttribution,
                style: VineTheme.labelSmallFont(color: colors.mutedText),
              ),
            ),
          ],
        );
      },
    );
  }

  void _selectAndScrollToTop(BuildContext context, VideoEvent video) {
    final cubit = context.read<CameraTipsCubit>();
    final willSelect = cubit.state.selectedVideo?.id != video.id;
    cubit.selectVideo(video);
    if (willSelect && scrollController.hasClients) {
      if (context.reduceMotion) {
        scrollController.jumpTo(0);
        return;
      }
      scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }
}

class _QuickTipBanner extends StatelessWidget {
  const _QuickTipBanner({required this.tipsContext});

  final CameraTipsContext tipsContext;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final tipText = _quickTipText(context.l10n, tipsContext);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: .circular(16),
        border: Border.all(color: colors.outline),
      ),
      child: Padding(
        padding: const .all(14),
        child: Row(
          crossAxisAlignment: .start,
          spacing: 12,
          children: [
            Padding(
              padding: const .only(top: 2),
              child: DivineIcon(
                icon: DivineIconName.info,
                color: colors.accentBrand,
                size: 20,
              ),
            ),
            Expanded(
              child: Text(
                tipText,
                style: VineTheme.bodyMediumFont(color: colors.primaryText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedTutorialStage extends StatelessWidget {
  const _SelectedTutorialStage({
    required this.video,
    required this.isMuted,
    required this.onToggleMute,
    required this.onClose,
    this.playerBuilder,
  });

  final VideoEvent video;
  final bool isMuted;
  final VoidCallback onToggleMute;
  final VoidCallback onClose;
  final CameraTipsPlayerBuilder? playerBuilder;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final title = tutorialDisplayTitle(video);
    final summary = tutorialSummaryCaption(video);
    final videoUrl = video.videoUrl ?? '';

    final player = playerBuilder != null
        ? playerBuilder!(
            context,
            video: video,
            isMuted: isMuted,
            onToggleMute: onToggleMute,
            onClose: onClose,
          )
        : CameraTipsVideoPlayer(
            key: ValueKey(video.id),
            videoUrl: videoUrl,
            thumbnailUrl: video.thumbnailUrl,
            isMuted: isMuted,
            onToggleMute: onToggleMute,
            onClose: onClose,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: .circular(20),
        border: Border.all(color: colors.accentBrand.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const .all(12),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 10,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: player,
              ),
            ),
            if (title.isNotEmpty)
              Text(
                title,
                style: VineTheme.titleSmallFont(color: colors.primaryText),
              ),
            if (summary.isNotEmpty)
              Text(
                summary,
                style: VineTheme.bodySmallFont(color: colors.secondaryText),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: VineTheme.labelLargeFont(color: context.vineColors.secondaryText),
    );
  }
}

class _TutorialCard extends StatelessWidget {
  const _TutorialCard({
    required this.video,
    required this.isSelected,
    required this.onTap,
  });

  final VideoEvent video;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final title = tutorialDisplayTitle(video);
    final summary = tutorialSummaryCaption(video);
    final thumbUrl = video.thumbnailUrl;
    final duration = video.duration;

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Material(
          color: colors.surfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: .circular(16),
            side: BorderSide(
              color: isSelected ? colors.accentBrand : colors.outline,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const .all(10),
              child: Row(
                spacing: 12,
                children: [
                  ClipRRect(
                    borderRadius: .circular(10),
                    child: SizedBox(
                      width: 56,
                      height: 76,
                      child: Stack(
                        fit: .expand,
                        children: [
                          if (thumbUrl != null && thumbUrl.isNotEmpty)
                            VineCachedImage(
                              imageUrl: thumbUrl,
                              width: 56,
                              height: 76,
                            )
                          else
                            ColoredBox(
                              color: colors.surfaceContainerHigh,
                              child: Center(
                                child: DivineIcon(
                                  icon: DivineIconName.videoCamera,
                                  color: colors.secondaryText,
                                  size: 20,
                                ),
                              ),
                            ),
                          ColoredBox(
                            color: isSelected
                                ? VineTheme.scrim50
                                : VineTheme.scrim35,
                            child: Center(
                              child: DivineIcon(
                                icon: isSelected
                                    ? DivineIconName.pauseFill
                                    : DivineIconName.playFill,
                                color: isSelected
                                    ? VineTheme.primary
                                    : VineTheme.whiteText,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      mainAxisSize: .min,
                      spacing: 4,
                      children: [
                        Row(
                          spacing: 8,
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: VineTheme.titleSmallFont(
                                  color: colors.primaryText,
                                ),
                              ),
                            ),
                            if (isSelected)
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colors.accentBrand.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: .circular(999),
                                ),
                                child: Padding(
                                  padding: const .symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    l10n.cameraTipsPlayingBadge,
                                    style: VineTheme.labelSmallFont(
                                      color: colors.accentBrand,
                                    ),
                                  ),
                                ),
                              )
                            else if (duration != null && duration > 0)
                              Text(
                                l10n.cameraTipsDurationSeconds(
                                  NumberFormat.decimalPattern(
                                    l10n.localeName,
                                  ).format(duration),
                                ),
                                style: VineTheme.labelSmallFont(
                                  color: colors.mutedText,
                                ),
                              ),
                          ],
                        ),
                        if (summary.isNotEmpty)
                          Text(
                            summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: VineTheme.bodySmallFont(
                              color: colors.secondaryText,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TipsErrorState extends StatelessWidget {
  const _TipsErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;

    return Padding(
      padding: const .symmetric(vertical: 24, horizontal: 12),
      child: Column(
        mainAxisSize: .min,
        spacing: 12,
        children: [
          Text(
            l10n.cameraTipsLoadErrorTitle,
            textAlign: .center,
            style: VineTheme.bodyMediumFont(color: colors.secondaryText),
          ),
          DivineButton(
            label: l10n.cameraTipsLoadErrorRetry,
            type: DivineButtonType.secondary,
            size: DivineButtonSize.small,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

String _quickTipText(AppLocalizations l10n, CameraTipsContext tipsContext) =>
    switch (tipsContext) {
      CameraTipsContext.recorderCapture => l10n.cameraTipsQuickTipCapture,
      CameraTipsContext.recorderStopMotion => l10n.cameraTipsQuickTipStopMotion,
      CameraTipsContext.recorderTogether => l10n.cameraTipsQuickTipTogether,
      CameraTipsContext.recorderClassic => l10n.cameraTipsQuickTipClassic,
      CameraTipsContext.recorderUpload => l10n.cameraTipsQuickTipUpload,
      CameraTipsContext.editorMain ||
      CameraTipsContext.editorClips => l10n.cameraTipsQuickTipEditorMain,
      CameraTipsContext.editorText ||
      CameraTipsContext.editorCaptions => l10n.cameraTipsQuickTipEditorText,
      CameraTipsContext.editorDraw => l10n.cameraTipsQuickTipEditorDraw,
      CameraTipsContext.editorStickers => l10n.cameraTipsQuickTipEditorStickers,
      CameraTipsContext.editorMusic ||
      CameraTipsContext.editorVoiceOver => l10n.cameraTipsQuickTipEditorAudio,
      CameraTipsContext.editorLayout => l10n.cameraTipsQuickTipEditorLayout,
      CameraTipsContext.editorEffects ||
      CameraTipsContext.editorFilter ||
      CameraTipsContext.editorTune => l10n.cameraTipsQuickTipEditorEffects,
    };
