// ABOUTME: Explore badge communities and play clips from their members.

import 'package:badge_repository/badge_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;
import 'package:openvine/blocs/badges/explore_badges_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/badge_clip_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/router/routes/auth_routes.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/badges/badge_detail_screen.dart';
import 'package:openvine/utils/dead_image_hosts.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/external_link_launcher.dart';
import 'package:openvine/widgets/badges/badge_community_card.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:text_sanitizer/text_sanitizer.dart';
import 'package:unified_logger/unified_logger.dart';

/// Discover community-issued badges without requiring an account.
class ExploreBadgesTab extends ConsumerWidget {
  const ExploreBadgesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(badgeRepositoryProvider);
    final policyVersion = ref.watch(blocklistVersionProvider);
    ref.watch(currentAuthStateProvider);
    final viewer = ref.watch(authServiceProvider).currentPublicKeyHex;
    return BlocProvider(
      key: ValueKey((repository, policyVersion, viewer)),
      create: (_) {
        final cubit = ExploreBadgesCubit(
          repository: repository,
          hiddenIssuers:
              ref.read(vanishedProfilePubkeysProvider).value ?? const {},
        );
        runDetached(
          cubit.load(),
          'load explore badges',
          logName: 'ExploreBadgesTab',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: const _BadgeVisibilityGate(),
    );
  }
}

class _BadgeVisibilityGate extends ConsumerStatefulWidget {
  const _BadgeVisibilityGate();

  @override
  ConsumerState<_BadgeVisibilityGate> createState() =>
      _BadgeVisibilityGateState();
}

class _BadgeVisibilityGateState extends ConsumerState<_BadgeVisibilityGate> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<ExploreBadgesCubit>();
    ref.listenManual(vanishedProfilePubkeysProvider, (_, next) {
      if (next.error case final error?) {
        Log.warning(
          'Badge discovery could not load vanish markers',
          name: 'ExploreBadgesTab',
          category: LogCategory.ui,
          error: error,
          stackTrace: next.stackTrace,
        );
      }
      final vanished = next.value;
      if (vanished != null) cubit.updateHiddenIssuers(vanished);
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final visibility = ref.watch(
      vanishedProfilePubkeysProvider.select(
        (snapshot) => (
          pending: snapshot.isLoading || !snapshot.hasValue,
          failed: snapshot.hasError,
        ),
      ),
    );
    // Public discovery may finish before Drift has read the local vanish
    // markers. Keep the snapshot offscreen so no card can request a preview.
    return ExploreBadgesView(
      isVisibilityPending: visibility.pending,
      onVisibilityRetry: visibility.failed
          ? () => ref.invalidate(vanishedProfilePubkeysProvider)
          : null,
    );
  }
}

/// Responsive gallery driven by [ExploreBadgesCubit].
class ExploreBadgesView extends StatelessWidget {
  @visibleForTesting
  const ExploreBadgesView({
    super.key,
    this.isVisibilityPending = false,
    this.onVisibilityRetry,
  });

  final bool isVisibilityPending;
  final VoidCallback? onVisibilityRetry;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExploreBadgesCubit>();
    return BlocListener<ExploreBadgesCubit, ExploreBadgesState>(
      listenWhen: (previous, current) =>
          current.refreshFailures > previous.refreshFailures,
      listener: (context, _) => ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.badgesLoadError,
          error: true,
        ),
      ),
      child: BlocBuilder<ExploreBadgesCubit, ExploreBadgesState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.definitions != current.definitions ||
            previous.hiddenIssuers != current.hiddenIssuers ||
            previous.visibleCount != current.visibleCount ||
            previous.previewGeneration != current.previewGeneration ||
            (previous.isRefreshing && !current.isRefreshing),
        builder: (context, state) => LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                constraints.maxWidth < 360 ||
                    MediaQuery.textScalerOf(context).scale(14) > 20
                ? 1
                : (constraints.maxWidth / 310).floor().clamp(2, 4);
            final loading =
                isVisibilityPending ||
                state.status == ExploreBadgesStatus.initial ||
                state.status == ExploreBadgesStatus.loading;
            final definitions = state.visibleDefinitions;
            final rowCount = (definitions.length / columns).ceil();
            final failed =
                onVisibilityRetry != null ||
                (!isVisibilityPending &&
                    state.status == ExploreBadgesStatus.failure);
            return RefreshIndicator(
              color: VineTheme.onPrimary,
              backgroundColor: VineTheme.vineGreen,
              onRefresh: cubit.refresh,
              // One skeletonizer around both states, so the placeholders
              // cross-fade into the cards instead of being swapped out.
              child: ListSkeletonizer(
                enabled: loading && !failed,
                switchDuration: _skeletonSwitchDuration,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (failed)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            spacing: 16,
                            children: [
                              Text(
                                context.l10n.badgesLoadError,
                                style: VineTheme.bodyMediumFont(
                                  color: context.vineColors.onSurface,
                                ),
                              ),
                              DivineButton(
                                onPressed: onVisibilityRetry ?? cubit.load,
                                label: context.l10n.commonRetry,
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (!loading && definitions.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            spacing: 16,
                            children: [
                              Text(
                                context.l10n.badgeDiscoveryEmpty,
                                textAlign: TextAlign.center,
                                style: VineTheme.bodyMediumFont(
                                  color: context.vineColors.onSurfaceVariant,
                                ),
                              ),
                              DivineButton(
                                onPressed: cubit.load,
                                label: context.l10n.commonRetry,
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (loading)
                      SliverToBoxAdapter(
                        child: Semantics(
                          label: context.l10n.commonLoading,
                          container: true,
                          liveRegion: true,
                          excludeSemantics: true,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              spacing: 20,
                              children: List.generate(
                                3,
                                (_) => Row(
                                  spacing: 16,
                                  children: List.generate(
                                    columns,
                                    (_) => const Expanded(
                                      child: _BadgeCardSkeleton(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList.separated(
                          itemCount: rowCount,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 20),
                          itemBuilder: (context, row) {
                            final first = row * columns;
                            final rowDefinitions = definitions
                                .skip(first)
                                .take(columns);
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 16,
                              children: [
                                for (final definition in rowDefinitions)
                                  Expanded(
                                    key: ValueKey(definition.coordinate),
                                    child: _BadgePreviewCard(
                                      definition: definition,
                                    ),
                                  ),
                                for (
                                  var i = rowDefinitions.length;
                                  i < columns;
                                  i++
                                )
                                  const Expanded(child: SizedBox.shrink()),
                              ],
                            );
                          },
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child:
                            !loading &&
                                onVisibilityRetry == null &&
                                state.hasMore
                            ? DivineButton(
                                onPressed: cubit.showMore,
                                label: context.l10n.profileShowMore,
                                type: DivineButtonType.secondary,
                              )
                            : const SizedBox(height: 8),
                      ),
                    ),
                    if (!loading)
                      const SliverToBoxAdapter(child: _BadgeDiscoveryHeader()),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BadgePreviewCard extends ConsumerWidget {
  const _BadgePreviewCard({required this.definition});

  final Nip58BadgeDefinition definition;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coordinate = definition.coordinate;
    final cubit = context.read<ExploreBadgesCubit>();
    final clips = context.select(
      (ExploreBadgesCubit cubit) =>
          cubit.state.videoPreviews[coordinate] ?? const <BadgeVideoPreview>[],
    );
    final visible = ref.watch(visibleBadgeClipsProvider(clips));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted && visible.isEmpty) cubit.loadPreview(coordinate);
    });
    final parsed = BadgeCoordinate.parse(coordinate)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        if (visible.isNotEmpty)
          Semantics(
            container: true,
            explicitChildNodes: true,
            label: context.l10n.badgeDiscoveryVideosLabel(
              [definition.name, definition.dTag]
                      .whereType<String>()
                      .map(sanitizeUtf16)
                      .where((name) => name.trim().isNotEmpty)
                      .firstOrNull ??
                  context.l10n.profileBadgeFallbackSemanticLabel,
            ),
            child: _BadgeClips(videos: visible),
          ),
        BlocSelector<ExploreBadgesCubit, ExploreBadgesState, List<String>>(
          selector: (state) => state.previews[coordinate] ?? const [],
          builder: (context, members) => BadgeCommunityCard(
            key: ValueKey(coordinate),
            definition: definition,
            memberPubkeys: members,
            compactArtwork: visible.isNotEmpty,
            onTap: () => context.push<void>(BadgeDetailScreen.pathFor(parsed)),
          ),
        ),
      ],
    );
  }
}

class _BadgeClips extends StatelessWidget {
  const _BadgeClips({required this.videos});

  final List<BadgeVideoPreview> videos;

  @override
  Widget build(BuildContext context) {
    final video = videos.first;
    final title = sanitizeUtf16(video.title).trim();
    final label = title.isEmpty
        ? context.l10n.profileVideoThumbnailLabel(1)
        : title;
    return Semantics(
      label: label,
      button: true,
      onTap: () => VideoDetailRouteData(
        id: Nip19.encodeNoteId(video.id),
        author: video.pubkey,
      ).push<void>(context),
      excludeSemantics: true,
      child: Material(
        color: context.vineColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => VideoDetailRouteData(
            id: Nip19.encodeNoteId(video.id),
            author: video.pubkey,
          ).push<void>(context),
          child: Stack(
            children: [
              DivineListMedia.videos(
                placeholderSeed: video.id,
                thumbnailUrls: [
                  for (final clip in videos)
                    if (isUsableNetworkImageUrl(clip.thumbnail))
                      clip.thumbnail
                    else
                      '',
                ],
                videoCount: videos.length,
                showCount: false,
              ),
              Positioned.fill(
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.vineColors.mediaChrome,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: DivineIcon(
                        icon: DivineIconName.playCircle,
                        color: context.vineColors.mediaChromeForeground,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _badgeWebsite = 'badges.divine.video';

/// How long the loading placeholders cross-fade into the badge cards.
const _skeletonSwitchDuration = Duration(milliseconds: 100);

class _BadgeDiscoveryHeader extends ConsumerWidget {
  const _BadgeDiscoveryHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(
          context.l10n.badgeDiscoveryTitle,
          style: VineTheme.headlineSmallFont(
            color: context.vineColors.onSurface,
          ),
        ),
        Text(
          context.l10n.badgeDiscoveryBody,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.onSurfaceVariant,
          ),
        ),
        DivineButton(
          label: _badgeWebsite,
          semanticLabel: context.l10n.badgeDiscoveryWebsiteLabel(_badgeWebsite),
          type: DivineButtonType.link,
          maxLines: 2,
          trailingIcon: DivineIconName.arrowUpRight,
          onPressed: () =>
              openExternalLink(context, 'https://badges.divine.video'),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            DivineButton(
              label: context.l10n.badgesCreateAction,
              leadingIcon: DivineIconName.plus,
              maxLines: 2,
              onPressed: () async {
                if (!ref.read(authServiceProvider).isAuthenticated) {
                  await const LoginOptionsRouteData().push<void>(context);
                  return;
                }
                await const BadgeCreateRouteData().push<void>(context);
              },
            ),
            DivineButton(
              label: context.l10n.badgeDiscoveryMyBadges,
              type: DivineButtonType.secondary,
              maxLines: 2,
              onPressed: () async {
                if (!ref.read(authServiceProvider).isAuthenticated) {
                  await const LoginOptionsRouteData().push<void>(context);
                  return;
                }
                await const BadgesRouteData().push<void>(context);
              },
            ),
          ],
        ),
      ],
    ),
  );
}

/// A badge card's silhouette: the clip fan, then [BadgeCommunityCard]'s
/// compact footer, so the rows keep their height when the cards fade in.
class _BadgeCardSkeleton extends StatelessWidget {
  const _BadgeCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    // The styles only size the bones; the colours match the real card's.
    final bodyStyle = VineTheme.bodySmallFont(color: colors.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        const DivineListFanSkeleton(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: 8,
              children: [
                SizedBox(
                  width: 64,
                  child: AspectRatio(
                    aspectRatio: badgeArtworkAspectRatio,
                    child: Bone(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                Expanded(
                  child: Bone.multiText(
                    style: VineTheme.titleSmallFont(color: colors.onSurface),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Bone.multiText(style: bodyStyle),
            const SizedBox(height: 8),
            Row(
              spacing: 6,
              children: [
                const Bone.circle(size: 20),
                Bone.text(words: 2, style: bodyStyle),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
