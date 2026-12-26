// ABOUTME: The panel beside the desktop stage: the current video's details
// ABOUTME: under About, its comments under Comments and who made it under
// ABOUTME: Creator

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show liveCommentCountSeed;
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/comments/comments_panel_scope.dart';
import 'package:openvine/screens/comments/comments_screen.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_creator.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_expanded_sheet.dart';

/// The panel beside the desktop stage.
///
/// Follows the stage's current video ([DesktopStageState.item]) and shows the
/// tab the [DesktopStageCubit] above it names.
class DesktopStagePanel extends StatelessWidget {
  const DesktopStagePanel({
    required this.commentsPanel,
    this.commentsBuilder = _commentsPanel,
    super.key,
  });

  /// Where comments opened on the stage are requested; a request that names
  /// a comment to show scrolls the Comments tab to it.
  final CommentsPanelCubit commentsPanel;

  /// Builds the Comments tab for a request, and for a later request that
  /// names a comment in the same thread: the comments, which tests stand in
  /// for.
  @visibleForTesting
  final Widget Function(
    CommentsPanelRequest request,
    CommentsPanelRequest? focusRequest,
  )
  commentsBuilder;

  static Widget _commentsPanel(
    CommentsPanelRequest request,
    CommentsPanelRequest? focusRequest,
  ) => CommentsPanel(request: request, focusRequest: focusRequest);

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return SizedBox(
      width: DesktopLayoutMetrics.panelWidth,
      child: Material(
        color: colors.surface,
        shape: BorderDirectional(
          start: BorderSide(color: colors.outlineMuted),
        ),
        child: BlocBuilder<DesktopStageCubit, DesktopStageState>(
          builder: (context, state) {
            final item = state.item;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PanelTabs(
                  selected: state.tab,
                  item: item,
                  onSelected: context.read<DesktopStageCubit>().showTab,
                ),
                Expanded(
                  child: item == null
                      ? const SizedBox.shrink()
                      : _PanelBody(
                          // Another video starts over: its own details, and
                          // comments not loaded until their tab is opened.
                          // Newer data for the same video keeps its place.
                          key: ObjectKey(item.stay),
                          item: item,
                          tab: state.tab,
                          commentsPanel: commentsPanel,
                          commentsBuilder: commentsBuilder,
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The panel's tabs, with the comment count beside Comments.
class _PanelTabs extends StatelessWidget {
  const _PanelTabs({
    required this.selected,
    required this.item,
    required this.onSelected,
  });

  final DesktopStageTab selected;
  final DesktopStageItem? item;
  final ValueChanged<DesktopStageTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = this.item;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 0),
      child: Wrap(
        children: [
          _PanelTab(
            identifier: 'desktop_stage_tab_about',
            label: l10n.videoActionAboutLabel,
            isSelected: selected == DesktopStageTab.about,
            onTap: () => onSelected(DesktopStageTab.about),
          ),
          _PanelTab(
            identifier: 'desktop_stage_tab_comments',
            label: l10n.metadataCommentsLabel,
            isSelected: selected == DesktopStageTab.comments,
            onTap: () => onSelected(DesktopStageTab.comments),
            trailing: item == null ? null : _CommentCountPill(item: item),
          ),
          _PanelTab(
            identifier: 'desktop_stage_tab_creator',
            label: l10n.metadataCreatorLabel,
            isSelected: selected == DesktopStageTab.creator,
            onTap: () => onSelected(DesktopStageTab.creator),
          ),
        ],
      ),
    );
  }
}

class _PanelTab extends StatefulWidget {
  const _PanelTab({
    required this.identifier,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.trailing,
  });

  final String identifier;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  State<_PanelTab> createState() => _PanelTabState();
}

class _PanelTabState extends State<_PanelTab> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final isSelected = widget.isSelected;
    final isLit = isSelected || _hovered || _focused;
    return Semantics(
      identifier: widget.identifier,
      container: true,
      button: true,
      selected: isSelected,
      label: widget.label,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: widget.onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isSelected
                      ? colors.accentBrand
                      : _focused
                      ? colors.outlineMuted
                      : VineTheme.transparent,
                  width: 6,
                ),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 6,
                    children: [
                      Flexible(
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: VineTheme.titleMediumFont(
                            color: isLit
                                ? colors.onSurface
                                : colors.onSurfaceMuted,
                          ),
                        ),
                      ),
                      ?widget.trailing,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The current video's comment count, kept in step with the count beside
/// the video: both read its feed item's [VideoInteractionsBloc].
class _CommentCountPill extends StatelessWidget {
  const _CommentCountPill({required this.item});

  final DesktopStageItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return BlocSelector<VideoInteractionsBloc, VideoInteractionsState, int>(
      bloc: item.interactions,
      selector: (state) =>
          state.commentCount ?? liveCommentCountSeed(item.video) ?? 0,
      builder: (context, count) {
        if (count <= 0) return const SizedBox.shrink();
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.containerLow,
            borderRadius: BorderRadius.circular(100),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                StringUtils.formatCompactNumber(count),
                textAlign: TextAlign.center,
                style: VineTheme.labelSmallFont(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The current video's About, Comments and Creator, one showing at a time.
///
/// Comments and the creator load when their tab is first opened, not for
/// every video the viewer passes, and then stay while the video does:
/// switching to About and back keeps the scroll position and what was being
/// typed.
class _PanelBody extends StatefulWidget {
  const _PanelBody({
    required this.item,
    required this.tab,
    required this.commentsPanel,
    required this.commentsBuilder,
    super.key,
  });

  final DesktopStageItem item;
  final DesktopStageTab tab;
  final CommentsPanelCubit commentsPanel;
  final Widget Function(CommentsPanelRequest, CommentsPanelRequest?)
  commentsBuilder;

  @override
  State<_PanelBody> createState() => _PanelBodyState();
}

class _PanelBodyState extends State<_PanelBody> {
  bool _commentsOpened = false;
  bool _creatorOpened = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final showsComments = widget.tab == DesktopStageTab.comments;
    final showsCreator = widget.tab == DesktopStageTab.creator;
    if (showsComments) _commentsOpened = true;
    if (showsCreator) _creatorOpened = true;
    return Stack(
      fit: StackFit.expand,
      children: [
        _PanelPage(
          key: const ValueKey(DesktopStageTab.about),
          isShown: widget.tab == DesktopStageTab.about,
          child: VideoMetadataPanel(
            video: item.video,
            interactionsBloc: item.interactions,
            loopCounts: item.loopCounts,
          ),
        ),
        if (_commentsOpened)
          _PanelPage(
            key: const ValueKey(DesktopStageTab.comments),
            isShown: showsComments,
            child: _PanelComments(
              item: item,
              commentsPanel: widget.commentsPanel,
              commentsBuilder: widget.commentsBuilder,
            ),
          ),
        if (_creatorOpened)
          _PanelPage(
            key: const ValueKey(DesktopStageTab.creator),
            isShown: showsCreator,
            child: DesktopStageCreator(video: item.video),
          ),
      ],
    );
  }
}

/// Keeps [child] alive but out of sight, reach and focus while its tab is
/// not the one showing.
class _PanelPage extends StatelessWidget {
  const _PanelPage({
    required this.isShown,
    required this.child,
    required super.key,
  });

  final bool isShown;
  final Widget child;

  @override
  Widget build(BuildContext context) => Offstage(
    offstage: !isShown,
    child: TickerMode(
      enabled: isShown,
      child: ExcludeFocus(excluding: !isShown, child: child),
    ),
  );
}

/// The comments on the stage's current video.
class _PanelComments extends StatefulWidget {
  const _PanelComments({
    required this.item,
    required this.commentsPanel,
    required this.commentsBuilder,
  });

  final DesktopStageItem item;
  final CommentsPanelCubit commentsPanel;
  final Widget Function(CommentsPanelRequest, CommentsPanelRequest?)
  commentsBuilder;

  @override
  State<_PanelComments> createState() => _PanelCommentsState();
}

class _PanelCommentsState extends State<_PanelComments> {
  /// What the tab opened with. It stays for as long as the video does.
  late final CommentsPanelRequest _request;

  /// The latest request that names a comment in the thread on screen.
  CommentsPanelRequest? _focusRequest;

  @override
  void initState() {
    super.initState();
    final requested = widget.commentsPanel.state;
    _request = requested != null && _isForThisVideo(requested)
        ? requested
        : _ownRequest();
  }

  bool _isForThisVideo(CommentsPanelRequest request) =>
      request.video.id == widget.item.video.id;

  /// The request the tab makes when it is opened by itself, not through a
  /// comment button: it keeps the count beside the video in step the same
  /// way the button does.
  CommentsPanelRequest _ownRequest() {
    final interactions = widget.item.interactions;
    final video = widget.item.video;
    return CommentsPanelRequest(
      video: video,
      initialCommentCount:
          interactions.state.commentCount ?? liveCommentCountSeed(video),
      onCommentCountChanged: (count) {
        if (!interactions.isClosed) {
          interactions.add(VideoInteractionsCommentCountUpdated(count));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CommentsPanelCubit, CommentsPanelRequest?>(
      bloc: widget.commentsPanel,
      // A request for this video is already answered by the comments on
      // screen: replacing them would reload them and drop what was being
      // typed. One that names a comment moves the same thread to it.
      listenWhen: (_, request) =>
          request != null &&
          request.focusCommentId != null &&
          _isForThisVideo(request),
      listener: (_, request) {
        if (request != null) setState(() => _focusRequest = request);
      },
      child: widget.commentsBuilder(_request, _focusRequest),
    );
  }
}
