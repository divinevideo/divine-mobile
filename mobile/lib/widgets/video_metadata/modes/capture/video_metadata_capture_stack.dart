import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_parts/video_series_parts_cubit.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_app_bar.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_bottom_bar.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_clip_preview.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_flashing_notice.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_form_fields.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_layout.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_render_failure_banner.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_series_part_tabs.dart';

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
    final windows = videoSeriesPartWindowsOf(ref);
    final activeIndex = context.select(
      (VideoSeriesPartsCubit cubit) => cubit.state.activeIndex,
    );
    return BlocListener<VideoSeriesPartsCubit, VideoSeriesPartsState>(
      listenWhen: (previous, current) =>
          previous.activeIndex != current.activeIndex,
      // The form's text fields keep focus across tabs otherwise, and the
      // keyboard would cover the part the user just switched to.
      listener: (_, _) => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        backgroundColor: context.vineColors.surfaceContainerHigh,
        appBar: const VideoMetadataCaptureAppBar(),
        body: VideoMetadataLayout(
          // The parts lead the screen: the cover and the form below are the
          // open part's.
          header: windows.length > 1
              ? const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: VideoMetadataSeriesPartsHint(),
                )
              : null,
          // The tabs stay in reach while the form scrolls under them.
          pinnedHeader: windows.length > 1
              ? ColoredBox(
                  color: context.vineColors.surfaceContainerHigh,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: VideoMetadataSeriesPartTabs(windows: windows),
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
            // Why the render failed, when the card is too small to say
            const VideoMetadataRenderFailureBanner(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            ),
            // The flashing lights warning the flash check added
            const VideoMetadataFlashingNotice(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            ),
            VideoMetadataFormFields(
              enableIdeas: true,
              seriesPartIndex: activeIndex < windows.length ? activeIndex : 0,
            ),
          ],
          bottomBar: const VideoMetadataCaptureBottomBar(),
        ),
      ),
    );
  }
}
