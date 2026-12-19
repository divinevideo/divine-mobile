// ABOUTME: The signed-in creator's series, including empty series.
// ABOUTME: Drafts stay local, while the episode picker adds published videos.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show CuratedList;
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curated_list_editor_session_provider.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/router/routes/library_routes.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:openvine/widgets/library/add_drafts_to_series.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_sheet.dart';

/// Management uses the account's stored lists. Discovery and profile shelves
/// can omit a series until its first episode is available.
class SeriesTab extends ConsumerWidget {
  const SeriesTab({super.key});

  Future<void> _add(BuildContext context, CuratedList series) async {
    final added = await AddSeriesEpisodesRouteData(
      pubkey: series.pubkey!,
      listId: series.id,
    ).push<int>(context);
    if (!context.mounted || added == null || added == 0) return;
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        context.l10n.seriesAddEpisodesSuccess(added),
      ),
    );
  }

  Future<void> _manage(
    BuildContext context,
    WidgetRef ref,
    CuratedList series,
  ) async {
    if (!ref.read(isFeatureEnabledProvider(FeatureFlag.manageSeriesEpisodes))) {
      await CuratedListByAuthorRouteData(
        pubkey: series.pubkey!,
        listId: series.id,
        $extra: CuratedListRouteExtra(listName: series.name, list: series),
      ).push<void>(context);
      return;
    }
    final saved = await ManageSeriesEpisodesRouteData(
      pubkey: series.pubkey!,
      listId: series.id,
    ).push<bool>(context);
    if (!context.mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        context.l10n.seriesManageEpisodesSuccess,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lists = ref.watch(curatedListsStateProvider);
    final session = ref.watch(curatedListEditorSessionProvider);
    final owner = session.currentOwnerPubkey;
    final service = session.service;
    final ready =
        lists is AsyncData &&
        owner != null &&
        owner.isNotEmpty &&
        service != null &&
        service.isCurrentSession &&
        service.initializationError == null;
    final series = ready
        ? (service.myLists
              .where((list) => list.isSeries && list.pubkey == owner)
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)))
        : const <CuratedList>[];
    final covers = series.isEmpty
        ? null
        : ref.watch(myListsWithThumbnailsProvider);
    final thumbnails = {
      if (covers case AsyncData(isLoading: false, :final value))
        for (final list in value) list.authorScopedId: list.thumbnailUrls,
    };

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.paddingOf(context).bottom + 16,
      ),
      itemCount: 1 + series.length,
      itemBuilder: (_, index) {
        if (index == 0) {
          return Column(
            spacing: 8,
            children: [
              if (ready && series.isEmpty) ...[
                const SizedBox(height: 20),
                DivineIcon(
                  icon: DivineIconName.playlist,
                  size: 48,
                  color: context.vineColors.accentPositive,
                ),
                Text(
                  l10n.seriesShelfEmpty,
                  style: VineTheme.titleLargeFont(
                    color: context.vineColors.onSurface,
                  ),
                ),
                Text(
                  l10n.librarySeriesIntro,
                  textAlign: TextAlign.center,
                  style: VineTheme.bodyLargeFont(
                    color: context.vineColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (ready)
                DivineButton(
                  expanded: true,
                  label: l10n.videoSeriesNewSeries,
                  leadingIcon: DivineIconName.plus,
                  onPressed: () async =>
                      const LibraryNewSeriesRouteData().push<void>(context),
                ),
              DivineButton(
                label: l10n.librarySeriesGuideTitle,
                type: DivineButtonType.quiet,
                leadingIcon: DivineIconName.info,
                onPressed: () async =>
                    const LibrarySeriesGuideRouteData().push<void>(context),
              ),
              if (owner == null || owner.isEmpty)
                Text(l10n.librarySeriesSignIn, textAlign: TextAlign.center)
              else if (lists.isLoading)
                const BrandedLoadingIndicator()
              else if (!ready) ...[
                Text(l10n.listErrorLoading),
                DivineButton(
                  label: l10n.commonRetry,
                  onPressed: () => ref.invalidate(curatedListsStateProvider),
                ),
              ],
            ],
          );
        }
        final list = series[index - 1];
        // Sync can move a card out of view while its picker is open.
        // Keep actions attached to the tab for the lifetime of the selection.
        return _SeriesCard(
          onAdd: () => _add(context, list),
          onManage: () => _manage(context, ref, list),
          onAddDrafts: () => showAddDraftsToSeries(context, ref, list),
          key: ValueKey(list.authorScopedId),
          series: list,
          thumbnailUrls: thumbnails[list.authorScopedId] ?? const [],
          pending: covers?.isLoading ?? false,
        );
      },
    );
  }
}

class _SeriesCard extends StatelessWidget {
  const _SeriesCard({
    required this.series,
    required this.onAdd,
    required this.onManage,
    required this.onAddDrafts,
    required this.thumbnailUrls,
    required this.pending,
    super.key,
  });
  final CuratedList series;
  final VoidCallback onAdd;
  final VoidCallback onManage;
  final VoidCallback onAddDrafts;
  final List<String> thumbnailUrls;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final l10n = context.l10n;
    final episodes = series.seriesEpisodes.length;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              button: true,
              label: l10n.librarySeriesEdit,
              child: InkWell(
                onTap: () async {
                  await showListInfoSheet(context, existingList: series);
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    spacing: 12,
                    children: [
                      ExcludeSemantics(
                        child: SizedBox(
                          width: 80,
                          child: DivineListMedia.videos(
                            placeholderSeed: series.id,
                            thumbnailUrls: thumbnailUrls,
                            videoCount: episodes,
                            pending: pending,
                            showCount: false,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              series.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: VineTheme.titleLargeFont(
                                color: colors.onSurface,
                              ),
                            ),
                            Text(
                              l10n.videoSeriesPickerEpisodeCount(episodes),
                              style: VineTheme.bodyMediumFont(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            if (!series.isPublic)
                              Text(l10n.listVisibilityPrivate),
                          ],
                        ),
                      ),
                      DivineIcon(
                        icon: DivineIconName.pencilSimple,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(
                spacing: 6,
                children: [
                  if (series.isPublic) ...[
                    DivineButton(
                      label: l10n.seriesAddEpisodesAction,
                      size: DivineButtonSize.small,
                      type: DivineButtonType.secondary,
                      leadingIcon: DivineIconName.plus,
                      onPressed: onAdd,
                    ),
                    DivineButton(
                      label: l10n.librarySeriesAddDrafts,
                      size: DivineButtonSize.small,
                      type: DivineButtonType.outline,
                      onPressed: onAddDrafts,
                    ),
                  ],
                  if (episodes > 0)
                    DivineButton(
                      label: l10n.listManageButton,
                      size: DivineButtonSize.small,
                      type: DivineButtonType.quiet,
                      onPressed: onManage,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
