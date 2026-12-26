// ABOUTME: Expanded video metadata bottom sheet opened by the info button.
// ABOUTME: Header (date + title + badges + description + tags), stats,
// ABOUTME: actions, creator, collaborators, inspired by, remixes, reposted by,
// ABOUTME: lists, sounds, links, verification. Actions run through the shared
// ABOUTME: video actions blocs.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/owner_video_actions/owner_video_actions_cubit.dart';
import 'package:openvine/blocs/video_content_actions/video_content_actions_bloc.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/sticker_responses_filter_provider.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/utils/proofmode_helpers.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/video_feed_item/actions/owner_video_actions_setup.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_content_action_feedback.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_content_actions_scope.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_actions_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_badges_row.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_links_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_lists_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_provenance_card.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_remixes_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_sounds_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_stats_row.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_tags_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_user_chips.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_verification_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_lists_cubit.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_remixes_cubit.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_reposters_cubit.dart';
import 'package:openvine/widgets/video_reply_parent_link.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:time_formatter/time_formatter.dart';
import 'package:video_responses_repository/video_responses_repository.dart';

/// Expanded metadata bottom sheet for a video.
///
/// Opened by the three-dot "more" button on the video overlay action column.
/// Uses [showVideoPausingVineBottomSheet] with `showHeader: false` so the
/// title scrolls with the content rather than being pinned in a header bar.
///
/// Metadata is read from [VideoEvent] and the existing
/// [VideoInteractionsBloc] in the widget tree. The action row, Remix
/// included, runs through a [VideoContentActionsBloc], plus an
/// [OwnerVideoActionsCubit] when the viewer owns the video, both created by
/// [show].
///
/// Matches Figma node `15675:27353` ("metadata-expanded").
class MetadataExpandedSheet extends StatelessWidget {
  @visibleForTesting
  const MetadataExpandedSheet({required this.video, super.key});

  final VideoEvent video;

  /// Opens the metadata sheet for the given [video].
  ///
  /// Captures the [VideoInteractionsBloc] from the caller's [context] and
  /// re-provides it inside the modal, since [showModalBottomSheet] creates
  /// a separate widget tree without access to the video feed's providers.
  ///
  /// Creates a [VideoRepostersCubit] to fetch reposter pubkeys from the
  /// relay, a [VideoRemixesCubit] to read the videos that use a clip of
  /// [video], through the viewer's [stickerResponsesFilterProvider], and a
  /// [VideoListsCubit] to read the public lists that hold [video], as the
  /// sheet opens. All are scoped to the modal and auto-closed on dismiss.
  ///
  /// Creates the [VideoContentActionsBloc] the action row runs through, and
  /// an [OwnerVideoActionsCubit] when the signed-in viewer owns
  /// [video].
  /// Ownership, and whether [video] is a remix of one of the viewer's videos,
  /// are decided once here, so the actions offered and their cubit cannot
  /// disagree if auth changes while the sheet is open.
  static Future<void> show(BuildContext context, VideoEvent video) {
    // On the desktop stage the metadata stays in the panel beside the video
    // ([VideoMetadataPanel]): show its tab instead of covering the video.
    final stage = context.read<DesktopStageCubit?>();
    if (stage != null) {
      stage.showTab(DesktopStageTab.about);
      return Future<void>.value();
    }

    final interactionsBloc = context.read<VideoInteractionsBloc>();
    final loopCounts = context.read<VideoLoopsCubit?>();
    final dependencies = _MetadataDependencies.read(
      ProviderScope.containerOf(context, listen: false),
      video,
    );

    return context.showVideoPausingVineBottomSheet<void>(
      showHeader: false,
      initialChildSize: 0.7,
      buildScrollBody: (scrollController) => _MetadataBlocScope(
        video: video,
        dependencies: dependencies,
        interactionsBloc: interactionsBloc,
        loopCounts: loopCounts,
        child: _MetadataContent(
          video: video,
          scrollController: scrollController,
          isOwnVideo: dependencies.isOwnVideo,
          isRemixOfViewersVideo: dependencies.isRemixOfViewers,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _MetadataContent(video: video);
  }
}

/// A video's metadata laid out in a panel beside the video, as on the desktop
/// stage, instead of the sheet.
///
/// The video's title, date and text lead, then its counts, tags, people and
/// sound, and the provenance card stands at the foot of the panel. It has no
/// action row and no creator section: the actions stand beside the video, and
/// the creator has a tab of their own.
///
/// [interactionsBloc] and [loopCounts] are the ones the video's feed item
/// keeps, so the panel's counts and the feed's never disagree.
class VideoMetadataPanel extends StatefulWidget {
  const VideoMetadataPanel({
    required this.video,
    required this.interactionsBloc,
    this.loopCounts,
    super.key,
  });

  final VideoEvent video;
  final VideoInteractionsBloc interactionsBloc;
  final VideoLoopsCubit? loopCounts;

  @override
  State<VideoMetadataPanel> createState() => _VideoMetadataPanelState();
}

class _VideoMetadataPanelState extends State<VideoMetadataPanel> {
  late final _MetadataDependencies _dependencies;

  @override
  void initState() {
    super.initState();
    _dependencies = _MetadataDependencies.read(
      ProviderScope.containerOf(context, listen: false),
      widget.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _MetadataBlocScope(
      video: widget.video,
      dependencies: _dependencies,
      interactionsBloc: widget.interactionsBloc,
      loopCounts: widget.loopCounts,
      child: MetadataPanelScope(
        child: _PanelContent(video: widget.video),
      ),
    );
  }
}

/// What the metadata sheet and panel read from the provider container as
/// they open. Read once, so the cubits they create share one snapshot, and
/// ownership cannot change under them if auth changes meanwhile.
class _MetadataDependencies {
  _MetadataDependencies.read(this.container, VideoEvent video)
    : repostsRepository = container.read(repostsRepositoryProvider),
      videoResponsesRepository = container.read(
        videoResponsesRepositoryProvider,
      ),
      remixesFilter = container.read(stickerResponsesFilterProvider),
      curatedListRepository = container.read(curatedListRepositoryProvider) {
    final viewerPubkey = signedInViewerPubkey(container);
    isOwnVideo = isVideoByViewer(video, viewerPubkey);
    isRemixOfViewers = isRemixOfViewersVideo(video, viewerPubkey);
  }

  final ProviderContainer container;
  final RepostsRepository repostsRepository;
  final VideoResponsesRepository videoResponsesRepository;
  final List<VideoEvent> Function(List<VideoEvent> remixes) remixesFilter;
  final CuratedListRepository curatedListRepository;
  late final bool isOwnVideo;
  late final bool isRemixOfViewers;
}

/// Provides the blocs every metadata section reads: the feed item's own
/// interactions and loop counts, and cubits for reposters, remixes and lists
/// that live as long as the sheet or panel does.
class _MetadataBlocScope extends StatelessWidget {
  const _MetadataBlocScope({
    required this.video,
    required this.dependencies,
    required this.interactionsBloc,
    required this.loopCounts,
    required this.child,
  });

  final VideoEvent video;
  final _MetadataDependencies dependencies;
  final VideoInteractionsBloc interactionsBloc;
  final VideoLoopsCubit? loopCounts;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final loopCounts = this.loopCounts;
    return MultiBlocProvider(
      providers: [
        BlocProvider<VideoInteractionsBloc>.value(value: interactionsBloc),
        if (loopCounts != null)
          BlocProvider<VideoLoopsCubit>.value(value: loopCounts),
        BlocProvider<VideoRepostersCubit>(
          create: (_) => VideoRepostersCubit(
            repostsRepository: dependencies.repostsRepository,
            videoId: video.id,
            addressableId: video.addressableId,
          ),
        ),
        BlocProvider<VideoRemixesCubit>(
          create: (_) => VideoRemixesCubit(
            videoResponsesRepository: dependencies.videoResponsesRepository,
            addressableId: video.addressableId,
            filter: dependencies.remixesFilter,
          ),
        ),
        BlocProvider<VideoListsCubit>(
          create: (_) => VideoListsCubit(
            repository: dependencies.curatedListRepository,
            video: CuratedListVideo(
              eventId: video.id,
              address: video.addressableId,
            ),
            thumbnailCount: MetadataListsSection.maxVisibleLists,
          ),
        ),
        if (dependencies.isOwnVideo)
          BlocProvider<OwnerVideoActionsCubit>(
            create: (_) => createOwnerVideoActionsCubit(dependencies.container),
          ),
      ],
      child: VideoContentActionsScope(
        video: video,
        child: VideoContentActionsFeedbackListener(
          keepBookmarkResultsOpen: true,
          child: child,
        ),
      ),
    );
  }
}

/// Scrollable content for the metadata sheet.
///
/// When used inside [MetadataExpandedSheet.show], receives a
/// [scrollController] from [VineBottomSheet]'s [DraggableScrollableSheet].
/// When used directly in tests, scrolls freely without a controller.
class _MetadataContent extends StatelessWidget {
  const _MetadataContent({
    required this.video,
    this.scrollController,
    this.isOwnVideo = false,
    this.isRemixOfViewersVideo = false,
  });

  final VideoEvent video;
  final ScrollController? scrollController;
  final bool isOwnVideo;
  final bool isRemixOfViewersVideo;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: scrollController,
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 16,
      ),
      children: [
        _OverviewSection(video: video),
        VideoReplyParentLink(
          video: video,
          variant: VideoReplyParentLinkVariant.metadata,
        ),
        MetadataStatsRow(video: video),
        MetadataActionsSection(
          video: video,
          isOwnVideo: isOwnVideo,
          isRemixOfViewersVideo: isRemixOfViewersVideo,
        ),
        MetadataCreatorSection(pubkey: video.pubkey),
        MetadataCollaboratorsSection(video: video),
        MetadataInspiredBySection(video: video),
        MetadataRemixesSection(video: video),
        MetadataRepostedBySection(video: video),
        MetadataListsSection(video: video),
        MetadataSoundsSection(video: video),
        MetadataLinksSection(video: video),
        MetadataVerificationSection(video: video),
      ],
    );
  }
}

/// The sections of [VideoMetadataPanel], as the desktop design orders them.
///
/// Sections the design's sample video has no data for, such as who inspired
/// it or which lists hold it, follow the sound, each only when the video has
/// something to show there.
class _PanelContent extends StatelessWidget {
  const _PanelContent({required this.video});

  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    final hasTags =
        video.categories.isNotEmpty || video.displayableHashtags.isNotEmpty;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(top: 10),
          sliver: SliverList.list(
            children: [
              _PanelOverview(video: video),
              VideoReplyParentLink(
                video: video,
                variant: VideoReplyParentLinkVariant.metadata,
              ),
              MetadataStatsRow(video: video),
              if (hasTags)
                Padding(
                  // The chips pad themselves by 4 px above and below, for a
                  // tap target as tall as any other.
                  padding: const EdgeInsets.symmetric(
                    horizontal: MetadataPanelScope.sideMargin,
                    vertical: MetadataPanelScope.halfGap - 4,
                  ),
                  child: MetadataTagsSection(video: video),
                ),
              MetadataCollaboratorsSection(video: video),
              MetadataSoundsSection(video: video),
              MetadataInspiredBySection(video: video),
              MetadataRemixesSection(video: video),
              MetadataRepostedBySection(video: video),
              MetadataListsSection(video: video),
              MetadataLinksSection(video: video),
            ],
          ),
        ),
        // Takes what the sections leave, so the card stands at the foot of
        // the panel, and follows them where they fill it.
        SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                MetadataPanelScope.sideMargin,
                MetadataPanelScope.halfGap,
                MetadataPanelScope.sideMargin,
                24,
              ),
              child: MetadataProvenanceCard(video: video),
            ),
          ),
        ),
      ],
    );
  }
}

/// The video's title, when it was posted and its text, at the top of the
/// panel.
///
/// As in the sheet, the date shows only when the viewer asked for publish
/// dates ([StatsVisibilityPreferences.showPublishedDate]). The Human-Made
/// badge is left out: the provenance card says it.
class _PanelOverview extends ConsumerWidget {
  const _PanelOverview({required this.video});

  final VideoEvent video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsVisibility = ref.watch(statsVisibilityPreferencesProvider);
    return ListenableBuilder(
      listenable: statsVisibility,
      builder: (context, _) {
        final colors = context.vineColors;
        final title = video.captionTitle;
        final description = video.chipCaptionDescription;
        final postedDate = _postedDateOf(
          context,
          video,
          isShown: statsVisibility.showPublishedDate,
        );
        final titleStyle = VineTheme.headlineSmallFont(color: colors.onSurface);
        final titleLinkStyle = titleStyle.copyWith(
          color: colors.link,
          decoration: TextDecoration.underline,
          decorationColor: colors.link,
        );
        final children = [
          if (title != null && title.isNotEmpty)
            LinkifiedText(
              text: title,
              style: titleStyle,
              linkStyle: titleLinkStyle,
              mentionStyle: titleLinkStyle,
              mentionProfilePubkeys: video.mentionedPubkeys,
            ),
          if (postedDate != null)
            Text(
              context.l10n.metadataPostedDateSemantics(postedDate),
              style: VineTheme.bodySmallFont(color: colors.onSurfaceMuted),
            ),
          if (video.isClassicVine || video.shouldShowNotDivineBadge)
            MetadataBadgesRow(video: video),
          if (description.isNotEmpty)
            LinkifiedText(
              text: description,
              style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
              mentionProfilePubkeys: video.mentionedPubkeys,
            ),
        ];
        if (children.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: MetadataPanelScope.sectionPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: children,
          ),
        );
      },
    );
  }
}

/// The date [video] was posted, as its metadata writes it, or null when it is
/// unknown or the viewer did not ask for publish dates ([isShown]).
String? _postedDateOf(
  BuildContext context,
  VideoEvent video, {
  required bool isShown,
}) {
  if (!isShown || video.hasUnknownOriginalDate) return null;
  return TimeFormatter.formatLongDate(
    int.tryParse(video.publishedAt ?? '') ?? video.createdAt,
    locale: Localizations.localeOf(context).toString(),
  );
}

/// First content section: posted date, title, badges, description, tags.
///
/// Mirrors the Figma frame hierarchy (`15675:27356`):
/// - Outer column with 16 px gap between date, title cluster, and tags.
/// - Inner title cluster (8 px gap): title, badges row, description.
/// - When enabled, the date renders independently of title/description so
///   classic Vine archives without captions still show their original
///   publish year.
///
/// The separator line between the sheet's drag-handle chrome and this
/// section comes from `VineBottomSheet` itself when `showHeaderDivider`
/// is true; this widget contributes only the scroll-body content.
///
/// The visible date drops the localized "Posted on" prefix to match
/// the Figma copy; the prefix lives on the [Semantics] label so
/// screen readers still announce it.
///
/// The date is shown only when the viewer asked for publish dates
/// ([StatsVisibilityPreferences.showPublishedDate], off by default).
class _OverviewSection extends ConsumerWidget {
  const _OverviewSection({required this.video});

  final VideoEvent video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsVisibility = ref.watch(statsVisibilityPreferencesProvider);

    return ListenableBuilder(
      listenable: statsVisibility,
      builder: (context, _) {
        final l10n = context.l10n;
        final title = video.captionTitle;
        final description = video.chipCaptionDescription;

        final formattedDate = _postedDateOf(
          context,
          video,
          isShown: statsVisibility.showPublishedDate,
        );
        final semanticDate = formattedDate == null
            ? null
            : l10n.metadataPostedDateSemantics(formattedDate);

        final hasTitle = title != null && title.isNotEmpty;
        final hasDescription = description.isNotEmpty;
        final hasBadges =
            video.isClassicVine ||
            video.shouldShowProofModeBadge ||
            video.shouldShowNotDivineBadge;
        final hasTags =
            video.categories.isNotEmpty || video.displayableHashtags.isNotEmpty;

        final titleCluster = <Widget>[
          if (hasTitle)
            LinkifiedText(
              text: title,
              style: VineTheme.headlineSmallFont(
                color: context.vineColors.primaryText,
              ),
              linkStyle:
                  VineTheme.headlineSmallFont(
                    color: context.vineColors.link,
                  ).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: context.vineColors.link,
                  ),
              mentionStyle:
                  VineTheme.headlineSmallFont(
                    color: context.vineColors.link,
                  ).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: context.vineColors.link,
                  ),
              mentionProfilePubkeys: video.mentionedPubkeys,
              dismissModalBeforeNavigation: true,
            ),
          if (hasBadges) MetadataBadgesRow(video: video),
          if (hasDescription)
            LinkifiedText(
              text: description,
              style: VineTheme.bodyLargeFont(
                color: context.vineColors.onSurfaceVariant,
              ),
              mentionProfilePubkeys: video.mentionedPubkeys,
              dismissModalBeforeNavigation: true,
            ),
        ];

        // ⚠ LOAD-BEARING bottom padding. 16 px (vs 20 px on top) only
        // when tags are present — compensates for the hashtag chips' 4 px
        // invisible tap-target padding below the last visible chip row so
        // the section's visible bottom gap stays 20 px. One of three
        // constants that conspire to keep the visible chip 40 dp tall
        // while giving every tap target 48 dp; see the full dependency
        // map in `MetadataTagsSection.build`
        // (`metadata_tags_section.dart`). Changing this requires the
        // other two as well.
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, hasTags ? 16 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (formattedDate != null)
                Semantics(
                  label: semanticDate,
                  child: ExcludeSemantics(
                    child: Text(
                      formattedDate,
                      style: VineTheme.labelSmallFont(
                        color: context.vineColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              if (formattedDate != null && titleCluster.isNotEmpty) ...[
                const SizedBox(height: 16),
              ],
              if (titleCluster.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: titleCluster,
                ),
              // ⚠ LOAD-BEARING 12 px (NOT 16). When content precedes the chip row,
              // the first chip row's 4 px invisible top padding stacks on this to
              // produce a visible 16 px gap. Sibling of the bottom-padding tweak
              // above; see `MetadataTagsSection` for the full dependency map.
              if (hasTags) ...[
                if (formattedDate != null || titleCluster.isNotEmpty)
                  const SizedBox(height: 12),
                MetadataTagsSection(video: video),
              ],
            ],
          ),
        );
      },
    );
  }
}
