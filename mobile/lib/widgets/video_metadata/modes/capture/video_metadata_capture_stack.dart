import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_parts/video_series_parts_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_arrival.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_app_bar.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_bottom_bar.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_clip_preview.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_flashing_notice.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_form_fields.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_layout.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_recovery_notice.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_render_failure_banner.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_series_episode_strip.dart';

class VideoMetadataCaptureStack extends StatelessWidget {
  const VideoMetadataCaptureStack({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => VideoSeriesPartsCubit(),
      child: const _CaptureStackView(),
    );
  }
}

class _CaptureStackView extends ConsumerWidget {
  const _CaptureStackView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = videoSeriesPartPlanOf(ref);
    // A truncated export can end at the published checkpoint, or leave
    // only part of the next episode. Compare with the same source timeline
    // the publisher checks before treating the remaining footage as gone.
    final timeline = ref.watch(clipManagerProvider);
    if (timeline.postsAsSeries) {
      final incomplete = ref.watch(
        videoEditorProvider.select(
          (editor) => editor.needsSeriesRerender(timeline, plan),
        ),
      );
      if (incomplete) return const _IncompleteSeriesRender();
    }
    // Removing the last unposted clip can leave only public episodes.
    // A pending series append is the only action still available here.
    if (plan.firstIndex > 0 && plan.windows.isEmpty) {
      final pending = ref.watch(
        videoEditorProvider.select((s) => s.seriesEpisodeNotAdded != null),
      );
      if (pending) return const _SeriesMembershipRetry();
      return Scaffold(
        backgroundColor: context.vineColors.surfaceContainerHigh,
        appBar: const VideoMetadataCaptureAppBar(showPreview: false),
        body: Center(
          child: Text(
            context.l10n.seriesManageEpisodesEmpty,
            style: VineTheme.bodyLargeFont(
              color: context.vineColors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    final activeIndex = context.select(
      (VideoSeriesPartsCubit cubit) => cubit.state.activeIndex,
    );
    return BlocListener<VideoSeriesPartsCubit, VideoSeriesPartsState>(
      listenWhen: (previous, current) =>
          previous.activeIndex != current.activeIndex,
      // The form's text fields keep focus across episodes otherwise, and the
      // keyboard would cover the one the user just opened.
      listener: (_, _) => FocusManager.instance.primaryFocus?.unfocus(),
      child: EditorMetadataSeeThroughBuilder(
        builder: (context, {required isSeeThrough}) => Scaffold(
          backgroundColor: isSeeThrough
              ? VineTheme.transparent
              : context.vineColors.surfaceContainerHigh,
          appBar: const PreferredSize(
            preferredSize: Size.fromHeight(kToolbarHeight),
            child: EditorMetadataHeaderArrival(
              child: VideoMetadataCaptureAppBar(),
            ),
          ),
          body: VideoMetadataLayout(
            // The episodes lead the screen: the cover and the form below are
            // the open one's. The strip stays in reach while the form scrolls
            // under it.
            pinnedHeader: plan.count > 1 && plan.windows.isNotEmpty
                ? EditorMetadataHeaderArrival(
                    child: ColoredBox(
                      color: context.vineColors.surfaceContainerHigh,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: VideoMetadataSeriesEpisodeStrip(plan: plan),
                      ),
                    ),
                  )
                : null,
            preview: const Padding(
              padding: EdgeInsets.only(top: 8, bottom: 16),
              child: VideoMetadataCaptureClipPreview(),
            ),
            sidePreview: (maxSize) =>
                VideoMetadataCaptureClipPreview(maxSize: maxSize),
            details: [
              EditorMetadataFormArrival(
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    // Why the render failed, when the card is too small to say
                    const VideoMetadataRenderFailureBanner(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                    ),
                    // The flashing lights warning the flash check added
                    const VideoMetadataFlashingNotice(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                    ),
                    const VideoMetadataRecoveryNotice(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                    ),
                    VideoMetadataFormFields(
                      enableIdeas: true,
                      seriesPartIndex: plan.openIndex(activeIndex),
                    ),
                  ],
                ),
              ),
            ],
            bottomBar: const EditorMetadataFooterArrival(
              child: VideoMetadataCaptureBottomBar(),
            ),
          ),
        ),
      ),
    );
  }
}

class _IncompleteSeriesRender extends ConsumerWidget {
  const _IncompleteSeriesRender();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: context.vineColors.surfaceContainerHigh,
      appBar: const VideoMetadataCaptureAppBar(showPreview: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            VideoMetadataRenderFailureNotice(
              message: context.l10n.videoMetadataGenerationFailed,
            ),
            const SizedBox(height: 16),
            DivineButton(
              label: context.l10n.commonRetry,
              onPressed: () async {
                if (ref.read(videoEditorProvider).finalRenderedClip == null) {
                  return;
                }
                final editor = ref.read(videoEditorProvider.notifier);
                editor.invalidateFinalRenderedClip();
                await editor.startRenderVideo();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SeriesMembershipRetry extends ConsumerWidget {
  const _SeriesMembershipRetry();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needsRender = ref.watch(
      videoEditorProvider.select((s) => s.finalRenderedClip == null),
    );
    return Scaffold(
      backgroundColor: context.vineColors.surfaceContainerHigh,
      appBar: const VideoMetadataCaptureAppBar(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Keep the render retry accessible until a render exists.
                  // Without a render the preview cannot open the cover editor.
                  if (needsRender) ...[
                    const VideoMetadataCaptureClipPreview(),
                    const VideoMetadataRenderFailureBanner(),
                    const SizedBox(height: 16),
                  ],
                  DivineInfoCard(
                    message: context.l10n.publishErrorSeriesEpisodeNotAdded,
                  ),
                ],
              ),
            ),
            const VideoMetadataCaptureBottomBar(retrySeriesMembership: true),
          ],
        ),
      ),
    );
  }
}
