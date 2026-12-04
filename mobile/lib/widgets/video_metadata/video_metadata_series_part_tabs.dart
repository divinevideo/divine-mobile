import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_parts/video_series_parts_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/utils/video_editor_utils.dart';

/// Says what the part tabs are for: every part posts as its own video.
class VideoMetadataSeriesPartsHint extends StatelessWidget {
  /// Creates the hint.
  const VideoMetadataSeriesPartsHint({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.videoMetadataSeriesPartsHint,
      style: VineTheme.bodyMediumFont(color: context.vineColors.secondaryText),
    );
  }
}

/// One tab per part of a 60s recording, above the form that edits the
/// open part's title, caption and cover.
class VideoMetadataSeriesPartTabs extends StatelessWidget {
  /// Creates the tabs for [windows], the parts the recording posts as.
  const VideoMetadataSeriesPartTabs({required this.windows, super.key});

  /// Where each part sits in the rendered video, in order.
  final List<VideoSeriesPartWindow> windows;

  @override
  Widget build(BuildContext context) {
    final activeIndex = context.select(
      (VideoSeriesPartsCubit cubit) => cubit.state.activeIndex,
    );
    return SingleChildScrollView(
      scrollDirection: .horizontal,
      padding: const .symmetric(horizontal: 16),
      child: Row(
        spacing: 8,
        children: [
          for (final (index, window) in windows.indexed)
            _PartTab(
              number: index + 1,
              count: windows.length,
              window: window,
              isSelected: index == activeIndex,
              onTap: () =>
                  context.read<VideoSeriesPartsCubit>().selectPart(index),
            ),
        ],
      ),
    );
  }
}

class _PartTab extends StatelessWidget {
  const _PartTab({
    required this.number,
    required this.count,
    required this.window,
    required this.isSelected,
    required this.onTap,
  });

  final int number;
  final int count;
  final VideoSeriesPartWindow window;
  final bool isSelected;
  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(16));

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final foreground = isSelected ? colors.accentBrand : colors.onSurface;
    final range =
        '${window.start.toMmSs()}–'
        '${window.end.toMmSs()}';
    return Semantics(
      button: true,
      selected: isSelected,
      label: context.l10n.videoMetadataSeriesPartSemanticLabel(
        '$number',
        '$count',
      ),
      value: range,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: 48, minWidth: 72),
            padding: const .symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? colors.controlSelectedFill : colors.surface,
              borderRadius: _radius,
              border: Border.all(
                color: isSelected ? colors.accentBrand : colors.outlineMuted,
              ),
            ),
            child: Column(
              mainAxisSize: .min,
              children: [
                Text(
                  context.l10n.videoMetadataSeriesPartLabel('$number'),
                  style: VineTheme.labelLargeFont(color: foreground),
                ),
                Text(
                  range,
                  style: VineTheme.labelSmallFont(color: colors.mutedText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The parts a 60s recording posts as, or none when it posts as a single
/// video.
///
/// While the video renders, the parts come from the length the clips will
/// render to, so the creator can already write every part's title and
/// caption. Once it is rendered, they come from the render itself.
List<VideoSeriesPartWindow> videoSeriesPartWindowsOf(WidgetRef ref) {
  final postsAsSeries = ref.watch(
    clipManagerProvider.select((state) => state.postsAsSeries),
  );
  if (!postsAsSeries) return const [];
  final cuts = ref.watch(
    clipManagerProvider.select((state) => state.seriesCuts),
  );
  final renderedDuration = ref.watch(
    videoEditorProvider.select((state) => state.finalRenderedClip?.duration),
  );
  final Duration total =
      renderedDuration ??
      ref.watch(
        clipManagerProvider.select(
          (state) => TransitionTimelineMap.fromClips(
            state.clips,
            maxOutputDuration: state.maxOutputDuration,
          ).loopPoint,
        ),
      );
  return videoSeriesPartWindows(total, cuts: cuts);
}
