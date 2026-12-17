// ABOUTME: Stats row for the metadata expanded sheet.
// ABOUTME: Shows Likes, Comments, Reposts and, when enabled, Loops.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_section.dart';

/// Horizontal stats row displaying engagement counts for a video.
///
/// Reads live counts from [VideoInteractionsBloc] (likes, comments, reposts)
/// and live loops when the player supplies [VideoLoopsCubit]. The headline
/// numbers combine archival Vine + live Divine; classic Vines additionally
/// get a per-source breakdown underneath.
///
/// The Loops column trails the row and is shown only when the viewer asked for
/// video loops ([StatsVisibilityPreferences.showVideoLoops], off by default).
///
/// Layout follows Figma node `I11251:226991;9113:176278`: stat columns
/// separated by vertical dividers, three by default and four with Loops. In
/// the panel beside the video ([MetadataPanelScope]) they are equal columns
/// without dividers instead, and Loops leads.
class MetadataStatsRow extends ConsumerWidget {
  const MetadataStatsRow({required this.video, super.key});

  final VideoEvent video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsVisibility = ref.watch(statsVisibilityPreferencesProvider);

    return ListenableBuilder(
      listenable: statsVisibility,
      builder: (context, _) => _MetadataStatsRowContent(
        video: video,
        showVideoLoops: statsVisibility.showVideoLoops,
      ),
    );
  }
}

class _MetadataStatsRowContent extends StatelessWidget {
  const _MetadataStatsRowContent({
    required this.video,
    required this.showVideoLoops,
  });

  final VideoEvent video;
  final bool showVideoLoops;

  @override
  Widget build(BuildContext context) {
    final liveLoops = context.select<VideoLoopsCubit?, int?>(
      (cubit) => cubit?.state.count,
    );
    final loopCount =
        liveLoops ?? (video.hasLoopMetadata ? video.totalLoops : null);
    return BlocBuilder<VideoInteractionsBloc, VideoInteractionsState>(
      builder: (context, state) {
        final isLoading = state.isLoading;

        final showVineBreakdown =
            video.isOriginalVine && video.hasOriginalVineMetrics;

        if (MetadataPanelScope.isOf(context)) {
          return _PanelStats(
            video: video,
            state: state,
            loopCount: loopCount,
            showVideoLoops: showVideoLoops,
            showVineBreakdown: showVineBreakdown,
          );
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: context.vineColors.outlineDisabled),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    // Top padding shrinks to 4 px so the gap between the
                    // overview section's bottom (20 px padding) and the
                    // first stat row totals 24 px, matching Figma node
                    // 15675:27356's inter-group spacing.
                    padding: const EdgeInsets.only(
                      left: 24,
                      right: 24,
                      top: 4,
                      bottom: 16,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth - 48,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _StatColumn(
                            count: state.likeCount,
                            label: context.l10n.metadataLikesLabel,
                            isLoading: isLoading,
                          ),
                          const _VerticalDivider(),
                          _StatColumn(
                            count: state.commentCount,
                            label: context.l10n.metadataCommentsLabel,
                            isLoading: isLoading,
                          ),
                          const _VerticalDivider(),
                          _StatColumn(
                            count: state.repostCount,
                            label: context.l10n.metadataRepostsLabel,
                            isLoading: isLoading,
                          ),
                          // Loops trails the interaction stats and is shown
                          // only when the viewer asked for video loops. A
                          // video whose event carries no loop metadata shows
                          // the same dash as an unknown interaction count
                          // instead of a fabricated zero.
                          if (showVideoLoops) ...[
                            const _VerticalDivider(),
                            _StatColumn(
                              count: loopCount,
                              label: context.l10n.metadataLoopsLabel(
                                loopCount ?? 0,
                              ),
                              isLoading: false,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (showVineBreakdown)
                _VineDivineBreakdown(
                  video: video,
                  state: state,
                  showVideoLoops: showVideoLoops,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The counts in the panel beside the video: equal columns, each number over
/// its label, with the per-source breakdown of a classic Vine below.
class _PanelStats extends StatelessWidget {
  const _PanelStats({
    required this.video,
    required this.state,
    required this.loopCount,
    required this.showVideoLoops,
    required this.showVineBreakdown,
  });

  final VideoEvent video;
  final VideoInteractionsState state;
  final int? loopCount;
  final bool showVideoLoops;
  final bool showVineBreakdown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isLoading = state.isLoading;
    final stats = [
      if (showVideoLoops)
        _PanelStat(
          count: loopCount,
          label: l10n.metadataLoopsLabel(loopCount ?? 0),
        ),
      _PanelStat(
        count: isLoading ? null : state.likeCount,
        label: l10n.metadataLikesLabel,
      ),
      _PanelStat(
        count: isLoading ? null : state.commentCount,
        label: l10n.metadataCommentsLabel,
      ),
      _PanelStat(
        count: isLoading ? null : state.repostCount,
        label: l10n.metadataRepostsLabel,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: MetadataPanelScope.sectionPadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [for (final stat in stats) Expanded(child: stat)],
          ),
        ),
        if (showVineBreakdown)
          _VineDivineBreakdown(
            video: video,
            state: state,
            showVideoLoops: showVideoLoops,
          ),
      ],
    );
  }
}

/// One count of [_PanelStats]; a dash while it is unknown.
class _PanelStat extends StatelessWidget {
  const _PanelStat({required this.count, required this.label});

  final int? count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            count == null ? '—' : StringUtils.formatCompactNumber(count),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VineTheme.titleLargeFont(
              color: context.vineColors.onSurface,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VineTheme.labelSmallFont(
              color: context.vineColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Per-source engagement breakdown for classic Vines.
///
/// Shows the archival Vine-era counts and the live Divine counts as two
/// compact lines under the combined stats row, so the headline numbers can
/// stay big while the split remains visible.
class _VineDivineBreakdown extends StatelessWidget {
  const _VineDivineBreakdown({
    required this.video,
    required this.state,
    required this.showVideoLoops,
  });

  final VideoEvent video;
  final VideoInteractionsState state;
  final bool showVideoLoops;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String compact(int? count) => StringUtils.formatCompactNumber(count ?? 0);

    final liveLoops = context.select<VideoLoopsCubit?, int?>(
      (cubit) => cubit?.state.count,
    );
    final divineLoops = divineOnlyCount(
      displayCount: liveLoops,
      archivedCount: video.originalLoops,
      liveCount: int.tryParse(video.rawTags['views'] ?? ''),
    );
    final divineLikes = divineOnlyCount(
      displayCount: state.isLoading ? null : state.likeCount,
      archivedCount: video.originalLikes,
      liveCount: video.nostrLikeCount,
    );
    final divineComments = divineOnlyCount(
      displayCount: state.isLoading ? null : state.commentCount,
      archivedCount: video.originalComments,
      liveCount: video.nostrCommentCount,
    );
    final divineReposts = divineOnlyCount(
      displayCount: state.isLoading ? null : state.repostCount,
      archivedCount: video.originalReposts,
      liveCount: video.nostrRepostCount,
    );

    return Padding(
      padding: const EdgeInsets.only(left: 24, right: 24, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          _BreakdownLine(
            label: l10n.metadataVineStatsLabel,
            value: showVideoLoops
                ? l10n.metadataVineStatsLine(
                    compact(video.originalLoops),
                    compact(video.originalLikes),
                    compact(video.originalComments),
                    compact(video.originalReposts),
                  )
                : l10n.metadataStatsLineWithoutVideoLoops(
                    compact(video.originalLikes),
                    compact(video.originalComments),
                    compact(video.originalReposts),
                  ),
          ),
          _BreakdownLine(
            label: l10n.metadataDivineStatsLabel,
            value: showVideoLoops
                ? l10n.metadataDivineStatsLine(
                    compact(divineLoops),
                    compact(divineLikes),
                    compact(divineComments),
                    compact(divineReposts),
                  )
                : l10n.metadataStatsLineWithoutVideoLoops(
                    compact(divineLikes),
                    compact(divineComments),
                    compact(divineReposts),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownLine extends StatelessWidget {
  const _BreakdownLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            label,
            style: VineTheme.labelSmallFont(
              color: context.vineColors.primaryText,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: VineTheme.labelSmallFont(
                color: context.vineColors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.count,
    required this.label,
    required this.isLoading,
  });

  final int? count;
  final String label;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final displayValue = isLoading || count == null
        ? '—'
        : StringUtils.formatCompactNumber(count!);

    return Column(
      children: [
        Text(
          displayValue,
          style: VineTheme.statNumberFont(
            color: context.vineColors.primaryText,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          label,
          style: VineTheme.labelSmallFont(
            color: context.vineColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: VerticalDivider(
        width: 2,
        thickness: 2,
        color: context.vineColors.outlineMuted,
      ),
    );
  }
}
