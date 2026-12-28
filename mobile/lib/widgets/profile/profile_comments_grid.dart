// ABOUTME: Grid widget displaying a user's comments on their profile.
// ABOUTME: Shows video replies as a 3-column thumbnail grid at top,
// ABOUTME: followed by text comments as a list below.

import 'package:comments_repository/comments_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/profile_comments/profile_comments_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/localized_time_formatter.dart';
import 'package:openvine/mixins/scroll_pagination_mixin.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/comments/comment_synthetic_video_event.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_sticker_image.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/profile/profile_masonry_grid.dart';
import 'package:openvine/widgets/profile/profile_tab_bottom_inset_sliver.dart';
import 'package:openvine/widgets/profile/profile_tab_empty_state.dart';
import 'package:openvine/widgets/profile/profile_tab_error_state.dart';
import 'package:openvine/widgets/profile/profile_tab_loading_more_sliver.dart';
import 'package:openvine/widgets/profile/profile_tab_loading_state.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail.dart';
import 'package:openvine/widgets/video_grid_preview.dart';

/// Grid widget displaying a user's comments (video replies + text).
///
/// Requires [ProfileCommentsBloc] to be provided in the widget tree.
class ProfileCommentsGrid extends StatefulWidget {
  const ProfileCommentsGrid({required this.isOwnProfile, super.key});

  /// Whether this is the current user's own profile.
  final bool isOwnProfile;

  @override
  State<ProfileCommentsGrid> createState() => _ProfileCommentsGridState();
}

class _ProfileCommentsGridState extends State<ProfileCommentsGrid>
    with ScrollPaginationMixin {
  /// Resolved from [PrimaryScrollController] provided by [NestedScrollView].
  ScrollController? _primaryScrollController;

  /// Shared by every state this tab shows; see
  /// [ProfileTabLoadingState.scrollViewKey].
  final GlobalKey _scrollViewKey = GlobalKey();

  @override
  ScrollController get paginationScrollController => _primaryScrollController!;

  @override
  bool canLoadMore() {
    final bloc = context.read<ProfileCommentsBloc>();
    return bloc.state.hasMoreContent && !bloc.state.isLoadingMore;
  }

  @override
  void onLoadMore() {
    context.read<ProfileCommentsBloc>().add(
      const ProfileCommentsLoadMoreRequested(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final primary = PrimaryScrollController.of(context);
    if (_primaryScrollController != primary) {
      if (_primaryScrollController != null) disposePagination();
      _primaryScrollController = primary;
      initPagination();
      // The page that left this list at its end may have arrived while
      // another tab was open.
      continuePagination();
    }
  }

  @override
  void dispose() {
    disposePagination();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCommentsBloc, ProfileCommentsState>(
      // A page that failed leaves the cursors in place and is not asked for
      // again until the viewer scrolls, refreshes or reopens the tab. One that
      // a relay left unanswered is, once. A filtered page can advance just the
      // index cursor, and a later deletion can leave the viewport short
      // without advancing either cursor.
      listenWhen: (previous, current) =>
          current.status == ProfileCommentsStatus.success &&
          !current.isLoadingMore &&
          (previous.status == ProfileCommentsStatus.loading ||
              current.paginationCursor != previous.paginationCursor ||
              current.activityCursor != previous.activityCursor ||
              (current.unansweredPages == 1 && previous.unansweredPages != 1) ||
              // A failed load-more that drops deleted comments is still a
              // failure, and is not asked for again on its own.
              (!previous.isLoadingMore &&
                  current.totalCount < previous.totalCount)),
      listener: (_, state) {
        // An empty list has nothing to lay out first, and waiting for a frame
        // would flash "no comments" between two pages.
        if (state.totalCount == 0) {
          onLoadMore();
        } else {
          continuePagination();
        }
      },
      builder: (context, state) {
        if (state.status == ProfileCommentsStatus.initial ||
            state.status == ProfileCommentsStatus.loading) {
          return ProfileTabLoadingState(scrollViewKey: _scrollViewKey);
        }

        if (state.status == ProfileCommentsStatus.failure) {
          return ProfileTabErrorState(
            scrollViewKey: _scrollViewKey,
            message: context.l10n.profileErrorLoadingComments,
          );
        }

        if (state.videoReplies.isEmpty && state.textComments.isEmpty) {
          if (state.isLoadingMore) {
            return ProfileTabLoadingState(scrollViewKey: _scrollViewKey);
          }
          return ProfileTabEmptyState(
            scrollViewKey: _scrollViewKey,
            title: widget.isOwnProfile
                ? context.l10n.profileNoCommentsOwnTitle
                : context.l10n.profileNoCommentsOtherTitle,
            subtitle: widget.isOwnProfile
                ? context.l10n.profileCommentsOwnEmpty
                : context.l10n.profileCommentsOtherEmpty,
          );
        }

        return CustomScrollView(
          key: _scrollViewKey,
          physics: const ClampingScrollPhysics(),
          slivers: [
            if (state.videoReplies.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: context.l10n.profileVideoRepliesSection,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(2),
                sliver: ProfileMasonryGrid(
                  childCount: state.videoReplies.length,
                  aspectRatioOf: (index) => profileTileAspectRatio(
                    state.videoReplies[index].videoDimensions,
                  ),
                  itemBuilder: (context, index) => _VideoReplyTile(
                    comment: state.videoReplies[index],
                    index: index,
                  ),
                ),
              ),
            ],
            if (state.textComments.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: context.l10n.profileCommentsSection,
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  if (index >= state.textComments.length) {
                    return const SizedBox.shrink();
                  }
                  return _ProfileCommentCard(
                    comment: state.textComments[index],
                  );
                }, childCount: state.textComments.length),
              ),
            ],
            if (state.isLoadingMore)
              const ProfileTabLoadingMoreSliver()
            else
              const ProfileTabBottomInsetSliver(),
          ],
        );
      },
    );
  }
}

/// Section header label for video replies and text comments.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Text(
        title,
        style: TextStyle(
          color: context.vineColors.secondaryText,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Thumbnail tile for a video reply in the grid.
class _VideoReplyTile extends StatelessWidget {
  const _VideoReplyTile({required this.comment, required this.index});

  final Comment comment;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // The tile renders only a thumbnail and a play glyph, so without this
      // it is a focusable, tappable node with an empty name (#6951).
      label: context.l10n.profileVideoThumbnailLabel(index + 1),
      button: true,
      child: GestureDetector(
        onTap: () => VideoDetailRouteData(
          id: comment.rootEventId,
        ).push<void>(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: ColoredBox(
            color: context.vineColors.card,
            child: VideoGridPreview(
              video: comment.toSyntheticVideoEvent(),
              captureThumbnail: false,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProfileTabThumbnail(
                    thumbnailUrl: comment.thumbnailUrl,
                    blurhash: comment.videoBlurhash,
                  ),
                  // Play icon overlay
                  Center(
                    child: DivineIcon(
                      icon: DivineIconName.playCircle,
                      color: context.vineColors.primaryText,
                      size: 32,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The size a sticker comment is drawn at in the list.
const double _profileCommentStickerSize = 64;

/// Card widget for a non-video comment in the list.
class _ProfileCommentCard extends StatelessWidget {
  const _ProfileCommentCard({required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) {
    final baseStyle = VineTheme.bodyMediumFont(
      color: context.vineColors.primaryText,
    );
    final sticker = DmSticker.ofContent(comment.content, comment.emojiTags);

    // No `label:` on purpose. Unlike the thumbnail tiles, this card renders
    // the comment text, and Semantics(label:) is prepended to the child's
    // label rather than replacing it — adding one here would make a screen
    // reader read the comment twice. `button: true` supplies the missing
    // role; the text supplies the name.
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => VideoDetailRouteData(
          id: comment.rootEventId,
        ).push<void>(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (sticker != null)
                      Semantics(
                        image: true,
                        label: context.l10n.dmSticker,
                        child: ExcludeSemantics(
                          child: DmStickerImage(
                            sticker: sticker,
                            size: _profileCommentStickerSize,
                          ),
                        ),
                      )
                    else
                      LinkifiedText(
                        text: comment.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: baseStyle,
                        linkStyle: baseStyle.copyWith(
                          color: context.vineColors.link,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationColor: context.vineColors.link,
                        ),
                        mentionStyle: baseStyle.copyWith(
                          color: context.vineColors.link,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationColor: context.vineColors.link,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      LocalizedTimeFormatter.formatRelativeVerbose(
                        context.l10n,
                        comment.createdAt.millisecondsSinceEpoch ~/ 1000,
                      ),
                      style: VineTheme.bodySmallFont(
                        color: context.vineColors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              DivineIcon(
                icon: DivineIconName.caretRight,
                color: context.vineColors.onSurfaceMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
