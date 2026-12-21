// ABOUTME: In lists section of the video info sheet: up to three public lists
// ABOUTME: that hold this video, and a button to the page with all of them.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/curated_list_row.dart';
import 'package:openvine/widgets/video_feed_item/actions/sheet_dismissal.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_lists_cubit.dart';

/// The public lists that hold [video], read by the [VideoListsCubit] the
/// sheet provides.
///
/// Shows at most [maxVisibleLists] of them. When there are more, or the read
/// may have missed some, a button opens [VideoListsRouteData] with all of
/// them. Renders nothing without the cubit, while the read runs, and when no
/// list holds the video.
class MetadataListsSection extends StatelessWidget {
  const MetadataListsSection({required this.video, super.key});

  /// Most lists the section shows itself.
  static const maxVisibleLists = 3;

  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<VideoListsCubit?>();
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<VideoListsCubit, VideoListsState>(
      bloc: cubit,
      builder: (context, state) {
        final lists = state.lists;
        if (lists.isEmpty) return const SizedBox.shrink();
        final hidden = lists.length - maxVisibleLists;
        final l10n = context.l10n;
        final moreLabel = !state.isComplete
            ? l10n.metadataAllLists
            : hidden > 0
            ? l10n.metadataMoreLists(hidden)
            : null;
        return MetadataSection(
          label: l10n.metadataInListsLabel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (final list in lists.take(maxVisibleLists))
                CuratedListRow(
                  key: ValueKey(list.authorScopedId),
                  list: list,
                  coverEpisode: state.covers[curatedListCoverKey(list)],
                  onTap: () => _openList(context, list),
                ),
              if (moreLabel != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DivineButton(
                    label: moreLabel,
                    type: DivineButtonType.secondary,
                    size: DivineButtonSize.small,
                    onPressed: () => _openAllLists(context),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _openList(BuildContext context, CuratedList list) {
    final destination = curatedListDestination(list);
    _openAfterSheetCloses(
      context,
      destination.location,
      extra: destination.extra,
      purpose: 'open a list holding the video',
    );
  }

  void _openAllLists(BuildContext context) {
    _openAfterSheetCloses(
      context,
      VideoListsRouteData(eventId: video.id, a: video.addressableId).location,
      purpose: 'open the lists holding the video',
    );
  }

  void _openAfterSheetCloses(
    BuildContext context,
    String location, {
    required String purpose,
    Object? extra,
  }) {
    runDetached(
      presentAfterSheetDismiss<void>(
        context,
        (hostContext) =>
            hostContext.pushWithVideoPause<void>(location, extra: extra),
      ),
      purpose,
      logName: 'MetadataListsSection',
      category: LogCategory.ui,
    );
  }
}
