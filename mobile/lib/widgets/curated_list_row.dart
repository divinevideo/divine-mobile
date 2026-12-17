// ABOUTME: One curated list as a row: its cover, name and curator. Shared by
// ABOUTME: the video info sheet's In lists section and the video lists page.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

/// Where [list] opens: its author's list route, or the list feed for a list
/// with no author, warmed with the list itself.
({String location, CuratedListRouteExtra extra}) curatedListDestination(
  CuratedList list,
) {
  final curator = list.pubkey;
  final extra = CuratedListRouteExtra(
    listName: list.name,
    videoIds: list.videoEventIds,
    authorPubkey: curator,
    list: list,
  );
  final location = curator == null
      ? CuratedListFeedRouteData(listId: list.id).location
      : CuratedListByAuthorRouteData(pubkey: curator, listId: list.id).location;
  return (location: location, extra: extra);
}

/// [list] as a tappable row: its cover, its name and who curates it.
class CuratedListRow extends ConsumerWidget {
  const CuratedListRow({required this.list, required this.onTap, super.key});

  final CuratedList list;

  /// Opens the list; see [curatedListDestination].
  final VoidCallback onTap;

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
          onTap: onTap,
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
}

/// A list's cover: its own image, else its first video's thumbnail, else a
/// list icon. The episode chosen to cover a series comes first among its
/// thumbnails, where the viewer's content settings have had their say.
class _ListCover extends StatelessWidget {
  const _ListCover({required this.list});

  static const double _size = 56;

  final CuratedList list;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final thumbnail = list.thumbnailUrls.firstOrNull;
    final url = list.hasChosenCover ? thumbnail : list.imageUrl ?? thumbnail;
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
