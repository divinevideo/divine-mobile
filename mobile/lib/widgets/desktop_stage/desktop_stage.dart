// ABOUTME: The desktop layout's home: the feed's loop on a stage, under a bar
// ABOUTME: with the feed picker and playback toggles, beside its detail panel

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/comments/comments_panel_scope.dart';
import 'package:openvine/screens/feed/feed_mode_switch.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/ui/desktop/desktop_tooltip.dart';
import 'package:openvine/ui/feed_keyboard_shortcuts.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_actions.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_item_reporter.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_panel.dart';
import 'package:openvine/widgets/video_feed_item/feed_immersive_chrome.dart';
import 'package:openvine/widgets/video_feed_item/feed_playback_toggles_pill.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_frame.dart';

/// Lays [feed] out on the stage, with [topBar] over its top edge and the
/// previous and next buttons at its trailing edge, beside the panel that
/// shows the current video's details and comments.
///
/// Owns what the panel shows ([DesktopStageCubit]): the feed item that
/// becomes current reports itself to it. Comments opened from anywhere on
/// the stage, such as the comment button beside the video, show in the
/// panel's Comments tab instead of the sheet.
class DesktopStage extends StatefulWidget {
  const DesktopStage({
    required this.feed,
    required this.topBar,
    this.suspended = false,
    this.onPreviousVideo,
    this.onNextVideo,
    this.onInteraction,
    super.key,
  });

  /// The feed, or what stands in for it while it loads, fails or is empty.
  final Widget feed;

  /// The window is narrow. [feed] includes its own controls and comments.
  final bool suspended;

  /// The bar over the stage's top edge (see [DesktopStageTopBar]).
  final Widget topBar;

  /// Shows the video before the current one. Null hides the buttons, as
  /// while the feed has no videos to move between.
  final VoidCallback? onPreviousVideo;

  /// Shows the video after the current one.
  final VoidCallback? onNextVideo;

  /// Reports that the viewer did something with the video from its menu or
  /// the keyboard.
  final VoidCallback? onInteraction;

  @override
  State<DesktopStage> createState() => _DesktopStageState();
}

class _DesktopStageState extends State<DesktopStage> {
  final _stage = DesktopStageCubit();
  final _comments = CommentsPanelCubit();
  final GlobalKey _panelKey = GlobalKey();
  Object? _suspendedStay;

  @override
  void didUpdateWidget(DesktopStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.suspended && !oldWidget.suspended) {
      _suspendedStay = _stage.state.item?.stay;
    }
  }

  @override
  void dispose() {
    _stage.close().ignore();
    _comments.close().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final panel = ExcludeFocus(
      key: _panelKey,
      excluding: widget.suspended,
      child: DesktopStagePanel(commentsPanel: _comments),
    );
    if (widget.suspended) {
      final stay = _suspendedStay;
      if (stay == null) return widget.feed;
      // Like the landscape comments host, keep the composer mounted but
      // unfocused. Only the item that was on stage can keep this panel.
      return BlocSelector<
        DesktopStageCubit,
        DesktopStageState,
        DesktopStageTab?
      >(
        bloc: _stage,
        selector: (state) =>
            identical(state.item?.stay, stay) ? state.tab : null,
        builder: (_, tab) => Row(
          children: [
            Expanded(
              child: SuspendedDesktopStage(
                stage: _stage,
                holdsViewer: tab == DesktopStageTab.comments,
                child: widget.feed,
              ),
            ),
            if (tab != null)
              BlocProvider<DesktopStageCubit>.value(
                value: _stage,
                child: Offstage(
                  child: TickerMode(enabled: false, child: panel),
                ),
              ),
          ],
        ),
      );
    }
    final onPrevious = widget.onPreviousVideo;
    final onNext = widget.onNextVideo;
    final insets = const FeedStageStyle().videoInsets;
    return BlocProvider<DesktopStageCubit>.value(
      value: _stage,
      child: CommentsPanelScope(
        cubit: _comments,
        child: BlocListener<CommentsPanelCubit, CommentsPanelRequest?>(
          bloc: _comments,
          listenWhen: (_, request) => request != null,
          listener: (_, _) => _stage.showTab(DesktopStageTab.comments),
          child: DesktopStageActions(
            onPreviousVideo: onPrevious,
            onNextVideo: onNext,
            onInteraction: widget.onInteraction,
            child: Row(
              children: [
                Expanded(
                  key: const ValueKey('desktop-stage'),
                  child: ColoredBox(
                    color: VineTheme.backgroundCamera,
                    child: ClipRect(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: DesktopStageContextMenu(
                              onOpen: widget.onInteraction,
                              child: widget.feed,
                            ),
                          ),
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: widget.topBar,
                          ),
                          if (onPrevious != null && onNext != null)
                            PositionedDirectional(
                              end: 32,
                              top: insets.top,
                              bottom: insets.bottom,
                              child: Center(
                                child: _StagePager(
                                  onPrevious: onPrevious,
                                  onNext: onNext,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                panel,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The bar over the stage's top edge: the feed picker at its start and the
/// playback toggles at its end.
class DesktopStageTopBar extends StatelessWidget {
  const DesktopStageTopBar({this.onInteraction, super.key});

  /// Reports activation of the picker or a toggle.
  final VoidCallback? onInteraction;

  @override
  Widget build(BuildContext context) {
    return FeedImmersiveChrome(
      child: SizedBox(
        height: DesktopLayoutMetrics.stageTopBarHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: LayoutBuilder(
            builder: (context, constraints) => FeedModePicker(
              onInteraction: onInteraction,
              // Reserve space for the picker and its caret even when the
              // localized playback labels would fill the whole bar.
              trailing: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 2 / 3,
                ),
                child: FeedPlaybackToggleBar(onInteraction: onInteraction),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The previous and next buttons at the stage's trailing edge.
class _StagePager extends StatelessWidget {
  const _StagePager({required this.onPrevious, required this.onNext});

  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FeedImmersiveChrome(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          DesktopTooltip(
            label: l10n.menuBarPreviousVideo,
            shortcut: FeedShortcutKeys.previousVideo,
            side: DesktopTooltipSide.start,
            child: DivineIconButton(
              icon: DivineIconName.caretUp,
              type: DivineIconButtonType.secondary,
              size: DivineIconButtonSize.compact,
              semanticIdentifier: 'desktop_stage_previous',
              semanticLabel: l10n.menuBarPreviousVideo,
              onPressed: onPrevious,
            ),
          ),
          DesktopTooltip(
            label: l10n.menuBarNextVideo,
            shortcut: FeedShortcutKeys.nextVideo,
            side: DesktopTooltipSide.start,
            child: DivineIconButton(
              icon: DivineIconName.caretDown,
              type: DivineIconButtonType.secondary,
              size: DivineIconButtonSize.compact,
              semanticIdentifier: 'desktop_stage_next',
              semanticLabel: l10n.menuBarNextVideo,
              onPressed: onNext,
            ),
          ),
        ],
      ),
    );
  }
}
