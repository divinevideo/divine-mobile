// ABOUTME: Contextual 6-second How-To tips bottom sheet for the camera and
// ABOUTME: video editor, powered live by @howtodivine tutorials on Nostr.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_cubit.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_tutorial_card.dart';
import 'package:openvine/widgets/video_recorder/remote_record_pause.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:videos_repository/videos_repository.dart';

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
          // The sheet runs under the system navigation bar.
          padding: .fromLTRB(
            16,
            12,
            16,
            28 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: [
            _QuickTipBanner(tipsContext: state.tipsContext),
            const SizedBox(height: 16),

            switch (state.status) {
              CameraTipsStatus.initial ||
              CameraTipsStatus.loading => const _TutorialCardsSkeleton(),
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
                    _TutorialCards(
                      videos: state.recommended,
                      openVideo: selectedVideo,
                      playerBuilder: playerBuilder,
                    ),
                    const SizedBox(height: 10),
                    _SectionHeading(label: l10n.cameraTipsMoreSection),
                    const SizedBox(height: 8),
                    _TutorialCards(
                      videos: state.more,
                      openVideo: selectedVideo,
                      playerBuilder: playerBuilder,
                    ),
                  ] else ...[
                    _SectionHeading(label: l10n.cameraTipsAllSection),
                    const SizedBox(height: 8),
                    _TutorialCards(
                      videos: state.allVideos,
                      openVideo: selectedVideo,
                      playerBuilder: playerBuilder,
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

class _TutorialCards extends StatelessWidget {
  const _TutorialCards({
    required this.videos,
    required this.openVideo,
    required this.playerBuilder,
  });

  final List<VideoEvent> videos;
  final VideoEvent? openVideo;
  final CameraTipsPlayerBuilder? playerBuilder;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CameraTipsCubit>();
    return Column(
      children: [
        for (final video in videos)
          Padding(
            key: ValueKey(video.id),
            padding: const .only(bottom: 10),
            child: CameraTipsTutorialCard(
              video: video,
              isOpen: openVideo?.id == video.id,
              onOpen: () => cubit.selectVideo(video),
              onClose: () => cubit.selectVideo(null),
              playerBuilder: playerBuilder,
            ),
          ),
      ],
    );
  }
}

/// The heading and closed tutorial cards as a shimmering skeleton, laid
/// out like the list that replaces them.
class _TutorialCardsSkeleton extends StatelessWidget {
  const _TutorialCardsSkeleton();

  static const _cardCount = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      label: context.l10n.cameraTipsLoadingLabel,
      child: ExcludeSemantics(
        child: Skeletonizer(
          effect: vineSkeletonEffectOf(context),
          ignoreContainers: true,
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Bone.text(
                words: 2,
                style: VineTheme.labelLargeFont(color: colors.secondaryText),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < _cardCount; i++)
                const Padding(
                  padding: .only(bottom: 10),
                  child: CameraTipsTutorialCardSkeleton(),
                ),
            ],
          ),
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
