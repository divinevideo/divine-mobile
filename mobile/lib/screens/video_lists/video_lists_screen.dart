// ABOUTME: Page listing every public list that holds a video, opened from the
// ABOUTME: In lists section of its info sheet. Wires the cubit for the view.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/video_lists/video_lists_view.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_lists_cubit.dart';

/// Every public list that holds [video], read by a [VideoListsCubit] that
/// resolves a thumbnail for each of them.
class VideoListsScreen extends ConsumerWidget {
  const VideoListsScreen({
    required this.video,
    required this.videoRouteId,
    super.key,
  });

  /// Route pattern. It sits beside the video route rather than under it,
  /// like the likers and reposters lists, so a cold entry leaves a one-entry
  /// stack.
  static const path = '${RoutePaths.videoDetailBase}/:eventId/lists';

  /// Route name.
  static const routeName = 'videoLists';

  /// Query parameter carrying the video's coordinate, named after the Nostr
  /// `a` tag.
  static const coordinateQueryParameter = 'a';

  /// The video, under the names a list can hold it by.
  final CuratedListVideo video;

  /// The video's `/video/:id` segment as the route received it, for the back
  /// button's fallback when the page was entered from a link.
  final String videoRouteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(curatedListRepositoryProvider);
    return BlocProvider<VideoListsCubit>(
      key: ValueKey((repository, video.eventId, video.address)),
      create: (_) => VideoListsCubit(repository: repository, video: video),
      child: VideoListsView(videoRouteId: videoRouteId),
    );
  }
}
