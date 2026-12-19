// ABOUTME: The desktop layout's side rail: Home, Explore, Inbox, Activity,
// ABOUTME: Library and Settings, with Create and the viewer's profile below

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/unread_count/dm_unread_count_cubit.dart';
import 'package:openvine/blocs/notifications/badge/notification_badge_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_tab_retap_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/notifications/view/notifications_page.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/navigation/tab_identity.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/screens/explore/explore_screen.dart';
import 'package:openvine/screens/feed/home_feed_retap_cubit.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/inbox/inbox_page.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/video_recorder_screen.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/ui/desktop/root_popup_route_observer.dart';
import 'package:openvine/utils/camera_permission_check.dart';
import 'package:openvine/utils/dead_image_hosts.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/platform_support.dart';
import 'package:openvine/widgets/notification_badge.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:unified_logger/unified_logger.dart';

/// The places the rail's items open.
enum DesktopRailDestination {
  home,
  explore,
  inbox,
  activity,
  library,
  settings,
  profile,
}

/// The rail item that owns the screen at [route], or null when none does: a
/// screen opened from anywhere, such as another person's profile.
DesktopRailDestination? desktopRailDestinationFor(RouteContext? route) {
  if (route == null) return null;
  return switch (route.type) {
    RouteType.home => DesktopRailDestination.home,
    RouteType.explore ||
    RouteType.hashtag ||
    RouteType.categoryGallery => DesktopRailDestination.explore,
    RouteType.inbox ||
    RouteType.conversation ||
    RouteType.messageRequests ||
    RouteType.requestPreview => DesktopRailDestination.inbox,
    RouteType.notifications => DesktopRailDestination.activity,
    RouteType.clips ||
    RouteType.clipsOnly ||
    RouteType.drafts => DesktopRailDestination.library,
    RouteType.settings ||
    RouteType.relaySettings ||
    RouteType.relayDiagnostic ||
    RouteType.blossomSettings ||
    RouteType.notificationSettings ||
    RouteType.keyManagement ||
    RouteType.safetySettings ||
    RouteType.contentFilters ||
    RouteType.contentPreferences ||
    RouteType.generalSettings ||
    RouteType.storageManagement ||
    RouteType.monetizationLinksSettings ||
    RouteType.accountStatus ||
    RouteType.appLanguage ||
    RouteType.appearanceSettings ||
    RouteType.supportCenter ||
    RouteType.legal ||
    RouteType.nostrSettings ||
    RouteType.nip05Settings ||
    RouteType.blueskySettings ||
    RouteType.crosspostingSettings ||
    RouteType.secureAccount ||
    RouteType.developerOptions => DesktopRailDestination.settings,
    RouteType.profile => DesktopRailDestination.profile,
    _ => null,
  };
}

/// Whether the rail is drawn beside the screen at [route]. Signing in and
/// recording or editing a video take the whole window.
bool desktopRailShowsFor(RouteContext? route) {
  if (route == null) return false;
  return switch (route.type) {
    RouteType.welcome ||
    RouteType.loginOptions ||
    RouteType.importKey ||
    RouteType.videoRecorder ||
    RouteType.videoEditor ||
    RouteType.videoMetadata ||
    RouteType.videoEdit ||
    RouteType.subtitleEdit => false,
    _ => true,
  };
}

/// The rail along the leading edge of the desktop layout.
///
/// Drawn beside the root navigator, so it stays put while screens open over
/// the tabs. It navigates through the app's router and reads what it needs
/// from above the navigator.
class DesktopRail extends ConsumerWidget {
  const DesktopRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.vineColors;
    final l10n = context.l10n;
    final route = ref.watch(pageContextProvider).value;
    final selected = desktopRailDestinationFor(route);
    final dmUnread = context.watch<DmUnreadCountCubit>().state;
    final activityUnread = context.watch<NotificationBadgeCubit>().state;
    final popups = ref.watch(rootPopupRouteObserverProvider).openPopups;

    void open(DesktopRailDestination destination) =>
        _open(context, ref, destination, current: selected);

    // A Material of its own: the rail is outside the navigator, so no
    // screen's Scaffold gives it one.
    final rail = Material(
      color: colors.surface,
      shape: BorderDirectional(end: BorderSide(color: colors.outlineMuted)),
      child: SizedBox(
        width: DesktopLayoutMetrics.railWidth,
        // A short browser window scrolls the rail instead of overflowing.
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 14, 8, 24),
                child: Column(
                  children: [
                    _RailMascot(
                      label: l10n.navHome,
                      onTap: () => open(DesktopRailDestination.home),
                    ),
                    const SizedBox(height: 18),
                    Column(
                      spacing: 4,
                      children: [
                        _RailItem(
                          identifier: 'desktop_rail_home',
                          icon: DivineIconName.houseSimple,
                          label: l10n.navHome,
                          isSelected: selected == DesktopRailDestination.home,
                          onTap: () => open(DesktopRailDestination.home),
                        ),
                        _RailItem(
                          identifier: 'desktop_rail_explore',
                          icon: DivineIconName.search,
                          label: l10n.navExplore,
                          isSelected:
                              selected == DesktopRailDestination.explore,
                          onTap: () => open(DesktopRailDestination.explore),
                        ),
                        _RailItem(
                          identifier: 'desktop_rail_inbox',
                          icon: DivineIconName.chat,
                          label: l10n.navInbox,
                          isSelected: selected == DesktopRailDestination.inbox,
                          unreadCount: dmUnread,
                          onTap: () => open(DesktopRailDestination.inbox),
                        ),
                        _RailItem(
                          identifier: 'desktop_rail_activity',
                          icon: DivineIconName.bellSimple,
                          label: l10n.desktopRailActivity,
                          isSelected:
                              selected == DesktopRailDestination.activity,
                          unreadCount: activityUnread,
                          onTap: () => open(DesktopRailDestination.activity),
                        ),
                        _RailItem(
                          identifier: 'desktop_rail_library',
                          icon: DivineIconName.filmSlate,
                          label: l10n.desktopRailLibrary,
                          isSelected:
                              selected == DesktopRailDestination.library,
                          onTap: () => open(DesktopRailDestination.library),
                        ),
                        _RailItem(
                          identifier: 'desktop_rail_settings',
                          icon: DivineIconName.gear,
                          label: l10n.settingsTitle,
                          isSelected:
                              selected == DesktopRailDestination.settings,
                          onTap: () => open(DesktopRailDestination.settings),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // Hidden where this build cannot record.
                    if (supportsVideoRecording) ...[
                      const SizedBox(height: 12),
                      _RailCreate(onTap: () => _openCamera(ref)),
                    ],
                    const SizedBox(height: 12),
                    _RailProfile(
                      isSelected: selected == DesktopRailDestination.profile,
                      onTap: () => open(DesktopRailDestination.profile),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    // A dialog or sheet covers the screens with its barrier, which does not
    // reach the rail: the rail dims and takes no clicks until it closes.
    return ValueListenableBuilder<int>(
      valueListenable: popups,
      builder: (context, openPopups, child) {
        final covered = openPopups > 0;
        return ExcludeFocus(
          excluding: covered,
          child: AbsorbPointer(
            absorbing: covered,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                color: covered ? VineTheme.scrim50 : null,
              ),
              child: child,
            ),
          ),
        );
      },
      child: rail,
    );
  }

  /// Opens [destination], on the tab it belongs to or over the tabs.
  void _open(
    BuildContext context,
    WidgetRef ref,
    DesktopRailDestination destination, {
    required DesktopRailDestination? current,
  }) {
    Log.info(
      'User clicked desktop rail: ${destination.name}',
      name: 'Navigation',
      category: LogCategory.ui,
    );
    final router = ref.read(goRouterProvider);
    switch (destination) {
      case DesktopRailDestination.home:
        // Clicking Home on the home feed refreshes it, as tapping the tab
        // again does on a phone.
        if (current == DesktopRailDestination.home) {
          context.read<HomeFeedRetapCubit?>()?.request();
          return;
        }
        final lastIndex = ref
            .read(lastTabPositionProvider.notifier)
            .getPosition(routeTypeForTab(0));
        router.go(VideoFeedPage.pathForIndex(lastIndex ?? 0));
      case DesktopRailDestination.explore:
        router.go(ExploreScreen.path);
      case DesktopRailDestination.inbox:
        router.go(InboxPage.path);
      case DesktopRailDestination.activity:
        router.go(NotificationsPage.pathForIndex(0));
      case DesktopRailDestination.profile:
        if (current == DesktopRailDestination.profile) {
          context.read<ProfileTabRetapCubit?>()?.request();
        }
        final hex = ref.read(nostrSessionProvider).signedInPubkey;
        if (hex == null) return;
        router.go(
          ProfileScreenRouter.pathForNpub(NostrKeyUtils.encodePubKey(hex)),
        );
      case DesktopRailDestination.library:
        _openOverTabs(router, RoutePaths.libraryClips, current: current);
      case DesktopRailDestination.settings:
        _openOverTabs(router, RoutePaths.settings, current: current);
    }
  }

  /// Opens a screen that lives over the tabs, keeping the tabs beneath it so
  /// the feed is still there on the way back. Going from one such screen to
  /// the other replaces it instead of stacking a page per click, along with
  /// any page opened from it, such as one of Settings' own.
  void _openOverTabs(
    GoRouter router,
    String location, {
    required DesktopRailDestination? current,
  }) {
    final overTabs =
        current == DesktopRailDestination.library ||
        current == DesktopRailDestination.settings;
    if (router.state.matchedLocation == location) return;
    if (overTabs) _popToFirstPageOverTabs(router);
    runDetached(
      overTabs
          ? router.pushReplacement<void>(location)
          : router.push<void>(location),
      'open a desktop rail destination',
      logName: 'DesktopRail',
      category: LogCategory.ui,
    );
  }

  /// Closes the pages pushed over the first one that is over the tabs, so
  /// replacing that one leaves nothing of where the viewer was beneath the
  /// new screen. The first stays until it is replaced: taking it away too
  /// would show the tabs, and start the feed, for a moment.
  void _popToFirstPageOverTabs(GoRouter router) {
    final delegate = router.routerDelegate;
    bool hasPageOverTheFirst() {
      final matches = delegate.currentConfiguration.matches;
      return matches.length >= 2 &&
          matches.last is ImperativeRouteMatch &&
          matches[matches.length - 2] is ImperativeRouteMatch;
    }

    // Each pop closes one pushed page, so there are never more to close
    // than there are pages.
    var remaining = delegate.currentConfiguration.matches.length;
    while (remaining-- > 0 && hasPageOverTheFirst()) {
      router.pop();
    }
  }

  /// Opens the recorder from the root navigator's context: the helpers that
  /// ask for the camera and push its screen need a context below the router.
  void _openCamera(WidgetRef ref) {
    final navigatorContext = ref
        .read(goRouterProvider)
        .routerDelegate
        .navigatorKey
        .currentContext;
    if (navigatorContext == null) return;
    runDetached(
      navigatorContext.pushToCameraWithPermission(
        entryPoint: CreationEntryPoint.bottomNav,
      ),
      'open camera from the desktop rail',
      logName: 'DesktopRail',
      category: LogCategory.ui,
    );
  }
}

/// The mascot at the top of the rail, which leads Home.
class _RailMascot extends StatelessWidget {
  const _RailMascot({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  static const _asset = 'assets/icon/MascotCropped=yes.png';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'desktop_rail_mascot',
      button: true,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ExcludeSemantics(
            child: Image.asset(_asset, width: 44, height: 44),
          ),
        ),
      ),
    );
  }
}

/// One destination of the rail: its icon over a short label.
class _RailItem extends StatefulWidget {
  const _RailItem({
    required this.identifier,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.unreadCount = 0,
  });

  final String identifier;
  final DivineIconName icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  /// Unread items behind this destination; a badge shows above zero.
  final int unreadCount;

  @override
  State<_RailItem> createState() => _RailItemState();
}

class _RailItemState extends State<_RailItem> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final isSelected = widget.isSelected;
    final unread = widget.unreadCount;
    final Color? fill;
    if (isSelected) {
      fill = colors.containerLow;
    } else if (_hovered || _focused) {
      fill = colors.containerLow.withValues(alpha: 0.5);
    } else {
      fill = null;
    }
    Widget icon = DivineIcon(
      icon: widget.icon,
      // The one green mark in the rail.
      color: isSelected ? colors.accentBrand : colors.onSurfaceVariant,
    );
    if (unread > 0) icon = NotificationBadge(count: unread, child: icon);

    return Semantics(
      identifier: widget.identifier,
      button: true,
      selected: isSelected,
      label: widget.label,
      value: unread > 0 ? context.l10n.notificationsBadgeUnread(unread) : null,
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
              color: fill,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SizedBox(
              width: 72,
              child: Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 8),
                child: ExcludeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      icon,
                      Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VineTheme.labelSmallFont(
                          color: isSelected
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                        ),
                      ),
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

/// The Create button and its label.
class _RailCreate extends StatelessWidget {
  const _RailCreate({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        DivineIconButton(
          icon: DivineIconName.videoCreation,
          size: DivineIconButtonSize.compact,
          // White on the brand green, like the phones' camera button.
          foregroundColor: VineTheme.whiteText,
          semanticIdentifier: 'desktop_rail_create',
          semanticLabel: l10n.navOpenCamera,
          onPressed: onTap,
        ),
        ExcludeSemantics(
          child: Text(
            l10n.desktopRailCreate,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VineTheme.labelSmallFont(
              color: context.vineColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// The viewer's avatar at the bottom of the rail, which opens their profile.
class _RailProfile extends ConsumerStatefulWidget {
  const _RailProfile({required this.isSelected, required this.onTap});

  final bool isSelected;
  final VoidCallback onTap;

  @override
  ConsumerState<_RailProfile> createState() => _RailProfileState();
}

class _RailProfileState extends ConsumerState<_RailProfile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final pubkey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    final profile = pubkey == null
        ? null
        : ref.watch(userProfileReactiveProvider(pubkey)).value;
    final picture = profile?.picture;
    final imageUrl = picture != null && isUsableNetworkImageUrl(picture)
        ? picture
        : null;
    final Color? ring;
    if (widget.isSelected) {
      ring = colors.accentBrand;
    } else if (_focused) {
      ring = colors.outlineMuted;
    } else {
      ring = null;
    }
    return Semantics(
      identifier: 'desktop_rail_profile',
      button: true,
      selected: widget.isSelected,
      label: context.l10n.navMyProfile,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: ring == null ? null : Border.all(color: ring, width: 2),
          ),
          child: ExcludeSemantics(
            child: UserAvatar(
              imageUrl: imageUrl,
              name: profile?.bestDisplayName,
              placeholderSeed: pubkey,
              size: 40,
              onTap: widget.onTap,
            ),
          ),
        ),
      ),
    );
  }
}
