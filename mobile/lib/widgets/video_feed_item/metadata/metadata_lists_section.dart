// ABOUTME: In lists section of the video info sheet: the public lists that
// ABOUTME: hold this video, each opening its list after the sheet closes.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/video_feed_item/actions/sheet_dismissal.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_lists_cubit.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

/// The public lists that hold the video, read by the [VideoListsCubit] the
/// sheet provides.
///
/// Renders nothing without the cubit, while the read runs, and when no list
/// holds the video.
class MetadataListsSection extends StatelessWidget {
  const MetadataListsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<VideoListsCubit?>();
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<VideoListsCubit, VideoListsState>(
      bloc: cubit,
      builder: (context, state) {
        if (state.lists.isEmpty) return const SizedBox.shrink();
        return MetadataSection(
          label: context.l10n.metadataInListsLabel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (final list in state.lists)
                _ListRow(key: ValueKey(list.authorScopedId), list: list),
            ],
          ),
        );
      },
    );
  }
}

/// One list: its cover, its name and who curates it. A tap closes the sheet
/// and opens the list.
class _ListRow extends ConsumerWidget {
  const _ListRow({required this.list, super.key});

  final CuratedList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.vineColors;
    final curator = list.pubkey;
    final curatorName = curator == null
        ? null
        : ref.watch(fetchUserProfileProvider(curator)).value?.bestDisplayName ??
              UserProfile.generatedNameFor(curator);

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _open(context),
          child: Row(
            spacing: 12,
            children: [
              _ListCover(list: list),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      list.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VineTheme.titleSmallFont(
                        color: colors.primaryText,
                      ),
                    ),
                    if (curatorName != null)
                      Text(
                        context.l10n.listByAuthor(curatorName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VineTheme.bodySmallFont(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              DivineIcon(
                icon: DivineIconName.caretRight,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context) {
    final curator = list.pubkey;
    final extra = CuratedListRouteExtra(
      listName: list.name,
      videoIds: list.videoEventIds,
      authorPubkey: curator,
      list: list,
    );
    final location = curator == null
        ? CuratedListFeedRouteData(listId: list.id).location
        : CuratedListByAuthorRouteData(
            pubkey: curator,
            listId: list.id,
          ).location;
    runDetached(
      presentAfterSheetDismiss<void>(
        context,
        (hostContext) =>
            hostContext.pushWithVideoPause<void>(location, extra: extra),
      ),
      'open a list holding the video',
      logName: 'MetadataListsSection',
      category: LogCategory.ui,
    );
  }
}

/// A list's cover: its own image, else its first video's thumbnail, else a
/// list icon.
class _ListCover extends StatelessWidget {
  const _ListCover({required this.list});

  static const double _size = 56;

  final CuratedList list;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final url = list.imageUrl ?? list.thumbnailUrls.firstOrNull;
    final placeholder = ColoredBox(
      color: colors.surfaceContainer,
      child: Center(
        child: DivineIcon(
          icon: DivineIconName.playlist,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox.square(
          dimension: _size,
          child: url == null
              ? placeholder
              : VineCachedImage(
                  imageUrl: url,
                  placeholder: (_, _) => placeholder,
                  errorWidget: (_, _, _) => placeholder,
                ),
        ),
      ),
    );
  }
}
