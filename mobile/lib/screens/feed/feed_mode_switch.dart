// ABOUTME: Feed mode picker overlay widget for video feed
// ABOUTME: Shows current source (For You/Following/lists) with bottom sheet selection

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/search_routes.dart';
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/ui/desktop/desktop_menu.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/video_feed_item/feed_immersive_chrome.dart';
import 'package:unified_logger/unified_logger.dart';

/// Feed mode picker overlay that displays the current feed mode
/// and allows users to switch between modes via a bottom sheet.
///
/// This widget is designed to be used in a [Stack] as an overlay
/// on top of video content. It includes a gradient background
/// that fades from semi-transparent black to transparent.
class FeedModeSwitch extends StatelessWidget {
  const FeedModeSwitch({this.isPreviewMode = false, this.catchUp, super.key});

  /// When true, displays a static "For You" label without requiring
  /// [VideoFeedBloc] or feature-flag providers in the widget tree.
  final bool isPreviewMode;
  final Widget? catchUp;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: FeedImmersiveChrome(
        child: Container(
          decoration: isPreviewMode
              ? null
              : const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      VineTheme.innerShadowPressed,
                      VineTheme.transparent,
                    ],
                  ),
                ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              // Left padding (16) matches the video metadata container's
              // `start: 16` on the overlay below, so the feed-mode label
              // lines up with the avatar.
              // Right padding (12) gives the trailing More popover a hair
              // more breathing room from the screen edge — matches the
              // fullscreen app bar and the profile screen's nav-button row.
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 12, 16),
              child: isPreviewMode
                  // As tall as the live row, which the settings button sets,
                  // so the label sits where viewers see it.
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: kMinInteractiveDimension,
                      ),
                      child: _FeedModeContent(
                        label: _labelForMode(FeedMode.forYou, context.l10n),
                      ),
                    )
                  : FeedModePicker(
                      trailing: catchUp == null
                          ? const FeedSettingsMenu()
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [?catchUp, const FeedSettingsMenu()],
                            ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The current feed source as a label with a caret, which opens the list of
/// sources to switch to, with an optional [trailing] control at the row's
/// end.
///
/// The picker of [FeedModeSwitch] over the feed, and of the bar over the
/// desktop stage, which lays its own controls out beside it. In the desktop
/// layout the sources open in a menu under the label instead of a sheet, and
/// the video keeps playing.
class FeedModePicker extends StatefulWidget {
  const FeedModePicker({this.trailing, super.key});

  /// Laid out at the end of the picker's row.
  final Widget? trailing;

  @override
  State<FeedModePicker> createState() => _FeedModePickerState();
}

class _FeedModePickerState extends State<FeedModePicker> {
  final _menu = MenuController();

  @override
  Widget build(BuildContext context) {
    final opensMenu = DesktopLayoutScope.isActiveOf(context);
    return BlocBuilder<VideoFeedBloc, VideoFeedBlocState>(
      buildWhen: (prev, curr) =>
          prev.source != curr.source ||
          prev.subscribedLists != curr.subscribedLists ||
          prev.followedHashtags != curr.followedHashtags ||
          prev.followedPeopleLists != curr.followedPeopleLists,
      builder: (context, state) => _FeedModeContent(
        onTap: () {
          if (!opensMenu) {
            runDetached(
              _showFeedModeBottomSheet(context, state),
              'pick a feed',
              logName: 'FeedModePicker',
              category: LogCategory.ui,
            );
          } else if (_menu.isOpen) {
            _menu.close();
          } else {
            _menu.open();
          }
        },
        label: _labelForSource(state, context.l10n),
        trailing: widget.trailing,
        wrapLabel: opensMenu
            ? (label) => DesktopMenuAnchor(
                controller: _menu,
                entriesBuilder: (_) => _menuEntries(context, state),
                child: label,
              )
            : null,
      ),
    );
  }

  List<DesktopMenuEntry> _menuEntries(
    BuildContext context,
    VideoFeedBlocState state,
  ) {
    final l10n = context.l10n;
    return [
      for (final source in _selectableSources(state))
        DesktopMenuItem(
          label: _labelFor(source, state, l10n),
          isSelected: source.persistenceValue == state.source.persistenceValue,
          onSelected: () => context.read<VideoFeedBloc>().add(
            VideoFeedSourceChanged(source),
          ),
        ),
      const DesktopMenuDivider(),
      DesktopMenuItem(
        label: l10n.manageHashtags,
        onSelected: () => runDetached(
          const FollowedHashtagsRouteData().push<void>(context),
          'open followed hashtags',
          logName: 'FeedModePicker',
          category: LogCategory.ui,
        ),
      ),
    ];
  }

  Future<void> _showFeedModeBottomSheet(
    BuildContext context,
    VideoFeedBlocState state,
  ) async {
    final l10n = context.l10n;
    final sources = _selectableSources(state);
    final selected = await context.showVideoPausingSelectionMenu(
      selectedValue: state.source.persistenceValue,
      options: [
        for (final source in sources)
          VineBottomSheetSelectionOptionData(
            label: _labelFor(source, state, l10n),
            value: source.persistenceValue,
          ),
        VineBottomSheetSelectionOptionData(
          label: l10n.manageHashtags,
          value: 'manageHashtags',
        ),
      ],
    );
    if (selected == null || !context.mounted) return;

    if (selected == 'manageHashtags' && context.mounted) {
      await const FollowedHashtagsRouteData().push<void>(context);
      return;
    }
    // The sheet hands back the option's value, not the source: resolve it
    // against the sources the options were built from, so nothing is parsed
    // and a value no option carried is a no-op rather than For You.
    for (final source in sources) {
      if (source.persistenceValue == selected) {
        context.read<VideoFeedBloc>().add(VideoFeedSourceChanged(source));
        return;
      }
    }
  }
}

/// The sources the selector offers, in menu order.
List<VideoFeedSource> _selectableSources(VideoFeedBlocState state) => [
  const VideoFeedSource.forYou(),
  const VideoFeedSource.following(),
  const VideoFeedSource.newVideos(),
  const VideoFeedSource.classic(),
  for (final list in state.subscribedLists)
    VideoFeedSource.subscribedList(
      listId: list.authorScopedId,
      listName: list.name,
    ),
  for (final followed in state.followedPeopleLists)
    VideoFeedSource.peopleList(
      listId: followed.list.id,
      listName: followed.list.name,
      listOwnerPubkey: followed.ownerPubkey,
    ),
  for (final tag in state.followedHashtags)
    VideoFeedSource.subscribedHashtag(
      hashtag: tag.canonicalTag,
      displayTag: tag.displayTag,
    ),
];

String _labelForSource(VideoFeedBlocState state, AppLocalizations l10n) =>
    _labelFor(state.source, state, l10n);

String _labelFor(
  VideoFeedSource source,
  VideoFeedBlocState state,
  AppLocalizations l10n,
) {
  return switch (source.type) {
    VideoFeedSourceType.subscribedHashtag => source.labelFallback,
    VideoFeedSourceType.forYou => l10n.feedModeForYou,
    VideoFeedSourceType.following => l10n.feedModeFollowing,
    VideoFeedSourceType.newVideos => l10n.feedModeNew,
    VideoFeedSourceType.classic => l10n.feedModeClassics,
    VideoFeedSourceType.subscribedList =>
      _subscribedListName(state, source) ??
          source.listName ??
          source.labelFallback,
    // The followed copy first: it follows a rename, the source does not.
    VideoFeedSourceType.peopleList =>
      state.followedPeopleListFor(source)?.list.name ?? source.labelFallback,
  };
}

String? _subscribedListName(VideoFeedBlocState state, VideoFeedSource source) {
  for (final list in state.subscribedLists) {
    if (list.authorScopedId == source.listId) return list.name;
  }
  return null;
}

String _labelForMode(FeedMode mode, AppLocalizations l10n) => switch (mode) {
  FeedMode.forYou => l10n.feedModeForYou,
  FeedMode.latest => l10n.feedModeNew,
  FeedMode.following => l10n.feedModeFollowing,
  FeedMode.classic => l10n.feedModeClassics,
};

/// Shared row rendering — label + caret + optional trailing widget — used
/// for both the live [BlocBuilder]-driven label and the static preview-mode
/// label.
///
/// [trailing], when provided, is rendered as the right-aligned sibling of
/// the label, sharing the same vertical center via the parent [Row].
class _FeedModeContent extends StatelessWidget {
  const _FeedModeContent({
    required this.label,
    this.onTap,
    this.trailing,
    this.wrapLabel,
  });

  final VoidCallback? onTap;
  final String label;
  final Widget? trailing;

  /// Wraps the label and its caret alone, to anchor a menu to them.
  final Widget Function(Widget label)? wrapLabel;

  @override
  Widget build(BuildContext context) {
    final picker = Semantics(
      label: context.l10n.feedModeSemanticLabel(label),
      button: true,
      child: GestureDetector(
        behavior: .opaque,
        onTap: onTap,
        // Interactive instances need a 48dp target. Preview instances
        // have no onTap and retain their intrinsic height.
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: onTap == null ? 0 : kMinInteractiveDimension,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VineTheme.headlineSmallFont(
                    color: VineTheme.whiteText,
                  ).copyWith(shadows: VineTheme.buttonShadows),
                ),
              ),
              const _FeedModeCaret(),
            ],
          ),
        ),
      ),
    );
    return Row(
      spacing: _trailingGap,
      children: [
        // Expanded rather than Flexible + Spacer: two flex-1 children split
        // the free width in half, which ellipsized long labels (and any label
        // at large Dynamic Type sizes) while half the row sat empty.
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: wrapLabel?.call(picker) ?? picker,
          ),
        ),
        ?trailing,
      ],
    );
  }

  /// Minimum gap kept between the picker and the trailing More button.
  static const double _trailingGap = 16;
}

/// Caret icon with the same two drop shadows applied to the feed-mode label
/// text, so the icon matches the label's legibility over video content.
///
/// [ShadowedDivineIcon] bakes glyph and shadows into one bitmap; drawn as
/// live blur layers, the pair cost two gaussian passes on every video frame.
class _FeedModeCaret extends StatelessWidget {
  const _FeedModeCaret();

  @override
  Widget build(BuildContext context) {
    return const ShadowedDivineIcon(
      icon: DivineIconName.caretDown,
      color: VineTheme.whiteText,
    );
  }
}
