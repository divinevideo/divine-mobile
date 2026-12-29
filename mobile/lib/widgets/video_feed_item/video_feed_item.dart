// ABOUTME: Video feed item using individual controller architecture
// ABOUTME: Each video gets its own controller with automatic lifecycle management via Riverpod autoDispose
// ABOUTME: SCOPE: Non-feed detail use cases only (e.g. debug screens).
// ABOUTME: Feed surfaces must use PooledFullscreenVideoFeedScreen / FeedVideos instead.

import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' hide NIP71VideoKinds;
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/constants/text_scale_limits.dart';
import 'package:openvine/features/wallet/widgets/zap_video_action.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/og_diviner_eligibility_provider.dart';
import 'package:openvine/providers/og_viner_cache_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/desktop/desktop_tooltip.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_shortcuts.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/og_beta_badge.dart';
import 'package:openvine/widgets/og_viner_badge.dart';
import 'package:openvine/widgets/profile/profile_card.dart';
import 'package:openvine/widgets/profile_badge_explanation_sheet.dart';
import 'package:openvine/widgets/special_profile_checkmark.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_feed_item/actions/actions.dart';
import 'package:openvine/widgets/video_feed_item/audio_attribution_row.dart';
import 'package:openvine/widgets/video_feed_item/collaborator_avatar_row.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_feed_item/list_attribution_chip.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_expanded_sheet.dart';
import 'package:openvine/widgets/video_feed_item/series_chip.dart';
import 'package:openvine/widgets/video_feed_item/video_follow_button.dart';
import 'package:openvine/widgets/video_reply_parent_link.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_transition_target.dart';
import 'package:unified_logger/unified_logger.dart';

/// Size of the author avatar on the feed player, as designed. Its own box is
/// its tap target: no padding around it.
const double _authorAvatarSize = 44;

/// Gap between the avatar and the author-name column, as designed.
const double _authorNameGap = 16;

/// Offset of the follow button's tap target from the avatar's top-start
/// corner. The target overhangs the avatar by this much on its end and
/// bottom sides, which puts the painted badge on the avatar's corner.
const double _followTargetOffset = 16;

/// Gap between the author row and whatever follows it, normally the caption.
/// It equals the target's overhang, so the target ends exactly where the
/// caption starts rather than reaching into it.
const double _authorRowBottomGap = _followTargetOffset;

/// Gap between a [VideoOverlayActions.subtitleLayer] caption pill and the
/// author row below it.
const double videoOverlaySubtitleGap = 24;

/// The scrims [VideoOverlayActions] lays under its controls, so a grid
/// tile's flying picture can grow its own into them.
abstract final class VideoOverlayScrims {
  /// The color both scrims darken towards.
  static const Color color = VineTheme.backgroundColor;

  /// The top scrim's height, as a share of the screen's.
  static const double topHeightFactor = 0.2;

  /// How dark the top scrim is at its top edge, fading out downwards.
  static const double topOpacity = 0.35;

  /// The bottom scrim's height, as a share of the screen's.
  static const double bottomHeightFactor = 0.25;

  /// How dark the bottom scrim is at its bottom edge, fading out upwards.
  static const double bottomOpacity = 0.5;
}

class VideoOverlayPreviewData {
  const VideoOverlayPreviewData({
    required this.pubkey,
    required this.title,
    required this.description,
  });

  final String pubkey;
  final String title;
  final String description;
}

/// Video overlay actions widget with working functionality
class VideoOverlayActions extends ConsumerWidget {
  const VideoOverlayActions({
    required this.video,
    required this.isVisible,
    required this.isActive,
    super.key,
    this.subtitleLayer,
    this.hasBottomNavigation = true,
    this.contextTitle,
    this.isFullscreen = false,
    this.listSources,
    this.showListAttribution = false,
    this.isPreviewMode = false,
    this.showBottomGradient = true,
    this.showTopGradient = false,
    this.topOffset = 8.0,
    this.onInteracted,
    this.showSoundRowPlaceholder = false,
    this.effectiveBadgeLabels,
    this.isServerAgeRestricted = false,
    this.videoInsets = EdgeInsets.zero,
  }) : previewData = null;

  const VideoOverlayActions.preview({
    required this.previewData,
    required this.isVisible,
    required this.isActive,
    super.key,
    this.subtitleLayer,
    this.hasBottomNavigation = true,
    this.contextTitle,
    this.isFullscreen = false,
    this.listSources,
    this.showListAttribution = false,
    this.isPreviewMode = true,
    this.showBottomGradient = true,
    this.showTopGradient = false,
    this.topOffset = 8.0,
    this.onInteracted,
    this.showSoundRowPlaceholder = false,
    this.effectiveBadgeLabels,
    this.isServerAgeRestricted = false,
  }) : video = null,
       videoInsets = EdgeInsets.zero;

  final Widget? subtitleLayer;
  final VideoEvent? video;
  final VideoOverlayPreviewData? previewData;
  final bool isVisible;
  final bool isActive;
  final bool hasBottomNavigation;
  final String? contextTitle;
  final bool isFullscreen;
  final double topOffset;

  /// Displays the overlay in preview mode during video creation.
  /// When true, users can preview how their video will appear to other users
  /// before publishing.
  final bool isPreviewMode;
  final List<String>? effectiveBadgeLabels;
  final bool isServerAgeRestricted;

  /// Set of curated list IDs this video is from (for list attribution display).
  final Set<String>? listSources;

  /// Whether to show the list attribution chip below the author info.
  final bool showListAttribution;

  /// Whether to render the bottom darkening gradient behind the caption
  /// block. Disabled in preview / editor flows that have their own chrome.
  final bool showBottomGradient;

  /// Whether to render a symmetric top darkening gradient behind the
  /// app bar region. Useful on fullscreen overlays so the white title
  /// and back/More buttons stay readable over light video frames.
  /// Defaults to `false` — opt in per surface so the home feed (which
  /// doesn't have a transparent AppBar over the video) is unaffected.
  final bool showTopGradient;

  final VoidCallback? onInteracted;

  /// Where the video's frame is within this overlay when the overlay reaches
  /// past it, as on the desktop stage: the space between each edge of the
  /// overlay and the frame, the same at both sides.
  ///
  /// With space at the sides the action column stands in it, beside the video
  /// instead of over it, and the caption takes the video's full width. Both
  /// end at the video's bottom edge, not the overlay's.
  final EdgeInsets videoInsets;

  /// Whether the action column stands beside the video, not over it.
  bool get _actionsBesideVideo => videoInsets.left > 0;

  /// Whether to show [AudioAttributionPlaceholder] when the video has no sound
  /// row of its own.
  ///
  /// For previews of a video whose sound is only settled when it is
  /// published, such as the editor's feed preview.
  final bool showSoundRowPlaceholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isVisible) return const SizedBox();
    final video = this.video;
    final previewData = this.previewData;
    final authorPubkey = previewData?.pubkey ?? video!.pubkey;
    final trimmedTitle = previewData != null
        ? UserProfile.sanitizeDisplayName(previewData.title).trim()
        : video?.captionTitle?.trim();
    final titleText = trimmedTitle == null || trimmedTitle.isEmpty
        ? null
        : trimmedTitle;
    // Blank lines are dropped here only; the metadata sheet keeps the full
    // description with its original line breaks.
    final descriptionText = StringUtils.removeBlankLines(
      previewData != null
          ? UserProfile.sanitizeDisplayName(previewData.description)
          : video!.displayContent,
    ).trim();

    // Check if there's meaningful text content to display
    final hasTextContent =
        descriptionText.isNotEmpty || (titleText?.isNotEmpty ?? false);

    // Shared by the title and the description, and on the description it is
    // attached twice: once to the semantics node that carries the label, once
    // to the detector that takes the real pointer.
    final openMetadata = video == null
        ? null
        : () {
            onInteracted?.call();
            runDetached(
              MetadataExpandedSheet.show(context, video),
              'present metadata sheet',
              logName: 'VideoOverlayActions',
              category: LogCategory.ui,
            );
          };

    // In fullscreen mode, ensure badges clear the status bar icons
    // (battery, wifi, clock). viewPaddingOf may return 0 if a parent
    // widget (Scaffold, SafeArea) has already consumed the safe area.
    // Use the window's actual padding as a fallback minimum.
    final viewPaddingTop = MediaQuery.viewPaddingOf(context).top;
    final safeAreaTop = isFullscreen
        ? (viewPaddingTop > 0
              ? viewPaddingTop
              : MediaQuery.paddingOf(context).top > 0
              ? MediaQuery.paddingOf(context).top
              : 54.0) // Fallback for Dynamic Island iPhones
        : viewPaddingTop;

    // In fullscreen mode, match the home feed overlay's baseline:
    // 20 px above the safe-area bottom, with the action column lowered by
    // [_actionColumnBottomTrim]. The video metadata preview keeps the legacy
    // 14 px offset and the `-6` action-column adjustment so its layout is
    // unaffected.
    //
    // On a large screen with the large-screen layouts, a fullscreen overlay
    // that reaches the bottom edge (no bottom bar below it, as beside the
    // side navigation) keeps clear of the home indicator instead: its inset
    // replaces the 20 px rather than adding to it, which left the caption
    // floating high.
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final bottomOffset = !isFullscreen
        ? 14.0 + bottomPadding
        : context.adaptiveLayout.isLargeScreen
        ? math.max(20.0, bottomPadding)
        : 20.0 + bottomPadding;

    // Everything the overlay renders below the author row, each entry
    // present only when it shows something.
    final belowAuthorRowBeforeCollaborators = <Widget>[
      // List attribution chip (shown when video is from subscribed curated list)
      if (video != null &&
          showListAttribution &&
          listSources != null &&
          listSources!.isNotEmpty) ...[
        Consumer(
          builder: (context, ref, _) {
            final curatedListState = ref.watch(
              curatedListsStateProvider,
            );
            final curatedListService = curatedListState.whenOrNull(
              data: (_) => ref.read(curatedListsStateProvider.notifier).service,
            );

            return ListAttributionChip(
              listIds: listSources!,
              listLookup: (listId) => curatedListService?.getListById(listId),
              onListTap: (listId, listName) {
                final list = curatedListService?.getListById(listId);
                runDetached(
                  CuratedListFeedRouteData(
                    listId: listId,
                    $extra: CuratedListRouteExtra(
                      listName: listName,
                      videoIds: list?.videoEventIds,
                      authorPubkey: list?.pubkey,
                    ),
                  ).push<void>(context),
                  'open curated list',
                  logName: 'VideoOverlayActions',
                  category: LogCategory.ui,
                );
              },
            );
          },
        ),
        const SizedBox(height: 2),
      ],
      // Video title and description (caption block).
      // Title and description render independently when present.
      if (hasTextContent) ...[
        // No spacer: the author row's bottom padding is the gap to
        // the caption, sized so the follow target ends where the
        // caption starts.
        // Title (when present)
        if (titleText != null)
          Semantics(
            identifier: SemanticIds.videoTitle,
            container: true,
            explicitChildNodes: true,
            button: true,
            label: context.l10n.videoOverlayOpenMetadataFromTitle,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: openMetadata,
              child: DivineHeartText(
                titleText,
                style: VineTheme.labelMediumFont(
                  color: VineTheme.whiteText,
                ).copyWith(shadows: VineTheme.buttonShadows),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        // 4 px gap between title and description when both
        // are present (matches the Figma caption spacing).
        if (titleText != null && descriptionText.isNotEmpty)
          const SizedBox(height: 4),
        // Description (only when actual content exists — the
        // title has its own row above, so no fallback here).
        if (descriptionText.isNotEmpty)
          Semantics(
            identifier: 'video_description',
            container: true,
            explicitChildNodes: true,
            button: true,
            label: context.l10n.videoOverlayOpenMetadataFromDescription,
            // The action belongs on the node that carries the label.
            // On the detector below it landed on an anonymous child:
            // `LinkifiedText` splits into several spans once the text
            // holds a hashtag, mention or URL, and then nothing merges
            // up to name the tappable node. Plain text merges and
            // passes, so this was data-dependent, not layout-dependent.
            onTap: openMetadata,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Excluded so it cannot re-create the anonymous node
              // the annotation above exists to name.
              excludeFromSemantics: true,
              onTap: openMetadata,
              child: LinkifiedText(
                text: descriptionText,
                style: VineTheme.bodySmallFont(
                  color: VineTheme.whiteText,
                ).copyWith(shadows: VineTheme.buttonShadows),
                linkStyle: VineTheme.bodySmallFont(
                  color: VineTheme.whiteText,
                ).copyWith(shadows: VineTheme.buttonShadows),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                compactUrls: true,
              ),
            ),
          ),
      ],
    ];
    final belowAuthorRowAfterCollaborators = <Widget>[
      if (video != null && video.isVideoReply) ...[
        const SizedBox(height: 4),
        VideoReplyParentLink(
          video: video,
          variant: VideoReplyParentLinkVariant.overlay,
          onInteracted: onInteracted,
        ),
      ],
      // Keep the gap in sync with the row's shared, credited, and classic
      // original-sound branches.
      if (video != null &&
          (video.hasAudioReference ||
              video.soundCredits.isNotEmpty ||
              video.isVerifiedArchive ||
              video.isOriginalVine)) ...[
        const SizedBox(height: 4),
        AudioAttributionRow(video: video),
      ] else if (showSoundRowPlaceholder) ...[
        const SizedBox(height: 4),
        const AudioAttributionPlaceholder(),
      ],
    ];

    // A grid tile's flying picture draws the scrims under its copy of the
    // controls, growing them out of the tile's own.
    final inFlight = VideoTileFlightCopy.isIn(context);
    final badgeLabels = video == null
        ? const <String>[]
        : <String>{
            ...video.contentWarningLabels,
            ...video.warnLabels,
            ...video.moderationLabels,
            if (hasNsfwHashtag(video.hashtags)) ContentLabel.nudity.value,
            ...?effectiveBadgeLabels,
          }.toList();
    final isNsfw = isServerAgeRestricted || hasNsfwLabels(badgeLabels);
    final showContentWarningBadge =
        video != null &&
        (isNsfw ||
            (video.hasContentWarning &&
                !shouldShowContentWarningOverlay(
                  contentWarningLabels: video.contentWarningLabels,
                  warnLabels: video.warnLabels,
                )));
    return Stack(
      children: [
        // Top gradient overlay — sits behind the (transparent) app
        // bar so the white title / back button / More popover stay
        // readable over light video frames. Lives inside the body's
        // Stack so it overlays the video, NOT the app bar (Scaffold
        // paints the app bar above the body) and is wrapped in
        // [IgnorePointer] so tapping the gradient region falls
        // through to the video (or, in the top strip, to the
        // already-z-above app bar's controls).
        if (showTopGradient && !inFlight)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: IgnorePointer(
              child: FractionallySizedBox(
                widthFactor: 1.0,
                child: SizedBox(
                  height:
                      MediaQuery.sizeOf(context).height *
                      VideoOverlayScrims.topHeightFactor,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          VideoOverlayScrims.color.withValues(
                            alpha: VideoOverlayScrims.topOpacity,
                          ),
                          VideoOverlayScrims.color.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Bottom gradient overlay (sits below UI elements, only overlays video)
        if (showBottomGradient && !inFlight)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: FractionallySizedBox(
                widthFactor: 1.0,
                child: SizedBox(
                  height:
                      MediaQuery.sizeOf(context).height *
                      VideoOverlayScrims.bottomHeightFactor,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          VideoOverlayScrims.color.withValues(alpha: 0.0),
                          VideoOverlayScrims.color.withValues(
                            alpha: VideoOverlayScrims.bottomOpacity,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Content warning / persistent NSFW badge below back button area.
        // NSFW videos remain visibly tagged as NSFW even after revealing a
        // warning overlay or when the viewer's filter is set to Show.
        if (showContentWarningBadge)
          PositionedDirectional(
            top: videoInsets.top + safeAreaTop + topOffset + 56,
            start: 16 + videoInsets.left,
            child: Semantics(
              container: true,
              button: true,
              child: GestureDetector(
                onTap: () => _showContentWarningDetails(
                  context,
                  ref,
                  badgeLabels,
                  isActive,
                ),
                child: _ContentWarningBadge(
                  labels: badgeLabels,
                  isNsfw: isNsfw,
                ),
              ),
            ),
          ),
        // Author info and video description overlay at the bottom start.
        // Directional so it mirrors with the action column below.
        PositionedDirectional(
          bottom: videoInsets.bottom + bottomOffset - _authorRowBottomGap,
          start: 16 + videoInsets.left,
          // Leave space for the action buttons where they stand over the
          // video; beside it, the caption keeps the same inset on both sides.
          end: _actionsBesideVideo ? 16 + videoInsets.right : 68,
          child: AnimatedOpacity(
            opacity: isActive ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ?subtitleLayer,

                // Repost banner (if video is a repost)
                if (video != null &&
                    video.isRepost &&
                    video.reposterPubkey != null) ...[
                  VideoRepostHeader(
                    reposterPubkey: video.reposterPubkey!,
                  ),
                  const SizedBox(height: 8),
                ],
                // The series this video is an episode of, if any.
                if (video != null &&
                    !isPreviewMode &&
                    video.seriesCoordinate != null)
                  SeriesChip(video: video),
                // Author avatar and info row
                Consumer(
                  builder: (context, ref, _) {
                    final profile = ref
                        .watch(userProfileReactiveProvider(authorPubkey))
                        .value;
                    // Use embedded author data from REST API as fallback
                    // This avoids WebSocket profile fetches for videos
                    // that already have author_name/author_avatar embedded
                    final avatarUrl = profile?.picture ?? video?.authorAvatar;
                    final displayName =
                        profile?.bestDisplayName ??
                        video?.displayAuthorName ??
                        UserProfile.generatedNameFor(authorPubkey);
                    final isOgViner = ref.watch(
                      ogVinerCacheServiceProvider.select(
                        (service) => service.isOgViner(authorPubkey),
                      ),
                    );
                    final showCheckmark = shouldShowSpecialProfileCheckmark(
                      authorPubkey,
                    );
                    // The beta chit yields to both the checkmark and the OG
                    // Viner chit, so a name never carries two of them. Team
                    // members can also be eligible beta testers.
                    final isOgBetaTester =
                        !isOgViner &&
                        !showCheckmark &&
                        (ref
                                .watch(
                                  ogDivinerEligibilityProvider(
                                    authorPubkey,
                                  ),
                                )
                                .value ??
                            false);

                    final playingVideo = video == null
                        ? null
                        : (id: video.id, key: video.feedDedupKey);

                    void openAuthor() {
                      onInteracted?.call();
                      Log.info(
                        '👤 User tapped profile: videoId=${video?.id ?? "preview"}, authorPubkey=${pubkeyForLogs(authorPubkey)}',
                        name: 'VideoFeedItem',
                        category: LogCategory.ui,
                      );
                      // On the desktop stage the creator shows in the panel
                      // beside the video, which keeps playing.
                      final stage = context.read<DesktopStageCubit?>();
                      if (stage != null) {
                        stage.showTab(DesktopStageTab.creator);
                        return;
                      }
                      final npub = normalizeToNpub(authorPubkey);
                      if (npub == null) return;
                      final route = OtherProfileRouteData(npub: npub);
                      // Your own profile is a tab. An author who blocked or
                      // muted the viewer opens the card like any other: the
                      // card leaves out what they cannot do, and opening a
                      // different screen would tell them.
                      final opensCard =
                          video != null &&
                          !isPreviewMode &&
                          !route.namesSignedInAccount(context);
                      runDetached(
                        opensCard
                            ? showProfileCard(
                                context,
                                pubkey: authorPubkey,
                                displayNameHint: video.displayAuthorName,
                                avatarUrlHint: avatarUrl,
                                playingVideo: playingVideo,
                              )
                            : route.push<void>(context),
                        'open author profile',
                        logName: 'VideoOverlayActions',
                        category: LogCategory.ui,
                      );
                    }

                    return Stack(
                      children: [
                        Padding(
                          // The gap to the caption lives inside the Stack so
                          // the follow target, which overhangs the avatar into
                          // it, stays within the Stack's bounds: a hit outside
                          // a box is rejected before it reaches the child.
                          padding: const EdgeInsetsDirectional.only(
                            bottom: _authorRowBottomGap,
                          ),
                          child: Row(
                            // Top-aligned so the avatar cannot drift down the
                            // row at a large text scale. The follow target is
                            // positioned from the row's top, so a centred
                            // avatar would detach from it.
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Avatar (tappable for the author). Its box is
                              // its tap target; nothing pads it.
                              UserAvatar(
                                pubkey: authorPubkey,
                                playingVideo: playingVideo,
                                imageUrl: avatarUrl,
                                name: displayName,
                                // Pinned explicitly even though it equals the
                                // component default: the feed's row geometry
                                // is built on this number, so a default change
                                // must not resize it silently.
                                // ignore: avoid_redundant_argument_values
                                size: _authorAvatarSize,
                                semanticLabel:
                                    context.l10n.videoAuthorAvatarSemanticLabel,
                                onTap: openAuthor,
                              ),
                              const SizedBox(width: _authorNameGap),
                              // User name and loop count (tappable for the author)
                              Expanded(
                                child: Align(
                                  // Aligned OUTSIDE the detector so the target hugs
                                  // the author content. Inside it, the detector
                                  // filled the whole Expanded, and an opaque hit box
                                  // that wide swallowed the empty video to the right
                                  // of a short name — taking double-tap-to-like and
                                  // press-and-hold-to-peek with it.
                                  alignment: AlignmentDirectional.centerStart,
                                  child: GestureDetector(
                                    // Opaque, so the target is tappable across its
                                    // full height rather than only on the painted
                                    // glyphs: deferring to the child leaves the 44dp
                                    // node it advertises just 20dp of real target.
                                    behavior: HitTestBehavior.opaque,
                                    // The gesture owns no semantics of its own: the
                                    // labelled node inside carries the profile
                                    // action, so the tap target is never rendered
                                    // as an unlabelled node.
                                    excludeFromSemantics: true,
                                    onTap: openAuthor,
                                    child: Semantics(
                                      identifier: 'video_author_name',
                                      container: true,
                                      explicitChildNodes: true,
                                      button: true,
                                      label: context.l10n
                                          .videoAuthorSemanticLabel(
                                            displayName,
                                          ),
                                      onTap: openAuthor,
                                      // Constrained to the avatar's height and
                                      // centred, so the name and meta line sit
                                      // vertically aligned with the avatar; that
                                      // height is also the column's tap target,
                                      // Apple's 44pt minimum. minHeight, not a
                                      // fixed height, so it still grows with the
                                      // system font scale
                                      // (.claude/rules/accessibility.md); minWidth
                                      // covers a display name too short to reach a
                                      // minimum on its own.
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minWidth: kMinInteractiveDimension,
                                          minHeight: _authorAvatarSize,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Row(
                                              // Hugs the name and its badges, so
                                              // the detector above can hug in
                                              // turn.
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                  child: DivineHeartText(
                                                    displayName,
                                                    style:
                                                        VineTheme.titleLargeFont(
                                                          color: VineTheme
                                                              .whiteText,
                                                        ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (showCheckmark)
                                                  const SpecialProfileCheckmark(
                                                    iconSize: 14,
                                                    padding: 3,
                                                  ),
                                                if (isOgViner)
                                                  const OgVinerBadge(
                                                    size: 20,
                                                  ),
                                                if (isOgBetaTester)
                                                  OgBetaBadge(
                                                    size: 20,
                                                    onTap: () =>
                                                        showProfileBadgeExplanationSheet(
                                                          context,
                                                          ProfileBadgeExplanationType
                                                              .ogBetaTester,
                                                        ),
                                                  ),
                                              ],
                                            ),
                                            _VideoCardMetaLine(
                                              authorPubkey: authorPubkey,
                                              video: video,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Follow target, overlaid on the row rather than
                        // nested inside it: a positioned child does not size
                        // its parent, so the target costs no layout, and it
                        // is hit-tested before the avatar it overhangs, so
                        // their shared corner follows rather than opening the
                        // profile.
                        if (video != null)
                          PositionedDirectional(
                            start: _followTargetOffset,
                            top: _followTargetOffset,
                            child: _FollowHint(
                              cold: video.homePlacement?.cold == true,
                              child: VideoFollowButton(
                                pubkey: authorPubkey,
                                videoId: video.id,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                // Rebuilt alone when collaborator status arrives, so
                // the author row and its follow state stay mounted.
                CollaboratorVisibilityBuilder(
                  video: video,
                  builder: (context, collaborators) {
                    final belowAuthorRow = [
                      if (video?.homePlacement?.runway == true)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: VineTheme.whiteText.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            child: Text(
                              context.l10n.homeNewCreator,
                              style: VineTheme.labelMediumFont(
                                color: VineTheme.whiteText,
                              ),
                            ),
                          ),
                        ),
                      ...belowAuthorRowBeforeCollaborators,
                      // These are video relationships, not caption
                      // content. Keep them visible when stripping
                      // wire-format attribution leaves an otherwise
                      // captionless video.
                      if (collaborators.visiblePubkeys.isNotEmpty)
                        CollaboratorAvatarRowBody(
                          visibility: collaborators,
                          padding: const EdgeInsets.only(top: 4),
                        ),
                      ...belowAuthorRowAfterCollaborators,
                    ];
                    // The author row's bottom gap keeps the follow
                    // target's overhang hit-testable. With nothing
                    // below the row it would read as empty space, so
                    // the block sits that gap lower and adds it back
                    // only when the row has company.
                    if (belowAuthorRow.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(
                        bottom: _authorRowBottomGap,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: belowAuthorRow,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        // Action buttons at the bottom end.
        // In fullscreen mode the end inset tightens to 12 px to match
        // the trailing inset on the fullscreen app bar's More popover.
        // Other consumers (video metadata preview, video editor preview)
        // keep the legacy 16 px so their layouts are unaffected.
        PositionedDirectional(
          top: viewPaddingTop + (showTopGradient ? kToolbarHeight : 0),
          bottom: bottomOffset - (isFullscreen ? _actionColumnBottomTrim : 6),
          // Beside the video, the column takes the outer edge of the space
          // there.
          end: _actionsBesideVideo
              ? 0
              : isFullscreen
              ? 12
              : 16,
          width: _actionsBesideVideo ? videoInsets.right : null,
          child: AnimatedOpacity(
            opacity: isActive ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: _ActionColumnPosition(
              besideVideo: _actionsBesideVideo,
              spaceBelowVideo: videoInsets.bottom,
              // Keep every action reachable when the rail is taller than
              // the available space, with the bottom actions visible first.
              child: SingleChildScrollView(
                primary: false,
                reverse: true,
                child: video == null
                    ? _PreviewOverlayActionColumn(onInteracted: onInteracted)
                    : VideoOverlayActionColumn(
                        video: video,
                        isFullscreen: isFullscreen,
                        isPreviewMode: isPreviewMode,
                        onInteracted: onInteracted,
                        isOnDesktopStage: _actionsBesideVideo,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showContentWarningDetails(
    BuildContext context,
    WidgetRef ref,
    List<String> labels,
    bool isActive,
  ) async {
    await context.showVideoPausingDialog<void>(
      builder: (context) => _ContentWarningDetailsSheet(labels: labels),
    );
  }
}

/// Stands the action column at the bottom of the space it is given or,
/// [besideVideo], level with the video's bottom edge.
class _ActionColumnPosition extends StatelessWidget {
  const _ActionColumnPosition({
    required this.besideVideo,
    required this.spaceBelowVideo,
    required this.child,
  });

  final bool besideVideo;

  /// See [_BesideVideoLayout.spaceBelowVideo].
  final double spaceBelowVideo;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!besideVideo) {
      return Align(alignment: Alignment.bottomCenter, child: child);
    }
    return CustomSingleChildLayout(
      delegate: _BesideVideoLayout(
        spaceBelowVideo: spaceBelowVideo,
        textDirection: Directionality.of(context),
      ),
      child: child,
    );
  }
}

/// Puts its child at the end edge, [spaceBelowVideo] above the bottom, or as
/// much lower as it needs to fit: beside a video shorter than the column, the
/// column runs past the video before it has to scroll.
class _BesideVideoLayout extends SingleChildLayoutDelegate {
  const _BesideVideoLayout({
    required this.spaceBelowVideo,
    required this.textDirection,
  });

  /// The space under the video's bottom edge.
  final double spaceBelowVideo;
  final TextDirection textDirection;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    switch (textDirection) {
      TextDirection.ltr => size.width - childSize.width,
      TextDirection.rtl => 0,
    },
    math.max(0, size.height - childSize.height - spaceBelowVideo),
  );

  @override
  bool shouldRelayout(_BesideVideoLayout oldDelegate) =>
      spaceBelowVideo != oldDelegate.spaceBelowVideo ||
      textDirection != oldDelegate.textDirection;
}

/// One field of the video meta line, split around its emphasized count.
class _MetaLineField {
  const _MetaLineField.plain(this.before) : count = null, after = '';

  /// Locates [count] by rendering [format] with a marker in its place, so the
  /// emphasis cannot land on the same digits elsewhere, e.g. in a name.
  factory _MetaLineField.counted(
    String count,
    String Function(String count) format,
  ) {
    final marked = format(_countMarker);
    final offset = marked.indexOf(_countMarker);
    if (offset < 0) return _MetaLineField.plain(format(count));
    return _MetaLineField._(
      before: marked.substring(0, offset),
      count: count,
      after: marked.substring(offset + _countMarker.length),
    );
  }

  const _MetaLineField._({
    required this.before,
    required this.count,
    required this.after,
  });

  static const _countMarker = '\uE000';

  final String before;
  final String? count;
  final String after;
}

/// Viewer-selected video loops, creator total, and publish date under the name.
class _VideoCardMetaLine extends ConsumerWidget {
  const _VideoCardMetaLine({required this.authorPubkey, required this.video});

  final String authorPubkey;
  final VideoEvent? video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsVisibility = ref.watch(statsVisibilityPreferencesProvider);

    return ListenableBuilder(
      listenable: statsVisibility,
      builder: (context, _) {
        if (!statsVisibility.showTotalLoops &&
            !statsVisibility.showVideoLoops &&
            !statsVisibility.showPublishedDate) {
          return const SizedBox.shrink();
        }
        return _VideoMetaLineContent(
          authorPubkey: authorPubkey,
          video: video,
          showTotalLoops: statsVisibility.showTotalLoops,
          showVideoLoops: statsVisibility.showVideoLoops,
          showPublishedDate: statsVisibility.showPublishedDate,
        );
      },
    );
  }
}

class _VideoMetaLineContent extends ConsumerWidget {
  const _VideoMetaLineContent({
    required this.authorPubkey,
    required this.video,
    required this.showTotalLoops,
    required this.showVideoLoops,
    required this.showPublishedDate,
  });

  final String authorPubkey;
  final VideoEvent? video;
  final bool showTotalLoops;
  final bool showVideoLoops;
  final bool showPublishedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authorStats = showTotalLoops
        ? ref.watch(videoCardAuthorStatsProvider(authorPubkey)).value
        : null;
    final totalLoops = authorStats?.hasKnownTotalViews == true
        ? authorStats!.totalViews
        : null;
    final video = this.video;
    final liveLoops = context.select<VideoLoopsCubit?, int?>(
      (cubit) => cubit?.state.count,
    );
    final videoLoopCount =
        liveLoops ??
        (video != null && video.hasLoopMetadata ? video.totalLoops : null);
    final showVideoCount = showVideoLoops && videoLoopCount != null;
    final publishedAtSeconds = video == null
        ? null
        : int.tryParse(video.publishedAt ?? '') ?? video.createdAt;
    final publishedAt =
        !showPublishedDate ||
            video == null ||
            video.hasUnknownOriginalDate ||
            publishedAtSeconds == null ||
            publishedAtSeconds <= 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            publishedAtSeconds * 1000,
            isUtc: true,
          );
    final compactTotal = totalLoops == null
        ? null
        : StringUtils.formatCompactNumber(totalLoops);
    final compactVideo = showVideoCount
        ? StringUtils.formatCompactNumber(videoLoopCount)
        : null;
    final l10n = context.l10n;
    final parts = <_MetaLineField>[
      if (showVideoCount)
        _MetaLineField.counted(
          compactVideo!,
          (count) => l10n.videoFeedLoopCountLine(count, videoLoopCount),
        ),
      if (totalLoops != null && totalLoops > 0 && showVideoCount)
        _MetaLineField.counted(
          compactTotal!,
          l10n.videoOverlayTotalLoopsScope,
        ),
      if (totalLoops != null && totalLoops > 0 && !showVideoCount)
        _MetaLineField.counted(
          compactTotal!,
          (count) => l10n.videoOverlayTotalLoops(count, totalLoops),
        ),
      if (publishedAt != null)
        _MetaLineField.plain(
          (publishedAt.year == clock.now().toUtc().year
                  ? DateFormat.MMMd(Localizations.localeOf(context).toString())
                  : DateFormat.yMd(Localizations.localeOf(context).toString()))
              .format(publishedAt),
        ),
    ];
    if (parts.isEmpty) return const SizedBox.shrink();

    final fieldStyle = VineTheme.labelSmallFont(
      color: VineTheme.whiteText.withValues(alpha: 0.82),
    ).copyWith(fontWeight: FontWeight.w400, letterSpacing: -0.1);
    final countStyle = fieldStyle.copyWith(
      color: VineTheme.whiteText,
      fontWeight: FontWeight.w600,
    );
    final separator = TextSpan(
      text: '\u2009·\u2009',
      style: fieldStyle.copyWith(
        color: VineTheme.whiteText.withValues(alpha: 0.5),
      ),
    );
    TextSpan fieldSpan(_MetaLineField part) {
      final count = part.count;
      if (count == null) return TextSpan(text: part.before);
      return TextSpan(
        children: [
          TextSpan(text: part.before),
          TextSpan(text: count, style: countStyle),
          TextSpan(text: part.after),
        ],
      );
    }

    final fieldSpans = parts.map(fieldSpan).toList();
    final spans = <InlineSpan>[
      for (var index = 0; index < fieldSpans.length; index++) ...[
        if (index > 0) separator,
        fieldSpans[index],
      ],
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final text = TextSpan(style: fieldStyle, children: spans);
        final painter = TextPainter(
          text: text,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final fitsOnOneLine = painter.width <= constraints.maxWidth;
        painter.dispose();
        if (fitsOnOneLine) {
          return Text.rich(
            text,
            key: const Key('video_meta_line'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }

        return Row(
          key: const Key('video_meta_line'),
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < fieldSpans.length; index++) ...[
              if (index > 0) Text.rich(separator, style: fieldStyle),
              if (parts[index].count == null)
                Text.rich(fieldSpans[index], style: fieldStyle)
              else
                Flexible(
                  flex: showVideoCount && index == 0 ? 2 : 1,
                  child: Text.rich(
                    fieldSpans[index],
                    style: fieldStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

/// The space between the About icon and the bottom of its 48 px tap
/// target, taken off the fullscreen action column's distance to the bottom
/// edge.
const double _actionColumnBottomTrim = (48 - 24) / 2;

class _PreviewOverlayActionColumn extends StatelessWidget {
  const _PreviewOverlayActionColumn({this.onInteracted});

  final VoidCallback? onInteracted;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: actionColumnGap,
      children: [
        LikeActionButton.preview(onInteracted: onInteracted),
        CommentActionButton.preview(onInteracted: onInteracted),
        RepostActionButton.preview(onInteracted: onInteracted),
        VideoActionButton(
          icon: .shareFatDuo,
          semanticIdentifier: SemanticIds.shareButton,
          semanticLabel: context.l10n.shareVideoLabel,
          onPressed: onInteracted,
        ),
        SaveActionButton.preview(onInteracted: onInteracted),
        VideoActionButton(
          icon: DivineIconName.flag,
          semanticIdentifier: 'report_button',
          semanticLabel: context.l10n.videoActionReport,
          onPressed: onInteracted,
        ),
        VideoActionButton(
          icon: DivineIconName.textAlignLeft,
          semanticIdentifier: 'more_button',
          semanticLabel: context.l10n.videoActionMoreOptions,
          onPressed: onInteracted,
        ),
      ],
    );
  }
}

class VideoOverlayActionColumn extends ConsumerWidget {
  const VideoOverlayActionColumn({
    required this.video,
    super.key,
    this.isPreviewMode = false,
    this.isFullscreen = false,
    this.onInteracted,
    this.isOnDesktopStage = false,
  });

  final VideoEvent video;
  final bool isPreviewMode;
  final bool isFullscreen;
  final VoidCallback? onInteracted;

  /// Whether the column stands beside the video on the desktop stage. Save is
  /// then left to the video's right-click menu and its key, and a tooltip
  /// names each action and the key that does the same.
  final bool isOnDesktopStage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Owners get an [EditActionButton] at the top of the column (above
    // Like) and the [ReportActionButton] is suppressed — you can't report
    // your own video, so the slot is reused for Edit instead. The gate
    // resolves to false for non-owners and during preview, leaving the
    // column unchanged.
    final currentUserPubkey = ref
        .watch(authServiceProvider)
        .currentPublicKeyHex;
    final isOwnVideo =
        currentUserPubkey != null && currentUserPubkey == video.pubkey;
    final showEditButton = !isPreviewMode && isOwnVideo;
    final l10n = context.l10n;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: overlayActionColumnTextScaleLimit,
      child: Column(
        spacing: actionColumnGap,
        children: [
          if (showEditButton)
            EditActionButton(video: video, onInteracted: onInteracted),
          _StageTooltip(
            isShown: isOnDesktopStage,
            label: l10n.videoActionLikeLabel,
            shortcut: DesktopStageShortcuts.like,
            child: LikeActionButton(
              video: video,
              isPreviewMode: isPreviewMode,
              isOwnVideo: isOwnVideo,
              onInteracted: onInteracted,
            ),
          ),
          _StageTooltip(
            isShown: isOnDesktopStage,
            label: l10n.desktopMenuComment,
            shortcut: DesktopStageShortcuts.comment,
            child: CommentActionButton(
              video: video,
              isPreviewMode: isPreviewMode,
              onInteracted: onInteracted,
            ),
          ),
          _StageTooltip(
            isShown: isOnDesktopStage,
            label: l10n.videoActionRepostLabel,
            shortcut: DesktopStageShortcuts.revine,
            child: RepostActionButton(
              video: video,
              isPreviewMode: isPreviewMode,
              isOwnVideo: isOwnVideo,
              onInteracted: onInteracted,
            ),
          ),
          if (kZapWalletCompiled &&
              !isPreviewMode &&
              !isOwnVideo &&
              !video.countsAsArchiveVine &&
              ref.watch(canTargetUserProvider(video.pubkey)) &&
              ref.watch(canSendZapsProvider))
            ZapVideoAction(video: video, onInteracted: onInteracted),
          _StageTooltip(
            isShown: isOnDesktopStage,
            label: l10n.videoActionShareLabel,
            shortcut: DesktopStageShortcuts.share,
            child: ShareActionButton(video: video, onInteracted: onInteracted),
          ),
          if (isPreviewMode)
            SaveActionButton.preview(onInteracted: onInteracted)
          else if (!isOnDesktopStage)
            SaveActionButton(video: video, onInteracted: onInteracted),
          if (!isOwnVideo) ...[
            ReportActionButton(video: video, onInteracted: onInteracted),
            // Gate the slot itself so a build that cannot offer the action
            // inserts no child into the spaced Column — a hidden
            // SizedBox.shrink would still add a permanent gap between Report
            // and More. The gate covers the kill-switch *and* repository /
            // pubkey readiness; the button keeps the same checks defensively.
            if (ref.watch(helpClassifyActionAvailableProvider))
              HelpClassifyActionButton(
                video: video,
                onInteracted: onInteracted,
              ),
          ],
          MoreActionButton(video: video, onInteracted: onInteracted),
        ],
      ),
    );
  }
}

/// The [DesktopTooltip] of an action beside the video on the desktop stage,
/// or [child] alone anywhere else.
class _StageTooltip extends StatelessWidget {
  const _StageTooltip({
    required this.isShown,
    required this.label,
    required this.shortcut,
    required this.child,
  });

  final bool isShown;
  final String label;
  final SingleActivator shortcut;
  final Widget child;

  @override
  Widget build(BuildContext context) => isShown
      ? DesktopTooltip(label: label, shortcut: shortcut, child: child)
      : child;
}

/// Repost header banner showing who reposted the video.
class VideoRepostHeader extends ConsumerWidget {
  const VideoRepostHeader({required this.reposterPubkey, super.key});

  final String reposterPubkey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reposterProfile = ref
        .watch(userProfileReactiveProvider(reposterPubkey))
        .value;

    final displayName =
        reposterProfile?.bestDisplayName ??
        UserProfile.defaultDisplayNameFor(reposterPubkey);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: VineTheme.backgroundColor.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ShadowedDivineIcon(
            shadows: [],
            icon: DivineIconName.repeat,
            color: VineTheme.vineGreen,
            size: 16,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '$displayName reposted',
              style: const TextStyle(
                color: VineTheme.whiteText,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small badge shown on videos that have NIP-32 content-warning or NSFW labels.
class _ContentWarningBadge extends StatelessWidget {
  const _ContentWarningBadge({
    required this.labels,
    this.isNsfw = false,
  });

  final List<String> labels;
  final bool isNsfw;

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(
      color: VineTheme.contentWarningAmber,
      fontSize: 11,
      fontWeight: FontWeight.w600,
    );
    final detailText = labels.length == 1
        ? _humanize(context, labels.first)
        : context.l10n.contentWarningLabel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: VineTheme.backgroundColor.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: VineTheme.contentWarningAmber.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ShadowedDivineIcon(
            shadows: [],
            icon: DivineIconName.warning,
            color: VineTheme.contentWarningAmber,
            size: 14,
          ),
          const SizedBox(width: 4),
          if (isNsfw) ...[
            Text(
              context.l10n.contentWarningNsfwBadge,
              style: labelStyle.copyWith(fontWeight: FontWeight.w700),
            ),
            if (labels.length == 1) ...[
              const Text(' · ', style: labelStyle),
              Text(detailText, style: labelStyle),
            ],
          ] else
            Text(detailText, style: labelStyle),
        ],
      ),
    );
  }

  /// Convert a NIP-32 label value to a localized human-readable string.
  static String _humanize(BuildContext context, String label) =>
      humanizeContentLabel(context, label);

  /// Return a localized description for a NIP-32 content-warning label.
  static String _describe(BuildContext context, String label) {
    final l10n = context.l10n;
    switch (label) {
      case 'nudity':
        return l10n.contentWarningDescNudity;
      case 'sexual':
        return l10n.contentWarningDescSexual;
      case 'porn':
        return l10n.contentWarningDescPorn;
      case 'graphic-media':
        return l10n.contentWarningDescGraphicMedia;
      case 'violence':
        return l10n.contentWarningDescViolence;
      case 'self-harm':
        return l10n.contentWarningDescSelfHarm;
      case 'drugs':
        return l10n.contentWarningDescDrugs;
      case 'alcohol':
        return l10n.contentWarningDescAlcohol;
      case 'tobacco':
        return l10n.contentWarningDescTobacco;
      case 'gambling':
        return l10n.contentWarningDescGambling;
      case 'profanity':
        return l10n.contentWarningDescProfanity;
      case 'flashing-lights':
        return l10n.contentWarningDescFlashingLights;
      case 'ai-generated':
        return l10n.contentWarningDescAiGenerated;
      case 'spoiler':
        return l10n.contentWarningDescSpoiler;
      case 'content-warning':
        return l10n.contentWarningDescContentWarning;
      default:
        return l10n.contentWarningDescDefault;
    }
  }
}

/// Bottom sheet showing content warning label details with descriptions.
class _ContentWarningDetailsSheet extends StatelessWidget {
  const _ContentWarningDetailsSheet({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.vineColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const DivineIcon(
                  icon: DivineIconName.warning,
                  color: VineTheme.contentWarningAmber,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  context.l10n.contentWarningDetailsTitle,
                  style: VineTheme.titleMediumFont(
                    color: context.vineColors.primaryText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.contentWarningDetailsSubtitle,
              style: TextStyle(
                color: context.vineColors.secondaryText,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            // Label list
            ...labels.map(
              (label) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(top: 6, right: 10),
                      decoration: const BoxDecoration(
                        color: VineTheme.contentWarningAmber,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _ContentWarningBadge._humanize(context, label),
                            style: TextStyle(
                              color: context.vineColors.primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _ContentWarningBadge._describe(context, label),
                            style: TextStyle(
                              color: context.vineColors.secondaryText,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Divider(color: context.vineColors.outline),
            const SizedBox(height: 8),
            // Manage content filters button (or web-only note for NSFW on Apple
            // storefronts).
            if (usesWebOnlyNsfwControls &&
                (labels.isEmpty || labels.every(isNsfwContentLabel)))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  context.l10n.contentFiltersWebManagedNsfwMessage,
                  style: VineTheme.bodySmallFont(
                    color: context.vineColors.secondaryText,
                  ).copyWith(fontSize: 13),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    runDetached(
                      context.push(RoutePaths.contentFilters),
                      'open content filters',
                      logName: 'VideoFeedItem',
                      category: LogCategory.ui,
                    );
                  },
                  icon: DivineIcon(
                    icon: DivineIconName.slidersHorizontal,
                    size: 18,
                    color: context.vineColors.accentPositive,
                  ),
                  label: Text(
                    context.l10n.contentWarningManageFilters,
                    style: TextStyle(
                      color: context.vineColors.accentPositive,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Emphasize the existing one-tap control once. Its own visibility and
// permission checks still decide whether there is anything to display.
class _FollowHint extends StatelessWidget {
  const _FollowHint({required this.cold, required this.child});
  final bool cold;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!cold || MediaQuery.disableAnimationsOf(context)) return child;
    final replayed = context.select<VideoLoopsCubit?, bool>(
      (cubit) => (cubit?.state.localLoops ?? 0) >= 2,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: replayed ? 1 : 0),
      duration: const Duration(milliseconds: 750),
      builder: (_, value, button) => Transform.scale(
        scale: 1 + value * (1 - value),
        child: button,
      ),
      child: child,
    );
  }
}
