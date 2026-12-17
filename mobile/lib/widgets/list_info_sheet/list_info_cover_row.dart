// ABOUTME: The cover row of the list info sheet, for a series.
// ABOUTME: Names the episode that covers it and opens the picker to change it.

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:openvine/blocs/curated_list_info/curated_list_info_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/list_video_order.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_picker_row.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_row_divider.dart';
import 'package:openvine/widgets/series/series_cover_picker_sheet.dart';
import 'package:unified_logger/unified_logger.dart';

/// Names the episode that covers the series and opens the picker that changes
/// it. Empty for a list that is not a series with episodes.
///
/// Inert while the series is private, as the collaborators row is: a private
/// series does not say which episodes it holds.
class ListInfoCoverRow extends ConsumerWidget {
  /// Creates the cover row.
  const ListInfoCoverRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodes = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.episodes,
    );
    final listId = context.read<CuratedListInfoCubit>().listId;
    if (listId == null ||
        episodes.isEmpty ||
        !ref.watch(isFeatureEnabledProvider(FeatureFlag.seriesCover))) {
      return const SizedBox.shrink();
    }
    final (cover, isEnabled) = context.select(
      (CuratedListInfoCubit cubit) => (
        cubit.state.coverEpisode ?? episodes.first,
        cubit.state.isPublic && cubit.state.canEdit,
      ),
    );
    final l10n = context.l10n;
    final videos =
        ref.watch(curatedListVideoEventsProvider(listId)).value ?? const [];
    final video = ListVideoOrder.indexOfReference(cover, videos);
    final number = NumberFormat.decimalPattern(
      l10n.localeName,
    ).format(episodes.indexOf(cover) + 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListInfoPickerRow(
          label: l10n.seriesCoverLabel,
          value: l10n.videoSeriesEpisodeBadgeSemanticLabel(number),
          isEnabled: isEnabled,
          preview: SizedBox(
            width: 40,
            child: SeriesCoverImage(video: video < 0 ? null : videos[video]),
          ),
          onTap: () => runDetached(
            _pickCover(
              context,
              listId: listId,
              episodes: episodes,
              cover: cover,
            ),
            'pick the cover of a series',
            logName: 'ListInfoCoverRow',
            category: LogCategory.ui,
          ),
        ),
        const ListInfoRowDivider(),
      ],
    );
  }

  static Future<void> _pickCover(
    BuildContext context, {
    required String listId,
    required List<String> episodes,
    required String cover,
  }) async {
    final cubit = context.read<CuratedListInfoCubit>();
    final picked = await showSeriesCoverPickerSheet(
      context,
      listId: listId,
      episodes: episodes,
      selected: cover,
    );
    if (picked == null || cubit.isClosed || !cubit.isSessionCurrent) return;
    cubit.coverPicked(episode: picked.episode, imageUrl: picked.imageUrl);
  }
}
