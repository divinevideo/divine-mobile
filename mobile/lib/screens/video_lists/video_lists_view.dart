// ABOUTME: View of the page listing every public list that holds a video.
// ABOUTME: Reads VideoListsCubit; each row opens its list.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/curated_list_row.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_lists_cubit.dart';

/// The lists a [VideoListsCubit] read: a spinner while it reads, a note when
/// none was found, and a note under them when there may be more.
class VideoListsView extends StatelessWidget {
  const VideoListsView({required this.videoRouteId, super.key});

  /// The video's `/video/:id` segment, for the back button's fallback.
  final String videoRouteId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.surface,
      appBar: DiVineAppBar(
        titleWidget: Text(
          context.l10n.videoListsTitle,
          style: VineTheme.titleMediumFont(
            color: context.vineColors.primaryText,
          ),
        ),
        showBackButton: true,
        // A link enters this route on a one-entry stack, where a plain pop
        // would empty the router (#9359).
        onBackPressed: () => context.safePop(
          fallback: VideoDetailRouteData(id: videoRouteId).location,
        ),
        backButtonSemanticLabel: context.l10n.commonBack,
      ),
      body: BlocBuilder<VideoListsCubit, VideoListsState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: DivineCircularProgressIndicator());
          }
          if (state.lists.isEmpty) return const _EmptyState();
          return _ListsBody(state: state);
        },
      ),
    );
  }
}

class _ListsBody extends StatelessWidget {
  const _ListsBody({required this.state});

  final VideoListsState state;

  @override
  Widget build(BuildContext context) {
    final lists = state.lists;
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.paddingOf(context).bottom + 16,
      ),
      itemCount: lists.length + (state.isComplete ? 0 : 1),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == lists.length) return const _IncompleteNote();
        final list = lists[index];
        return CuratedListRow(
          key: ValueKey(list.authorScopedId),
          list: list,
          coverEpisode: state.covers[curatedListCoverKey(list)],
          onTap: () => _open(context, list),
        );
      },
    );
  }

  void _open(BuildContext context, CuratedList list) {
    final destination = curatedListDestination(list);
    runDetached(
      context.push<void>(destination.location, extra: destination.extra),
      'open a list holding the video',
      logName: 'VideoListsView',
      category: LogCategory.ui,
    );
  }
}

class _IncompleteNote extends StatelessWidget {
  const _IncompleteNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        context.l10n.videoListsIncomplete,
        textAlign: TextAlign.center,
        style: VineTheme.bodySmallFont(
          color: context.vineColors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 16,
        children: [
          DivineIcon(
            icon: DivineIconName.playlist,
            size: 64,
            color: context.vineColors.mutedText,
          ),
          Text(
            context.l10n.videoListsEmpty,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}
