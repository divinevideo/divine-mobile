// ABOUTME: What the viewer can do with the video on the desktop stage, from
// ABOUTME: its keyboard shortcuts and its right-click menu alike

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/owner_video_actions/owner_video_actions_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_save/video_save_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/comments/comments_screen.dart';
import 'package:openvine/ui/desktop/desktop_menu.dart';
import 'package:openvine/ui/feed_keyboard_shortcuts.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_shortcuts.dart';
import 'package:openvine/widgets/owner_video_actions_sheet.dart';
import 'package:openvine/widgets/report_content_dialog.dart';
import 'package:openvine/widgets/select_list_sheet/select_list_sheet.dart';
import 'package:openvine/widgets/show_edit_dialog_for_video.dart';
import 'package:openvine/widgets/video_feed_item/actions/owner_video_actions_setup.dart';
import 'package:openvine/widgets/video_feed_item/actions/share_action_button.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_content_action_feedback.dart';
import 'package:openvine/widgets/video_feed_item/feed_playback_toggles_pill.dart';
import 'package:unified_logger/unified_logger.dart';

/// What can be done with the video on the stage.
enum DesktopStageAction {
  like(shortcut: DesktopStageShortcuts.like),
  comment(shortcut: DesktopStageShortcuts.comment),
  revine(shortcut: DesktopStageShortcuts.revine),
  share(shortcut: DesktopStageShortcuts.share),
  copyLink,
  addToList,
  save(shortcut: DesktopStageShortcuts.save),
  report,
  edit,
  delete;

  const DesktopStageAction({this.shortcut});

  final SingleActivator? shortcut;
}

/// Does [action] with the video on the stage.
class DesktopStageActionIntent extends Intent {
  const DesktopStageActionIntent(this.action, {this.item});

  final DesktopStageAction action;

  /// The item [action] was offered for, as its right-click menu names it.
  /// Nothing is done once another video has taken the stage: the viewer
  /// chose the action for this one. Null, as from a key, is whichever video
  /// is on the stage.
  final DesktopStageItem? item;
}

/// Turns the feed's Reactions mode on or off.
class ToggleReactionsIntent extends Intent {
  const ToggleReactionsIntent();
}

/// Gives the stage and the panel beside it their keyboard shortcuts, and
/// does what they and the right-click menu ask with the stage's current
/// video ([DesktopStageState.item]).
///
/// The keys work wherever keyboard focus is within [child], except while
/// the viewer types. Goes below the [DesktopStageCubit] it follows.
class DesktopStageActions extends StatefulWidget {
  const DesktopStageActions({
    required this.child,
    this.onPreviousVideo,
    this.onNextVideo,
    this.onInteraction,
    super.key,
  });

  final VoidCallback? onPreviousVideo;
  final VoidCallback? onNextVideo;

  /// Called when the viewer does something with the video, as the buttons
  /// beside it report.
  final VoidCallback? onInteraction;

  final Widget child;

  @override
  State<DesktopStageActions> createState() => _DesktopStageActionsState();
}

class _DesktopStageActionsState extends State<DesktopStageActions> {
  /// Deletes the viewer's own video. Created when first asked to.
  OwnerVideoActionsCubit? _ownerActions;

  late final Map<Type, Action<Intent>> _actions = {
    DesktopStageActionIntent: _StageAction<DesktopStageActionIntent>(
      canInvoke: (intent) =>
          _isStillOnStage(intent.item) && _canPerform(intent.action),
      onInvoke: (intent) => _perform(intent.action),
    ),
    // What the macOS menu bar's Copy sends: it takes ⌘C before the stage
    // sees the key. Selected text has a nearer action that copies it.
    CopySelectionTextIntent: _StageAction<CopySelectionTextIntent>(
      canInvoke: (intent) =>
          !intent.collapseSelection && _canPerform(DesktopStageAction.copyLink),
      onInvoke: (_) => _perform(DesktopStageAction.copyLink),
    ),
    PreviousVideoIntent: _StageAction<PreviousVideoIntent>(
      canInvoke: (_) => widget.onPreviousVideo != null,
      onInvoke: (_) => widget.onPreviousVideo?.call(),
    ),
    NextVideoIntent: _StageAction<NextVideoIntent>(
      canInvoke: (_) => widget.onNextVideo != null,
      onInvoke: (_) => widget.onNextVideo?.call(),
    ),
    ToggleReactionsIntent: _StageAction<ToggleReactionsIntent>(
      canInvoke: (_) => context.read<FeedReactionsCubit?>() != null,
      onInvoke: (_) => _toggleReactions(),
    ),
  };

  @override
  void dispose() {
    final ownerActions = _ownerActions;
    if (ownerActions != null) {
      _runDetached(ownerActions.close(), 'close owner video actions');
    }
    super.dispose();
  }

  DesktopStageItem? get _item => context.read<DesktopStageCubit>().state.item;

  /// Whether [offered], the item an action was offered for, is the one on
  /// the stage now. An action offered for no item in particular always is.
  bool _isStillOnStage(DesktopStageItem? offered) =>
      offered == null || offered.isSameStayAs(_item);

  bool _canPerform(DesktopStageAction action) {
    final item = _item;
    return item != null && stageActionApplies(context, item, action);
  }

  void _perform(DesktopStageAction action) {
    final item = _item;
    if (item == null) return;
    widget.onInteraction?.call();
    final video = item.video;
    final interactions = item.interactions;
    switch (action) {
      case DesktopStageAction.like:
        if (_isOwnVideo(context, item)) {
          _runDetached(
            VideoLikersRouteData(
              eventId: video.id,
              a: video.addressableId,
            ).push<void>(context),
            'open likers list',
          );
          return;
        }
        interactions.add(const VideoInteractionsLikeToggled());
      case DesktopStageAction.comment:
        _runDetached(
          CommentsScreen.show(
            context,
            video,
            initialCommentCount: interactions.state.commentCount,
            onCommentCountChanged: (count) {
              if (!interactions.isClosed) {
                interactions.add(VideoInteractionsCommentCountUpdated(count));
              }
            },
          ),
          'show comments',
        );
      case DesktopStageAction.revine:
        if (_isOwnVideo(context, item)) {
          _runDetached(
            VideoRepostersRouteData(
              eventId: video.id,
              a: video.addressableId,
            ).push<void>(context),
            'open reposters list',
          );
          return;
        }
        interactions.add(const VideoInteractionsRepostToggled());
      case DesktopStageAction.share:
        ShareActionButton.showShareSheet(context, video);
      case DesktopStageAction.copyLink:
        _copyLink(item);
      case DesktopStageAction.addToList:
        _runDetached(
          showSelectListSheet(context, video: video),
          'present list picker',
        );
      case DesktopStageAction.save:
        final saves = item.saves;
        if (saves == null) return;
        _runDetached(
          saves.setSaved(!saves.state.isSaved),
          'update video bookmark',
        );
      case DesktopStageAction.report:
        _runDetached(
          ReportContentDialog.show(context, video: video),
          'present report dialog',
        );
      case DesktopStageAction.edit:
        showEditDialogForVideo(context, video);
      case DesktopStageAction.delete:
        final cubit = _ownerActions ??= createOwnerVideoActionsCubit(
          ProviderScope.containerOf(context, listen: false),
        );
        _runDetached(
          confirmAndDeleteOwnerVideo(
            context: context,
            video: video,
            cubit: cubit,
          ),
          'delete own video',
        );
    }
  }

  void _copyLink(DesktopStageItem item) {
    final sharing = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(videoSharingServiceProvider);
    if (sharing == null) return;
    final canonical = sharing.generateShareUrl(item.video);
    _runDetached(
      Clipboard.setData(
        ClipboardData(text: sharing.cachedShortUrl(canonical) ?? canonical),
      ),
      'copy video link',
    );
    // The next copy of this link is then the short one.
    _runDetached(
      sharing.shortenExternalUrl(canonical).then<void>((_) {}),
      'warm external short link',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(context.l10n.shareCopiedPostLink),
    );
  }

  void _toggleReactions() {
    final cubit = context.read<FeedReactionsCubit?>();
    if (cubit == null) return;
    widget.onInteraction?.call();
    toggleFeedReactions(context, cubit);
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      debugLabel: 'DesktopStage',
      shortcuts: {
        for (final action in DesktopStageAction.values)
          ?action.shortcut: DesktopStageActionIntent(action),
        DesktopStageShortcuts.copyLink: const DesktopStageActionIntent(
          DesktopStageAction.copyLink,
        ),
        DesktopStageShortcuts.previousVideo: const PreviousVideoIntent(),
        DesktopStageShortcuts.nextVideo: const NextVideoIntent(),
        DesktopStageShortcuts.toggleReactions: const ToggleReactionsIntent(),
      },
      child: Actions(
        actions: _actions,
        child:
            BlocSelector<DesktopStageCubit, DesktopStageState, VideoSaveCubit?>(
              selector: (state) => state.item?.saves,
              builder: (context, saves) => _SaveFeedback(
                saves: saves,
                child: widget.child,
              ),
            ),
      ),
    );
  }
}

/// Whether [action] can be done with [item]: the viewer reports other
/// people's videos, and edits and deletes their own.
bool stageActionApplies(
  BuildContext context,
  DesktopStageItem item,
  DesktopStageAction action,
) => switch (action) {
  DesktopStageAction.report => !_isOwnVideo(context, item),
  DesktopStageAction.edit ||
  DesktopStageAction.delete => _isOwnVideo(context, item),
  DesktopStageAction.save => item.saves != null,
  _ => true,
};

bool _isOwnVideo(BuildContext context, DesktopStageItem item) =>
    isViewerOwnVideo(
      ProviderScope.containerOf(context, listen: false),
      item.video,
    );

void _runDetached(Future<void> operation, String description) => runDetached(
  operation,
  description,
  logName: 'DesktopStageActions',
  category: LogCategory.ui,
);

/// An action of the stage, off while the viewer types: the key is then a
/// letter of their comment.
class _StageAction<T extends Intent> extends Action<T> {
  _StageAction({required this.canInvoke, required this.onInvoke});

  final bool Function(T intent) canInvoke;
  final ValueChanged<T> onInvoke;

  @override
  bool isEnabled(T intent) => !isTypingInTextField() && canInvoke(intent);

  @override
  void invoke(T intent) => onInvoke(intent);
}

/// Says in a snackbar how each save or removal through [saves] went, as the
/// Save button does where the video has one.
class _SaveFeedback extends StatelessWidget {
  const _SaveFeedback({required this.saves, required this.child});

  final VideoSaveCubit? saves;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final saves = this.saves;
    // Beside the child rather than around it, so a video without saves, or
    // none on the stage, does not rebuild the feed under another parent.
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (saves != null)
          BlocListener<VideoSaveCubit, VideoSaveState>(
            bloc: saves,
            listenWhen: (previous, current) =>
                current.result != null && previous.result != current.result,
            listener: (context, state) {
              final result = state.result;
              if (result == null) return;
              final (message, isError) = videoSaveFeedbackMessage(
                context.l10n,
                result,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                DivineSnackbarContainer.snackBar(message, error: isError),
              );
            },
            child: const SizedBox.shrink(),
          ),
      ],
    );
  }
}

/// Turns the browser's own right-click menu on or off.
typedef BrowserContextMenuSwitch = Future<void> Function({
  required bool enabled,
});

Future<void> _switchBrowserContextMenu({required bool enabled}) => enabled
    ? BrowserContextMenu.enableContextMenu()
    : BrowserContextMenu.disableContextMenu();

/// Opens the menu of the stage's current video where [child] is
/// right-clicked.
///
/// The menu belongs to the video it was opened for: it closes when another
/// video takes the stage, and what it offers is done only with that video.
///
/// Goes below the [DesktopStageActions] that does what the menu asks.
class DesktopStageContextMenu extends StatefulWidget {
  const DesktopStageContextMenu({
    required this.child,
    this.onOpen,
    @visibleForTesting
    this.browserContextMenu = kIsWeb ? _switchBrowserContextMenu : null,
    super.key,
  });

  final VoidCallback? onOpen;

  /// Turns the browser's own menu off while the pointer is over [child],
  /// where it would open over this one, and back on when it leaves, so the
  /// rest of the app keeps it. Null where the app does not run in a browser.
  final BrowserContextMenuSwitch? browserContextMenu;

  final Widget child;

  @override
  State<DesktopStageContextMenu> createState() =>
      _DesktopStageContextMenuState();
}

class _DesktopStageContextMenuState extends State<DesktopStageContextMenu> {
  final _menu = MenuController();

  /// Whether this has the browser's own menu turned off.
  bool _browserMenuOff = false;

  @override
  void dispose() {
    _setBrowserMenuOff(false);
    super.dispose();
  }

  void _setBrowserMenuOff(bool off) {
    final browserMenu = widget.browserContextMenu;
    if (browserMenu == null || _browserMenuOff == off) return;
    _browserMenuOff = off;
    _runDetached(
      browserMenu(enabled: !off),
      off
          ? 'turn off the browser context menu'
          : 'turn on the browser context menu',
    );
  }

  void _open(TapUpDetails details) {
    if (context.read<DesktopStageCubit>().state.item == null) return;
    _menu.open(position: details.localPosition);
  }

  List<DesktopMenuEntry> _entries(BuildContext menuContext) {
    final item = context.read<DesktopStageCubit>().state.item;
    if (item == null) return const [];
    final l10n = menuContext.l10n;
    final isLiked = item.interactions.state.isLiked;
    final isReposted = item.interactions.state.isReposted;
    final isSaved = item.saves?.state.isSaved ?? false;

    DesktopMenuItem? entry(
      DesktopStageAction action, {
      required String label,
      required DivineIconName icon,
      bool isDestructive = false,
      SingleActivator? shortcut,
    }) {
      if (!stageActionApplies(context, item, action)) return null;
      return DesktopMenuItem(
        label: label,
        icon: icon,
        shortcut: shortcut ?? action.shortcut,
        isDestructive: isDestructive,
        semanticIdentifier: 'desktop_stage_menu_${action.name}',
        onSelected: () => Actions.invoke(
          context,
          DesktopStageActionIntent(action, item: item),
        ),
      );
    }

    return [
      ?entry(
        DesktopStageAction.like,
        label: isLiked ? l10n.videoActionUnlike : l10n.videoActionLikeLabel,
        icon: isLiked ? DivineIconName.heartFill : DivineIconName.heart,
      ),
      ?entry(
        DesktopStageAction.comment,
        label: l10n.desktopMenuComment,
        icon: DivineIconName.chatCircle,
      ),
      ?entry(
        DesktopStageAction.revine,
        label: isReposted
            ? l10n.videoActionRemoveRepost
            : l10n.videoActionRepostLabel,
        icon: DivineIconName.repeat,
      ),
      const DesktopMenuDivider(),
      ?entry(
        DesktopStageAction.share,
        label: l10n.videoActionShareLabel,
        icon: DivineIconName.shareFat,
      ),
      ?entry(
        DesktopStageAction.copyLink,
        label: l10n.desktopCopyLink,
        icon: DivineIconName.linkSimple,
        shortcut: DesktopStageShortcuts.copyLink,
      ),
      ?entry(
        DesktopStageAction.addToList,
        label: l10n.shareSheetAddToList,
        icon: DivineIconName.listPlus,
      ),
      ?entry(
        DesktopStageAction.save,
        label: isSaved ? l10n.shareSheetRemoveFromSaved : l10n.shareSheetSave,
        icon: DivineIconName.bookmarkSimple,
      ),
      const DesktopMenuDivider(),
      ?entry(
        DesktopStageAction.edit,
        label: l10n.shareMenuEditVideo,
        icon: DivineIconName.pencilSimpleLine,
      ),
      ?entry(
        DesktopStageAction.delete,
        label: l10n.shareMenuDeleteVideo,
        icon: DivineIconName.trash,
        isDestructive: true,
      ),
      ?entry(
        DesktopStageAction.report,
        label: l10n.videoActionReportLabel,
        icon: DivineIconName.flag,
        isDestructive: true,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    Widget child = GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onSecondaryTapUp: _open,
      child: widget.child,
    );
    if (widget.browserContextMenu != null) {
      child = MouseRegion(
        opaque: false,
        onEnter: (_) => _setBrowserMenuOff(true),
        onExit: (_) => _setBrowserMenuOff(false),
        child: child,
      );
    }
    return BlocListener<DesktopStageCubit, DesktopStageState>(
      // The menu names what can be done with one video. Auto, a key or the
      // feed can put another on the stage while it is open.
      listenWhen: (previous, current) =>
          !identical(previous.item?.stay, current.item?.stay),
      listener: (_, _) {
        if (_menu.isOpen) _menu.close();
      },
      child: DesktopMenuAnchor(
        controller: _menu,
        entriesBuilder: _entries,
        onOpen: widget.onOpen,
        child: child,
      ),
    );
  }
}
