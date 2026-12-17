// ABOUTME: Own-profile Lists tab: the viewer's video and people lists in the
// ABOUTME: same gallery as Explore's Lists tab, one kind at a time.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_shelf/series_shelf_cubit.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_gallery_kind_cubit.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/profile_lists_kind_provider.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:openvine/widgets/lists_gallery.dart';
import 'package:openvine/widgets/profile/profile_list_order.dart';

/// The profile viewer's own lists, people or videos.
class ProfileListsGrid extends ConsumerWidget {
  const ProfileListsGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(currentAuthStateProvider);
    final viewer = ref.watch(authServiceProvider).currentPublicKeyHex;
    final selected = ref.watch(
      profileListsKindProvider.select(
        (kinds) => kinds[viewer] ?? ListsGalleryKind.people,
      ),
    );
    final kinds = ref.read(profileListsKindProvider.notifier);
    void select(ListsGalleryKind kind) {
      final currentKinds = kinds.state;
      // A new map notifies even for the same kind, and the profile moves its
      // header on every notification.
      if (kind == (currentKinds[viewer] ?? ListsGalleryKind.people)) return;
      kinds.state = {...currentKinds, viewer: kind};
    }

    final colors = context.vineColors;
    return ListsGallery(
      selected: selected,
      onSelected: select,
      // Switch before opening the form so its kind is selected on return.
      onCreate: select,
      people: const _PeopleListsGallery(),
      videos: const _VideoListsGallery(),
      // The ground of the profile's other tabs.
      ground: colors.isLight ? colors.surface : colors.surfaceContainerHigh,
      // The profile header takes the overscroll.
      physics: const ClampingScrollPhysics(),
    );
  }
}

class _PeopleListsGallery extends StatelessWidget {
  const _PeopleListsGallery();

  @override
  Widget build(BuildContext context) {
    final people = context.watch<PeopleListsBloc>().state;
    final available = people.activeOwnerPubkey != null;
    final lists = newestPeopleLists(
      available ? people.lists : const <UserList>[],
    );
    return ListsGalleryPage(
      sliverBuilder: (context, columns) {
        // The owner read fails whenever one relay is slow to settle, even
        // though the lists came back, so its error shows only when there is
        // nothing to show.
        if (lists.isNotEmpty) {
          return ListsGalleryCards(
            columns: columns,
            itemCount: lists.length,
            itemBuilder: (context, index) => _PeopleListCard(
              key: ValueKey(lists[index].id),
              list: lists[index],
            ),
          );
        }
        if (available &&
            people.ownerReadStatus == PeopleListsOwnerReadStatus.failed) {
          return ListsGalleryMessage(
            text: context.l10n.listErrorLoading,
            onRetry: () => context.read<PeopleListsBloc>().add(
              const PeopleListsOwnerSyncRequested(),
            ),
          );
        }
        if (available && !people.listsKnown) {
          return ListsGalleryLoading(
            card: const DivineListThumbnailSkeleton.people(),
            columns: columns,
          );
        }
        return ListsGalleryMessage(
          text: context.l10n.peopleListsEmptySubtitle,
        );
      },
    );
  }
}

class _PeopleListCard extends StatelessWidget {
  const _PeopleListCard({required this.list, super.key});

  final UserList list;

  @override
  Widget build(BuildContext context) => DivineListThumbnail.people(
    userList: list,
    onTap: () => runDetached(
      PeopleListRouteData(listId: list.id).push<void>(context),
      'open owned people list',
      logName: 'ProfileListsGrid',
      category: LogCategory.ui,
    ),
  );
}

class _VideoListsGallery extends ConsumerWidget {
  const _VideoListsGallery();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listsAsync = ref.watch(curatedListsStateProvider);
    final service = ref.read(curatedListsStateProvider.notifier).service;
    final ownLists = listsAsync.maybeWhen(
      data: (_) => service?.myLists ?? const <CuratedList>[],
      orElse: () => const <CuratedList>[],
    );
    var thumbnailsPending = false;
    var videoLists = ownLists;
    if (ownLists.isNotEmpty) {
      // Retained previews belong to a prior account/policy until the
      // current hydration has completed successfully.
      final hydration = ref.watch(myListsWithThumbnailsProvider);
      final hydrated = switch (hydration) {
        AsyncData(isLoading: false, :final value) => value,
        _ => null,
      };
      videoLists = _withResolvedThumbnails(ownLists, hydrated);
      thumbnailsPending = hydration.isLoading;
    }

    // The series shelf on the profile's Videos tab shows these, so they are
    // left out here; any other series stays.
    final shelfSeries = context
        .select<SeriesShelfCubit?, List<SeriesShelfSeries>>(
          (cubit) => cubit?.state.series ?? const [],
        );
    final lists = newestVideoLists(
      videoLists,
      seriesOnShelf: {for (final entry in shelfSeries) entry.list.id},
    );
    return ListsGalleryPage(
      sliverBuilder: (context, columns) => listsAsync.when(
        data: (_) => lists.isEmpty
            ? ListsGalleryMessage(text: context.l10n.profileListsEmpty)
            : ListsGalleryCards(
                columns: columns,
                itemCount: lists.length,
                itemBuilder: (context, index) => _VideoListCard(
                  key: ValueKey(lists[index].authorScopedId),
                  list: lists[index],
                  thumbnailsPending: thumbnailsPending,
                ),
              ),
        loading: () => ListsGalleryLoading(
          card: const DivineListThumbnailSkeleton.videos(),
          columns: columns,
        ),
        error: (_, _) => ListsGalleryMessage(
          text: context.l10n.listErrorLoading,
          onRetry: () => ref.invalidate(curatedListsStateProvider),
        ),
      ),
    );
  }
}

class _VideoListCard extends StatelessWidget {
  const _VideoListCard({
    required this.list,
    required this.thumbnailsPending,
    super.key,
  });

  final CuratedList list;
  final bool thumbnailsPending;

  @override
  Widget build(BuildContext context) => DivineListThumbnail.videos(
    curatedList: list,
    thumbnailsPending: thumbnailsPending,
    onTap: () => runDetached(
      CuratedListFeedRouteData(
        listId: list.id,
        $extra: CuratedListRouteExtra(listName: list.name),
      ).push<void>(context),
      'open owned list',
      logName: 'ProfileListsGrid',
      category: LogCategory.ui,
    ),
  );
}

/// [ownLists] with thumbnails filled in from [hydrated] where the resolver
/// has caught up.
///
/// Lists it has not reached yet keep their placeholder fan rather than
/// dropping out of the gallery.
List<CuratedList> _withResolvedThumbnails(
  List<CuratedList> ownLists,
  List<CuratedList>? hydrated,
) {
  final thumbnailsById = <String, List<String>>{
    for (final list in hydrated ?? const <CuratedList>[])
      if (list.thumbnailUrls.isNotEmpty)
        list.authorScopedId: list.thumbnailUrls,
  };
  return [
    for (final list in ownLists)
      // Stored thumbnails have not passed the current policy/owner hydration.
      list.copyWith(
        thumbnailUrls: thumbnailsById[list.authorScopedId] ?? const [],
      ),
  ];
}
